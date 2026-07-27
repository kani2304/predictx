from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from firebase_admin import firestore
from datetime import datetime
from typing import Optional

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token, require_role

router = APIRouter()

# ── Schemas ───────────────────────────────────────────────────────────
class MaintenanceCreate(BaseModel):
    machineId:       str
    machineName:     str
    type:            str   # preventive|corrective|predictive|inspection|lubrication|replacement
    description:     str
    scheduledDate:   str   # ISO datetime string
    checklist:       list[str] = []
    durationMinutes: int   = 120
    cost:            float = 0.0
    notes:           Optional[str] = None

class MaintenanceUpdate(BaseModel):
    status:          Optional[str]      = None
    checklistDone:   Optional[list[bool]] = None
    notes:           Optional[str]      = None
    durationMinutes: Optional[int]      = None

# ── Create work order ─────────────────────────────────────────────────
@router.post("/", status_code=201)
async def create_log(
    body: MaintenanceCreate,
    token: dict = Depends(verify_token),
):
    db  = get_db()
    ref = db.collection("maintenance_logs").document()

    # Fetch technician name from Firestore
    uid      = token.get("uid", "")
    user_doc = db.collection("users").document(uid).get()
    tech_name = user_doc.to_dict().get("displayName", "Unknown") if user_doc.exists else "Unknown"

    doc = {
        "machineId":       body.machineId,
        "machineName":     body.machineName,
        "technicianId":    uid,
        "technicianName":  tech_name,
        "type":            body.type,
        "status":          "pending",
        "description":     body.description,
        "scheduledDate":   datetime.fromisoformat(body.scheduledDate),
        "checklist":       body.checklist,
        "checklistDone":   [False] * len(body.checklist),
        "durationMinutes": body.durationMinutes,
        "cost":            body.cost,
        "notes":           body.notes,
        "createdAt":       firestore.SERVER_TIMESTAMP,
        "completedDate":   None,
    }
    ref.set(doc)
    return {"id": ref.id}

# ── List all logs (optionally filtered by machineId) ──────────────────
@router.get("/")
async def list_logs(
    machineId: Optional[str] = None,
    limit: int = 50,
    token: dict = Depends(verify_token),
):
    db    = get_db()
    query = db.collection("maintenance_logs").order_by(
        "scheduledDate", direction=firestore.Query.DESCENDING).limit(limit)
    if machineId:
        query = query.where("machineId", "==", machineId)
    docs = list(query.stream())
    return [_format_log(doc) for doc in docs]

# ── Upcoming (pending / in-progress) ─────────────────────────────────
@router.get("/upcoming")
async def upcoming_logs(token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("maintenance_logs")
        .where("status", "in", ["pending", "inProgress"])
        .order_by("scheduledDate")
        .limit(20)
        .stream()
    )
    return [_format_log(doc) for doc in docs]

# ── Get single log ────────────────────────────────────────────────────
@router.get("/{log_id}")
async def get_log(log_id: str, token: dict = Depends(verify_token)):
    db  = get_db()
    doc = db.collection("maintenance_logs").document(log_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Log not found")
    return _format_log(doc)

# ── Update log ────────────────────────────────────────────────────────
@router.patch("/{log_id}")
async def update_log(
    log_id: str,
    body: MaintenanceUpdate,
    token: dict = Depends(verify_token),
):
    db     = get_db()
    fields = {}
    if body.status is not None:
        fields["status"] = body.status
        if body.status == "completed":
            fields["completedDate"] = firestore.SERVER_TIMESTAMP
    if body.checklistDone is not None:
        fields["checklistDone"] = body.checklistDone
        if all(body.checklistDone):
            fields["status"] = "completed"
            fields["completedDate"] = firestore.SERVER_TIMESTAMP
    if body.notes is not None:
        fields["notes"] = body.notes
    if body.durationMinutes is not None:
        fields["durationMinutes"] = body.durationMinutes

    if not fields:
        raise HTTPException(status_code=400, detail="No fields to update")

    db.collection("maintenance_logs").document(log_id).update(fields)
    return {"updated": True}

# ── Toggle a single checklist item ────────────────────────────────────
@router.patch("/{log_id}/checklist/{index}")
async def toggle_item(
    log_id: str,
    index: int,
    body: dict,
    token: dict = Depends(verify_token),
):
    db  = get_db()
    doc = db.collection("maintenance_logs").document(log_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Log not found")

    data      = doc.to_dict()
    done_list = list(data.get("checklistDone", []))

    if index < 0 or index >= len(done_list):
        raise HTTPException(status_code=400, detail="Invalid checklist index")

    done_list[index] = body.get("value", not done_list[index])
    update = {"checklistDone": done_list}
    if all(done_list):
        update["status"]        = "completed"
        update["completedDate"] = firestore.SERVER_TIMESTAMP

    db.collection("maintenance_logs").document(log_id).update(update)
    return {"done": done_list[index], "allComplete": all(done_list)}

# ── Delete log ────────────────────────────────────────────────────────
@router.delete("/{log_id}")
async def delete_log(
    log_id: str,
    token: dict = Depends(require_role("admin", "engineer")),
):
    get_db().collection("maintenance_logs").document(log_id).delete()
    return {"deleted": True}

# ── Stats ─────────────────────────────────────────────────────────────
@router.get("/stats/summary")
async def maintenance_stats(token: dict = Depends(verify_token)):
    db   = get_db()
    docs = list(db.collection("maintenance_logs").stream())
    total     = len(docs)
    pending   = sum(1 for d in docs if d.to_dict().get("status") == "pending")
    in_prog   = sum(1 for d in docs if d.to_dict().get("status") == "inProgress")
    completed = sum(1 for d in docs if d.to_dict().get("status") == "completed")
    total_cost = sum(d.to_dict().get("cost", 0) for d in docs if d.to_dict().get("status") == "completed")
    return {
        "total": total, "pending": pending, "inProgress": in_prog,
        "completed": completed, "totalCost": round(total_cost, 2),
    }

# ── Helper ────────────────────────────────────────────────────────────
def _format_log(doc) -> dict:
    d = doc.to_dict()
    d["id"] = doc.id
    for field in ["scheduledDate", "completedDate", "createdAt"]:
        val = d.get(field)
        if val and hasattr(val, "seconds"):
            d[field] = datetime.fromtimestamp(val.seconds).isoformat()
        elif val is None:
            d[field] = None
    return d

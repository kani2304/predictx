from fastapi import APIRouter, Depends, HTTPException
from firebase_admin import firestore
from datetime import datetime
import uuid

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token, require_role
from schemas.schemas import MachineCreate, MachineUpdate, MachineResponse

router = APIRouter()

# ── List all machines ─────────────────────────────────────────────────
@router.get("/", response_model=list[MachineResponse])
async def list_machines(token: dict = Depends(verify_token)):
    db   = get_db()
    docs = db.collection("machines").order_by("createdAt", direction=firestore.Query.DESCENDING).stream()
    machines = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        # Convert Timestamps
        for field in ["installationDate", "createdAt", "lastMaintenanceDate"]:
            if field in d and hasattr(d[field], "seconds"):
                d[field] = datetime.fromtimestamp(d[field].seconds)
        machines.append(d)
    return machines

# ── Get by ID ─────────────────────────────────────────────────────────
@router.get("/{machine_id}", response_model=MachineResponse)
async def get_machine(machine_id: str, token: dict = Depends(verify_token)):
    db  = get_db()
    doc = db.collection("machines").document(machine_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Machine not found")
    d = doc.to_dict()
    d["id"] = doc.id
    for field in ["installationDate", "createdAt"]:
        if field in d and hasattr(d[field], "seconds"):
            d[field] = datetime.fromtimestamp(d[field].seconds)
    return d

# ── Create ────────────────────────────────────────────────────────────
@router.post("/", response_model=dict, status_code=201)
async def create_machine(
    body: MachineCreate,
    token: dict = Depends(require_role("admin")),
):
    db  = get_db()
    ref = db.collection("machines").document()
    data = {
        **body.model_dump(),
        "id":        ref.id,
        "qrCode":    ref.id,
        "status":    "healthy",
        "createdAt": firestore.SERVER_TIMESTAMP,
        "sensors": {
            "temperature": body.temperatureSensorId,
            "vibration":   body.vibrationSensorId,
            "rpm":         body.rpmSensorId,
        },
    }
    ref.set(data)
    return {"id": ref.id, "qrCode": ref.id}

# ── Update ────────────────────────────────────────────────────────────
@router.patch("/{machine_id}")
async def update_machine(
    machine_id: str,
    body: MachineUpdate,
    token: dict = Depends(require_role("admin", "engineer")),
):
    db     = get_db()
    fields = {k: v for k, v in body.model_dump().items() if v is not None}
    if not fields:
        raise HTTPException(status_code=400, detail="No fields to update")
    db.collection("machines").document(machine_id).update(fields)
    return {"updated": True}

# ── Delete ────────────────────────────────────────────────────────────
@router.delete("/{machine_id}")
async def delete_machine(
    machine_id: str,
    token: dict = Depends(require_role("admin")),
):
    get_db().collection("machines").document(machine_id).delete()
    return {"deleted": True}

# ── Status counts ─────────────────────────────────────────────────────
@router.get("/stats/counts")
async def status_counts(token: dict = Depends(verify_token)):
    db    = get_db()
    docs  = db.collection("machines").stream()
    counts = {"total": 0, "healthy": 0, "warning": 0, "critical": 0, "offline": 0}
    for doc in docs:
        counts["total"] += 1
        status = doc.to_dict().get("status", "healthy")
        counts[status] = counts.get(status, 0) + 1
    return counts

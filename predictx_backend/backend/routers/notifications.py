from fastapi import APIRouter, Depends, HTTPException
from firebase_admin import firestore
from datetime import datetime

from services.firebase_admin import get_db, send_fcm, send_fcm_topic
from services.jwt_middleware import verify_token, require_role
from schemas.schemas import PushRequest

router = APIRouter()

# ── Send push notification ────────────────────────────────────────────
@router.post("/push")
async def push_notification(
    body: PushRequest,
    token: dict = Depends(require_role("admin", "engineer")),
):
    if body.token:
        result = send_fcm(body.token, body.title, body.body, body.data)
    elif body.topic:
        result = send_fcm_topic(body.topic, body.title, body.body, body.data)
    else:
        raise HTTPException(status_code=400, detail="Provide token or topic")
    return result

# ── List all alerts ───────────────────────────────────────────────────
@router.get("/alerts")
async def list_alerts(token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("alerts")
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(50)
        .stream()
    )
    alerts = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        if hasattr(d.get("timestamp"), "seconds"):
            d["timestamp"] = datetime.fromtimestamp(d["timestamp"].seconds).isoformat()
        alerts.append(d)
    return alerts

# ── Acknowledge alert ─────────────────────────────────────────────────
@router.patch("/alerts/{alert_id}/acknowledge")
async def acknowledge_alert(alert_id: str, token: dict = Depends(verify_token)):
    get_db().collection("alerts").document(alert_id).update({"acknowledged": True})
    return {"acknowledged": True}

# ── Mark all read ─────────────────────────────────────────────────────
@router.post("/alerts/mark-all-read")
async def mark_all_read(token: dict = Depends(verify_token)):
    db    = get_db()
    batch = db.batch()
    docs  = db.collection("alerts").where("acknowledged", "==", False).stream()
    count = 0
    for doc in docs:
        batch.update(doc.reference, {"acknowledged": True})
        count += 1
    batch.commit()
    return {"markedRead": count}

# ── Create manual alert ───────────────────────────────────────────────
@router.post("/alerts", status_code=201)
async def create_alert(
    body: dict,
    token: dict = Depends(require_role("admin", "engineer")),
):
    db = get_db()
    alert = {
        "machineId":    body.get("machineId", ""),
        "type":         body.get("type", "manual"),
        "severity":     body.get("severity", "info"),
        "message":      body.get("message", ""),
        "acknowledged": False,
        "timestamp":    firestore.SERVER_TIMESTAMP,
    }
    ref = db.collection("alerts").add(alert)
    return {"id": ref[1].id}

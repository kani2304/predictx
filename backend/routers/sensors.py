import asyncio
import json
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import StreamingResponse
from firebase_admin import firestore

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token
from schemas.schemas import SensorReadingCreate

router = APIRouter()

# ── Manual write (testing / simulation) ──────────────────────────────
@router.post("/{machine_id}/write", status_code=201)
async def write_reading(
    machine_id: str,
    body: SensorReadingCreate,
    token: dict = Depends(verify_token),
):
    db = get_db()
    db.collection("sensor_readings").add({
        "machineId":      machine_id,
        "temperature":    body.temperature,
        "vibration":      body.vibration,
        "rpm":            body.rpm,
        "operatingHours": body.operatingHours,
        "source":         body.source,
        "timestamp":      firestore.SERVER_TIMESTAMP,
    })
    return {"written": True}

# ── Latest reading ────────────────────────────────────────────────────
@router.get("/{machine_id}/latest")
async def latest_reading(machine_id: str, token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("sensor_readings")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(1)
        .stream()
    )
    results = list(docs)
    if not results:
        raise HTTPException(status_code=404, detail="No readings found")
    d = results[0].to_dict()
    d["id"] = results[0].id
    if hasattr(d.get("timestamp"), "seconds"):
        d["timestamp"] = datetime.fromtimestamp(d["timestamp"].seconds).isoformat()
    return d

# ── History (last N readings) ─────────────────────────────────────────
@router.get("/{machine_id}/history")
async def sensor_history(
    machine_id: str,
    limit: int = 50,
    token: dict = Depends(verify_token),
):
    db   = get_db()
    docs = (
        db.collection("sensor_readings")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(limit)
        .stream()
    )
    readings = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        if hasattr(d.get("timestamp"), "seconds"):
            d["timestamp"] = datetime.fromtimestamp(d["timestamp"].seconds).isoformat()
        readings.append(d)
    return list(reversed(readings))   # chronological order

# ── SSE live stream ───────────────────────────────────────────────────
@router.get("/{machine_id}/live")
async def live_stream(machine_id: str, token: dict = Depends(verify_token)):
    """
    Server-Sent Events stream. Polls Firestore every 5s for new readings.
    In production replace with a Firestore on_snapshot listener thread.
    """
    db = get_db()

    async def event_generator():
        last_ts = datetime.utcnow() - timedelta(seconds=10)
        while True:
            try:
                docs = (
                    db.collection("sensor_readings")
                    .where("machineId", "==", machine_id)
                    .where("timestamp", ">=", firestore.SERVER_TIMESTAMP)
                    .order_by("timestamp", direction=firestore.Query.DESCENDING)
                    .limit(1)
                    .stream()
                )
                for doc in docs:
                    d = doc.to_dict()
                    d["id"] = doc.id
                    if hasattr(d.get("timestamp"), "seconds"):
                        ts = datetime.fromtimestamp(d["timestamp"].seconds)
                        if ts > last_ts:
                            last_ts = ts
                            d["timestamp"] = ts.isoformat()
                            yield f"data: {json.dumps(d)}\n\n"
            except Exception as e:
                yield f"data: {json.dumps({'error': str(e)})}\n\n"
            await asyncio.sleep(5)

    return StreamingResponse(event_generator(), media_type="text/event-stream")

# ── Alerts for a machine ──────────────────────────────────────────────
@router.get("/{machine_id}/alerts")
async def machine_alerts(machine_id: str, token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("alerts")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(20)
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

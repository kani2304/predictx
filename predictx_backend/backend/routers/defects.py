import io
import uuid
import os
from datetime import datetime
from typing import Optional

import numpy as np
from fastapi import APIRouter, Depends, File, Form, UploadFile, HTTPException
from firebase_admin import firestore, storage as fb_storage

from services.firebase_admin import get_db, send_fcm_topic
from services.jwt_middleware import verify_token

router = APIRouter()

# ── Severity thresholds ───────────────────────────────────────────────
SEVERITY_MAP = {
    "crack":        {"low": 0.4, "medium": 0.6, "high": 0.8},
    "corrosion":    {"low": 0.35,"medium": 0.55,"high": 0.75},
    "leakage":      {"low": 0.3, "medium": 0.5, "high": 0.7},
    "bearingWear":  {"low": 0.45,"medium": 0.65,"high": 0.85},
    "misalignment": {"low": 0.4, "medium": 0.6, "high": 0.8},
    "beltDamage":   {"low": 0.35,"medium": 0.55,"high": 0.75},
}

ACTION_MAP = {
    "crack":        "Inspect for structural integrity. Apply epoxy or replace part if severe.",
    "corrosion":    "Clean affected area. Apply anti-corrosion coating. Replace if deep.",
    "leakage":      "Identify leak source. Replace seals or gaskets immediately.",
    "bearingWear":  "Lubricate bearing. Schedule replacement within 14 days.",
    "misalignment": "Realign shaft/coupling. Check mounting bolts and re-calibrate.",
    "beltDamage":   "Replace belt immediately. Check pulley alignment.",
}

CLASS_NAMES = ["crack", "corrosion", "leakage", "bearingWear", "misalignment", "beltDamage"]

# ── Load YOLO model once ──────────────────────────────────────────────
_yolo = None

def _get_yolo():
    global _yolo
    if _yolo is None:
        try:
            from ultralytics import YOLO
            _yolo = YOLO("ml/yolov8_defect.pt")
            print("✅ YOLOv8 defect model loaded")
        except Exception as e:
            print(f"⚠️  YOLOv8 not loaded, using mock detections: {e}")
            _yolo = None
    return _yolo

def _classify_severity(defect_type: str, confidence: float) -> str:
    thresholds = SEVERITY_MAP.get(defect_type, {"low": 0.4, "medium": 0.6, "high": 0.8})
    if confidence >= thresholds["high"]:   return "critical"
    if confidence >= thresholds["medium"]: return "high"
    if confidence >= thresholds["low"]:    return "medium"
    return "low"

# ── POST /detect ──────────────────────────────────────────────────────
@router.post("/")
async def detect_defects(
    machineId: str = Form("unknown"),
    file:      UploadFile = File(...),
    token:     dict = Depends(verify_token),
):
    if not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="File must be an image")

    image_bytes = await file.read()
    detections  = []

    yolo = _get_yolo()
    if yolo is not None:
        import cv2
        nparr = np.frombuffer(image_bytes, np.uint8)
        img   = cv2.imdecode(nparr, cv2.IMREAD_COLOR)

        results = yolo.predict(img, conf=0.35, verbose=False)
        for box in results[0].boxes:
            cls_idx  = int(box.cls[0])
            conf     = float(box.conf[0])
            cls_name = CLASS_NAMES[cls_idx] if cls_idx < len(CLASS_NAMES) else "unknown"
            severity = _classify_severity(cls_name, conf)
            xyxyn    = box.xyxyn[0].tolist()

            detections.append({
                "type":            cls_name,
                "confidence":      round(conf, 3),
                "severity":        severity,
                "suggestedAction": ACTION_MAP.get(cls_name, "Inspect component."),
                "boundingBox":     [round(v, 4) for v in xyxyn],
            })

        # Save annotated image to Firebase Storage
        annotated      = results[0].plot()
        _, buf         = cv2.imencode(".jpg", annotated)
        annotated_bytes = buf.tobytes()
        annotated_url  = await _upload_image(annotated_bytes, machineId, "annotated")
    else:
        # Mock detection for development without model
        detections = _mock_detections()
        annotated_url = ""

    # Save original image
    image_url = await _upload_image(image_bytes, machineId, "original")

    # Write report to Firestore
    db       = get_db()
    report_ref = db.collection("defect_reports").document()
    has_crit   = any(d["severity"] in ["critical", "high"] for d in detections)

    report_doc = {
        "machineId":          machineId,
        "timestamp":          firestore.SERVER_TIMESTAMP,
        "technicianId":       token.get("uid", ""),
        "imageUrl":           image_url,
        "annotatedImageUrl":  annotated_url,
        "hasDefects":         len(detections) > 0,
        "hasCritical":        has_crit,
        "defectCount":        len(detections),
        "defects":            detections,
    }
    report_ref.set(report_doc)

    # Send alert if critical defect found
    if has_crit:
        crit = [d for d in detections if d["severity"] in ["critical", "high"]]
        send_fcm_topic(
            topic=f"machine_{machineId}",
            title=f"Critical Defect: {machineId}",
            body=f"{len(crit)} critical defect(s) detected. Immediate inspection required.",
            data={"machineId": machineId, "severity": "critical", "type": "defect"},
        )

    return {
        "reportId":           report_ref.id,
        "machineId":          machineId,
        "detections":         detections,
        "imageUrl":           image_url,
        "annotatedImageUrl":  annotated_url,
        "hasDefects":         len(detections) > 0,
        "hasCritical":        has_crit,
    }

# ── Defect report history ─────────────────────────────────────────────
@router.get("/{machine_id}/reports")
async def get_reports(
    machine_id: str,
    limit: int = 20,
    token: dict = Depends(verify_token),
):
    db   = get_db()
    docs = (
        db.collection("defect_reports")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(limit)
        .stream()
    )
    reports = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        if hasattr(d.get("timestamp"), "seconds"):
            d["timestamp"] = datetime.fromtimestamp(d["timestamp"].seconds).isoformat()
        reports.append(d)
    return reports

# ── Helpers ───────────────────────────────────────────────────────────
async def _upload_image(data: bytes, machine_id: str, suffix: str) -> str:
    try:
        bucket  = fb_storage.bucket()
        blob_name = f"defect_images/{machine_id}/{uuid.uuid4()}_{suffix}.jpg"
        blob    = bucket.blob(blob_name)
        blob.upload_from_string(data, content_type="image/jpeg")
        blob.make_public()
        return blob.public_url
    except Exception as e:
        print(f"[Storage] Upload failed: {e}")
        return ""

def _mock_detections() -> list:
    """Returns sample detections for development without a real model."""
    import random
    possible = [
        {"type": "bearingWear",  "confidence": 0.87, "severity": "high",   "suggestedAction": ACTION_MAP["bearingWear"],  "boundingBox": [0.1, 0.2, 0.4, 0.5]},
        {"type": "corrosion",    "confidence": 0.72, "severity": "medium",  "suggestedAction": ACTION_MAP["corrosion"],    "boundingBox": [0.5, 0.3, 0.8, 0.7]},
        {"type": "misalignment", "confidence": 0.65, "severity": "medium",  "suggestedAction": ACTION_MAP["misalignment"], "boundingBox": [0.2, 0.6, 0.6, 0.9]},
    ]
    return random.sample(possible, k=random.randint(0, 2))
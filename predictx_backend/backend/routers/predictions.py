from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from firebase_admin import firestore
from datetime import datetime, timedelta
from typing import Optional
import numpy as np

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token

router = APIRouter()

# ── Request / Response schemas ────────────────────────────────────────
class PredictRequest(BaseModel):
    machineId:       str
    temperature:     float
    vibration:       float
    rpm:             float
    operatingHours:  float
    tempRollingMean: float = 0.0
    vibRollingStd:   float = 0.0
    rpmDeviation:    float = 0.0

class TrendPoint(BaseModel):
    date:        str
    healthScore: float

class PredictResponse(BaseModel):
    id:                  str
    machineId:           str
    timestamp:           str
    healthScore:         float
    failureProbability:  float
    rul:                 float
    estimatedFailureDate: str
    status:              str
    featureImportance:   dict
    trend:               list[TrendPoint]

# ── Load model once ───────────────────────────────────────────────────
_model = None

def _get_model():
    global _model
    if _model is None:
        try:
            import xgboost as xgb
            _model = xgb.XGBClassifier()
            _model.load_model("ml/xgboost_model.json")
            print("✅ XGBoost model loaded")
        except Exception as e:
            print(f"⚠️  XGBoost model not found, using rule-based fallback: {e}")
            _model = None
    return _model

# ── Inference ─────────────────────────────────────────────────────────
def _run_inference(req: PredictRequest) -> dict:
    """
    Try XGBoost model first, fall back to deterministic rules if not loaded.
    """
    features = np.array([[
        req.temperature,
        req.vibration,
        req.rpm,
        req.operatingHours,
        req.tempRollingMean,
        req.vibRollingStd,
        req.rpmDeviation,
    ]])

    model = _get_model()

    if model is not None:
        proba      = model.predict_proba(features)[0]
        health_cls = int(model.predict(features)[0])   # 0=healthy 1=warning 2=critical
        fail_prob  = float(proba[2])
        health_score = round((1 - fail_prob) * 100, 1)
    else:
        # Deterministic rule-based fallback
        score = 100.0
        if req.temperature  > 90:  score -= 30
        elif req.temperature > 75: score -= 15
        if req.vibration    > 14:  score -= 25
        elif req.vibration  > 8:   score -= 12
        if req.rpm          > 3800: score -= 20
        elif req.rpm        > 3200: score -= 10
        if req.operatingHours > 9000: score -= 15
        elif req.operatingHours > 7000: score -= 8

        health_score = max(0.0, min(100.0, score))
        fail_prob    = round((100 - health_score) / 100, 3)
        health_cls   = (2 if health_score < 30 else 1 if health_score < 60 else 0)

    # RUL estimation (simple linear model)
    rul_days = round(max(0, (health_score / 100) * 180), 1)

    status_map = {0: "healthy", 1: "warning", 2: "critical"}
    status     = status_map.get(health_cls, "healthy")

    # Feature importance (approximated from weights)
    total = (req.temperature + req.vibration + (req.rpm / 100) +
             (req.operatingHours / 1000) + abs(req.tempRollingMean) +
             req.vibRollingStd + abs(req.rpmDeviation))
    total = max(total, 0.001)
    feature_importance = {
        "temperature":    round(req.temperature / total, 3),
        "vibration":      round(req.vibration * 5 / total, 3),
        "rpm":            round((req.rpm / 100) / total, 3),
        "operatingHours": round((req.operatingHours / 1000) / total, 3),
        "tempRollingMean": round(abs(req.tempRollingMean) / total, 3),
        "vibRollingStd":  round(req.vibRollingStd / total, 3),
        "rpmDeviation":   round(abs(req.rpmDeviation) / total, 3),
    }
    # Normalise
    fi_sum = sum(feature_importance.values())
    if fi_sum > 0:
        feature_importance = {k: round(v / fi_sum, 3) for k, v in feature_importance.items()}

    # Synthetic 30-day trend (real impl would query history)
    trend = []
    for i in range(30):
        day_score = health_score + (30 - i) * 0.5 + np.random.uniform(-3, 3)
        trend.append({
            "date":        (datetime.utcnow() - timedelta(days=30 - i)).strftime("%Y-%m-%d"),
            "healthScore": round(min(100, max(0, day_score)), 1),
        })

    return {
        "healthScore":        health_score,
        "failureProbability": fail_prob,
        "rul":                rul_days,
        "status":             status,
        "featureImportance":  feature_importance,
        "trend":              trend,
    }

# ── POST /predict ─────────────────────────────────────────────────────
@router.post("/", response_model=PredictResponse)
async def predict(
    req: PredictRequest,
    token: dict = Depends(verify_token),
):
    result = _run_inference(req)
    now    = datetime.utcnow()
    eta    = now + timedelta(days=result["rul"])

    db  = get_db()
    ref = db.collection("predictions").document()
    doc = {
        "machineId":           req.machineId,
        "timestamp":           firestore.SERVER_TIMESTAMP,
        "healthScore":         result["healthScore"],
        "failureProbability":  result["failureProbability"],
        "rul":                 result["rul"],
        "estimatedFailureDate": eta.isoformat(),
        "status":              result["status"],
        "featureImportance":   result["featureImportance"],
        "inputs": {
            "temperature":    req.temperature,
            "vibration":      req.vibration,
            "rpm":            req.rpm,
            "operatingHours": req.operatingHours,
        },
    }
    ref.set(doc)

    # Update machine status
    db.collection("machines").document(req.machineId).update({
        "status":       result["status"],
        "lastPredicted": firestore.SERVER_TIMESTAMP,
    })

    return PredictResponse(
        id=                   ref.id,
        machineId=            req.machineId,
        timestamp=            now.isoformat(),
        healthScore=          result["healthScore"],
        failureProbability=   result["failureProbability"],
        rul=                  result["rul"],
        estimatedFailureDate= eta.isoformat(),
        status=               result["status"],
        featureImportance=    result["featureImportance"],
        trend=                [TrendPoint(**t) for t in result["trend"]],
    )

# ── GET /predictions/{machineId}/latest ──────────────────────────────
@router.get("/{machine_id}/latest")
async def get_latest(machine_id: str, token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("predictions")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(1)
        .stream()
    )
    results = list(docs)
    if not results:
        raise HTTPException(status_code=404, detail="No prediction found")
    d = results[0].to_dict()
    d["id"] = results[0].id
    _fix_timestamps(d)
    return d

# ── GET /predictions/{machineId}/history ─────────────────────────────
@router.get("/{machine_id}/history")
async def get_history(machine_id: str, limit: int = 20, token: dict = Depends(verify_token)):
    db   = get_db()
    docs = (
        db.collection("predictions")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(limit)
        .stream()
    )
    results = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        _fix_timestamps(d)
        results.append(d)
    return list(reversed(results))

# ── Maintenance recommendations ───────────────────────────────────────
@router.get("/recommendations/{machine_id}")
async def get_recommendations(machine_id: str, token: dict = Depends(verify_token)):
    db  = get_db()
    doc = db.collection("predictions").document()

    # Get latest prediction for context
    latest_docs = list(
        db.collection("predictions")
        .where("machineId", "==", machine_id)
        .order_by("timestamp", direction=firestore.Query.DESCENDING)
        .limit(1)
        .stream()
    )

    if not latest_docs:
        return []

    pred = latest_docs[0].to_dict()
    health = pred.get("healthScore", 100)
    inputs = pred.get("inputs", {})

    recs = []

    if inputs.get("temperature", 0) > 75:
        recs.append({
            "id":                f"{machine_id}-temp-001",
            "machineId":         machine_id,
            "issue":             "Elevated Operating Temperature",
            "component":         "Cooling System / Motor",
            "priority":          "HIGH" if inputs.get("temperature", 0) > 90 else "MEDIUM",
            "estimatedDays":     3 if inputs.get("temperature", 0) > 90 else 14,
            "actions": [
                "Check and clean all air vents and cooling fins",
                "Inspect coolant levels and top up if required",
                "Verify fan operation and replace if necessary",
                "Check ambient temperature around the machine",
                "Inspect motor insulation resistance",
            ],
            "estimatedDuration": "3 hours",
            "estimatedCost":     150.0,
        })

    if inputs.get("vibration", 0) > 8:
        recs.append({
            "id":                f"{machine_id}-vib-001",
            "machineId":         machine_id,
            "issue":             "Excessive Vibration Detected",
            "component":         "Bearings / Alignment",
            "priority":          "HIGH" if inputs.get("vibration", 0) > 14 else "MEDIUM",
            "estimatedDays":     7 if inputs.get("vibration", 0) > 14 else 21,
            "actions": [
                "Perform vibration spectrum analysis",
                "Check and re-lubricate all bearings",
                "Inspect shaft alignment with laser alignment tool",
                "Check coupling condition and replace if worn",
                "Inspect and tighten all mounting bolts",
                "Replace bearings if wear exceeds tolerance",
            ],
            "estimatedDuration": "4 hours",
            "estimatedCost":     280.0,
        })

    if inputs.get("operatingHours", 0) > 7500:
        recs.append({
            "id":                f"{machine_id}-pm-001",
            "machineId":         machine_id,
            "issue":             "Scheduled Preventive Maintenance Due",
            "component":         "General",
            "priority":          "MEDIUM",
            "estimatedDays":     30,
            "actions": [
                "Complete full lubrication service on all grease points",
                "Replace drive belts and check tension",
                "Inspect and clean all filters",
                "Test all safety interlocks and limit switches",
                "Check electrical connections for corrosion",
                "Update maintenance log",
            ],
            "estimatedDuration": "6 hours",
            "estimatedCost":     400.0,
        })

    return recs

def _fix_timestamps(d: dict):
    for field in ["timestamp", "estimatedFailureDate", "lastPredicted"]:
        val = d.get(field)
        if val and hasattr(val, "seconds"):
            d[field] = datetime.fromtimestamp(val.seconds).isoformat()

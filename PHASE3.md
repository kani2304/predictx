# Phase 3 — AI Prediction · Defect Detection · AI Copilot · Maintenance · Digital Twin · Reports

## What's New in Phase 3

### Flutter Features

| Screen | Feature | Tech |
|--------|---------|------|
| `PredictionScreen` | 3-tab health gauge, feature importance, RUL countdown | XGBoost API |
| `DefectDetectionScreen` | Camera capture, bounding box overlay, severity cards | YOLOv8 API |
| `AiCopilotScreen` | Streaming chat, quick prompts, voice input, copy-on-longpress | Claude API |
| `MaintenanceScreen` | Work orders, interactive checklist, date picker, cost tracking | Firestore |
| `DigitalTwinScreen` | Animated 3D-like orbit visualiser, live sensor overlay, mini charts | Custom Paint |
| `ReportsScreen` | PDF generation, CSV export, share sheet | pdf + share_plus |
| Home shell AI Suite tab | Per-machine prediction tiles, feature card grid | Riverpod |

### Backend Routers (Phase 3 additions)

| Router | Prefix | Description |
|--------|--------|-------------|
| `predictions.py` | `/v1/predictions` | XGBoost inference, history, recommendations |
| `defects.py` | `/v1/detect` | YOLOv8 image analysis, report storage, FCM alerts |
| `copilot.py` | `/v1/copilot` | Streaming Claude SSE endpoint |
| `maintenance.py` | `/v1/maintenance` | Work order CRUD, checklist toggle, stats |

---

## Setup Instructions

### 1. Train the XGBoost model

```bash
cd backend
pip install -r requirements.txt

# Generate synthetic dataset and train
python ml/train_xgboost.py

# Output: ml/xgboost_model.json
# Report: ml/model_report.txt
```

### 2. Train YOLOv8 (requires GPU + real defect dataset)

```bash
# Option A: Generate sample annotations for testing
python ml/train_yolov8.py --sample

# Option B: Real training (replace sample images with real ones first)
# Dataset: training_data/defects/images/{train,val}/*.jpg
# Labels:  training_data/defects/labels/{train,val}/*.txt  (YOLO format)
python ml/train_yolov8.py

# Output: ml/yolov8_defect.pt
```

**Recommended real datasets:**
- [Roboflow Universe - Industrial Defect Detection](https://universe.roboflow.com)
- [Kaggle - Steel Surface Defect Detection](https://kaggle.com/datasets)
- MVTEC AD (anomaly detection benchmark)

### 3. Set up Anthropic API Key

```bash
# Add to backend .env or Cloud Run env vars
ANTHROPIC_API_KEY=sk-ant-...
```

### 4. Run backend with all Phase 3 features

```bash
cd backend
uvicorn main:app --reload --port 8000

# Or with Docker
cd ..
docker-compose up --build
```

### 5. Run Flutter app

```bash
flutter pub get
flutter run
```

---

## Complete API Reference (All Phases)

### Predictions

```
POST /v1/predictions/
  Body: { machineId, temperature, vibration, rpm, operatingHours,
          tempRollingMean, vibRollingStd, rpmDeviation }
  Returns: { id, healthScore, failureProbability, rul, estimatedFailureDate,
             status, featureImportance, trend[] }

GET  /v1/predictions/{machineId}/latest   → latest prediction
GET  /v1/predictions/{machineId}/history  → history list (?limit=20)
GET  /v1/predictions/recommendations/{machineId} → maintenance recs
```

### Defect Detection

```
POST /v1/detect/
  Body: multipart/form-data { machineId, file: image }
  Returns: { reportId, detections[], imageUrl, annotatedImageUrl, hasCritical }

GET  /v1/detect/{machineId}/reports  → report history (?limit=20)
```

### AI Copilot

```
POST /v1/copilot/chat
  Body: { messages: [{role, content}], machineContext?, machineId? }
  Returns: text/event-stream  →  data: {"text": "..."}\n\n
           data: [DONE]\n\n
```

### Maintenance

```
POST   /v1/maintenance/               → create work order
GET    /v1/maintenance/               → list all (?machineId=)
GET    /v1/maintenance/upcoming       → pending + in-progress
GET    /v1/maintenance/{id}           → get single
PATCH  /v1/maintenance/{id}           → update status/checklist/notes
PATCH  /v1/maintenance/{id}/checklist/{index}  → toggle item
DELETE /v1/maintenance/{id}           → delete (admin/engineer)
GET    /v1/maintenance/stats/summary  → totals + cost
```

### All Phase 1+2 endpoints still active:
- `/v1/auth/*` `/v1/machines/*` `/v1/sensors/*` `/v1/notify/*`

---

## Run Tests

### Flutter unit tests
```bash
flutter test test/unit_test.dart -v
```

Tests cover:
- All `Validators` (email, password, confirm, name, phone)
- `UserEntity` role hierarchy
- `MachineEntity` status/type enums + copyWith
- `SensorReading` threshold detection (warning/critical flags)
- `PredictionResult` status helpers
- `MaintenanceLog` completion percent + copyWith
- `DefectEntity` type labels, actions, DefectReport flags

### Backend pytest
```bash
cd backend
pytest tests/ -v

# Tests cover:
# - Rule-based prediction scoring (8 cases)
# - Feature importance normalisation
# - YOLOv8 severity classification (6 cases)
# - Maintenance log formatting
# - MQTT payload parsing (4 cases)
# - Sensor threshold alert generation (4 cases)
```

---

## ML Model Performance (training_data synthetic)

| Model | Metric | Expected |
|-------|--------|---------|
| XGBoost | F1 Macro (CV) | ~0.94 |
| XGBoost | AUC-ROC (OvR) | ~0.98 |
| YOLOv8m | mAP50 (real data) | 0.78–0.90 |
| YOLOv8m | mAP50-95 (real data) | 0.55–0.70 |

Note: YOLOv8 metrics require real annotated industrial defect images. The sample annotation generator creates synthetic labels for structural testing only.

---

## Environment Variables (Full)

```bash
# Firebase
FIREBASE_CREDENTIALS=/path/to/firebase-credentials.json

# MQTT
MQTT_BROKER=broker.hivemq.com
MQTT_PORT=1883

# Anthropic (for copilot)
ANTHROPIC_API_KEY=sk-ant-...

# GCP (for deployment)
GCP_PROJECT=your-project-id
```

---

## Phase 4 Preview (ARCore Inspection)

The AR Inspection screen placeholder is wired in the router at `/ar-inspection/:id`. Phase 4 will implement:

- ARCore plane detection and anchor placement
- YOLOv8 component detection (bearing, motor, gear, belt, shaft)
- Real-time health overlay rendering on detected components
- Color-coded status: green (healthy) / yellow (warning) / red (critical)
- Component tap → detail card with sensor data + maintenance history

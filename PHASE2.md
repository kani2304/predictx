# Phase 2 — Machine Registry + Sensor Monitoring
## What's added on top of Phase 1

---

### New Flutter Files

| File | Description |
|------|-------------|
| `features/machines/` | Full clean-arch machine CRUD |
| `features/machines/presentation/screens/machine_list_screen.dart` | Searchable list, filter tabs, add sheet |
| `features/machines/presentation/screens/machine_detail_screen.dart` | Detail, edit, delete, quick actions |
| `features/machines/presentation/screens/qr_scanner_screen.dart` | Camera QR scanner → machine lookup |
| `features/machines/presentation/widgets/machine_status_badge.dart` | Status badge, pulsing dot, type icon |
| `features/sensor_monitor/` | Full real-time sensor feature |
| `features/sensor_monitor/presentation/screens/sensor_monitor_screen.dart` | Live gauges, charts, history tabs |
| `features/sensor_monitor/presentation/widgets/sensor_gauge.dart` | Arc gauge + linear bar with animation |
| `features/sensor_monitor/presentation/widgets/sensor_chart.dart` | fl_chart line chart with threshold lines |
| `features/notifications/presentation/screens/notification_center_screen.dart` | Alert list with acknowledge |
| `services/mqtt_service.dart` | Flutter MQTT client (auto-reconnect) |
| `services/push_notification_service.dart` | FCM + local notifications |

### New Backend Files

| File | Description |
|------|-------------|
| `backend/main.py` | FastAPI app with MQTT listener lifecycle |
| `backend/routers/machines.py` | Machine CRUD REST endpoints |
| `backend/routers/sensors.py` | Readings, SSE stream, alerts |
| `backend/routers/auth.py` | Profile, FCM token save |
| `backend/routers/notifications.py` | Push, alert list, acknowledge |
| `backend/services/mqtt_listener.py` | paho-mqtt → Firestore + FCM alerts |
| `backend/services/firebase_admin.py` | Firebase Admin SDK init + FCM helpers |
| `backend/services/jwt_middleware.py` | Firebase ID token verify, RBAC |
| `backend/schemas/schemas.py` | Pydantic models |
| `backend/Dockerfile` | Container build |
| `esp32/firmware.ino` | ESP32 Arduino sketch (DHT22 + ADXL345 + Hall) |

---

## Run the Backend

```bash
cd backend

# 1. Put your Firebase service account key here:
cp /path/to/firebase-credentials.json ./firebase-credentials.json

# 2. Install deps
pip install -r requirements.txt

# 3. Run
uvicorn main:app --reload --host 0.0.0.0 --port 8000

# OR with Docker
cd ..
docker-compose up --build
```

API docs: http://localhost:8000/docs

---

## Run the Flutter App

```bash
# From project root
flutter pub get
flutter run
```

---

## Simulate Sensor Data (without ESP32)

In the Sensor Monitor screen, tap **SIM** button in the top-right.
It pushes a new Firestore reading every 5 seconds with randomised values,
so you can see the gauges and charts animate live.

Alternatively, POST directly to the backend:

```bash
curl -X POST http://localhost:8000/v1/sensors/MCH-001/write \
  -H "Authorization: Bearer YOUR_FIREBASE_ID_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "machineId": "MCH-001",
    "temperature": 82.5,
    "vibration": 9.3,
    "rpm": 3100,
    "operatingHours": 1254.5,
    "source": "manual"
  }'
```

---

## Flash ESP32

1. Install [Arduino IDE 2](https://www.arduino.cc/en/software)
2. Install board: **ESP32 by Espressif** via Board Manager
3. Install libraries via Library Manager:
   - DHT sensor library (Adafruit)
   - Adafruit ADXL345
   - PubSubClient
   - ArduinoJson
4. Edit `esp32/firmware.ino`:
   - Set `WIFI_SSID` and `WIFI_PASSWORD`
   - Set `MACHINE_ID` matching a Firestore machine document ID
5. Flash to your ESP32

---

## API Reference (Phase 2)

### Machines
```
GET    /v1/machines              → list all machines
GET    /v1/machines/{id}         → get by ID
POST   /v1/machines              → create (admin only)
PATCH  /v1/machines/{id}         → update (admin/engineer)
DELETE /v1/machines/{id}         → delete (admin only)
GET    /v1/machines/stats/counts → { total, healthy, warning, critical }
```

### Sensors
```
POST /v1/sensors/{id}/write   → manual write
GET  /v1/sensors/{id}/latest  → latest reading
GET  /v1/sensors/{id}/history → last N readings (?limit=50)
GET  /v1/sensors/{id}/live    → SSE stream
GET  /v1/sensors/{id}/alerts  → alerts for machine
```

### Notifications
```
POST  /v1/notify/push                     → send FCM push
GET   /v1/notify/alerts                   → list all alerts
PATCH /v1/notify/alerts/{id}/acknowledge  → mark read
POST  /v1/notify/alerts/mark-all-read     → bulk read
POST  /v1/notify/alerts                   → create manual alert
```

### Auth
```
GET   /v1/auth/profile     → get my profile
PATCH /v1/auth/profile     → update name/company/phone
POST  /v1/auth/fcm-token   → save FCM device token
```

---

## Phase 3 (Next)

- XGBoost failure prediction API + Flutter prediction screen
- YOLOv8 defect detection API + camera capture screen
- AI Copilot streaming chat (LLM backend)
- Maintenance recommendation engine

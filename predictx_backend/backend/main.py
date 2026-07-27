from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager
import asyncio

from routers import auth, machines, sensors, notifications, predictions, defects, copilot, maintenance
from services.mqtt_listener import MqttListener
from services.firebase_admin import init_firebase

mqtt_listener = None

@asynccontextmanager
async def lifespan(app: FastAPI):
    global mqtt_listener
    init_firebase()
    mqtt_listener = MqttListener()
    asyncio.create_task(mqtt_listener.start())
    print("✅ PredictX API v3 started — all 8 routers active")
    yield
    if mqtt_listener:
        mqtt_listener.stop()

app = FastAPI(
    title="PredictX API",
    description="AI + AR Predictive Maintenance — Phase 3 Complete",
    version="3.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router,          prefix="/v1/auth",          tags=["Auth"])
app.include_router(machines.router,      prefix="/v1/machines",       tags=["Machines"])
app.include_router(sensors.router,       prefix="/v1/sensors",        tags=["Sensors"])
app.include_router(notifications.router, prefix="/v1/notify",         tags=["Notifications"])
app.include_router(predictions.router,   prefix="/v1/predictions",    tags=["Predictions"])
app.include_router(defects.router,       prefix="/v1/detect",         tags=["Defect Detection"])
app.include_router(copilot.router,       prefix="/v1/copilot",        tags=["AI Copilot"])
app.include_router(maintenance.router,   prefix="/v1/maintenance",    tags=["Maintenance"])

@app.get("/health")
async def health():
    return {
        "status": "ok",
        "service": "PredictX API",
        "version": "3.0.0",
        "phases":  [1, 2, 3],
        "routers": ["auth","machines","sensors","notify","predictions","detect","copilot","maintenance"],
    }

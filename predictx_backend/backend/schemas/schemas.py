from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime

# ── Machine schemas ───────────────────────────────────────────────────
class MachineCreate(BaseModel):
    name:             str
    type:             str
    location:         str
    installationDate: datetime
    description:      Optional[str] = None
    temperatureSensorId: Optional[str] = None
    vibrationSensorId:   Optional[str] = None
    rpmSensorId:         Optional[str] = None

class MachineUpdate(BaseModel):
    name:        Optional[str] = None
    location:    Optional[str] = None
    description: Optional[str] = None
    status:      Optional[str] = None

class MachineResponse(BaseModel):
    id:               str
    name:             str
    type:             str
    location:         str
    installationDate: datetime
    status:           str
    qrCode:           Optional[str] = None
    description:      Optional[str] = None
    createdAt:        datetime

# ── Sensor schemas ────────────────────────────────────────────────────
class SensorReadingCreate(BaseModel):
    machineId:      str
    temperature:    float = Field(ge=0, le=200)
    vibration:      float = Field(ge=0, le=50)
    rpm:            float = Field(ge=0, le=10000)
    operatingHours: float = Field(ge=0)
    source:         str   = "manual"

class SensorReadingResponse(BaseModel):
    id:             str
    machineId:      str
    temperature:    float
    vibration:      float
    rpm:            float
    operatingHours: float
    source:         str
    timestamp:      datetime

# ── Alert schemas ─────────────────────────────────────────────────────
class AlertResponse(BaseModel):
    id:           str
    machineId:    str
    type:         str
    severity:     str
    message:      str
    acknowledged: bool
    timestamp:    datetime

# ── Notification push ─────────────────────────────────────────────────
class PushRequest(BaseModel):
    token:   Optional[str] = None
    topic:   Optional[str] = None
    title:   str
    body:    str
    data:    Optional[dict] = None

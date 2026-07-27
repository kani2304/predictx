import asyncio
import json
import os
from datetime import datetime

import paho.mqtt.client as mqtt
from firebase_admin import firestore

from services.firebase_admin import get_db, send_fcm_topic

BROKER   = os.getenv("MQTT_BROKER", "broker.hivemq.com")
PORT     = int(os.getenv("MQTT_PORT", "1883"))
TOPIC    = "machines/+/sensors"
CLIENT_ID = "predictx_backend"

TEMP_WARN  = 75.0
TEMP_CRIT  = 90.0
VIB_WARN   = 8.0
VIB_CRIT   = 14.0

class MqttListener:
    def __init__(self):
        self._client = mqtt.Client(client_id=CLIENT_ID, clean_session=True)
        self._client.on_connect    = self._on_connect
        self._client.on_message    = self._on_message
        self._client.on_disconnect = self._on_disconnect
        self._running = False

    async def start(self):
        self._running = True
        loop = asyncio.get_event_loop()
        await loop.run_in_executor(None, self._connect_and_loop)

    def _connect_and_loop(self):
        try:
            self._client.connect(BROKER, PORT, keepalive=60)
            self._client.loop_forever()
        except Exception as e:
            print(f"[MQTT] Connection failed: {e}")

    def stop(self):
        self._running = False
        self._client.loop_stop()
        self._client.disconnect()

    def _on_connect(self, client, userdata, flags, rc):
        if rc == 0:
            print(f"[MQTT] Connected to {BROKER}")
            client.subscribe(TOPIC, qos=1)
        else:
            print(f"[MQTT] Connection refused: rc={rc}")

    def _on_disconnect(self, client, userdata, rc):
        print(f"[MQTT] Disconnected (rc={rc})")
        if self._running:
            print("[MQTT] Reconnecting in 5s…")
            import time; time.sleep(5)
            try:
                client.reconnect()
            except Exception as e:
                print(f"[MQTT] Reconnect failed: {e}")

    def _on_message(self, client, userdata, msg):
        try:
            payload    = json.loads(msg.payload.decode())
            machine_id = payload.get("machineId") or self._extract_machine_id(msg.topic)
            temp       = float(payload.get("temperature", 0))
            vib        = float(payload.get("vibration",   0))
            rpm        = float(payload.get("rpm",         0))
            op_hours   = float(payload.get("operatingHours", 0))

            db = get_db()

            # ── Write sensor reading ──────────────────────────────
            reading = {
                "machineId":      machine_id,
                "temperature":    temp,
                "vibration":      vib,
                "rpm":            rpm,
                "operatingHours": op_hours,
                "source":         "mqtt",
                "timestamp":      firestore.SERVER_TIMESTAMP,
            }
            db.collection("sensor_readings").add(reading)

            # ── Check thresholds ──────────────────────────────────
            alerts = []

            if temp >= TEMP_CRIT:
                alerts.append({
                    "type": "temperature", "severity": "critical",
                    "message": f"CRITICAL: Temperature {temp:.1f}°C on {machine_id}",
                })
            elif temp >= TEMP_WARN:
                alerts.append({
                    "type": "temperature", "severity": "warning",
                    "message": f"Warning: Temperature {temp:.1f}°C on {machine_id}",
                })

            if vib >= VIB_CRIT:
                alerts.append({
                    "type": "vibration", "severity": "critical",
                    "message": f"CRITICAL: Vibration {vib:.2f}mm/s on {machine_id}",
                })
            elif vib >= VIB_WARN:
                alerts.append({
                    "type": "vibration", "severity": "warning",
                    "message": f"Warning: Vibration {vib:.2f}mm/s on {machine_id}",
                })

            # ── Write alerts & push notifications ─────────────────
            for alert in alerts:
                alert_doc = {
                    **alert,
                    "machineId":    machine_id,
                    "acknowledged": False,
                    "timestamp":    firestore.SERVER_TIMESTAMP,
                }
                db.collection("alerts").add(alert_doc)

                # Update machine status in Firestore
                severity = alert["severity"]
                status   = "critical" if severity == "critical" else "warning"
                db.collection("machines").document(machine_id).update({"status": status})

                # Push notification to machine topic
                send_fcm_topic(
                    topic=f"machine_{machine_id}",
                    title=f"PredictX Alert: {machine_id}",
                    body=alert["message"],
                    data={"machineId": machine_id, "severity": severity, "type": alert["type"]},
                )

            print(f"[MQTT] {machine_id}: T={temp}°C V={vib}mm/s R={rpm}rpm  alerts={len(alerts)}")

        except Exception as e:
            print(f"[MQTT] Error processing message: {e}")

    @staticmethod
    def _extract_machine_id(topic: str) -> str:
        parts = topic.split("/")
        return parts[1] if len(parts) >= 2 else "unknown"

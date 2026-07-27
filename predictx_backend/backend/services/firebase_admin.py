import firebase_admin
from firebase_admin import credentials, firestore, messaging
import os

_db = None

def init_firebase():
    if firebase_admin._apps:
        return
    cred_path = os.getenv("FIREBASE_CREDENTIALS", "firebase-credentials.json")
    cred = credentials.Certificate(cred_path)
    firebase_admin.initialize_app(cred)
    print("🔥 Firebase Admin initialised")

def get_db() -> firestore.Client:
    global _db
    if _db is None:
        _db = firestore.client()
    return _db

def send_fcm(token: str, title: str, body: str, data: dict = None):
    """Send a push notification to a single device token."""
    message = messaging.Message(
        notification=messaging.Notification(title=title, body=body),
        data=data or {},
        token=token,
        android=messaging.AndroidConfig(
            priority="high",
            notification=messaging.AndroidNotification(
                sound="default",
                channel_id="predictx_alerts",
            ),
        ),
    )
    try:
        response = messaging.send(message)
        return {"success": True, "message_id": response}
    except Exception as e:
        return {"success": False, "error": str(e)}

def send_fcm_topic(topic: str, title: str, body: str, data: dict = None):
    """Broadcast to an FCM topic (e.g. machine_MCH-001)."""
    message = messaging.Message(
        notification=messaging.Notification(title=title, body=body),
        data=data or {},
        topic=topic,
        android=messaging.AndroidConfig(priority="high"),
    )
    try:
        response = messaging.send(message)
        return {"success": True, "message_id": response}
    except Exception as e:
        return {"success": False, "error": str(e)}

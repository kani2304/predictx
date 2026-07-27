import firebase_admin
from firebase_admin import credentials, firestore, messaging
import os

_db = None

def init_firebase():
    if firebase_admin._apps:
        return
    # Try multiple locations for the credentials file
    possible_paths = [
        os.getenv("FIREBASE_CREDENTIALS", ""),
        "firebase-credentials.json",
        os.path.join(os.path.dirname(__file__), "..", "firebase-credentials.json"),
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "firebase-credentials.json"),
    ]
    
    cred_path = None
    for path in possible_paths:
        if path and os.path.exists(path):
            cred_path = path
            break
    
    if cred_path is None:
        raise FileNotFoundError(
            "firebase-credentials.json not found. "
            "Place it in the backend/ folder next to main.py"
        )
    
    cred = credentials.Certificate(cred_path)
    firebase_admin.initialize_app(cred)
    print(f"🔥 Firebase Admin initialised from: {cred_path}")

def get_db() -> firestore.Client:
    global _db
    if _db is None:
        _db = firestore.client()
    return _db

def send_fcm(token: str, title: str, body: str, data: dict = None):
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

from fastapi import APIRouter, Depends, HTTPException
from firebase_admin import auth as firebase_auth
from services.firebase_admin import get_db
from services.jwt_middleware import verify_token

router = APIRouter()

@router.get("/profile")
async def get_profile(token: dict = Depends(verify_token)):
    uid = token["uid"]
    db  = get_db()
    doc = db.collection("users").document(uid).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Profile not found")
    data = doc.to_dict()
    data.pop("fcmToken", None)   # never expose FCM token
    return data

@router.patch("/profile")
async def update_profile(body: dict, token: dict = Depends(verify_token)):
    uid       = token["uid"]
    allowed   = {"displayName", "company", "phone"}
    safe_body = {k: v for k, v in body.items() if k in allowed}
    if not safe_body:
        raise HTTPException(status_code=400, detail="No valid fields provided")
    get_db().collection("users").document(uid).update(safe_body)
    return {"updated": True}

@router.post("/fcm-token")
async def save_fcm_token(body: dict, token: dict = Depends(verify_token)):
    uid       = token["uid"]
    fcm_token = body.get("token")
    if not fcm_token:
        raise HTTPException(status_code=400, detail="token is required")
    from firebase_admin import firestore
    get_db().collection("users").document(uid).update({
        "fcmToken": fcm_token,
        "fcmUpdatedAt": firestore.SERVER_TIMESTAMP,
    })
    # Subscribe to all-alerts topic via REST (optional)
    return {"saved": True}

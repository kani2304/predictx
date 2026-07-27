from fastapi import HTTPException, Security, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from firebase_admin import auth as firebase_auth

bearer_scheme = HTTPBearer()

def verify_token(
    credentials: HTTPAuthorizationCredentials = Security(bearer_scheme),
) -> dict:
    """
    Verify Firebase ID token passed as Bearer in Authorization header.
    Returns decoded token dict: { uid, email, role (custom claim), ... }
    """
    token = credentials.credentials
    try:
        decoded = firebase_auth.verify_id_token(token)
        return decoded
    except firebase_auth.ExpiredIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token expired. Please sign in again.",
        )
    except firebase_auth.InvalidIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token.",
        )
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Authentication failed: {str(e)}",
        )

def require_role(*allowed_roles: str):
    """
    Factory that returns a dependency verifying the user's role
    (stored as a Firestore field; could also use custom claims).
    """
    from services.firebase_admin import get_db

    def _check(token: dict = Security(verify_token)):
        uid  = token.get("uid")
        db   = get_db()
        user = db.collection("users").document(uid).get()
        if not user.exists:
            raise HTTPException(status_code=403, detail="User profile not found.")
        role = user.to_dict().get("role", "technician")
        if role not in allowed_roles:
            raise HTTPException(
                status_code=403,
                detail=f"Role '{role}' is not authorised for this action.",
            )
        return token

    return _check

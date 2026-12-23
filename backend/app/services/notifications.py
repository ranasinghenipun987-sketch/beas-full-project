"""Firebase Cloud Messaging adapter. Logs a safe mock result if Firebase is not configured."""
import time
from pathlib import Path
from app.core.config import settings

_firebase_app = None

def _get_app():
    global _firebase_app
    if _firebase_app is not None:
        return _firebase_app
    credentials_path = settings.firebase_credentials_path.strip()
    if not credentials_path or not Path(credentials_path).is_file():
        return None
    try:
        import firebase_admin
        from firebase_admin import credentials
        _firebase_app = firebase_admin.initialize_app(credentials.Certificate(credentials_path))
        return _firebase_app
    except Exception:
        return None

def send_push(token: str, title: str, body: str, data: dict | None = None) -> tuple[bool, str]:
    app = _get_app()
    if app is None:
        return False, 'firebase_not_configured'
    from firebase_admin import messaging
    message = messaging.Message(
        notification=messaging.Notification(title=title, body=body),
        data={str(k): str(v) for k, v in (data or {}).items()},
        token=token,
    )
    last_error = 'UnknownError'
    # Retry transient provider failures. Invalid/unregistered tokens are not retried.
    for attempt in range(3):
        try:
            messaging.send(message, app=app)
            return True, 'sent'
        except messaging.UnregisteredError:
            return False, 'UnregisteredError'
        except messaging.SenderIdMismatchError:
            return False, 'SenderIdMismatchError'
        except Exception as exc:
            last_error = type(exc).__name__
            if attempt < 2:
                time.sleep(0.5 * (2 ** attempt))
    return False, last_error

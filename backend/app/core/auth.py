"""Appwrite JWT authentication and BEAS role/ownership checks.

Clients sign in with Appwrite Account, create a short-lived Appwrite JWT, and
send it to FastAPI as a Bearer token. FastAPI verifies it through Appwrite's
Account API. The PostgreSQL users table remains the source of BEAS roles.
"""
from typing import Annotated
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field
from appwrite.client import Client
from appwrite.services.account import Account
from app.core.config import settings
from app.core.db import get_conn, get_pool

bearer_scheme = HTTPBearer(auto_error=False)

class AuthIdentity(BaseModel):
    id: str
    email: str | None = None
    claims: dict = Field(default_factory=dict)

class CurrentUser(BaseModel):
    id: str
    role: str
    email: str | None = None
    name: str | None = None
    status: str = "active"

def verify_appwrite_jwt(token: str) -> dict:
    """Verify a client-issued Appwrite JWT by asking Appwrite for its account.

    Appwrite JWTs expire after 15 minutes. Do not decode them locally or trust
    unverified claims; Account.get() validates the JWT with Appwrite.
    """
    client = Client()
    client.set_endpoint(settings.appwrite_endpoint)
    client.set_project(settings.appwrite_project_id)
    client.set_jwt(token)
    account = Account(client)
    return account.get()


def _user_from_database(user_id: str) -> dict | None:
    if get_pool() is None:
        return None
    with get_conn() as conn:
        return conn.execute(
            "SELECT id, role, email, name, status FROM users WHERE id = %s",
            (user_id,),
        ).fetchone()
    

def get_identity(creds: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)]) -> AuthIdentity:
    if creds is None:
        raise HTTPException(status_code=401, detail="Missing bearer token")
    try:
        account = verify_appwrite_jwt(creds.credentials)
    except Exception as exc:
        # Do not leak provider internals or token contents to clients.
        raise HTTPException(status_code=401, detail="Invalid or expired Appwrite session token") from exc

    # Newer Appwrite Python SDK returns a Pydantic User object instead of a dict
    if hasattr(account, "model_dump"):
        account = account.model_dump(by_alias=True)
    elif not isinstance(account, dict):
        account = vars(account)

    user_id = account.get("$id") or account.get("id")
    if not user_id:
        raise HTTPException(status_code=401, detail="Appwrite account response has no user ID")
    return AuthIdentity(id=str(user_id), email=account.get("email"), claims={"name": account.get("name")})


def get_current_user(identity: Annotated[AuthIdentity, Depends(get_identity)]) -> CurrentUser:
    row = _user_from_database(identity.id)
    if row:
        if row["status"] == "disabled":
            raise HTTPException(status_code=403, detail="Account is disabled")
        return CurrentUser(id=str(row["id"]), role=row["role"], email=row["email"], name=row["name"], status=row["status"])
    raise HTTPException(status_code=403, detail="BEAS profile is not registered. Complete account setup first.")


def require_role(*roles: str):
    def dependency(user: Annotated[CurrentUser, Depends(get_current_user)]) -> CurrentUser:
        if user.role not in roles:
            raise HTTPException(status_code=403, detail="Insufficient role")
        return user
    return dependency

"""Validated request/response models for the BEAS REST API."""
from datetime import date
from typing import Literal
from uuid import UUID
from pydantic import BaseModel, Field, ConfigDict

BloodGroup = Literal['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
Urgency = Literal['critical', 'high', 'medium']
DonorResponseType = Literal['accepted', 'declined', 'on_the_way']

class ORMModel(BaseModel):
    model_config = ConfigDict(from_attributes=True)

class MeOut(ORMModel):
    id: UUID
    role: str
    email: str | None = None
    name: str | None = None
    status: str = 'active'

class MePatch(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    phone: str | None = Field(default=None, max_length=30)

class DonorBootstrap(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    phone: str | None = Field(default=None, max_length=30)
    blood_group: BloodGroup
    date_of_birth: date
    gender: str | None = None
    lat: float | None = Field(default=None, ge=-90, le=90)
    lng: float | None = Field(default=None, ge=-180, le=180)
    has_donated_before: bool = False
    last_donation_date: date | None = None

class HospitalBootstrap(BaseModel):
    name: str = Field(min_length=2, max_length=160)
    address: str = Field(min_length=4, max_length=300)
    contact_person: str = Field(min_length=2, max_length=120)
    phone: str | None = Field(default=None, max_length=30)
    lat: float = Field(ge=-90, le=90)
    lng: float = Field(ge=-180, le=180)

class DonorProfileOut(ORMModel):
    user_id: UUID
    blood_group: BloodGroup
    alerts_paused: bool = False
    next_eligible_date: date | None = None
    date_of_birth: date | None = None
    contact_preference: str = 'push'

class DonorProfilePatch(BaseModel):
    blood_group: BloodGroup | None = None
    lat: float | None = Field(default=None, ge=-90, le=90)
    lng: float | None = Field(default=None, ge=-180, le=180)
    alerts_paused: bool | None = None
    contact_preference: Literal['push', 'phone', 'both'] | None = None

class DonationCreate(BaseModel):
    donation_date: date
    place_id: UUID | None = None
    place_text: str | None = Field(default=None, max_length=250)
    notes: str | None = Field(default=None, max_length=1000)

class DonationOut(DonationCreate):
    id: UUID
    donor_id: UUID

class EligibilityOut(BaseModel):
    next_eligible_date: date | None = None
    eligible_today: bool = False
    message: str

class PlaceOut(BaseModel):
    id: UUID
    name: str
    type: Literal['hospital', 'blood_bank', 'camp']
    address: str
    lat: float
    lng: float
    distance_km: float | None = None
    opening_hours: str | None = None

class PlaceCreate(BaseModel):
    name: str = Field(min_length=2, max_length=160)
    type: Literal['hospital', 'blood_bank', 'camp']
    address: str = Field(min_length=4, max_length=300)
    lat: float = Field(ge=-90, le=90)
    lng: float = Field(ge=-180, le=180)
    opening_hours: str | None = None

class DeviceRegister(BaseModel):
    token: str = Field(min_length=20, max_length=4096)
    platform: Literal['android'] = 'android'

class AlertResponseIn(BaseModel):
    response: DonorResponseType

class EmergencyRequestCreate(BaseModel):
    blood_group: BloodGroup
    units_needed: int = Field(gt=0, le=100)
    urgency: Urgency
    radius_km: float = Field(gt=0, le=200)
    idempotency_key: str | None = Field(default=None, max_length=100)

class RequestStatusPatch(BaseModel):
    status: Literal['fulfilled', 'cancelled']

class HospitalVerificationPatch(BaseModel):
    verification_status: Literal['approved', 'rejected', 'disabled']
    reason: str | None = Field(default=None, max_length=500)

"""BEAS v1 endpoints. All sensitive reads are scoped to the authenticated user."""
from datetime import date
import calendar
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, Query
from psycopg2.errors import UniqueViolation
from psycopg2.extras import Json as Jsonb
from app.core.auth import AuthIdentity, CurrentUser, get_identity, get_current_user, require_role
from app.core.db import get_conn
from app.core.config import settings
from app.schemas import (
    AlertResponseIn,
    DeviceRegister,
    DonationCreate,
    DonationOut,
    DonorBootstrap,
    DonorProfileOut,
    DonorProfilePatch,
    EligibilityOut,
    EmergencyRequestCreate,
    HospitalBootstrap,
    HospitalVerificationPatch,
    MeOut,
    MePatch,
    PlaceCreate,
    PlaceOut,
    RequestStatusPatch,
)
from app.services.notifications import send_push

router = APIRouter()

def _one(conn, sql: str, params=()):
    return conn.execute(sql, params).fetchone()


def _dict(row):
    return dict(row) if row else None


def _add_months(value: date, months: int) -> date:
    month_index = value.month - 1 + months
    year = value.year + month_index // 12
    month = month_index % 12 + 1
    day = min(value.day, calendar.monthrange(year, month)[1])
    return date(year, month, day)


def _audit(conn, actor: str, action: str, entity: str, entity_id=None, metadata=None):
    conn.execute('INSERT INTO audit_events(actor_id, action, entity_type, entity_id, metadata) VALUES (%s,%s,%s,%s,%s)', (actor, action, entity, entity_id, Jsonb(metadata or {})))


def _require_hospital(conn, user: CurrentUser):
    row = _one(conn, "SELECT id, place_id, verification_status FROM hospitals WHERE user_id=%s", (user.id,))
    if not row:
        raise HTTPException(403, 'Hospital profile is not registered')
    if row['verification_status'] != 'approved':
        raise HTTPException(403, 'Hospital account is awaiting admin approval')
    return row


@router.get('/me', response_model=MeOut, tags=['Identity'])
def get_me(user: Annotated[CurrentUser, Depends(get_current_user)]):
    return MeOut(id=user.id, role=user.role, email=user.email, name=user.name, status=user.status)


@router.patch('/me', response_model=MeOut, tags=['Identity'])
def patch_me(payload: MePatch, user: Annotated[CurrentUser, Depends(get_current_user)]):
    with get_conn() as conn:
        row = _one(conn, 'UPDATE users SET name=COALESCE(%s,name), phone=COALESCE(%s,phone) WHERE id=%s RETURNING id,role,email,name,status', (payload.name,payload.phone,user.id))
        if not row: raise HTTPException(404, 'User profile not found')
        return MeOut(**row)


@router.post('/donor/bootstrap', tags=['Donor'], status_code=201)
def donor_bootstrap(payload: DonorBootstrap, identity: Annotated[AuthIdentity, Depends(get_identity)]):
    if payload.has_donated_before:
        if payload.last_donation_date is None:
            raise HTTPException(422, 'Please provide your last donation date')
        if payload.last_donation_date > date.today():
            raise HTTPException(422, 'Last donation date cannot be in the future')
        next_eligible = _add_months(payload.last_donation_date, settings.eligibility_months)
    else:
        next_eligible = date.today()

    with get_conn() as conn:
        existing = _one(conn, 'SELECT role FROM users WHERE id=%s', (identity.id,))
        if existing and existing['role'] != 'donor':
            raise HTTPException(409, 'This account is already registered with another role')

        conn.execute(
            "INSERT INTO users(id,name,phone,email,role,status) VALUES(%s,%s,%s,%s,'donor','active') "
            "ON CONFLICT(id) DO UPDATE SET name=EXCLUDED.name, phone=EXCLUDED.phone",
            (identity.id, payload.name, payload.phone, identity.email or f'{identity.id}@no-email.invalid'),
        )

        conn.execute(
            """INSERT INTO donor_profiles(
                user_id,blood_group,date_of_birth,gender,location,next_eligible_date
              ) VALUES(
                %s,%s,%s,%s,
                CASE WHEN %s IS NULL OR %s IS NULL THEN NULL
                     ELSE ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography END,
                %s
              )
              ON CONFLICT(user_id) DO UPDATE SET
                blood_group=EXCLUDED.blood_group,
                date_of_birth=EXCLUDED.date_of_birth,
                gender=EXCLUDED.gender,
                location=COALESCE(EXCLUDED.location, donor_profiles.location),
                next_eligible_date=EXCLUDED.next_eligible_date
            """,
            (
                identity.id,
                payload.blood_group,
                payload.date_of_birth,
                payload.gender,
                payload.lat,
                payload.lng,
                payload.lng,
                payload.lat,
                next_eligible,
            ),
        )

        # If the donor has donated before, record that last donation in history
        if payload.has_donated_before and payload.last_donation_date is not None:
            existing_donation = _one(
                conn,
                'SELECT id FROM donations WHERE donor_id=%s AND donation_date=%s',
                (identity.id, payload.last_donation_date),
            )
            if not existing_donation:
                conn.execute(
                    'INSERT INTO donations(donor_id,donation_date,place_text,notes) VALUES(%s,%s,%s,%s)',
                    (
                        identity.id,
                        payload.last_donation_date,
                        'Prior donation (recorded at registration)',
                        'Added during donor onboarding',
                    ),
                )

        return {'status': 'created', 'user_id': identity.id, 'next_eligible_date': next_eligible}


@router.post('/hospital/bootstrap', tags=['Hospitals'], status_code=201)
def hospital_bootstrap(payload: HospitalBootstrap, identity: Annotated[AuthIdentity, Depends(get_identity)]):
    """Create a pending hospital profile; only an admin can approve it."""
    with get_conn() as conn:
        existing = _one(conn, 'SELECT role FROM users WHERE id=%s', (identity.id,))
        if existing and existing['role'] != 'hospital':
            raise HTTPException(409, 'This account is already registered with another role')
        conn.execute("INSERT INTO users(id,name,phone,email,role,status) VALUES(%s,%s,%s,%s,'hospital','pending') ON CONFLICT(id) DO UPDATE SET name=EXCLUDED.name,phone=EXCLUDED.phone", (identity.id,payload.name,payload.phone,identity.email or f'{identity.id}@no-email.invalid'))
        existing_hospital = _one(conn, 'SELECT id FROM hospitals WHERE user_id=%s', (identity.id,))
        if existing_hospital:
            return {'status':'pending_approval','user_id':identity.id}
        place = _one(conn, "INSERT INTO places(name,type,address,location) VALUES(%s,'hospital',%s,ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography) RETURNING id", (payload.name,payload.address,payload.lng,payload.lat))
        conn.execute("INSERT INTO hospitals(user_id,place_id,verified,verification_status,contact_person) VALUES(%s,%s,FALSE,'pending',%s)", (identity.id,place['id'],payload.contact_person))
        return {'status':'pending_approval','user_id':identity.id}


@router.get('/donor/profile' , response_model=DonorProfileOut, tags=['Donor'])
def get_donor_profile(user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        row = _one(conn, 'SELECT user_id,blood_group,alerts_paused,next_eligible_date,date_of_birth,contact_preference FROM donor_profiles WHERE user_id=%s', (user.id,))
        if not row: raise HTTPException(404, 'Donor profile not found')
        return DonorProfileOut(**row)


@router.patch('/donor/profile', response_model=DonorProfileOut, tags=['Donor'])
def patch_donor_profile(payload: DonorProfilePatch, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    data = payload.model_dump(exclude_unset=True)
    if not data: return get_donor_profile(user)
    assignments=[]; values=[]
    for key in ('blood_group','alerts_paused','contact_preference'):
        if key in data: assignments.append(f'{key}=%s'); values.append(data[key])
    if 'lat' in data or 'lng' in data:
        lat = data.get('lat'); lng = data.get('lng')
        if lat is None or lng is None: raise HTTPException(422, 'Provide both latitude and longitude together')
        assignments.append('location=ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography'); values.extend([lng,lat])
    values.append(user.id)
    with get_conn() as conn:
        row = _one(conn, f"UPDATE donor_profiles SET {', '.join(assignments)} WHERE user_id=%s RETURNING user_id,blood_group,alerts_paused,next_eligible_date,date_of_birth,contact_preference", values)
        if not row: raise HTTPException(404, 'Donor profile not found')
        return DonorProfileOut(**row)


@router.get('/donations', response_model=list[DonationOut], tags=['Donations'])
def list_donations(user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        rows=conn.execute('SELECT id,donor_id,donation_date,place_id,place_text,notes FROM donations WHERE donor_id=%s ORDER BY donation_date DESC', (user.id,)).fetchall()
        return [DonationOut(**r) for r in rows]


@router.post('/donations', response_model=DonationOut, status_code=201, tags=['Donations'])
def create_donation(payload: DonationCreate, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    if payload.donation_date > date.today(): raise HTTPException(422, 'Donation date cannot be in the future')
    with get_conn() as conn:
        row=_one(conn, 'INSERT INTO donations(donor_id,donation_date,place_id,place_text,notes) VALUES(%s,%s,%s,%s,%s) RETURNING id,donor_id,donation_date,place_id,place_text,notes', (user.id,payload.donation_date,payload.place_id,payload.place_text,payload.notes))
        latest = _one(conn, 'SELECT MAX(donation_date) AS last_date FROM donations WHERE donor_id=%s', (user.id,))
        next_date = _add_months(latest['last_date'], settings.eligibility_months) if latest['last_date'] else None
        conn.execute('UPDATE donor_profiles SET next_eligible_date=%s WHERE user_id=%s', (next_date,user.id))
        _audit(conn,user.id,'donation.created','donation',row['id'])
        return DonationOut(**row)


@router.patch('/donations/{donation_id}', response_model=DonationOut, tags=['Donations'])
def update_donation(donation_id: UUID, payload: DonationCreate, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    if payload.donation_date > date.today(): raise HTTPException(422, 'Donation date cannot be in the future')
    with get_conn() as conn:
        row=_one(conn, 'UPDATE donations SET donation_date=%s,place_id=%s,place_text=%s,notes=%s WHERE id=%s AND donor_id=%s RETURNING id,donor_id,donation_date,place_id,place_text,notes', (payload.donation_date,payload.place_id,payload.place_text,payload.notes,str(donation_id),user.id))
        if not row: raise HTTPException(404, 'Donation not found')
        latest=_one(conn,'SELECT MAX(donation_date) AS last_date FROM donations WHERE donor_id=%s',(user.id,))
        eligible=_add_months(latest['last_date'],settings.eligibility_months) if latest['last_date'] else None
        conn.execute('UPDATE donor_profiles SET next_eligible_date=%s WHERE user_id=%s',(eligible,user.id))
        return DonationOut(**row)


@router.delete('/donations/{donation_id}', status_code=204, tags=['Donations'])
def delete_donation(donation_id: UUID, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        result=conn.execute('DELETE FROM donations WHERE id=%s AND donor_id=%s RETURNING id',(str(donation_id),user.id))
        if not result.fetchone(): raise HTTPException(404,'Donation not found')
        latest=_one(conn,'SELECT MAX(donation_date) AS last_date FROM donations WHERE donor_id=%s',(user.id,))
        eligible=_add_months(latest['last_date'],settings.eligibility_months) if latest['last_date'] else None
        conn.execute('UPDATE donor_profiles SET next_eligible_date=%s WHERE user_id=%s',(eligible,user.id))


@router.get('/donor/eligibility', response_model=EligibilityOut, tags=['Donor'])
def get_eligibility(user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        row = _one(conn, 'SELECT MAX(donation_date) AS last_date FROM donations WHERE donor_id=%s', (user.id,))
        if not row or not row['last_date']:
            today = date.today()
            return EligibilityOut(
                next_eligible_date=today,
                eligible_today=True,
                message='No prior donation recorded. Estimated eligible today; donation-site staff make the final medical eligibility decision.',
            )
        next_date = _add_months(row['last_date'], settings.eligibility_months)
        return EligibilityOut(
            next_eligible_date=next_date,
            eligible_today=next_date <= date.today(),
            message='This is an estimate only; donation-site staff make the final medical eligibility decision.',
        )


@router.get('/places', response_model=list[PlaceOut], tags=['Places'])
def list_places(user: Annotated[CurrentUser, Depends(get_current_user)], lat: float=Query(6.9271,ge=-90,le=90), lng: float=Query(79.8612,ge=-180,le=180), radius_km: float=Query(10,gt=0,le=200)):
    with get_conn() as conn:
        rows=conn.execute("""SELECT id,name,type,address,ST_Y(location::geometry) AS lat,ST_X(location::geometry) AS lng,opening_hours,
          ST_Distance(location,ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography)/1000 AS distance_km
          FROM places WHERE is_active=TRUE AND ST_DWithin(location,ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography,%s)
          ORDER BY distance_km""",(lng,lat,lng,lat,radius_km*1000)).fetchall()
        return [PlaceOut(**r) for r in rows]


@router.post('/devices', status_code=201, tags=['Devices'])
def register_device(payload: DeviceRegister, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        conn.execute('INSERT INTO device_tokens(donor_id,token,platform,active,last_seen_at) VALUES(%s,%s,%s,TRUE,NOW()) ON CONFLICT(token) DO UPDATE SET donor_id=EXCLUDED.donor_id,active=TRUE,last_seen_at=NOW()', (user.id,payload.token,payload.platform))
        return {'status':'registered'}


@router.delete('/devices', status_code=204, tags=['Devices'])
def unregister_device(token: str=Query(...), user: CurrentUser=Depends(require_role('donor'))):
    with get_conn() as conn: conn.execute('UPDATE device_tokens SET active=FALSE WHERE donor_id=%s AND token=%s',(user.id,token))


@router.get('/donor/alerts', tags=['Alerts'])
def list_donor_alerts(user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        return conn.execute("""SELECT r.id AS request_id,r.blood_group,r.units_needed,r.urgency,r.status,r.created_at,
          p.name AS hospital_name,p.address AS hospital_address,rt.matched_at,ar.response
          FROM request_targets rt JOIN emergency_requests r ON r.id=rt.request_id
          JOIN hospitals h ON h.id=r.hospital_id LEFT JOIN places p ON p.id=h.place_id
          LEFT JOIN alert_responses ar ON ar.request_id=r.id AND ar.donor_id=rt.donor_id
          WHERE rt.donor_id=%s ORDER BY r.created_at DESC""",(user.id,)).fetchall()


@router.put('/requests/{request_id}/response', tags=['Alerts'])
def respond_to_alert(request_id: UUID, payload: AlertResponseIn, user: Annotated[CurrentUser, Depends(require_role('donor'))]):
    with get_conn() as conn:
        target = _one(
            conn,
            "SELECT r.status FROM request_targets t JOIN emergency_requests r ON r.id=t.request_id WHERE t.request_id=%s AND t.donor_id=%s",
            (str(request_id), user.id),
        )
        if not target:
            raise HTTPException(404, 'Alert not found')
        if target['status'] != 'open':
            raise HTTPException(409, 'This request is no longer open')
        row = _one(
            conn,
            """INSERT INTO alert_responses(request_id, donor_id, response, responded_at)
               VALUES(%s, %s, %s, NOW())
               ON CONFLICT(request_id, donor_id)
               DO UPDATE SET response = EXCLUDED.response, responded_at = NOW()
               RETURNING id, request_id, donor_id, response, responded_at""",
            (str(request_id), user.id, payload.response),
        )
        return row


@router.get('/hospital/requests', tags=['Hospitals'])
def list_hospital_requests(user: Annotated[CurrentUser,Depends(require_role('hospital'))]):
    with get_conn() as conn:
        hospital=_require_hospital(conn,user)
        return conn.execute("""SELECT r.id,r.blood_group,r.units_needed,r.urgency,r.radius_km,r.status,r.created_at,
          COUNT(DISTINCT t.donor_id)::int AS targeted,COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='accepted')::int AS accepted,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='declined')::int AS declined,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='on_the_way')::int AS on_the_way
          FROM emergency_requests r LEFT JOIN request_targets t ON t.request_id=r.id LEFT JOIN alert_responses ar ON ar.request_id=r.id
          WHERE r.hospital_id=%s GROUP BY r.id ORDER BY r.created_at DESC""",(hospital['id'],)).fetchall()


@router.post('/hospital/requests', status_code=201, tags=['Hospitals'])
def create_hospital_request(payload: EmergencyRequestCreate,user: Annotated[CurrentUser,Depends(require_role('hospital'))]):
    with get_conn() as conn:
        hospital=_require_hospital(conn,user)
        if payload.idempotency_key:
            existing=_one(conn,'SELECT id,status FROM emergency_requests WHERE idempotency_key=%s AND hospital_id=%s',(payload.idempotency_key,hospital['id']))
            if existing: return {'id':str(existing['id']),'status':existing['status'],'duplicate':True}
        request=_one(conn,"""INSERT INTO emergency_requests(hospital_id,blood_group,units_needed,urgency,radius_km,idempotency_key)
          VALUES(%s,%s,%s,%s,%s,%s) ON CONFLICT(idempotency_key) DO NOTHING
          RETURNING id,blood_group,units_needed,urgency,radius_km,status,created_at""",(hospital['id'],payload.blood_group,payload.units_needed,payload.urgency,payload.radius_km,payload.idempotency_key))
        if not request and payload.idempotency_key:
            existing = _one(conn,'SELECT id,status FROM emergency_requests WHERE idempotency_key=%s AND hospital_id=%s',(payload.idempotency_key,hospital['id']))
            if existing: return {'id':str(existing['id']),'status':existing['status'],'duplicate':True}
        if not request: raise HTTPException(409,'Could not create request; retry with a new idempotency key')
        # Match exact blood group, non-paused donors, and eligibility within radius.
        targets=conn.execute("""INSERT INTO request_targets(request_id,donor_id)
          SELECT %s,dp.user_id FROM donor_profiles dp JOIN users u ON u.id=dp.user_id
          WHERE u.status='active' AND dp.blood_group=%s AND dp.alerts_paused=FALSE
          AND dp.next_eligible_date IS NOT NULL AND dp.next_eligible_date<=CURRENT_DATE
          AND dp.location IS NOT NULL AND EXISTS(
            SELECT 1 FROM places hp WHERE hp.id=%s AND ST_DWithin(dp.location,hp.location,%s))
          ON CONFLICT(request_id,donor_id) DO NOTHING RETURNING donor_id""",(request['id'],payload.blood_group,hospital['place_id'],payload.radius_km*1000)).fetchall()
        for target in targets:
            tokens=conn.execute('SELECT token FROM device_tokens WHERE donor_id=%s AND active=TRUE',(target['donor_id'],)).fetchall()
            if not tokens:
                conn.execute("UPDATE request_targets SET notification_status='skipped_no_token' WHERE request_id=%s AND donor_id=%s",(request['id'],target['donor_id']))
                continue
            all_ok = True
            for token in tokens:
                ok,result=send_push(token['token'],'Urgent blood donation request',f'{payload.blood_group} blood needed. Open BEAS to respond.',{'request_id':str(request['id'])})
                conn.execute("INSERT INTO notification_attempts(target_id,provider_result,error_code) SELECT id,%s,%s FROM request_targets WHERE request_id=%s AND donor_id=%s",('sent' if ok else result,None if ok else result,request['id'],target['donor_id']))
                if not ok: all_ok = False
                if result in {'UnregisteredError','SenderIdMismatchError'}:
                    conn.execute('UPDATE device_tokens SET active=FALSE WHERE token=%s',(token['token'],))
            conn.execute("UPDATE request_targets SET notification_status=%s WHERE request_id=%s AND donor_id=%s",('sent' if all_ok else 'failed',request['id'],target['donor_id']))
        _audit(conn,user.id,'emergency_request.created','emergency_request',request['id'],{'matched_donors':len(targets)})
        return {**request,'id':str(request['id']),'matched_donors':len(targets)}


@router.get('/hospital/requests/{request_id}', tags=['Hospitals'])
def get_hospital_request(request_id: UUID,user: Annotated[CurrentUser,Depends(require_role('hospital'))]):
    with get_conn() as conn:
        hospital=_require_hospital(conn,user)
        row=_one(conn,'SELECT * FROM emergency_requests WHERE id=%s AND hospital_id=%s',(str(request_id),hospital['id']))
        if not row: raise HTTPException(404,'Request not found')
        return row


@router.patch('/hospital/requests/{request_id}/status', tags=['Hospitals'])
def patch_hospital_request_status(request_id: UUID,payload: RequestStatusPatch,user: Annotated[CurrentUser,Depends(require_role('hospital'))]):
    with get_conn() as conn:
        hospital=_require_hospital(conn,user)
        row=_one(conn,"UPDATE emergency_requests SET status=%s,fulfilled_at=CASE WHEN %s='fulfilled' THEN NOW() ELSE fulfilled_at END WHERE id=%s AND hospital_id=%s AND status='open' RETURNING id,status,fulfilled_at",(payload.status,payload.status,str(request_id),hospital['id']))
        if not row: raise HTTPException(404,'Open request not found')
        _audit(conn,user.id,f'emergency_request.{payload.status}','emergency_request',row['id'])
        return row


@router.get('/hospital/requests/{request_id}/summary', tags=['Hospitals'])
def get_hospital_request_summary(request_id: UUID,user: Annotated[CurrentUser,Depends(require_role('hospital'))]):
    with get_conn() as conn:
        hospital=_require_hospital(conn,user)
        row=_one(conn,"""SELECT r.id,COUNT(DISTINCT t.donor_id)::int AS targeted,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='accepted')::int AS accepted,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='declined')::int AS declined,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='on_the_way')::int AS on_the_way
          FROM emergency_requests r LEFT JOIN request_targets t ON t.request_id=r.id LEFT JOIN alert_responses ar ON ar.request_id=r.id
          WHERE r.id=%s AND r.hospital_id=%s GROUP BY r.id""",(str(request_id),hospital['id']))
        if not row: raise HTTPException(404,'Request not found')
        return row


@router.get('/admin/hospitals', tags=['Admin'])
def list_admin_hospitals(user: Annotated[CurrentUser,Depends(require_role('admin'))]):
    with get_conn() as conn:
        return conn.execute("""SELECT h.id,h.user_id,h.verification_status,h.contact_person,u.name,u.email,u.phone,p.name AS place_name,p.address
          FROM hospitals h JOIN users u ON u.id=h.user_id LEFT JOIN places p ON p.id=h.place_id ORDER BY h.verified_at NULLS FIRST""").fetchall()


@router.patch('/admin/hospitals/{hospital_id}/verification', tags=['Admin'])
def verify_hospital(hospital_id: UUID,payload: HospitalVerificationPatch,user: Annotated[CurrentUser,Depends(require_role('admin'))]):
    with get_conn() as conn:
        row=_one(conn,"UPDATE hospitals SET verification_status=%s,verified=(%s='approved'),verified_by=%s,verified_at=CASE WHEN %s='approved' THEN NOW() ELSE NULL END WHERE id=%s RETURNING id,user_id,verification_status,verified",(payload.verification_status,payload.verification_status,user.id,payload.verification_status,str(hospital_id)))
        if not row: raise HTTPException(404,'Hospital not found')
        conn.execute('UPDATE users SET status=%s WHERE id=%s',('active' if payload.verification_status=='approved' else ('disabled' if payload.verification_status=='disabled' else 'pending'),row['user_id']))
        _audit(conn,user.id,'hospital.verification_changed','hospital',row['id'],{'status':payload.verification_status,'reason':payload.reason})
        return row


@router.post('/admin/places',status_code=201,tags=['Admin'])
def create_place(payload:PlaceCreate,user:Annotated[CurrentUser,Depends(require_role('admin'))]):
    with get_conn() as conn:
        row=_one(conn,"""INSERT INTO places(name,type,address,location,opening_hours) VALUES(%s,%s,%s,ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography,%s)
          RETURNING id,name,type,address,ST_Y(location::geometry) AS lat,ST_X(location::geometry) AS lng,opening_hours""",(payload.name,payload.type,payload.address,payload.lng,payload.lat,payload.opening_hours))
        _audit(conn,user.id,'place.created','place',row['id'])
        return row


@router.patch('/admin/places/{place_id}',tags=['Admin'])
def update_place(place_id:UUID,payload:PlaceCreate,user:Annotated[CurrentUser,Depends(require_role('admin'))]):
    with get_conn() as conn:
        row=_one(conn,"""UPDATE places SET name=%s,type=%s,address=%s,location=ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography,opening_hours=%s WHERE id=%s
          RETURNING id,name,type,address,ST_Y(location::geometry) AS lat,ST_X(location::geometry) AS lng,opening_hours""",(payload.name,payload.type,payload.address,payload.lng,payload.lat,payload.opening_hours,str(place_id)))
        if not row: raise HTTPException(404,'Place not found')
        _audit(conn,user.id,'place.updated','place',row['id'])
        return row


@router.delete('/admin/places/{place_id}',status_code=204,tags=['Admin'])
def delete_place(place_id:UUID,user:Annotated[CurrentUser,Depends(require_role('admin'))]):
    with get_conn() as conn:
        result=conn.execute('UPDATE places SET is_active=FALSE WHERE id=%s RETURNING id',(str(place_id),))
        if not result.fetchone(): raise HTTPException(404,'Place not found')
        _audit(conn,user.id,'place.deactivated','place',place_id)


@router.get('/admin/requests', tags=['Admin'])
def list_admin_requests(user: Annotated[CurrentUser,Depends(require_role('admin'))]):
    """Return a cross-hospital request overview for the administrator workspace."""
    with get_conn() as conn:
        return conn.execute("""SELECT r.id,r.blood_group,r.units_needed,r.urgency,r.radius_km,
          r.status,r.created_at,p.name AS hospital_name,p.address AS hospital_address,
          COUNT(DISTINCT t.donor_id)::int AS targeted,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='accepted')::int AS accepted,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='declined')::int AS declined,
          COUNT(DISTINCT ar.donor_id) FILTER(WHERE ar.response='on_the_way')::int AS on_the_way
          FROM emergency_requests r
          JOIN hospitals h ON h.id=r.hospital_id
          LEFT JOIN places p ON p.id=h.place_id
          LEFT JOIN request_targets t ON t.request_id=r.id
          LEFT JOIN alert_responses ar ON ar.request_id=r.id
          GROUP BY r.id,p.name,p.address
          ORDER BY r.created_at DESC LIMIT 100""").fetchall()


@router.get('/admin/statistics', tags=['Admin'])
def get_admin_statistics(
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    user: Annotated[CurrentUser, Depends(require_role('admin'))] = None,
):
    with get_conn() as conn:
        groups = conn.execute(
            'SELECT blood_group, COUNT(*)::int AS count FROM donor_profiles GROUP BY blood_group ORDER BY blood_group'
        ).fetchall()

        date_clause = ' WHERE 1=1'
        params: list = []
        if start_date:
            date_clause += ' AND er.created_at::date >= %s'
            params.append(start_date)
        if end_date:
            date_clause += ' AND er.created_at::date <= %s'
            params.append(end_date)

        total_requests = _one(conn, f'SELECT COUNT(*)::int AS c FROM emergency_requests er{date_clause}', tuple(params))['c']
        open_requests = _one(conn, f"SELECT COUNT(*)::int AS c FROM emergency_requests er{date_clause} AND er.status='open'", tuple(params))['c']
        alerts_targeted = _one(conn, f'SELECT COUNT(*)::int AS c FROM request_targets rt JOIN emergency_requests er ON er.id=rt.request_id{date_clause}', tuple(params))['c']
        responses = _one(conn, f'SELECT COUNT(*)::int AS c FROM alert_responses ar JOIN emergency_requests er ON er.id=ar.request_id{date_clause}', tuple(params))['c']
        pending_hospitals = _one(conn, "SELECT COUNT(*)::int AS c FROM hospitals WHERE verification_status='pending'")['c']
        response_rate = round((responses / alerts_targeted) * 100, 2) if alerts_targeted > 0 else 0.0

        return {
            'donors_by_group': {r['blood_group']: r['count'] for r in groups},
            'total_requests': total_requests,
            'open_requests': open_requests,
            'alerts_targeted': alerts_targeted,
            'responses': responses,
            'response_rate_percent': response_rate,
            'pending_hospitals': pending_hospitals,
        }

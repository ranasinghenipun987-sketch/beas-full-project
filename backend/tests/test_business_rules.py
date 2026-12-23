from datetime import date
import pytest
from app.api_v1 import _add_months
from app.schemas import EmergencyRequestCreate

@pytest.mark.parametrize(
    ('source', 'months', 'expected'),
    [
        (date(2026, 1, 31), 4, date(2026, 5, 31)),
        (date(2026, 10, 31), 4, date(2027, 2, 28)),
        (date(2024, 2, 29), 12, date(2025, 2, 28)),
        (date(2026, 12, 19), 4, date(2027, 4, 19)),
    ],
)
def test_add_months_clamps_month_end(source, months, expected):
    assert _add_months(source, months) == expected

def test_emergency_request_rejects_zero_units():
    with pytest.raises(ValueError):
        EmergencyRequestCreate(blood_group='O+', units_needed=0, urgency='high', radius_km=10)

def test_emergency_request_rejects_invalid_blood_group():
    with pytest.raises(ValueError):
        EmergencyRequestCreate(blood_group='ABO', units_needed=1, urgency='high', radius_km=10)

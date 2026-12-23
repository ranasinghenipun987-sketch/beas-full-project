-- Enable Row-Level Security (RLS) on all BEAS tables.
-- RLS is enabled as defence in depth. FastAPI connects using a privileged
-- server-side PostgreSQL role, so it MUST enforce BEAS role, ownership and
-- data-minimisation checks in every endpoint. Do not expose direct DB access.

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE places ENABLE ROW LEVEL SECURITY;
ALTER TABLE donor_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE donations ENABLE ROW LEVEL SECURITY;
ALTER TABLE hospitals ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE alert_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE request_targets ENABLE ROW LEVEL SECURITY;
ALTER TABLE eligibility_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE notification_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_events ENABLE ROW LEVEL SECURITY;

-- BEAS Fictional Seed Data for Development & Testing
-- 1 Admin, 1 Verified Hospital, 1 Pending Hospital, 8 Donors, 4 Places

-- Places (Colombo area fictional coordinates)
INSERT INTO places (id, name, type, address, location, opening_hours, is_active) VALUES
('11111111-1111-1111-1111-111111111101', 'Demo National Blood Bank', 'blood_bank', '555 Elvitigala Mawatha, Colombo 05', ST_SetSRID(ST_MakePoint(79.8732, 6.8941), 4326)::geography, '08:00-18:00', TRUE),
('11111111-1111-1111-1111-111111111102', 'Demo General Hospital', 'hospital', 'Regent Street, Colombo 08', ST_SetSRID(ST_MakePoint(79.8695, 6.9186), 4326)::geography, '24/7', TRUE),
('11111111-1111-1111-1111-111111111103', 'Demo Teaching Hospital', 'hospital', 'Hospital Road, Kalubowila', ST_SetSRID(ST_MakePoint(79.8769, 6.8667), 4326)::geography, '24/7', TRUE),
('11111111-1111-1111-1111-111111111104', 'Demo Town Hall Mobile Camp', 'camp', 'Viharamahadevi Park, Colombo 07', ST_SetSRID(ST_MakePoint(79.8612, 6.9135), 4326)::geography, '09:00-15:00', TRUE)
ON CONFLICT (id) DO NOTHING;

-- Users: 1 Admin, 2 Hospitals, 8 Donors
INSERT INTO users (id, name, phone, email, role, status) VALUES
('00000000-0000-0000-0000-000000000001', 'Demo Admin', '+94770000001', 'admin@example.com', 'admin', 'active'),
('00000000-0000-0000-0000-000000000002', 'Demo Verified Hospital Staff', '+94770000002', 'hospital.verified@example.com', 'hospital', 'active'),
('00000000-0000-0000-0000-000000000003', 'Demo Pending Hospital Staff', '+94770000003', 'hospital.pending@example.com', 'hospital', 'pending'),
('00000000-0000-0000-0000-000000000011', 'Donor One (O+ Eligible)', '+94770000011', 'donor1@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000012', 'Donor Two (O- Eligible)', '+94770000012', 'donor2@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000013', 'Donor Three (A+ Eligible)', '+94770000013', 'donor3@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000014', 'Donor Four (B+ Eligible)', '+94770000014', 'donor4@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000015', 'Donor Five (AB+ Eligible)', '+94770000015', 'donor5@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000016', 'Donor Six (O+ Paused)', '+94770000016', 'donor6.paused@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000017', 'Donor Seven (O+ Ineligible)', '+94770000017', 'donor7.ineligible@example.com', 'donor', 'active'),
('00000000-0000-0000-0000-000000000018', 'Donor Eight (O+ No Token)', '+94770000018', 'donor8.notoken@example.com', 'donor', 'active')
ON CONFLICT (id) DO NOTHING;

-- Hospitals
INSERT INTO hospitals (id, user_id, place_id, verified, verification_status, contact_person, verified_by, verified_at) VALUES
('22222222-2222-2222-2222-222222222201', '00000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111102', TRUE, 'approved', 'Dr. Demo Perera', '00000000-0000-0000-0000-000000000001', NOW()),
('22222222-2222-2222-2222-222222222202', '00000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111103', FALSE, 'pending', 'Dr. Demo Silva', NULL, NULL)
ON CONFLICT (id) DO NOTHING;

-- Donor Profiles
INSERT INTO donor_profiles (user_id, blood_group, date_of_birth, gender, location, alerts_paused, contact_preference, next_eligible_date) VALUES
('00000000-0000-0000-0000-000000000011', 'O+', '1995-05-10', 'M', ST_SetSRID(ST_MakePoint(79.8650, 6.9100), 4326)::geography, FALSE, 'push', CURRENT_DATE - INTERVAL '10 days'),
('00000000-0000-0000-0000-000000000012', 'O-', '1992-08-20', 'F', ST_SetSRID(ST_MakePoint(79.8700, 6.9150), 4326)::geography, FALSE, 'push', CURRENT_DATE - INTERVAL '5 days'),
('00000000-0000-0000-0000-000000000013', 'A+', '1998-01-15', 'M', ST_SetSRID(ST_MakePoint(79.8800, 6.9000), 4326)::geography, FALSE, 'both', CURRENT_DATE - INTERVAL '30 days'),
('00000000-0000-0000-0000-000000000014', 'B+', '1990-11-02', 'F', ST_SetSRID(ST_MakePoint(79.8600, 6.9200), 4326)::geography, FALSE, 'push', CURRENT_DATE),
('00000000-0000-0000-0000-000000000015', 'AB+', '1996-03-25', 'M', ST_SetSRID(ST_MakePoint(79.8720, 6.8950), 4326)::geography, FALSE, 'push', CURRENT_DATE - INTERVAL '2 days'),
('00000000-0000-0000-0000-000000000016', 'O+', '1994-07-12', 'F', ST_SetSRID(ST_MakePoint(79.8680, 6.9120), 4326)::geography, TRUE, 'push', CURRENT_DATE - INTERVAL '15 days'),
('00000000-0000-0000-0000-000000000017', 'O+', '1997-09-30', 'M', ST_SetSRID(ST_MakePoint(79.8710, 6.9140), 4326)::geography, FALSE, 'push', CURRENT_DATE + INTERVAL '60 days'),
('00000000-0000-0000-0000-000000000018', 'O+', '1993-12-05', 'F', ST_SetSRID(ST_MakePoint(79.8660, 6.9110), 4326)::geography, FALSE, 'push', CURRENT_DATE - INTERVAL '20 days')
ON CONFLICT (user_id) DO NOTHING;

-- Device Tokens (Donor 8 intentionally omitted)
INSERT INTO device_tokens (donor_id, token, platform, active) VALUES
('00000000-0000-0000-0000-000000000011', 'fcm-demo-token-donor-11', 'android', TRUE),
('00000000-0000-0000-0000-000000000012', 'fcm-demo-token-donor-12', 'android', TRUE),
('00000000-0000-0000-0000-000000000013', 'fcm-demo-token-donor-13', 'android', TRUE),
('00000000-0000-0000-0000-000000000014', 'fcm-demo-token-donor-14', 'android', TRUE),
('00000000-0000-0000-0000-000000000015', 'fcm-demo-token-donor-15', 'android', TRUE),
('00000000-0000-0000-0000-000000000016', 'fcm-demo-token-donor-16', 'android', TRUE),
('00000000-0000-0000-0000-000000000017', 'fcm-demo-token-donor-17', 'android', TRUE)
ON CONFLICT (token) DO NOTHING;

-- BEAS donor matching bootstrap fix.
-- A donor with no recorded donation history has no recorded deferral date.
-- This sets only an estimated date for matching; it is NOT medical clearance.
-- Qualified donation-site staff must make the final eligibility decision.

UPDATE donor_profiles dp
SET next_eligible_date = CURRENT_DATE
WHERE dp.next_eligible_date IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM donations d WHERE d.donor_id = dp.user_id
  );

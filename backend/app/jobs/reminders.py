"""Daily donor eligibility reminder job. The date-level unique key prevents duplicates."""
from app.core.db import get_conn
from app.services.notifications import send_push

def send_daily_eligibility_reminders() -> dict[str, int]:
    created = sent = failed = 0
    with get_conn() as conn:
        reminders = conn.execute("""INSERT INTO eligibility_reminders(donor_id,eligible_date)
          SELECT dp.user_id,dp.next_eligible_date FROM donor_profiles dp JOIN users u ON u.id=dp.user_id
          WHERE dp.next_eligible_date=CURRENT_DATE AND dp.alerts_paused=FALSE AND u.status='active'
          ON CONFLICT(donor_id,eligible_date) DO NOTHING RETURNING id,donor_id,eligible_date""").fetchall()
        created = len(reminders)
        for reminder in reminders:
            tokens = conn.execute('SELECT token FROM device_tokens WHERE donor_id=%s AND active=TRUE', (reminder['donor_id'],)).fetchall()
            if not tokens:
                conn.execute("UPDATE eligibility_reminders SET status='failed' WHERE id=%s", (reminder['id'],))
                failed += 1
                continue
            all_ok = True
            for token in tokens:
                ok, result = send_push(token['token'], 'Donation eligibility reminder',
                    'Your recorded estimated eligibility date is today. A qualified donation-site professional must confirm eligibility.',
                    {'type':'eligibility_reminder'})
                conn.execute('INSERT INTO notification_attempts(reminder_id,provider_result,error_code) VALUES(%s,%s,%s)',
                    (reminder['id'], 'sent' if ok else result, None if ok else result))
                if ok: sent += 1
                else: all_ok = False; failed += 1
            conn.execute("UPDATE eligibility_reminders SET status=%s,sent_at=CASE WHEN %s THEN NOW() ELSE sent_at END WHERE id=%s",
                ('sent' if all_ok else 'failed', all_ok, reminder['id']))
    return {'created':created,'sent':sent,'failed':failed}

-- ============================================================
-- MaalGrow 067 — ROLLBACK. Removes what 067 added. Refuses once an
-- announcement has been sent to a series (withdraw it first).
-- ============================================================
BEGIN;
DO $$ BEGIN
IF EXISTS (SELECT 1 FROM announcements WHERE target_series IS NOT NULL) THEN
RAISE EXCEPTION 'Rollback refused: an announcement has been sent to a series. Withdraw it first.';
END IF;
END $$;
DROP FUNCTION broadcast_announcement_to_series(TEXT, TEXT, TEXT[], TEXT);
DROP FUNCTION announcement_series_recipients(TEXT[]);
ALTER TABLE announcements DROP COLUMN target_series;
DELETE FROM audit_logs WHERE action = 'maalgrow_067_applied';
COMMIT;
SELECT '067 rolled back' AS result;

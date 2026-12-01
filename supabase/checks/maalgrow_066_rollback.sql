-- ============================================================
-- MaalGrow 066 — ROLLBACK. Puts back the removed cycle and the dates
-- 066 changed, from the audit log. Refuses once the lengthened cycle
-- has been opened or rolled into.
-- ============================================================
BEGIN;
DO $$
DECLARE v_t TIMESTAMPTZ;
BEGIN
SELECT MAX(created_at) INTO v_t FROM audit_logs WHERE action = 'maalgrow_066_applied';
IF v_t IS NULL THEN RAISE EXCEPTION 'Rollback refused: 066 is not applied.'; END IF;
IF EXISTS (SELECT 1 FROM audit_logs a JOIN cycles c ON c.id::TEXT = a.entity_id
WHERE a.action = 'cycle_lengthened_before_rollover' AND a.created_at >= v_t
AND (c.status NOT IN ('draft', 'upcoming', 'subscription_open', 'subscription_closed')
OR EXISTS (SELECT 1 FROM investments i WHERE i.cycle_id = c.id AND i.created_at > v_t))) THEN
RAISE EXCEPTION 'Rollback refused: the lengthened cycle has been opened or rolled into.';
END IF;
END $$;
DO $$
DECLARE r RECORD; v_t TIMESTAMPTZ;
BEGIN
SELECT MAX(created_at) INTO v_t FROM audit_logs WHERE action = 'maalgrow_066_applied';
FOR r IN SELECT entity_id, old_values, new_values FROM audit_logs
WHERE action = 'cycle_lengthened_before_rollover' AND created_at >= v_t LOOP
UPDATE investments SET maturity_date = (r.old_values->>'end_date')::DATE, updated_at = NOW()
WHERE cycle_id::TEXT = r.entity_id AND maturity_date = (r.new_values->>'end_date')::DATE;
UPDATE cycles SET end_date = (r.old_values->>'end_date')::DATE, cycle_months = (r.old_values->>'cycle_months')::INTEGER,
cycle_label = r.old_values->>'cycle_label', updated_at = NOW() WHERE id::TEXT = r.entity_id;
END LOOP;
FOR r IN SELECT old_values FROM audit_logs WHERE action = 'cycle_removed_empty_duplicate' AND created_at >= v_t LOOP
INSERT INTO cycles SELECT * FROM jsonb_populate_record(NULL::cycles, r.old_values);
END LOOP;
DELETE FROM audit_logs WHERE action = 'maalgrow_066_applied';
END $$;
COMMIT;
SELECT '066 rolled back' AS result;

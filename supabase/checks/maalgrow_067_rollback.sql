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
-- Exactly as 051 defined it
CREATE OR REPLACE FUNCTION maalrise_record_funding(p_cycle UUID, p_investor UUID, p_units INTEGER,
                                                   p_amount_kobo BIGINT, p_received_on DATE, p_reference TEXT)
RETURNS UUID AS $$
DECLARE
  v_cycle maalrise_cycles%ROWTYPE;
  v_id    UUID;
BEGIN
  IF NOT maalrise_can_finance() THEN RAISE EXCEPTION 'Unauthorized'; END IF;
  SELECT * INTO v_cycle FROM maalrise_cycles WHERE id = p_cycle;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cycle not found'; END IF;
  IF v_cycle.status NOT IN ('draft', 'terms_submitted', 'terms_approved') THEN
    RAISE EXCEPTION 'Funding can only be recorded before the Cycle is activated';
  END IF;
  IF p_amount_kobo <> p_units::BIGINT * v_cycle.unit_price_kobo THEN
    RAISE EXCEPTION 'Amount % is not % units × unit price %', p_amount_kobo, p_units, v_cycle.unit_price_kobo;
  END IF;
  IF p_received_on > CURRENT_DATE THEN RAISE EXCEPTION 'Funding cannot be dated in the future'; END IF;
  INSERT INTO maalrise_investor_fundings (cycle_id, maalrise_investor_id, units, amount_kobo, received_on, reference, recorded_by)
  VALUES (p_cycle, p_investor, p_units, p_amount_kobo, p_received_on, trim(p_reference), auth.uid())
  RETURNING id INTO v_id;
  PERFORM create_audit_log('maalrise_record_funding', 'maalrise_investor_funding', v_id::TEXT, NULL,
    jsonb_build_object('cycle_id', p_cycle, 'investor_id', p_investor, 'units', p_units, 'amount_kobo', p_amount_kobo));
  RETURN v_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DELETE FROM audit_logs WHERE action = 'maalgrow_067_applied';
COMMIT;
SELECT '067 rolled back' AS result;

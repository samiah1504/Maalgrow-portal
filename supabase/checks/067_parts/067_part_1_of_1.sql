-- MaalGrow 067: announcements to the investors of chosen series.
-- ONE PART. Run ONCE, after the 067 preflight. Success = 067 applied
BEGIN;
DO $$ BEGIN
IF NOT EXISTS (SELECT 1 FROM audit_logs WHERE action = 'maalgrow_066_applied') THEN
RAISE EXCEPTION 'STOP: run migration 066 first.';
END IF;
IF to_regprocedure('public.broadcast_announcement_to_series(text,text,text[],text)') IS NOT NULL THEN
RAISE EXCEPTION 'STOP: 067 has already been applied. Do not run it again.';
END IF;
END $$;
-- >>> 067 BODY START

DO $$ BEGIN PERFORM create_audit_log('maalgrow_067_applied', 'migration', '067', NULL, NULL); END $$;

ALTER TABLE announcements ADD COLUMN target_series TEXT[];

CREATE OR REPLACE FUNCTION announcement_series_recipients(p_series TEXT[])
RETURNS TABLE (profile_id UUID) AS $$
SELECT DISTINCT inv.profile_id
FROM investments i
JOIN cycles c ON c.id = i.cycle_id
JOIN series s ON s.id = c.series_id
JOIN investors inv ON inv.id = i.investor_id
JOIN profiles p ON p.id = inv.profile_id
WHERE s.name::TEXT = ANY (p_series)
AND p.role::TEXT = 'investor'
AND (i.status::TEXT = 'active'
OR (i.status::TEXT = 'matured' AND i.next_investment_id IS NULL
AND NOT EXISTS (SELECT 1 FROM cycle_rollovers r WHERE r.previous_investment_id = i.id AND r.status = 'withdrawn')));
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION broadcast_announcement_to_series(
p_title      TEXT,
p_body       TEXT,
p_series     TEXT[],
p_action_url TEXT DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
v_actor  UUID := auth.uid();
v_role   TEXT;
v_id     UUID;
v_count  INTEGER;
v_url    TEXT := NULLIF(TRIM(COALESCE(p_action_url, '')), '');
v_series TEXT[];
BEGIN
IF v_actor IS NULL THEN
RAISE EXCEPTION 'Not authenticated';
END IF;
SELECT role::TEXT INTO v_role FROM profiles WHERE id = v_actor;
IF v_role IS NULL OR v_role NOT IN ('super_admin', 'administrator') THEN
RAISE EXCEPTION 'Only an administrator can send an announcement';
END IF;
IF p_title IS NULL OR TRIM(p_title) = '' THEN
RAISE EXCEPTION 'An announcement needs a title';
END IF;
IF p_body IS NULL OR TRIM(p_body) = '' THEN
RAISE EXCEPTION 'An announcement needs a message';
END IF;
SELECT ARRAY(SELECT DISTINCT x FROM unnest(COALESCE(p_series, '{}')) x ORDER BY x) INTO v_series;
IF cardinality(v_series) = 0 THEN
RAISE EXCEPTION 'Choose at least one series';
END IF;
IF EXISTS (SELECT 1 FROM unnest(v_series) x WHERE NOT EXISTS (SELECT 1 FROM series s WHERE s.name::TEXT = x)) THEN
RAISE EXCEPTION 'Unknown series: %', array_to_string(v_series, ', ');
END IF;
INSERT INTO announcements (
title, content, target_audience, target_series, action_url,
is_published, published_at, created_by
)
VALUES (
TRIM(p_title), TRIM(p_body), 'investors'::target_audience, v_series, v_url,
TRUE, NOW(), v_actor
)
RETURNING id INTO v_id;
-- Resolved once, here, as 028: "sent to 12 investors in Series B" keeps meaning that
WITH inserted AS (
INSERT INTO notifications (user_id, title, message, type, action_url, metadata)
SELECT r.profile_id, TRIM(p_title), TRIM(p_body), 'announcement', v_url,
jsonb_build_object('announcement_id', v_id, 'series', to_jsonb(v_series))
FROM announcement_series_recipients(v_series) r
RETURNING 1
)
SELECT COUNT(*) INTO v_count FROM inserted;
UPDATE announcements SET recipient_count = v_count WHERE id = v_id;
PERFORM create_audit_log(
'announcement_sent', 'announcement', v_id::TEXT, NULL,
jsonb_build_object('title', TRIM(p_title), 'audience', 'series', 'series', to_jsonb(v_series),
'recipients', v_count)
);
RETURN jsonb_build_object('id', v_id, 'recipients', v_count);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

REVOKE ALL ON FUNCTION announcement_series_recipients(TEXT[]) FROM PUBLIC;
REVOKE ALL ON FUNCTION broadcast_announcement_to_series(TEXT, TEXT, TEXT[], TEXT) FROM PUBLIC;
DO $$ BEGIN
IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
REVOKE EXECUTE ON FUNCTION announcement_series_recipients(TEXT[]) FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION broadcast_announcement_to_series(TEXT, TEXT, TEXT[], TEXT) FROM anon;
END IF;
IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
GRANT EXECUTE ON FUNCTION broadcast_announcement_to_series(TEXT, TEXT, TEXT[], TEXT) TO authenticated;
END IF;
END $$;

-- Also: recording MaalRise funding compared the date with the server's
-- (UTC) day, so from midnight to 1am in Lagos "today" was refused as
-- "in the future". It now uses the Lagos day, as the rest of MaalRise
-- does (maalrise_today, 052). As 051 otherwise.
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
IF p_received_on > maalrise_today() THEN RAISE EXCEPTION 'Funding cannot be dated in the future'; END IF;
INSERT INTO maalrise_investor_fundings (cycle_id, maalrise_investor_id, units, amount_kobo, received_on, reference, recorded_by)
VALUES (p_cycle, p_investor, p_units, p_amount_kobo, p_received_on, trim(p_reference), auth.uid())
RETURNING id INTO v_id;
PERFORM create_audit_log('maalrise_record_funding', 'maalrise_investor_funding', v_id::TEXT, NULL,
jsonb_build_object('cycle_id', p_cycle, 'investor_id', p_investor, 'units', p_units, 'amount_kobo', p_amount_kobo));
RETURN v_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- <<< 067 BODY END
COMMIT;
SELECT '067 applied' AS result;

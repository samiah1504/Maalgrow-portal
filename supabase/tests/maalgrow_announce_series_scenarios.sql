-- ============================================================
-- Announcements to chosen series — migration 067. Everything ROLLS BACK.
--
--   S1 to Series B: only investors currently invested in B — an active
--      investment, or a matured one not yet moved on and not withdrawn;
--      not someone who fully exited, not Series A or C investors
--   S2 to Series A and B: someone in both receives it once
--   S3 refused: not an administrator, no series, an unknown series
--   S4 the announcement records its series and count; withdrawing it
--      removes every copy; All / Investors / Admins unchanged
-- ============================================================
\set ON_ERROR_STOP on
BEGIN;
INSERT INTO auth.users (id, email) VALUES
 ('a0000000-0000-0000-0000-0000000f0001', 'adm@an.com'), ('a0000000-0000-0000-0000-0000000f0002', 'fin@an.com'),
 ('10000000-0000-0000-0000-0000000f0011', 'b.active@an.com'), ('10000000-0000-0000-0000-0000000f0012', 'b.waiting@an.com'),
 ('10000000-0000-0000-0000-0000000f0013', 'b.exited@an.com'), ('10000000-0000-0000-0000-0000000f0014', 'a.only@an.com'),
 ('10000000-0000-0000-0000-0000000f0015', 'a.and.b@an.com') ON CONFLICT DO NOTHING;
INSERT INTO profiles (id, email, full_name, role) VALUES
 ('a0000000-0000-0000-0000-0000000f0001', 'adm@an.com', 'An Admin', 'administrator'),
 ('a0000000-0000-0000-0000-0000000f0002', 'fin@an.com', 'An Finance', 'finance'),
 ('10000000-0000-0000-0000-0000000f0011', 'b.active@an.com', 'B Active', 'investor'),
 ('10000000-0000-0000-0000-0000000f0012', 'b.waiting@an.com', 'B Waiting', 'investor'),
 ('10000000-0000-0000-0000-0000000f0013', 'b.exited@an.com', 'B Exited', 'investor'),
 ('10000000-0000-0000-0000-0000000f0014', 'a.only@an.com', 'A Only', 'investor'),
 ('10000000-0000-0000-0000-0000000f0015', 'a.and.b@an.com', 'A And B', 'investor')
ON CONFLICT (id) DO UPDATE SET role = EXCLUDED.role, full_name = EXCLUDED.full_name;
INSERT INTO investors (id, profile_id, investor_code, full_name, email) VALUES
 ('20000000-0000-0000-0000-0000000f0011', '10000000-0000-0000-0000-0000000f0011', 'MG-AN0011', 'B Active', 'b.active@an.com'),
 ('20000000-0000-0000-0000-0000000f0012', '10000000-0000-0000-0000-0000000f0012', 'MG-AN0012', 'B Waiting', 'b.waiting@an.com'),
 ('20000000-0000-0000-0000-0000000f0013', '10000000-0000-0000-0000-0000000f0013', 'MG-AN0013', 'B Exited', 'b.exited@an.com'),
 ('20000000-0000-0000-0000-0000000f0014', '10000000-0000-0000-0000-0000000f0014', 'MG-AN0014', 'A Only', 'a.only@an.com'),
 ('20000000-0000-0000-0000-0000000f0015', '10000000-0000-0000-0000-0000000f0015', 'MG-AN0015', 'A And B', 'a.and.b@an.com');
INSERT INTO cycles (id, series_id, cycle_number, cycle_label, start_date, end_date, status) VALUES
 ('60000000-0000-0000-0000-0000000f00a1', (SELECT id FROM series WHERE name = 'A'), 9701, 'An A', '2026-11-30', '2027-05-31', 'active'),
 ('60000000-0000-0000-0000-0000000f00b0', (SELECT id FROM series WHERE name = 'B'), 9700, 'An B old', '2026-07-30', '2026-10-30', 'completed'),
 ('60000000-0000-0000-0000-0000000f00b1', (SELECT id FROM series WHERE name = 'B'), 9701, 'An B', '2026-10-31', '2027-04-30', 'active');
INSERT INTO investments (id, investment_code, investor_id, series_id, cycle_id, units, price_per_unit, capital, investment_date, maturity_date, status) VALUES
 ('70000000-0000-0000-0000-0000000f0011', 'AN-1', '20000000-0000-0000-0000-0000000f0011', (SELECT id FROM series WHERE name = 'B'), '60000000-0000-0000-0000-0000000f00b1', 1, 100000, 100000, '2026-10-31', '2027-04-30', 'active'),
 ('70000000-0000-0000-0000-0000000f0012', 'AN-2', '20000000-0000-0000-0000-0000000f0012', (SELECT id FROM series WHERE name = 'B'), '60000000-0000-0000-0000-0000000f00b0', 1, 100000, 100000, '2026-07-30', '2026-10-30', 'matured'),
 ('70000000-0000-0000-0000-0000000f0013', 'AN-3', '20000000-0000-0000-0000-0000000f0013', (SELECT id FROM series WHERE name = 'B'), '60000000-0000-0000-0000-0000000f00b0', 1, 100000, 100000, '2026-07-30', '2026-10-30', 'matured'),
 ('70000000-0000-0000-0000-0000000f0014', 'AN-4', '20000000-0000-0000-0000-0000000f0014', (SELECT id FROM series WHERE name = 'A'), '60000000-0000-0000-0000-0000000f00a1', 1, 100000, 100000, '2026-11-30', '2027-05-31', 'active'),
 ('70000000-0000-0000-0000-0000000f0015', 'AN-5', '20000000-0000-0000-0000-0000000f0015', (SELECT id FROM series WHERE name = 'A'), '60000000-0000-0000-0000-0000000f00a1', 1, 100000, 100000, '2026-11-30', '2027-05-31', 'active'),
 ('70000000-0000-0000-0000-0000000f0016', 'AN-6', '20000000-0000-0000-0000-0000000f0015', (SELECT id FROM series WHERE name = 'B'), '60000000-0000-0000-0000-0000000f00b1', 1, 100000, 100000, '2026-10-31', '2027-04-30', 'active');
-- B Exited took everything out
INSERT INTO cycle_rollovers (investor_id, previous_investment_id, source_cycle_id, series_id, decision, method, status)
VALUES ('20000000-0000-0000-0000-0000000f0013', '70000000-0000-0000-0000-0000000f0013', '60000000-0000-0000-0000-0000000f00b0',
 (SELECT id FROM series WHERE name = 'B'), 'exit', 'investor_choice', 'withdrawn');
CREATE FUNCTION pg_temp.err(p_sql TEXT) RETURNS TEXT AS $$
BEGIN EXECUTE p_sql; RETURN NULL; EXCEPTION WHEN OTHERS THEN RETURN SQLERRM; END;
$$ LANGUAGE plpgsql;
CREATE FUNCTION pg_temp.got(p_ann UUID) RETURNS TEXT AS $$
SELECT string_agg(p.full_name, ',' ORDER BY p.full_name) FROM notifications n JOIN profiles p ON p.id = n.user_id
WHERE n.type = 'announcement' AND n.metadata->>'announcement_id' = p_ann::TEXT AND p.email LIKE '%@an.com';
$$ LANGUAGE sql;

DO $$
DECLARE r JSONB; b UUID; ab UUID; e TEXT; n INT;
BEGIN
  PERFORM set_config('test.uid', 'a0000000-0000-0000-0000-0000000f0001', true);
  -- S1
  r := broadcast_announcement_to_series('Series B notice', 'Hello B', ARRAY['B'], NULL);
  b := (r->>'id')::UUID;
  IF pg_temp.got(b) <> 'A And B,B Active,B Waiting' THEN
    RAISE EXCEPTION 'TEST FAIL S1: Series B reached %', pg_temp.got(b); END IF;
  RAISE NOTICE 'PASS S1 — Series B reaches only its current investors: %', pg_temp.got(b);
  -- S2
  r := broadcast_announcement_to_series('A and B', 'Hello A and B', ARRAY['B', 'A', 'B'], NULL);
  ab := (r->>'id')::UUID;
  SELECT COUNT(*) INTO n FROM notifications WHERE metadata->>'announcement_id' = ab::TEXT AND user_id = '10000000-0000-0000-0000-0000000f0015';
  IF n <> 1 OR pg_temp.got(ab) <> 'A And B,A Only,B Active,B Waiting' THEN
    RAISE EXCEPTION 'TEST FAIL S2: % copies for A And B; reached %', n, pg_temp.got(ab); END IF;
  IF (SELECT target_series FROM announcements WHERE id = ab) <> ARRAY['A', 'B'] THEN
    RAISE EXCEPTION 'TEST FAIL S2: series recorded as %', (SELECT target_series FROM announcements WHERE id = ab); END IF;
  RAISE NOTICE 'PASS S2 — Series A and B: one copy each, series recorded as A, B';
  -- S3
  e := pg_temp.err($q$SELECT broadcast_announcement_to_series('x', 'y', ARRAY[]::TEXT[], NULL)$q$);
  IF e IS NULL OR e NOT LIKE '%at least one series%' THEN RAISE EXCEPTION 'TEST FAIL S3: no series accepted (%)', e; END IF;
  e := pg_temp.err($q$SELECT broadcast_announcement_to_series('x', 'y', ARRAY['Z'], NULL)$q$);
  IF e IS NULL OR e NOT LIKE '%Unknown series%' THEN RAISE EXCEPTION 'TEST FAIL S3: unknown series accepted (%)', e; END IF;
  PERFORM set_config('test.uid', 'a0000000-0000-0000-0000-0000000f0002', true);
  e := pg_temp.err($q$SELECT broadcast_announcement_to_series('x', 'y', ARRAY['B'], NULL)$q$);
  IF e IS NULL OR e NOT LIKE '%Only an administrator%' THEN RAISE EXCEPTION 'TEST FAIL S3: finance could send (%)', e; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated')
     AND has_function_privilege('authenticated', 'announcement_series_recipients(text[])', 'EXECUTE') THEN
    RAISE EXCEPTION 'TEST FAIL S3: the recipient list is callable from the API'; END IF;
  RAISE NOTICE 'PASS S3 — refused without a series, for an unknown series, and for non-administrators';
  -- S4
  PERFORM set_config('test.uid', 'a0000000-0000-0000-0000-0000000f0001', true);
  IF (SELECT recipient_count FROM announcements WHERE id = b) < 3
     OR NOT EXISTS (SELECT 1 FROM audit_logs WHERE action = 'announcement_sent' AND entity_id = b::TEXT AND new_values->>'audience' = 'series') THEN
    RAISE EXCEPTION 'TEST FAIL S4: count or audit missing'; END IF;
  PERFORM delete_announcement(b);
  IF EXISTS (SELECT 1 FROM notifications WHERE metadata->>'announcement_id' = b::TEXT) THEN
    RAISE EXCEPTION 'TEST FAIL S4: withdrawing left copies behind'; END IF;
  r := broadcast_announcement('To everyone', 'Hello', 'investors', NULL);
  IF (SELECT target_series FROM announcements WHERE id = (r->>'id')::UUID) IS NOT NULL
     OR pg_temp.got((r->>'id')::UUID) NOT LIKE '%B Exited%' THEN
    RAISE EXCEPTION 'TEST FAIL S4: the Investors audience changed'; END IF;
  RAISE NOTICE 'PASS S4 — count and audit recorded; withdrawing removes every copy; Investors audience unchanged';
END $$;
ROLLBACK;

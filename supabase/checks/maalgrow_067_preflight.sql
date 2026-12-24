-- ============================================================
-- MaalGrow 067 — PREFLIGHT. READ ONLY. Run BEFORE applying.
-- Run Query 1 and Query 2 SEPARATELY. Query 1 must end
-- ready_to_apply = true; keep Query 2's fingerprint:
-- maalgrow_067_postapply.sql must print the same.
-- ============================================================

-- Query 1
WITH checks(check_name, ok) AS (VALUES
('MaalGrow 066 is applied', EXISTS (SELECT 1 FROM audit_logs WHERE action = 'maalgrow_066_applied')),
('067 not applied yet', to_regprocedure('public.broadcast_announcement_to_series(text,text,text[],text)') IS NULL
AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'announcements' AND column_name = 'target_series')),
('Announcements are as 028 left them', to_regprocedure('public.broadcast_announcement(text,text,text,text)') IS NOT NULL)
)
SELECT check_name, ok::TEXT AS ok FROM checks
UNION ALL SELECT '>>> ready_to_apply', (NOT EXISTS (SELECT 1 FROM checks WHERE NOT ok))::TEXT;

-- Query 2 — fingerprint of everything else. Record it.
SELECT md5(string_agg(kind || '|' || name || '|' || def, E'\n' ORDER BY kind, name)) AS existing_schema_fingerprint,
COUNT(*) AS objects
FROM (
WITH fns(n) AS (VALUES ('announcement_series_recipients'), ('broadcast_announcement_to_series'), ('maalrise_record_funding'))
SELECT 'column' AS kind, table_schema||'.'||table_name||'.'||column_name AS name,
md5(data_type||coalesce(column_default,'')||is_nullable) AS def
FROM information_schema.columns WHERE table_schema IN ('public','auth')
AND NOT (table_schema = 'public' AND table_name = 'announcements' AND column_name = 'target_series')
UNION ALL SELECT 'constraint', conrelid::regclass::text||'.'||conname, md5(pg_get_constraintdef(oid))
FROM pg_constraint WHERE connamespace = 'public'::regnamespace
UNION ALL SELECT 'index', indexrelid::regclass::text, md5(pg_get_indexdef(indexrelid))
FROM pg_index i JOIN pg_class c ON c.oid = i.indrelid
WHERE c.relnamespace = 'public'::regnamespace
UNION ALL SELECT 'policy', tablename||'.'||policyname, md5(coalesce(qual,'')||coalesce(with_check,'')||cmd||array_to_string(roles,','))
FROM pg_policies WHERE schemaname = 'public'
UNION ALL SELECT 'trigger', tgrelid::regclass::text||'.'||tgname, md5(pg_get_triggerdef(oid))
FROM pg_trigger WHERE NOT tgisinternal
UNION ALL SELECT 'function', p.oid::regprocedure::text, md5(pg_get_functiondef(p.oid))
FROM pg_proc p WHERE p.pronamespace IN ('public'::regnamespace,'auth'::regnamespace)
AND p.proname NOT IN (SELECT n FROM fns) AND p.prokind = 'f'
UNION ALL SELECT 'rls', relname, relrowsecurity::text
FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'r'
UNION ALL SELECT 'grant', table_name||':'||grantee, string_agg(privilege_type, ',' ORDER BY privilege_type)
FROM information_schema.role_table_grants WHERE table_schema = 'public'
GROUP BY table_name, grantee
UNION ALL SELECT 'type', t.typname, md5(coalesce((SELECT string_agg(enumlabel, ',' ORDER BY enumsortorder)
FROM pg_enum WHERE enumtypid = t.oid), ''))
FROM pg_type t WHERE t.typnamespace = 'public'::regnamespace AND t.typtype = 'e'
) objects;

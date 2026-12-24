-- ============================================================
-- MaalGrow 067 — POST-APPLY VERIFICATION. READ ONLY.
-- Run Query 1 and Query 2 SEPARATELY. Every row in Query 1 true;
-- Query 2 equal to the 067 preflight's Query 2.
-- ============================================================

-- Query 1
WITH checks(check_name, ok) AS (VALUES
('Announcements can go to chosen series', to_regprocedure('public.broadcast_announcement_to_series(text,text,text[],text)') IS NOT NULL),
('Each announcement can record its series', EXISTS (SELECT 1 FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'announcements' AND column_name = 'target_series')),
('Only administrators can send one', EXISTS (SELECT 1 FROM pg_proc
WHERE oid = to_regprocedure('public.broadcast_announcement_to_series(text,text,text[],text)') AND prosrc LIKE '%super_admin%administrator%')),
('Only current investors receive it', EXISTS (SELECT 1 FROM pg_proc
WHERE oid = to_regprocedure('public.announcement_series_recipients(text[])') AND prosrc LIKE '%next_investment_id IS NULL%' AND prosrc LIKE '%withdrawn%')),
('The recipient list is not callable from the API', NOT has_function_privilege('public', 'announcement_series_recipients(text[])', 'EXECUTE')),
('MaalRise funding uses the Lagos day', EXISTS (SELECT 1 FROM pg_proc
WHERE proname = 'maalrise_record_funding' AND prosrc LIKE '%p_received_on > maalrise_today()%')),
('Existing announcements are unchanged', NOT EXISTS (SELECT 1 FROM announcements WHERE target_series IS NOT NULL
AND created_at < (SELECT MIN(created_at) FROM audit_logs WHERE action = 'maalgrow_067_applied')))
)
SELECT check_name, ok FROM checks
UNION ALL SELECT '>>> all_ok', NOT EXISTS (SELECT 1 FROM checks WHERE NOT ok);

-- Query 2 — must equal the 067 preflight's Query 2 exactly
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

#!/usr/bin/env bash
# Rehearses the MaalRise 051 migration end to end on a SCRATCH database,
# using the same check scripts that are run on the real database.
# Never point PGHOST/PGPORT at staging or production.
#
#   1. scratch DB from the stub + migrations 001–050
#   2. preflight         → ready_to_apply must be true; record fingerprint
#   3. apply 051         → post-apply checks all true; fingerprint unchanged
#   4. rollback          → preflight ready again; fingerprint unchanged;
#                          rollback refuses while MaalRise holds data
#   5. re-apply 051, then the same for 052 (Phase 4): preflight,
#      apply, post-apply, rollback, re-apply — fingerprints unchanged
#   6. MaalRise scenarios (051 and 052), engine↔SQL contract,
#      unfiltered-write check, and every existing MaalGrow scenario
#
# Usage: PGHOST=... PGPORT=... PGUSER=... supabase/tests/run_maalrise_tests.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
DB=maalrise_rehearsal
q() { psql -d "$DB" -v ON_ERROR_STOP=1 -At -F'|' "$@"; }

fingerprint_of() { # prints the fingerprint line from a check script's output
  q -f "$1" | grep -E '^[0-9a-f]{32}\|[0-9]+$'
}
summary_of() {     # prints the value of a '>>>' summary row
  q -f "$1" | grep -F ">>> $2" | cut -d'|' -f2
}

# 0. The six SQL Editor parts must be byte-for-byte the migration body
PARTS=supabase/checks/051_parts
for i in 1 2 3 4 5 6; do
  awk '/^-- >>> 051 BODY START/{f=1;next} /^-- <<< 051 BODY END/{f=0} f' "$PARTS/051_part_${i}_of_6.sql"
done | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/051_maalrise_core.sql | sed '1d') \
  || { echo "FAIL: 051 parts differ from the migration"; exit 1; }
echo "PASS: 051 parts 1–6 are identical to the migration body"
PARTS=supabase/checks/052_parts
for i in 1 2 3; do
  awk '/^-- >>> 052 BODY START/{f=1;next} /^-- <<< 052 BODY END/{f=0} f' "$PARTS/052_part_${i}_of_3.sql"
done | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/052_maalrise_distributions.sql) \
  || { echo "FAIL: 052 parts differ from the migration"; exit 1; }
echo "PASS: 052 parts 1–3 are identical to the migration body"
PARTS=supabase/checks/053_parts
for i in 1 2 3; do
  awk '/^-- >>> 053 BODY START/{f=1;next} /^-- <<< 053 BODY END/{f=0} f' "$PARTS/053_part_${i}_of_3.sql"
done | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/053_maalrise_capital_settlement.sql) \
  || { echo "FAIL: 053 parts differ from the migration"; exit 1; }
echo "PASS: 053 parts 1–3 are identical to the migration body"
PARTS=supabase/checks/054_parts
for i in 1 2; do
  awk '/^-- >>> 054 BODY START/{f=1;next} /^-- <<< 054 BODY END/{f=0} f' "$PARTS/054_part_${i}_of_2.sql"
done | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/054_maalrise_investor_portal.sql) \
  || { echo "FAIL: 054 parts differ from the migration"; exit 1; }
echo "PASS: 054 parts 1–2 are identical to the migration body"
awk '/^-- >>> 055 BODY START/{f=1;next} /^-- <<< 055 BODY END/{f=0} f' supabase/checks/055_parts/055_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/055_maalrise_go_live.sql) \
  || { echo "FAIL: the 055 part differs from the migration"; exit 1; }
echo "PASS: the 055 part is identical to the migration body"
awk '/^-- >>> 056 BODY START/{f=1;next} /^-- <<< 056 BODY END/{f=0} f' supabase/checks/056_parts/056_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/056_maalrise_super_admin_self_approval.sql) \
  || { echo "FAIL: the 056 part differs from the migration"; exit 1; }
echo "PASS: the 056 part is identical to the migration body"
awk '/^-- >>> 057 BODY START/{f=1;next} /^-- <<< 057 BODY END/{f=0} f' supabase/checks/057_parts/057_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/057_maalrise_cycle_emails.sql) \
  || { echo "FAIL: the 057 part differs from the migration"; exit 1; }
echo "PASS: the 057 part is identical to the migration body"
awk '/^-- >>> 058 BODY START/{f=1;next} /^-- <<< 058 BODY END/{f=0} f' supabase/checks/058_parts/058_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/058_maalrise_activation_warnings.sql) \
  || { echo "FAIL: the 058 part differs from the migration"; exit 1; }
echo "PASS: the 058 part is identical to the migration body"
awk '/^-- >>> 059 BODY START/{f=1;next} /^-- <<< 059 BODY END/{f=0} f' supabase/checks/059_parts/059_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/059_maalrise_view_as_investor.sql) \
  || { echo "FAIL: the 059 part differs from the migration"; exit 1; }
echo "PASS: the 059 part is identical to the migration body"
awk '/^-- >>> 060 BODY START/{f=1;next} /^-- <<< 060 BODY END/{f=0} f' supabase/checks/060_parts/060_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/060_maalrise_reopen_cycle.sql) \
  || { echo "FAIL: the 060 part differs from the migration"; exit 1; }
echo "PASS: the 060 part is identical to the migration body"
awk '/^-- >>> 061 BODY START/{f=1;next} /^-- <<< 061 BODY END/{f=0} f' supabase/checks/061_parts/061_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/061_maalrise_move_funding.sql) \
  || { echo "FAIL: the 061 part differs from the migration"; exit 1; }
echo "PASS: the 061 part is identical to the migration body"
awk '/^-- >>> 062 BODY START/{f=1;next} /^-- <<< 062 BODY END/{f=0} f' supabase/checks/062_parts/062_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/062_maalrise_held_payments_and_kyc.sql) \
  || { echo "FAIL: the 062 part differs from the migration"; exit 1; }
echo "PASS: the 062 part is identical to the migration body"
awk '/^-- >>> 063 BODY START/{f=1;next} /^-- <<< 063 BODY END/{f=0} f' supabase/checks/063_parts/063_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/063_maalrise_follow_maalgrow_edits.sql) \
  || { echo "FAIL: the 063 part differs from the migration"; exit 1; }
grep -q '^[[:space:]]' supabase/checks/063_parts/063_part_1_of_1.sql && { echo "FAIL: the 063 part has indented lines (phone paste)"; exit 1; }
echo "PASS: the 063 part is identical to the migration body and has no indentation"
awk '/^-- >>> 064 BODY START/{f=1;next} /^-- <<< 064 BODY END/{f=0} f' supabase/checks/064_parts/064_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/064_maalgrow_cycle_length.sql) \
  || { echo "FAIL: the 064 part differs from the migration"; exit 1; }
grep -q '^[[:space:]]' supabase/checks/064_parts/064_part_1_of_1.sql && { echo "FAIL: the 064 part has indented lines (phone paste)"; exit 1; }
echo "PASS: the 064 part is identical to the migration body and has no indentation"
awk '/^-- >>> 065 BODY START/{f=1;next} /^-- <<< 065 BODY END/{f=0} f' supabase/checks/065_parts/065_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/065_maalgrow_next_cycle_six_months.sql) \
  || { echo "FAIL: the 065 part differs from the migration"; exit 1; }
grep -q '^[[:space:]]' supabase/checks/065_parts/065_part_1_of_1.sql && { echo "FAIL: the 065 part has indented lines (phone paste)"; exit 1; }
echo "PASS: the 065 part is identical to the migration body and has no indentation"
awk '/^-- >>> 066 BODY START/{f=1;next} /^-- <<< 066 BODY END/{f=0} f' supabase/checks/066_parts/066_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/066_maalgrow_series_c_next_cycle.sql) \
  || { echo "FAIL: the 066 part differs from the migration"; exit 1; }
grep -q '^[[:space:]]' supabase/checks/066_parts/066_part_1_of_1.sql && { echo "FAIL: the 066 part has indented lines (phone paste)"; exit 1; }
echo "PASS: the 066 part is identical to the migration body and has no indentation"
awk '/^-- >>> 067 BODY START/{f=1;next} /^-- <<< 067 BODY END/{f=0} f' supabase/checks/067_parts/067_part_1_of_1.sql \
  | cmp -s - <(awk '/^BEGIN;$/{f=1;next} /^COMMIT;$/{f=0} f' supabase/migrations/067_announcements_to_series.sql) \
  || { echo "FAIL: the 067 part differs from the migration"; exit 1; }
grep -q '^[[:space:]]' supabase/checks/067_parts/067_part_1_of_1.sql && { echo "FAIL: the 067 part has indented lines (phone paste)"; exit 1; }
echo "PASS: the 067 part is identical to the migration body and has no indentation"

dropdb --if-exists "$DB"
createdb "$DB"
q -q -f supabase/tests/000_supabase_stub.sql
# As on Supabase: API roles that receive EXECUTE on every new function
# (so "REVOKE ... FROM PUBLIC" alone would not lock a helper away), and
# a storage schema with a buckets table.
q -q <<'SQL'
DO $$ BEGIN CREATE ROLE anon NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE authenticated NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO anon, authenticated;
CREATE SCHEMA IF NOT EXISTS storage;
CREATE TABLE IF NOT EXISTS storage.buckets (id TEXT PRIMARY KEY, name TEXT, public BOOLEAN);
SQL
for f in supabase/migrations/0*.sql; do
  [[ "$f" == *051_maalrise_core.sql || "$f" == *052_maalrise_distributions.sql || "$f" == *053_maalrise_capital_settlement.sql || "$f" == *054_maalrise_investor_portal.sql || "$f" == *055_maalrise_go_live.sql || "$f" == *056_maalrise_super_admin_self_approval.sql || "$f" == *057_maalrise_cycle_emails.sql || "$f" == *058_maalrise_activation_warnings.sql || "$f" == *059_maalrise_view_as_investor.sql || "$f" == *060_maalrise_reopen_cycle.sql || "$f" == *061_maalrise_move_funding.sql || "$f" == *062_maalrise_held_payments_and_kyc.sql || "$f" == *063_maalrise_follow_maalgrow_edits.sql || "$f" == *064_maalgrow_cycle_length.sql || "$f" == *065_maalgrow_next_cycle_six_months.sql || "$f" == *066_maalgrow_series_c_next_cycle.sql || "$f" == *067_announcements_to_series.sql ]] && continue
  q -q -f "$f" >/dev/null
done
echo "scratch database: stub + migrations 001–050"

# 2. preflight
[ "$(summary_of supabase/checks/maalrise_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: preflight not ready"; q -f supabase/checks/maalrise_preflight.sql; exit 1; }
FP0=$(fingerprint_of supabase/checks/maalrise_preflight.sql)
echo "PASS: preflight ready_to_apply; fingerprint ${FP0}"

# 3. apply + post-apply
q -q -f supabase/migrations/051_maalrise_core.sql
[ "$(summary_of supabase/checks/maalrise_postapply.sql all_ok)" = "t" ] || { echo "FAIL: post-apply checks"; q -f supabase/checks/maalrise_postapply.sql; exit 1; }
FP1=$(fingerprint_of supabase/checks/maalrise_postapply.sql)
[ "$FP0" = "$FP1" ] || { echo "FAIL: an existing object changed ($FP0 → $FP1)"; exit 1; }
echo "PASS: post-apply checks all true; existing-object fingerprint unchanged"
[ "$(summary_of supabase/checks/maalrise_preflight.sql ready_to_apply)" = "f" ] || { echo "FAIL: preflight should refuse a second apply"; exit 1; }
echo "PASS: preflight refuses to green-light a database that already has MaalRise"

# 4. rollback — refused while data exists, clean when empty
q -q -c "INSERT INTO maalrise_counterparties (name) VALUES ('Rollback guard probe')"
if q -q -f supabase/checks/maalrise_rollback.sql >/dev/null 2>&1; then echo "FAIL: rollback ran with data present"; exit 1; fi
q -q -c "DELETE FROM maalrise_counterparties WHERE name = 'Rollback guard probe'"
echo "PASS: rollback refuses while any MaalRise table holds data"
q -q -f supabase/checks/maalrise_rollback.sql
[ "$(summary_of supabase/checks/maalrise_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: preflight not ready after rollback"; exit 1; }
FP2=$(fingerprint_of supabase/checks/maalrise_preflight.sql)
[ "$FP0" = "$FP2" ] || { echo "FAIL: rollback left the schema different"; exit 1; }
echo "PASS: rollback removes MaalRise completely; schema back to the original fingerprint"

# 5. re-apply 051, then rehearse 052 the same way
q -q -f supabase/migrations/051_maalrise_core.sql
echo "re-applied 051"
[ "$(summary_of supabase/checks/maalrise_052_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 052 preflight not ready"; q -f supabase/checks/maalrise_052_preflight.sql; exit 1; }
G0=$(fingerprint_of supabase/checks/maalrise_052_preflight.sql)
echo "PASS: 052 preflight ready_to_apply; fingerprint ${G0}"
q -q -f supabase/migrations/052_maalrise_distributions.sql
[ "$(summary_of supabase/checks/maalrise_052_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 052 post-apply checks"; q -f supabase/checks/maalrise_052_postapply.sql; exit 1; }
G1=$(fingerprint_of supabase/checks/maalrise_052_postapply.sql)
[ "$G0" = "$G1" ] || { echo "FAIL: 052 changed an existing object ($G0 → $G1)"; exit 1; }
echo "PASS: 052 post-apply checks all true; MaalGrow + 051 fingerprint unchanged"
[ "$(summary_of supabase/checks/maalrise_052_preflight.sql ready_to_apply)" = "f" ] || { echo "FAIL: 052 preflight should refuse a second apply"; exit 1; }
if q -q -f supabase/migrations/052_maalrise_distributions.sql >/dev/null 2>&1; then echo "FAIL: 052 applied twice"; exit 1; fi
echo "PASS: 052 cannot be applied twice"
q -q -f supabase/checks/maalrise_052_rollback.sql
G2=$(fingerprint_of supabase/checks/maalrise_052_preflight.sql)
[ "$G0" = "$G2" ] || { echo "FAIL: 052 rollback left the schema different"; exit 1; }
echo "PASS: 052 rollback removes exactly 052; fingerprint back to the original"
# Re-apply through the three SQL Editor parts, exactly as they will be run
P52=supabase/checks/052_parts
if q -q -f $P52/052_part_2_of_3.sql >/dev/null 2>&1; then echo "FAIL: part 2 ran before part 1"; exit 1; fi
q -q -f $P52/052_part_1_of_3.sql >/dev/null
if q -q -f $P52/052_part_1_of_3.sql >/dev/null 2>&1; then echo "FAIL: part 1 ran twice"; exit 1; fi
if q -q -f $P52/052_part_3_of_3.sql >/dev/null 2>&1; then echo "FAIL: part 3 ran before part 2"; exit 1; fi
q -q -f $P52/052_part_2_of_3.sql >/dev/null
q -q -f $P52/052_part_3_of_3.sql >/dev/null
[ "$(summary_of supabase/checks/maalrise_052_postapply.sql all_ok)" = "t" ] || { echo "FAIL: post-apply after parts"; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_052_postapply.sql)" = "$G0" ] || { echo "FAIL: parts changed an existing object"; exit 1; }
echo "PASS: 052 applied in parts 1–3; out-of-order and repeat runs refused; post-apply true; fingerprint unchanged"

# 053 (Phase 5), rehearsed the same way
[ "$(summary_of supabase/checks/maalrise_053_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 053 preflight not ready"; q -f supabase/checks/maalrise_053_preflight.sql; exit 1; }
H0=$(fingerprint_of supabase/checks/maalrise_053_preflight.sql)
echo "PASS: 053 preflight ready_to_apply; fingerprint ${H0}"
# What 053 replaces or alters, so the rollback can be proved to restore it exactly.
touched53() {
  q -c "SELECT md5(string_agg(x, E'\n' ORDER BY x)) FROM (
          SELECT pg_get_functiondef(oid) AS x FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND proname IN
            ('maalrise_record_receipt','maalrise_receipt_guard','maalrise_sync_reminders','maalrise_approve_distribution','maalrise_reverse_line_payment')
          UNION ALL SELECT column_name || data_type || is_nullable || coalesce(column_default, '') FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = 'maalrise_receipts'
          UNION ALL SELECT conname || pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid = 'public.maalrise_receipts'::regclass
          UNION ALL SELECT pg_get_indexdef(indexrelid) FROM pg_index WHERE indrelid = 'public.maalrise_receipts'::regclass) s"
}
T0=$(touched53)
q -q -f supabase/migrations/053_maalrise_capital_settlement.sql
[ "$(summary_of supabase/checks/maalrise_053_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 053 post-apply checks"; q -f supabase/checks/maalrise_053_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_053_postapply.sql)" = "$H0" ] || { echo "FAIL: 053 changed an object it should not touch"; exit 1; }
echo "PASS: 053 post-apply checks all true; fingerprint of everything else unchanged"
[ "$(summary_of supabase/checks/maalrise_053_preflight.sql ready_to_apply)" = "f" ] || { echo "FAIL: 053 preflight should refuse a second apply"; exit 1; }
if q -q -f supabase/migrations/053_maalrise_capital_settlement.sql >/dev/null 2>&1; then echo "FAIL: 053 applied twice"; exit 1; fi
q -q -f supabase/checks/maalrise_053_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_053_preflight.sql)" = "$H0" ] || { echo "FAIL: 053 rollback left the schema different"; exit 1; }
[ "$(summary_of supabase/checks/maalrise_053_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 053 preflight not ready after rollback"; exit 1; }
[ "$(touched53)" = "$T0" ] || { echo "FAIL: 053 rollback did not restore the replaced 052 functions and table exactly"; exit 1; }
echo "PASS: 053 cannot be applied twice; rollback restores the five 052 functions and maalrise_receipts exactly"
P53=supabase/checks/053_parts
if q -q -f $P53/053_part_2_of_3.sql >/dev/null 2>&1; then echo "FAIL: 053 part 2 ran before part 1"; exit 1; fi
q -q -f $P53/053_part_1_of_3.sql >/dev/null
if q -q -f $P53/053_part_1_of_3.sql >/dev/null 2>&1; then echo "FAIL: 053 part 1 ran twice"; exit 1; fi
if q -q -f $P53/053_part_3_of_3.sql >/dev/null 2>&1; then echo "FAIL: 053 part 3 ran before part 2"; exit 1; fi
q -q -f $P53/053_part_2_of_3.sql >/dev/null
q -q -f $P53/053_part_3_of_3.sql >/dev/null
[ "$(summary_of supabase/checks/maalrise_053_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 053 post-apply after parts"; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_053_postapply.sql)" = "$H0" ] || { echo "FAIL: 053 parts changed an object they should not touch"; exit 1; }
echo "PASS: 053 applied in parts 1–3; out-of-order and repeat runs refused; post-apply true; fingerprint unchanged"

# 054 (Phase 6), rehearsed the same way
[ "$(summary_of supabase/checks/maalrise_054_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 054 preflight not ready"; q -f supabase/checks/maalrise_054_preflight.sql; exit 1; }
K0=$(fingerprint_of supabase/checks/maalrise_054_preflight.sql)
echo "PASS: 054 preflight ready_to_apply; fingerprint ${K0}"
# The five policies 054 drops, so the rollback can be proved to restore them exactly.
touched54() {
  q -c "SELECT md5(string_agg(tablename || policyname || coalesce(qual, '') || cmd || array_to_string(roles, ','), E'\n' ORDER BY policyname))
          FROM pg_policies WHERE schemaname = 'public' AND policyname LIKE 'Investor reads%'"
}
U0=$(touched54)
q -q -f supabase/migrations/054_maalrise_investor_portal.sql
[ "$(summary_of supabase/checks/maalrise_054_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 054 post-apply checks"; q -f supabase/checks/maalrise_054_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_054_postapply.sql)" = "$K0" ] || { echo "FAIL: 054 changed an object it should not touch"; exit 1; }
echo "PASS: 054 post-apply checks all true; fingerprint of everything else unchanged"
[ "$(summary_of supabase/checks/maalrise_054_preflight.sql ready_to_apply)" = "f" ] || { echo "FAIL: 054 preflight should refuse a second apply"; exit 1; }
if q -q -f supabase/migrations/054_maalrise_investor_portal.sql >/dev/null 2>&1; then echo "FAIL: 054 applied twice"; exit 1; fi
q -q -f supabase/checks/maalrise_054_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_054_preflight.sql)" = "$K0" ] || { echo "FAIL: 054 rollback left the schema different"; exit 1; }
[ "$(summary_of supabase/checks/maalrise_054_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 054 preflight not ready after rollback"; exit 1; }
[ "$(touched54)" = "$U0" ] || { echo "FAIL: 054 rollback did not restore the five investor read policies exactly"; exit 1; }
echo "PASS: 054 cannot be applied twice; rollback restores the five investor read policies exactly"
P54=supabase/checks/054_parts
if q -q -f $P54/054_part_2_of_2.sql >/dev/null 2>&1; then echo "FAIL: 054 part 2 ran before part 1"; exit 1; fi
q -q -f $P54/054_part_1_of_2.sql >/dev/null
if q -q -f $P54/054_part_1_of_2.sql >/dev/null 2>&1; then echo "FAIL: 054 part 1 ran twice"; exit 1; fi
q -q -f $P54/054_part_2_of_2.sql >/dev/null
if q -q -f $P54/054_part_2_of_2.sql >/dev/null 2>&1; then echo "FAIL: 054 part 2 ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_054_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 054 post-apply after parts"; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_054_postapply.sql)" = "$K0" ] || { echo "FAIL: 054 parts changed an object they should not touch"; exit 1; }
echo "PASS: 054 applied in parts 1–2; out-of-order and repeat runs refused; post-apply true; fingerprint unchanged"

# 055 (Phase 7), rehearsed the same way
[ "$(summary_of supabase/checks/maalrise_055_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 055 preflight not ready"; q -f supabase/checks/maalrise_055_preflight.sql; exit 1; }
M0=$(fingerprint_of supabase/checks/maalrise_055_preflight.sql)
echo "PASS: 055 preflight ready_to_apply; fingerprint ${M0}"
touched55() {
  q -c "SELECT md5(string_agg(x, E'\n' ORDER BY x)) FROM (
          SELECT pg_get_functiondef(oid) AS x FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND proname IN ('maalrise_review_bank_change', 'maalrise_my_access')
          UNION ALL SELECT column_name || data_type || is_nullable || coalesce(column_default, '') FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = 'maalrise_email_outbox'
          UNION ALL SELECT conname || pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid = 'public.maalrise_email_outbox'::regclass) s"
}
V0=$(touched55)
q -q -f supabase/migrations/055_maalrise_go_live.sql
[ "$(summary_of supabase/checks/maalrise_055_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 055 post-apply checks"; q -f supabase/checks/maalrise_055_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_055_postapply.sql)" = "$M0" ] || { echo "FAIL: 055 changed an object it should not touch"; exit 1; }
echo "PASS: 055 post-apply checks all true; fingerprint of everything else unchanged"
[ "$(summary_of supabase/checks/maalrise_055_preflight.sql ready_to_apply)" = "f" ] || { echo "FAIL: 055 preflight should refuse a second apply"; exit 1; }
if q -q -f supabase/migrations/055_maalrise_go_live.sql >/dev/null 2>&1; then echo "FAIL: 055 applied twice"; exit 1; fi
q -q -f supabase/checks/maalrise_055_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_055_preflight.sql)" = "$M0" ] || { echo "FAIL: 055 rollback left the schema different"; exit 1; }
[ "$(touched55)" = "$V0" ] || { echo "FAIL: 055 rollback did not restore the outbox and maalrise_review_bank_change exactly"; exit 1; }
echo "PASS: 055 cannot be applied twice; rollback restores the outbox and the two 054 functions exactly"
P55=supabase/checks/055_parts/055_part_1_of_1.sql
q -q -f $P55 >/dev/null
if q -q -f $P55 >/dev/null 2>&1; then echo "FAIL: the 055 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_055_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 055 post-apply after the part"; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_055_postapply.sql)" = "$M0" ] || { echo "FAIL: the 055 part changed an object it should not touch"; exit 1; }
echo "PASS: 055 applied as one SQL Editor part; repeat refused; post-apply true; fingerprint unchanged"

# 056 (super admin self-approval), rehearsed the same way
[ "$(summary_of supabase/checks/maalrise_056_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 056 preflight not ready"; q -f supabase/checks/maalrise_056_preflight.sql; exit 1; }
N0=$(fingerprint_of supabase/checks/maalrise_056_preflight.sql)
touched56() {
  q -c "SELECT md5(string_agg(x, E'\n' ORDER BY x)) FROM (
          SELECT pg_get_functiondef(oid) AS x FROM pg_proc WHERE pronamespace = 'public'::regnamespace
            AND proname IN ('maalrise_approve_terms', 'maalrise_confirm_funding')
          UNION ALL SELECT table_name || column_name || data_type || is_nullable || coalesce(column_default, '') FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name IN ('maalrise_cycle_terms', 'maalrise_investor_fundings')
          UNION ALL SELECT conname || pg_get_constraintdef(oid) FROM pg_constraint
            WHERE conrelid IN ('public.maalrise_cycle_terms'::regclass, 'public.maalrise_investor_fundings'::regclass)) s"
}
W0=$(touched56)
q -q -f supabase/migrations/056_maalrise_super_admin_self_approval.sql
[ "$(summary_of supabase/checks/maalrise_056_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 056 post-apply"; q -f supabase/checks/maalrise_056_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_056_postapply.sql)" = "$N0" ] || { echo "FAIL: 056 changed an object it should not touch"; exit 1; }
echo "PASS: 056 preflight ready; post-apply all true; fingerprint of everything else unchanged"
if q -q -f supabase/migrations/056_maalrise_super_admin_self_approval.sql >/dev/null 2>&1; then echo "FAIL: 056 applied twice"; exit 1; fi
q -q -f supabase/checks/maalrise_056_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_056_preflight.sql)" = "$N0" ] || { echo "FAIL: 056 rollback left the schema different"; exit 1; }
[ "$(touched56)" = "$W0" ] || { echo "FAIL: 056 rollback did not restore the 051 rule exactly"; exit 1; }
q -q -f supabase/checks/056_parts/056_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/056_parts/056_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 056 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_056_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_056_postapply.sql)" = "$N0" ] \
  || { echo "FAIL: 056 part"; exit 1; }
echo "PASS: 056 cannot be applied twice; rollback restores the 051 rule exactly; applied as one SQL Editor part"

# 057 (Cycle emails)
[ "$(summary_of supabase/checks/maalrise_057_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 057 preflight not ready"; exit 1; }
O0=$(fingerprint_of supabase/checks/maalrise_057_preflight.sql)
q -q -f supabase/migrations/057_maalrise_cycle_emails.sql
[ "$(summary_of supabase/checks/maalrise_057_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 057 post-apply"; q -f supabase/checks/maalrise_057_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_057_postapply.sql)" = "$O0" ] || { echo "FAIL: 057 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_057_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_057_preflight.sql)" = "$O0" ] && [ "$(summary_of supabase/checks/maalrise_057_preflight.sql ready_to_apply)" = "t" ] \
  || { echo "FAIL: 057 rollback"; exit 1; }
q -q -f supabase/checks/057_parts/057_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/057_parts/057_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 057 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_057_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_057_postapply.sql)" = "$O0" ] \
  || { echo "FAIL: 057 part"; exit 1; }
echo "PASS: 057 preflight, post-apply, fingerprint, rollback and one SQL Editor part (repeat refused)"

# 058 (KYC and bank confirmation become activation warnings)
[ "$(summary_of supabase/checks/maalrise_058_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 058 preflight not ready"; exit 1; }
P0=$(fingerprint_of supabase/checks/maalrise_058_preflight.sql)
touched58() { q -c "SELECT md5(string_agg(pg_get_functiondef(oid), E'\n' ORDER BY proname)) FROM pg_proc
                    WHERE pronamespace = 'public'::regnamespace AND proname IN ('maalrise_activation_checks', 'maalrise_activate_cycle')"; }
X0=$(touched58)
q -q -f supabase/migrations/058_maalrise_activation_warnings.sql
[ "$(summary_of supabase/checks/maalrise_058_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 058 post-apply"; q -f supabase/checks/maalrise_058_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_058_postapply.sql)" = "$P0" ] || { echo "FAIL: 058 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_058_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_058_preflight.sql)" = "$P0" ] && [ "$(touched58)" = "$X0" ] \
  && [ "$(summary_of supabase/checks/maalrise_058_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 058 rollback did not restore the 051 rule exactly"; exit 1; }
q -q -f supabase/checks/058_parts/058_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/058_parts/058_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 058 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_058_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_058_postapply.sql)" = "$P0" ] \
  || { echo "FAIL: 058 part"; exit 1; }
echo "PASS: 058 preflight, post-apply, fingerprint, rollback restores the 051 rule exactly, one SQL Editor part (repeat refused)"

# 059 (View as investor; the investor read functions take the investor as a parameter)
[ "$(summary_of supabase/checks/maalrise_059_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 059 preflight not ready"; exit 1; }
V0=$(fingerprint_of supabase/checks/maalrise_059_preflight.sql)
touched59() { q -c "SELECT md5(string_agg(proname || pg_get_functiondef(oid) || coalesce(proacl::TEXT, ''), E'\n' ORDER BY proname)) FROM pg_proc
                    WHERE pronamespace = 'public'::regnamespace AND proname IN ('maalrise_my_profile', 'maalrise_my_cycle', 'maalrise_my_cycles',
                      'maalrise_my_payments', 'maalrise_cycle_visible_to', 'maalrise_investor_profile_view', 'maalrise_investor_cycle_view',
                      'maalrise_investor_cycles_view', 'maalrise_investor_payments_view', 'maalrise_view_as_investor')"; }
Y0=$(touched59)
q -q -f supabase/migrations/059_maalrise_view_as_investor.sql
[ "$(summary_of supabase/checks/maalrise_059_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 059 post-apply"; q -f supabase/checks/maalrise_059_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_059_postapply.sql)" = "$V0" ] || { echo "FAIL: 059 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_059_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_059_preflight.sql)" = "$V0" ] && [ "$(touched59)" = "$Y0" ] \
  && [ "$(summary_of supabase/checks/maalrise_059_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 059 rollback did not restore 054 exactly"; exit 1; }
q -q -f supabase/checks/059_parts/059_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/059_parts/059_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 059 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_059_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_059_postapply.sql)" = "$V0" ] \
  || { echo "FAIL: 059 part"; exit 1; }
echo "PASS: 059 preflight, post-apply, fingerprint, rollback restores 054 exactly, one SQL Editor part (repeat refused)"

# 060 (reopen an activated Cycle for correction)
[ "$(summary_of supabase/checks/maalrise_060_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 060 preflight not ready"; exit 1; }
Z0=$(fingerprint_of supabase/checks/maalrise_060_preflight.sql)
q -q -f supabase/migrations/060_maalrise_reopen_cycle.sql
[ "$(summary_of supabase/checks/maalrise_060_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 060 post-apply"; q -f supabase/checks/maalrise_060_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_060_postapply.sql)" = "$Z0" ] || { echo "FAIL: 060 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_060_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_060_preflight.sql)" = "$Z0" ] && [ "$(summary_of supabase/checks/maalrise_060_preflight.sql ready_to_apply)" = "t" ] \
  || { echo "FAIL: 060 rollback"; exit 1; }
q -q -f supabase/checks/060_parts/060_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/060_parts/060_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 060 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_060_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_060_postapply.sql)" = "$Z0" ] \
  || { echo "FAIL: 060 part"; exit 1; }
echo "PASS: 060 preflight, post-apply, fingerprint, rollback and one SQL Editor part (repeat refused)"

# 061 (move funding credited to the wrong investor)
[ "$(summary_of supabase/checks/maalrise_061_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 061 preflight not ready"; exit 1; }
M0=$(fingerprint_of supabase/checks/maalrise_061_preflight.sql)
q -q -f supabase/migrations/061_maalrise_move_funding.sql
[ "$(summary_of supabase/checks/maalrise_061_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 061 post-apply"; q -f supabase/checks/maalrise_061_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_061_postapply.sql)" = "$M0" ] || { echo "FAIL: 061 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_061_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_061_preflight.sql)" = "$M0" ] && [ "$(summary_of supabase/checks/maalrise_061_preflight.sql ready_to_apply)" = "t" ] \
  || { echo "FAIL: 061 rollback"; exit 1; }
q -q -f supabase/checks/061_parts/061_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/061_parts/061_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 061 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_061_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_061_postapply.sql)" = "$M0" ] \
  || { echo "FAIL: 061 part"; exit 1; }
echo "PASS: 061 preflight, post-apply, fingerprint, rollback and one SQL Editor part (repeat refused)"

# 062 (held payments; MaalGrow KYC reaches MaalRise at once)
[ "$(summary_of supabase/checks/maalrise_062_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 062 preflight not ready"; q -f supabase/checks/maalrise_062_preflight.sql; exit 1; }
H0=$(fingerprint_of supabase/checks/maalrise_062_preflight.sql)
touched62() { q -c "SELECT md5(string_agg(x, E'\n' ORDER BY x)) FROM (
    SELECT proname || pg_get_functiondef(oid) || coalesce(proacl::TEXT, '') AS x FROM pg_proc
     WHERE pronamespace = 'public'::regnamespace AND proname IN ('maalrise_approve_distribution', 'maalrise_approve_capital_settlement',
       'maalrise_lines_guard', 'maalrise_capital_payments_guard', 'maalrise_sync_from_maalgrow', 'maalrise_investor_cycle_view',
       'maalrise_apply_maalgrow_kyc', 'maalrise_release_held_payments', 'maalrise_kyc_from_maalgrow_trg', 'maalrise_kyc_on_add_trg',
       'maalrise_release_on_bank_trg')
    UNION ALL SELECT conname || pg_get_constraintdef(oid) FROM pg_constraint
     WHERE conrelid IN ('public.maalrise_distribution_lines'::regclass, 'public.maalrise_capital_payments'::regclass)
    UNION ALL SELECT tgname || pg_get_triggerdef(oid) FROM pg_trigger
     WHERE NOT tgisinternal AND tgrelid IN ('public.investors'::regclass, 'public.maalrise_investors'::regclass)) s"; }
T0=$(touched62)
q -q -f supabase/migrations/062_maalrise_held_payments_and_kyc.sql
[ "$(summary_of supabase/checks/maalrise_062_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 062 post-apply"; q -f supabase/checks/maalrise_062_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_062_postapply.sql)" = "$H0" ] || { echo "FAIL: 062 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_062_rollback.sql
[ "$(fingerprint_of supabase/checks/maalrise_062_preflight.sql)" = "$H0" ] && [ "$(touched62)" = "$T0" ] \
  && [ "$(summary_of supabase/checks/maalrise_062_preflight.sql ready_to_apply)" = "t" ] || { echo "FAIL: 062 rollback did not restore everything exactly"; exit 1; }
q -q -f supabase/checks/062_parts/062_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/062_parts/062_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 062 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_062_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_062_postapply.sql)" = "$H0" ] \
  || { echo "FAIL: 062 part"; exit 1; }
echo "PASS: 062 preflight, post-apply, fingerprint, rollback restores 052/053/055/059 exactly, one SQL Editor part (repeat refused)"

# 063 (MaalRise follows the investor Edit page)
[ "$(summary_of supabase/checks/maalrise_063_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 063 preflight not ready"; q -f supabase/checks/maalrise_063_preflight.sql; exit 1; }
I0=$(fingerprint_of supabase/checks/maalrise_063_preflight.sql)
touched63() { q -c "SELECT md5(coalesce(string_agg(x, E'\n' ORDER BY x), '')) FROM (
    SELECT proname || pg_get_functiondef(oid) || coalesce(proacl::TEXT, '') AS x FROM pg_proc
     WHERE pronamespace = 'public'::regnamespace AND proname IN ('maalrise_email_from_login_trg', 'maalrise_contact_from_maalgrow_trg', 'maalrise_bank_from_maalgrow_edit')
    UNION ALL SELECT tgname || pg_get_triggerdef(oid) FROM pg_trigger
     WHERE NOT tgisinternal AND tgrelid IN ('public.investors'::regclass, 'public.profiles'::regclass, 'public.maalrise_investors'::regclass)) s"; }
U0=$(touched63)
q -q -f supabase/migrations/063_maalrise_follow_maalgrow_edits.sql
[ "$(summary_of supabase/checks/maalrise_063_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 063 post-apply"; q -f supabase/checks/maalrise_063_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalrise_063_postapply.sql)" = "$I0" ] || { echo "FAIL: 063 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalrise_063_rollback.sql >/dev/null
[ "$(fingerprint_of supabase/checks/maalrise_063_preflight.sql)" = "$I0" ] && [ "$(touched63)" = "$U0" ] \
  && [ "$(summary_of supabase/checks/maalrise_063_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 063 rollback did not restore everything exactly"; exit 1; }
q -q -f supabase/checks/063_parts/063_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/063_parts/063_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 063 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalrise_063_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalrise_063_postapply.sql)" = "$I0" ] \
  || { echo "FAIL: 063 part"; exit 1; }
echo "PASS: 063 preflight, post-apply, fingerprint, rollback removes everything it added, one SQL Editor part (repeat refused)"

# 064 (MaalGrow cycles: the length is a setting, now 6 months)
[ "$(summary_of supabase/checks/maalgrow_064_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 064 preflight not ready"; q -f supabase/checks/maalgrow_064_preflight.sql; exit 1; }
J0=$(fingerprint_of supabase/checks/maalgrow_064_preflight.sql)
touched64() { q -c "SELECT md5(coalesce(string_agg(x, E'\n' ORDER BY x), '')) FROM (
    SELECT proname || pg_get_functiondef(oid) || coalesce(proacl::TEXT, '') AS x FROM pg_proc
     WHERE pronamespace = 'public'::regnamespace AND proname IN ('create_next_cycle', 'mudarabah_get_ledger', 'maalgrow_cycle_end',
       'maalgrow_cycle_months_default_trg', 'mudarabah_month_within_cycle_trg')
    UNION ALL SELECT conname || pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid IN ('public.mudarabah_months'::regclass, 'public.series'::regclass, 'public.cycles'::regclass)
    UNION ALL SELECT table_name || '.' || column_name || data_type || coalesce(column_default, '') || is_nullable FROM information_schema.columns
     WHERE table_schema = 'public' AND table_name IN ('series', 'cycles')
    UNION ALL SELECT tgname || pg_get_triggerdef(oid) FROM pg_trigger
     WHERE NOT tgisinternal AND tgrelid IN ('public.cycles'::regclass, 'public.mudarabah_months'::regclass)
    UNION ALL SELECT id::TEXT || end_date::TEXT || cycle_label FROM cycles) s"; }
V0=$(touched64)
q -q -f supabase/migrations/064_maalgrow_cycle_length.sql
[ "$(summary_of supabase/checks/maalgrow_064_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 064 post-apply"; q -f supabase/checks/maalgrow_064_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalgrow_064_postapply.sql)" = "$J0" ] || { echo "FAIL: 064 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalgrow_064_rollback.sql >/dev/null
[ "$(fingerprint_of supabase/checks/maalgrow_064_preflight.sql)" = "$J0" ] && [ "$(touched64)" = "$V0" ] \
  && [ "$(summary_of supabase/checks/maalgrow_064_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 064 rollback did not restore everything exactly"; exit 1; }
q -q -f supabase/checks/064_parts/064_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/064_parts/064_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 064 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalgrow_064_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalgrow_064_postapply.sql)" = "$J0" ] \
  || { echo "FAIL: 064 part"; exit 1; }
echo "PASS: 064 preflight, post-apply, fingerprint, rollback restores 049/033 exactly, one SQL Editor part (repeat refused)"

# 065 (the next cycle a rollover goes into is 6 months; finished rollovers stop showing) — data only
[ "$(summary_of supabase/checks/maalgrow_065_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 065 preflight not ready"; exit 1; }
K0=$(fingerprint_of supabase/checks/maalgrow_065_preflight.sql)
data65() { q -c "SELECT md5(coalesce(string_agg(id::TEXT || end_date::TEXT || cycle_months::TEXT || cycle_label || coalesce(rollover_processed_at::TEXT, '-'), '|' ORDER BY id), ''))
  || md5(coalesce((SELECT string_agg(id::TEXT || maturity_date::TEXT, '|' ORDER BY id) FROM investments), '')) FROM cycles"; }
W0=$(data65)
q -q -f supabase/migrations/065_maalgrow_next_cycle_six_months.sql
[ "$(summary_of supabase/checks/maalgrow_065_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 065 post-apply"; q -f supabase/checks/maalgrow_065_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalgrow_065_postapply.sql)" = "$K0" ] || { echo "FAIL: 065 changed the schema"; exit 1; }
q -q -f supabase/checks/maalgrow_065_rollback.sql >/dev/null
[ "$(data65)" = "$W0" ] && [ "$(summary_of supabase/checks/maalgrow_065_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 065 rollback did not restore the data"; exit 1; }
q -q -f supabase/checks/065_parts/065_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/065_parts/065_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 065 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalgrow_065_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 065 part"; exit 1; }
echo "PASS: 065 preflight, post-apply, schema unchanged, rollback restores the data, one SQL Editor part (repeat refused)"

# 066 (the empty extra cycle goes; the real next cycle runs 6 months) — data only
[ "$(summary_of supabase/checks/maalgrow_066_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 066 preflight not ready"; exit 1; }
L0=$(fingerprint_of supabase/checks/maalgrow_066_preflight.sql)
X0=$(data65)
q -q -f supabase/migrations/066_maalgrow_series_c_next_cycle.sql
[ "$(summary_of supabase/checks/maalgrow_066_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 066 post-apply"; q -f supabase/checks/maalgrow_066_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalgrow_066_postapply.sql)" = "$L0" ] || { echo "FAIL: 066 changed the schema"; exit 1; }
q -q -f supabase/checks/maalgrow_066_rollback.sql >/dev/null
[ "$(data65)" = "$X0" ] && [ "$(summary_of supabase/checks/maalgrow_066_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 066 rollback did not restore the data"; exit 1; }
q -q -f supabase/checks/066_parts/066_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/066_parts/066_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 066 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalgrow_066_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 066 part"; exit 1; }
echo "PASS: 066 preflight, post-apply, schema unchanged, rollback restores the data, one SQL Editor part (repeat refused)"

# 067 (announcements to the investors of chosen series)
[ "$(summary_of supabase/checks/maalgrow_067_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 067 preflight not ready"; q -f supabase/checks/maalgrow_067_preflight.sql; exit 1; }
N0=$(fingerprint_of supabase/checks/maalgrow_067_preflight.sql)
touched67() { q -c "SELECT md5(coalesce(string_agg(x, E'\n' ORDER BY x), '')) FROM (
    SELECT proname || pg_get_functiondef(oid) || coalesce(proacl::TEXT, '') AS x FROM pg_proc
     WHERE pronamespace = 'public'::regnamespace AND proname IN ('announcement_series_recipients', 'broadcast_announcement_to_series', 'maalrise_record_funding')
    UNION ALL SELECT column_name || data_type FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'announcements') s"; }
Y0=$(touched67)
q -q -f supabase/migrations/067_announcements_to_series.sql
[ "$(summary_of supabase/checks/maalgrow_067_postapply.sql all_ok)" = "t" ] || { echo "FAIL: 067 post-apply"; q -f supabase/checks/maalgrow_067_postapply.sql; exit 1; }
[ "$(fingerprint_of supabase/checks/maalgrow_067_postapply.sql)" = "$N0" ] || { echo "FAIL: 067 changed an object it should not touch"; exit 1; }
q -q -f supabase/checks/maalgrow_067_rollback.sql >/dev/null
[ "$(fingerprint_of supabase/checks/maalgrow_067_preflight.sql)" = "$N0" ] && [ "$(touched67)" = "$Y0" ] \
  && [ "$(summary_of supabase/checks/maalgrow_067_preflight.sql ready_to_apply)" = "true" ] || { echo "FAIL: 067 rollback did not restore everything exactly"; exit 1; }
q -q -f supabase/checks/067_parts/067_part_1_of_1.sql >/dev/null
if q -q -f supabase/checks/067_parts/067_part_1_of_1.sql >/dev/null 2>&1; then echo "FAIL: the 067 part ran twice"; exit 1; fi
[ "$(summary_of supabase/checks/maalgrow_067_postapply.sql all_ok)" = "t" ] && [ "$(fingerprint_of supabase/checks/maalgrow_067_postapply.sql)" = "$N0" ] \
  || { echo "FAIL: 067 part"; exit 1; }
echo "PASS: 067 preflight, post-apply, fingerprint, rollback removes everything it added, one SQL Editor part (repeat refused)"

# 6. scenarios
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_core_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_distribution_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_capital_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_portal_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_golive_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_selfapproval_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_cycle_emails_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_view_as_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_reopen_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_move_funding_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_held_payments_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalrise_follow_edits_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) R[0-9]+b?:.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalgrow_cycle_length_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) L[0-9]+.*|ERROR:.*"
psql -d "$DB" -v ON_ERROR_STOP=1 -f supabase/tests/maalgrow_announce_series_scenarios.sql 2>&1 | grep -oE "(PASS|FAIL) S[0-9]+.*|ERROR:.*"
npx tsx scripts/test-maalrise-sql-contract.ts "$DB" | grep -E "PASS|FAIL"
npx tsx scripts/check-unfiltered-writes.ts "$DB"

# The existing MaalGrow scenarios encode 3-month cycles: run them with every
# series at 3 months, which proves 064 changes nothing at 3 months.
q -qc "UPDATE series SET cycle_months = 3"
psql -d postgres -qc "ALTER DATABASE $DB WITH is_template true"
n=0
for t in supabase/tests/*_scenarios.sql; do
  [[ "$t" == *maalrise* ]] && continue
  s=$(basename "$t" .sql)
  dropdb --if-exists "mr_$s"; createdb -T "$DB" "mr_$s"
  psql -d "mr_$s" -v ON_ERROR_STOP=1 -q -f "$t" >/dev/null 2>&1 || { echo "FAIL: MaalGrow $s with 051–067 applied (series at 3 months)"; exit 1; }
  dropdb "mr_$s"; n=$((n + 1))
done
psql -d postgres -qc "ALTER DATABASE $DB WITH is_template false"
echo "PASS: all $n existing MaalGrow scenarios pass with 051–067 applied (series at 3 months)"

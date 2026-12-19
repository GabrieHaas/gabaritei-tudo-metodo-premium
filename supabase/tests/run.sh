#!/bin/bash
# Roda os testes num Postgres local temporário. Uso: bash supabase/tests/run.sh
set -e; D=$(mktemp -d); chown postgres "$D" 2>/dev/null || true
PGBIN=$(ls -d /usr/lib/postgresql/*/bin | tail -1)
trap "su postgres -c \"$PGBIN/pg_ctl -D $D/db stop -m fast\" >/dev/null 2>&1" EXIT
su postgres -c "$PGBIN/initdb -D $D/db -A trust >/dev/null && $PGBIN/pg_ctl -D $D/db -o '-p 5499 -k /tmp' -l $D/log -w start >/dev/null"
P="psql -h /tmp -p 5499 -U postgres -v ON_ERROR_STOP=1 -q"; $P -c "create database t" ; P="$P -d t"
for f in supabase/tests/00_stub_supabase.sql supabase/banco-completo.sql supabase/tests/rls.test.sql; do echo "== $f"; $P -f $f; done

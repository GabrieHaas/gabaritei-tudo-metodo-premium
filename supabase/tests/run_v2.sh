#!/bin/bash
# Uso: bash supabase/tests/run_v2.sh  (banco local simulando o Supabase NOVO, sem permissões automáticas)
set -e; D=$(mktemp -d); chown postgres "$D"; PGBIN=$(ls -d /usr/lib/postgresql/*/bin | tail -1)
trap "su postgres -c \"$PGBIN/pg_ctl -D $D/db stop -m fast\" >/dev/null 2>&1" EXIT
su postgres -c "$PGBIN/initdb -D $D/db -A trust >/dev/null && $PGBIN/pg_ctl -D $D/db -o '-p 5499 -k /tmp' -l $D/log -w start >/dev/null"
P="psql -h /tmp -p 5499 -U postgres -q"; $P -c "create database t"; P="$P -d t -v ON_ERROR_STOP=1"
for f in "$@"; do echo "== $f"; $P -f $f 2>&1 | grep -v "^ *$\|^-*$\|row)\|t_as\|t_cnt\|^------" || true; [ ${PIPESTATUS[0]} -eq 0 ] || { echo "FALHOU em $f"; break; }; done

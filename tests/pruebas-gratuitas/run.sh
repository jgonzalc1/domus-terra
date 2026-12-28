#!/usr/bin/env bash
# PostgreSQL temporal + réplica del esquema de producción + pruebas de la prueba gratuita de 30 días.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bin="$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1)"
data="$(mktemp -d)"; sock="$(mktemp -d)"; chmod 777 "$sock"
run(){ if [ "$(id -u)" = 0 ]; then chown -R postgres "$data"; su postgres -c "$*"; else bash -c "$*"; fi; }
cleanup(){ run "'$bin/pg_ctl' -D '$data' -m immediate stop" >/dev/null 2>&1 || true; rm -rf "$data" "$sock"; }
trap cleanup EXIT
run "'$bin/initdb' -D '$data' -A trust -U postgres" >/dev/null
run "'$bin/pg_ctl' -D '$data' -o \"-k '$sock' -c listen_addresses=''\" -w start" >/dev/null
bash "$here/replica.sh" "$sock"
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -f "$here/pruebas.sql" postgres

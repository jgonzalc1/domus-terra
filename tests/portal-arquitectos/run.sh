#!/usr/bin/env bash
# Levanta un PostgreSQL temporal, crea el esquema mínimo de producción, aplica la migración y ejecuta las pruebas.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/../.." && pwd)"
bin="$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1)"
data="$(mktemp -d)"; sock="$(mktemp -d)"; chmod 777 "$sock"
run(){ if [ "$(id -u)" = 0 ]; then chown -R postgres "$data"; su postgres -c "$*"; else bash -c "$*"; fi; }
cleanup(){ run "'$bin/pg_ctl' -D '$data' -m immediate stop" >/dev/null 2>&1 || true; rm -rf "$data" "$sock"; }
trap cleanup EXIT
run "'$bin/initdb' -D '$data' -A trust -U postgres" >/dev/null
run "'$bin/pg_ctl' -D '$data' -o \"-k '$sock' -c listen_addresses=''\" -w start" >/dev/null
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -f "$here/stub.sql" postgres
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -v migracion="$root/supabase/migrations/20261215035609_portal_arquitectos_acceso.sql" -f "$here/pruebas.sql" postgres
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -v migracion2="$root/supabase/migrations/20261215041454_portal_avance_bitacora.sql" -f "$here/pruebas-avance.sql" postgres
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -v migracion3="$root/supabase/migrations/20261215043136_portal_reportes_automaticos.sql" -f "$here/pruebas-automaticos.sql" postgres
psql -h "$sock" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -v migracion4="$root/supabase/migrations/20261218214934_portal_sin_doble_factor.sql" -f "$here/pruebas-sin-doble-factor.sql" postgres

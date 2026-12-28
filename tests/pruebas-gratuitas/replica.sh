#!/usr/bin/env bash
# Reconstruye en un PostgreSQL ya iniciado ($1 = socket) el esquema de producción a partir de las migraciones del repositorio.
# Sin datos reales: usuarios, empresas y documentos legales de las pruebas son ficticios.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; m="$(cd "$here/../../supabase/migrations" && pwd)"; tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
P(){ psql -h "$1" -U postgres -v ON_ERROR_STOP=1 -q -o /dev/null -f "$2" postgres 2>&1 | { grep -v NOTICE || true; }; }
P "$1" "$here/stub.sql"
for v in 20261204002846 20261204002947 20261204032619 20261204141937 20261204150440 20261204163040 20261205201623; do P "$1" "$m"/$v*.sql; done
P "$1" "$here/corte.sql"
for f in "$m"/*.sql; do b="$(basename "$f")"
 [[ "$b" > "20261205212255" ]] || continue
 # Solo afectan tablas históricas y empresas concretas de producción.
 case "$b" in 20261211212035*|20261212161812*) continue;; esac
 # pg_cron no existe en el PostgreSQL de pruebas; stub.sql simula cron.schedule.
 sed 's/create extension if not exists pg_cron;//' "$f" > "$tmp"; P "$1" "$tmp"
done

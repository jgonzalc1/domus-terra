#!/bin/bash
# Instalador interactivo para el Mac del propietario. No usar sudo.
set -euo pipefail
umask 077
die(){ printf '%s\n' "$*" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || die "Este instalador requiere macOS."
[ "$(id -u)" != 0 ] || die "Ejecute como su usuario habitual, sin sudo."
[ -t 0 ] && [ -t 1 ] || die "Abra Terminal en su Mac; no use una ejecución sin interacción."
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
NODE="$(command -v node || true)"
[ -x "$NODE" ] || die "Instale Node.js antes de continuar."
# Homebrew libpq puede ser keg-only.
for d in /opt/homebrew/opt/libpq/bin /usr/local/opt/libpq/bin; do
  [ ! -d "$d" ] || PATH="$d:$PATH"
done
export PATH
PGDUMP="$(command -v pg_dump || true)"
PGRESTORE="$(command -v pg_restore || true)"
PSQL="$(command -v psql || true)"
[ -x "$PGDUMP" ] && [ -x "$PGRESTORE" ] && [ -x "$PSQL" ] || die "Instale el cliente PostgreSQL (por ejemplo, brew install libpq)."
export PATH="$(dirname "$PGDUMP"):$(dirname "$PGRESTORE"):$(dirname "$PSQL"):$(dirname "$NODE"):/usr/bin:/bin:/usr/sbin:/sbin"
BASE="$HOME/Library/Application Support/Domus Terra ERP/backup"
PRIVATE="$BASE/private"
PROG="$BASE/program/scripts"
LABEL="com.domusterra.erp.backup"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
[ ! -e "$BASE" ] && [ ! -e "$PLIST" ] || die "Ya hay una configuración o intento anterior. No la sobrescribiremos. Revise $BASE y $PLIST."
printf '\nDomus Terra ERP | Copia de seguridad diaria\n'
printf 'Elija una carpeta privada existente, preferentemente un disco externo o NAS.\n'
read -r -p 'Ruta absoluta de la carpeta (sin comillas): ' DEST
[ -d "$DEST" ] && [ -w "$DEST" ] || die "La carpeta no existe o no permite escritura."
DEST="$(cd "$DEST" && pwd -P)"
case "$DEST/" in "$ROOT/"*|"$BASE/"*) die "El destino no puede estar dentro del repositorio ni de la configuración.";; esac
printf '\nAbra Supabase > Connect > Session pooler y use View parameters. No pegue la URL completa.\n'
read -r -p 'Host del Session pooler (*.pooler.supabase.com): ' PGHOST
[[ "$PGHOST" =~ ^[a-zA-Z0-9.-]+\.pooler\.supabase\.com$ ]] || die "Host inválido."
read -r -p 'Usuario PostgreSQL [postgres.fzbevtsxdqzskqfqanyi]: ' PGUSER
PGUSER=${PGUSER:-postgres.fzbevtsxdqzskqfqanyi}
[ "$PGUSER" = postgres.fzbevtsxdqzskqfqanyi ] || die "El usuario no corresponde al proyecto de Domus Terra."
printf 'Se utilizará la base postgres y puerto 5432 (pooler de sesión).\n'
printf 'Descargue el certificado oficial en Supabase > Database > Settings > SSL Configuration.\n'
read -r -p 'Ruta absoluta del certificado (sin comillas): ' CA
[ -f "$CA" ] && [ -r "$CA" ] || die "Certificado no encontrado."
read -r -p 'Hora local diaria [19, formato 0-23]: ' HOUR
HOUR=${HOUR:-19}
[[ "$HOUR" =~ ^[0-9]{1,2}$ ]] && [ "$((10#$HOUR))" -le 23 ] || die "Hora inválida."
HOUR=$((10#$HOUR))
printf 'No se mostrará la contraseña mientras la escribe. No es la del ERP.\n'
read -r -s -p 'Contraseña de PostgreSQL del proyecto: ' DBPASS; printf '\n'
[ -n "$DBPASS" ] || die "Contraseña vacía."
read -r -s -p 'Nueva frase de cifrado (mínimo 16 caracteres): ' PHRASE; printf '\n'
[ "${#PHRASE}" -ge 16 ] || die "Frase demasiado corta."
read -r -s -p 'Confirme la frase de cifrado: ' REPEAT; printf '\n'
[ "$PHRASE" = "$REPEAT" ] || die "Las frases no coinciden."
trap 'unset DBPASS PHRASE REPEAT' EXIT
mkdir -m 700 -p "$PRIVATE" "$PROG" "$BASE/logs" "$HOME/Library/LaunchAgents"
chmod 700 "$BASE" "$PRIVATE"
cp "$ROOT/scripts/respaldo-postgres.mjs" "$PROG/"
cp "$CA" "$PRIVATE/ca.crt"
chmod 600 "$PRIVATE/ca.crt"
printf '[domus_terra]\nhost=%s\nport=5432\ndbname=postgres\nuser=%s\nsslmode=verify-full\n' "$PGHOST" "$PGUSER" > "$PRIVATE/pg_service.conf"
# libpq .pgpass: representar barras invertidas y dos puntos.
DBPASS="${DBPASS//\\/\\\\}"
DBPASS="${DBPASS//:/\\:}"
printf '%s:5432:postgres:%s:%s\n' "$PGHOST" "$PGUSER" "$DBPASS" > "$PRIVATE/pgpass"
printf '%s' "$PHRASE" > "$PRIVATE/passphrase"
unset DBPASS PHRASE REPEAT
chmod 600 "$PRIVATE/pg_service.conf" "$PRIVATE/pgpass" "$PRIVATE/passphrase"
export PGSERVICE=domus_terra
export PGSERVICEFILE="$PRIVATE/pg_service.conf" PGPASSFILE="$PRIVATE/pgpass"
export PGSSLROOTCERT="$PRIVATE/ca.crt" PGSSLMODE=verify-full PGCONNECT_TIMEOUT=20
export DT_BACKUP_PASSPHRASE_FILE="$PRIVATE/passphrase"
unset PGPASSWORD PGHOST PGPORT PGDATABASE PGUSER PGOPTIONS PGSYSCONFDIR || true
printf '\nProbando conexión TLS y versión del servidor...\n'
if ! "$PSQL" -w -X -At -d "service=domus_terra sslmode=verify-full" -c 'SHOW server_version_num' >/dev/null 2>&1; then
  die "No se pudo conectar con TLS verificado. No se instaló la tarea. Revise la configuración privada en $PRIVATE."
fi
printf 'Generando y verificando la primera copia...\n'
if ! "$NODE" "$PROG/respaldo-postgres.mjs" backup "$DEST"; then
  die "No se registró la tarea. Revise la configuración privada en $PRIVATE."
fi
# Plist contiene rutas y parámetros no secretos, nunca contraseñas.
"$NODE" "$ROOT/scripts/generar-launchagent.mjs" "$PLIST" "$NODE" "$PROG/respaldo-postgres.mjs" "$DEST" "$PRIVATE" "$BASE/logs" "$PATH" "$HOUR"
/usr/bin/plutil -lint "$PLIST" >/dev/null
/bin/launchctl bootstrap "gui/$(id -u)" "$PLIST" || die "Se generó la copia pero no se pudo activar launchd. Revise $PLIST."
/bin/launchctl print "gui/$(id -u)/$LABEL" >/dev/null || die "No se pudo comprobar el registro de la tarea."
printf '\nOK: copia inicial cifrada comprobada y tarea diaria registrada a las %02d:00, hora local.\n' "$HOUR"
printf 'Destino: %s\nRegistros: %s/logs\n' "$DEST" "$BASE"
printf 'Mantenga la sesión de macOS iniciada y el equipo/destino disponibles. Guarde la frase de cifrado en un gestor seguro independiente.\n'

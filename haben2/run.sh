#!/bin/sh
# Startet PostgreSQL und Haben im Add-on-Container. Alles Dauerhafte liegt in /data (im HA-Backup enthalten).
set -eu

DATA=/data
PGDATA=$DATA/postgres
GEHEIM=$DATA/geheim.env
OPTIONS=$DATA/options.json

zufall_hex() { od -An -tx1 -N24 /dev/urandom | tr -d ' \n'; }
zufall_b64() { head -c 32 /dev/urandom | base64 | tr -d '\n'; }

URL=$(jq -r '.url' "$OPTIONS")

# Passwörter und Schlüssel einmalig erzeugen. Nur root kann die Datei lesen.
if [ ! -s "$GEHEIM" ]; then
  umask 077
  {
    echo "DB_PASSWORD=$(zufall_hex)"
    echo "APP_DB_PASSWORD=$(zufall_hex)"
    echo "AUTH_SECRET=$(zufall_b64)"
    echo "ENCRYPTION_KEY=$(zufall_b64)"
  } > "$GEHEIM.neu"
  mv "$GEHEIM.neu" "$GEHEIM"
  umask 022
  echo "Neue Schlüssel in $GEHEIM erzeugt. ENCRYPTION_KEY zusätzlich im Passwortmanager sichern."
fi
. "$GEHEIM"

mkdir -p "$DATA/belege" "$DATA/eric" "$DATA/eric-log"
# Ohne -R: root soll keinen Symlinks folgen, die die App in diesen Ordnern anlegen könnte
chown bun:bun "$DATA/belege" "$DATA/eric" "$DATA/eric-log"

if [ ! -s "$PGDATA/PG_VERSION" ]; then
  mkdir -p "$PGDATA"
  chown postgres:postgres "$PGDATA"
  chmod 700 "$PGDATA"
  pwfile=$(mktemp)
  echo "$DB_PASSWORD" > "$pwfile"
  chown postgres "$pwfile"
  # Passwort auch über den Socket: die App läuft im selben Container und darf nicht Eigentümer werden
  su-exec postgres initdb -D "$PGDATA" -U haben --pwfile="$pwfile" -E UTF8 \
    --locale-provider=builtin --builtin-locale=C.UTF-8 \
    --auth-local=scram-sha-256 --auth-host=scram-sha-256
  rm -f "$pwfile"
fi

su-exec postgres pg_ctl -D "$PGDATA" -w -t 600 \
  -o "-c listen_addresses=127.0.0.1 -c unix_socket_directories=/run/postgresql" start

# Datenbank und App-Rolle wie in der Haben-Doku (Getrennte Datenbankrollen); idempotent bei jedem Start
PGPASSWORD=$DB_PASSWORD psql -h 127.0.0.1 -U haben -d postgres -v ON_ERROR_STOP=1 -q -v pw="$APP_DB_PASSWORD" <<'SQL'
SELECT 'CREATE DATABASE haben' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'haben')\gexec
SELECT format('CREATE ROLE haben_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD %L', :'pw')
  WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'haben_app')\gexec
SQL

export DATABASE_URL="postgres://haben_app:$APP_DB_PASSWORD@127.0.0.1:5432/haben"
export MIGRATION_DATABASE_URL="postgres://haben:$DB_PASSWORD@127.0.0.1:5432/haben"
export BETTER_AUTH_URL="$URL"
export BETTER_AUTH_SECRET="$AUTH_SECRET"
export HABEN_ENCRYPTION_KEY="$ENCRYPTION_KEY"
export DOCUMENTS_DIR="$DATA/belege" ERIC_DIR="$DATA/eric" ERIC_LOG_DIR="$DATA/eric-log"
export HOME=/home/bun

# Weitere Umgebungsvariablen aus der Option umgebung (KEY=WERT), etwa ANTHROPIC_API_KEY=…
while IFS= read -r zeile; do
  case "$zeile" in *=*) export "$zeile" ;; esac
done <<EOF
$(jq -r '.umgebung[]?' "$OPTIONS")
EOF

su-exec bun haben-entrypoint &
APP=$!
trap 'kill -TERM "$APP" 2>/dev/null || true' TERM INT

rc=0
wait "$APP" || rc=$?
# Nach einem Signal kehrt wait sofort zurück; auf das Ende der App warten
if kill -0 "$APP" 2>/dev/null; then
  rc=0
  wait "$APP" || rc=$?
fi
su-exec postgres pg_ctl -D "$PGDATA" -m fast -w stop
exit "$rc"

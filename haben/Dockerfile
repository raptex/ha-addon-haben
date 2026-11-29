# Offizielles Haben-Image (amd64 und arm64) plus PostgreSQL, damit das Add-on ohne zweiten Container läuft
FROM docker.io/tristanteu/haben:0.15.1

USER root
# postgresql-19 wie im Datenbank-Image von Haben (deploy/db). Eigener Nutzer postgres, damit die App (bun)
# die Datenbankdateien nicht lesen kann. Die Major-Version nicht einfach anheben: /data/postgres und damit
# jedes HA-Backup passen nur zu PostgreSQL 19; ein Wechsel braucht pg_upgrade oder Dump und Restore
# contrib: Haben braucht die Extensions pg_trgm und unaccent für die Suche
RUN apk add --no-cache postgresql-19 postgresql-19-client postgresql-19-contrib su-exec jq \
 && adduser -D -H -s /sbin/nologin postgres \
 && mkdir -p /run/postgresql && chown postgres:postgres /run/postgresql

COPY run.sh /usr/local/bin/haben-addon
RUN chmod 755 /usr/local/bin/haben-addon

ENTRYPOINT ["haben-addon"]

# Home-Assistant-Add-on für Haben

Inoffizielles Add-on, das [Haben](https://github.com/Speicherstadt/haben) samt PostgreSQL auf Home Assistant OS
betreibt (aarch64 und amd64).

## Installation

1. In Home Assistant: **Einstellungen › Add-ons › Add-on-Store**, oben rechts **⋮ › Repositories**.
2. `https://github.com/raptex/ha-addon-haben` hinzufügen.
3. **Haben** installieren. Der erste Build auf dem Gerät dauert einige Minuten.
4. Weiter in der Dokumentation des Add-ons ([haben/DOCS.md](haben/DOCS.md)).

## Neue Haben-Version

`version` in [haben/config.yaml](haben/config.yaml) und den Tag in [haben/Dockerfile](haben/Dockerfile) auf
dieselbe Version setzen und pushen. Der Workflow `Test` baut und startet das Add-on auf amd64 und arm64.

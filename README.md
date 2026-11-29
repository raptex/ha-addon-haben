# Home-Assistant-Add-on für Haben

Inoffizielles Add-on, das [Haben](https://github.com/Speicherstadt/haben) samt PostgreSQL auf Home Assistant OS
betreibt (aarch64 und amd64).

## Installation

1. In Home Assistant: **Einstellungen › Add-ons › Add-on-Store**, oben rechts **⋮ › Repositories**.
2. `https://github.com/raptex/ha-addon-haben` hinzufügen.
3. **Haben** installieren. Der erste Build auf dem Gerät dauert einige Minuten.
4. Weiter in der Dokumentation des Add-ons ([haben/DOCS.md](haben/DOCS.md)).

## Mehrere Mandanten

Je Mandant ein Add-on: `haben/` (Port 3000) ist die Vorlage, `haben2/`, `haben3/`, … (Port 3001, 3002, …) sind
Kopien. Nur in `haben/` ändern, danach `./sync.sh` ausführen. Weitere Mandanten legt `./sync.sh 6` an (bis
`haben6/`). Einrichtung mit eigener Domain je Mandant: [haben/DOCS.md](haben/DOCS.md#mehrere-mandanten).

## Neue Haben-Version

`version` in [haben/config.yaml](haben/config.yaml) und den Tag in [haben/Dockerfile](haben/Dockerfile) auf
dieselbe Version setzen, `./sync.sh` ausführen und pushen. Der Workflow `Test` baut und startet das Add-on auf
amd64 und arm64.

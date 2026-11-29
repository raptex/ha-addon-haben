# Haben

[Haben](https://github.com/Speicherstadt/haben) ist eine selbst gehostete Buchhaltung für Freiberufler,
Selbstständige und kleine Firmen. Dieses Add-on bündelt das offizielle Image `tristanteu/haben` mit einer
eigenen PostgreSQL-Datenbank. Es ist kein offizielles Add-on des Haben-Projekts.

## Erster Start

1. In der **Konfiguration** `url` auf die Adresse setzen, unter der du Haben im Browser öffnest, etwa
   `http://192.168.1.10:3000`. Sie muss genau stimmen (Schema, Host, Port), sonst schlägt die Anmeldung fehl.
   Ändere sie später nicht mehr, Passkeys hängen daran.
2. Add-on starten und das **Protokoll** öffnen. Haben schreibt beim ersten Start einen **Einrichtungscode**
   hinein.
3. **Web-UI öffnen** und mit dem Einrichtungscode das Konto anlegen.

## Daten und Backup

Alles liegt im Add-on-Ordner `/data`: Datenbank, Belege, ERiC und die beim ersten Start erzeugten Schlüssel
(`geheim.env`). Home Assistant sichert bei einem Add-on genau diesen Ordner. Ein HA-Backup, in dem das Add-on
Haben ausgewählt ist, enthält damit die komplette Buchhaltung.

So läuft das Backup:

- Home Assistant stoppt das Add-on für die Dauer des Backups (`backup: cold`), packt `/data` ein und startet
  es wieder. PostgreSQL fährt dabei sauber herunter, die Datenbankdateien sind konsistent. Haben ist in dieser
  Zeit kurz nicht erreichbar.
- **Einstellungen › System › Backups › Backup-Einstellungen**: Bei den automatischen Backups unter
  „Add-ons“ alle Add-ons oder Haben auswählen. Das Backup-Ziel sollte ein zweites System sein (NAS über
  Netzwerkspeicher, Home Assistant Cloud, Google Drive über ein Add-on), nicht nur die SD-Karte.
- HA verschlüsselt die Backups mit dem Backup-Schlüssel aus diesen Einstellungen. Den Schlüssel im
  Passwortmanager ablegen; ohne ihn ist das Backup wertlos.
- Belege musst du 8 bis 10 Jahre aufbewahren (§ 147 AO). Die Aufbewahrung der Backups entsprechend lang
  einstellen oder ältere Backups zusätzlich archivieren.

**Wiederherstellen:** Backup in **Einstellungen › System › Backups** öffnen, nur das Add-on Haben auswählen und
wiederherstellen. Damit kommen Datenbank, Belege und Schlüssel zurück. Auf einem neuen Gerät zuerst dieses
Repository im Add-on-Store hinzufügen.

**Schlüssel zusätzlich sichern:** `ENCRYPTION_KEY` aus `geheim.env` verschlüsselt das ELSTER-Zertifikat und
Zugangsschlüssel. Er steckt im Backup, gehört aber zusätzlich in den Passwortmanager. Lesen kannst du ihn mit
dem Add-on „Advanced SSH & Web Terminal“ (Schutzmodus aus):

```sh
docker exec "$(docker ps --format '{{.Names}}' | grep '_haben$')" cat /data/geheim.env
```

## HTTPS

Über `http://` funktioniert die Anmeldung mit Passwort. Passkeys und die Installation als App brauchen HTTPS,
etwa über das Add-on „Nginx Proxy Manager“ oder „Cloudflared“. Dann `url` auf die HTTPS-Adresse setzen,
bevor du Passkeys anlegst.

## Mehrere Mandanten

Haben führt je Installation genau eine Buchhaltung. Für jeden Mandanten gibt es deshalb ein eigenes Add-on:
„Haben“ (Port 3000), „Haben 2“ (Port 3001), „Haben 3“ (Port 3002) usw. Jedes hat eigene Datenbank, Belege,
Schlüssel, Anmeldung und ein eigenes Backup.

Browser trennen Anmeldungen nach Domain, nicht nach Port. Jeder Mandant braucht deshalb eine eigene Adresse,
etwa `https://buchhaltung-a.example.de`, `https://buchhaltung-b.example.de`.

Mit dem Add-on „Cloudflared“ (Cloudflare Tunnel):

1. In der Konfiguration von Cloudflared je Mandant einen Eintrag unter `additional_hosts` anlegen. Cloudflared
   legt die DNS-Einträge selbst an; am Router muss kein Port offen sein.

   ```yaml
   additional_hosts:
     - hostname: buchhaltung-a.example.de
       service: http://192.168.2.161:3000
     - hostname: buchhaltung-b.example.de
       service: http://192.168.2.161:3001
   ```

   Nur **eine** Ebene unter der Domain (`buchhaltung-a.example.de`, nicht `a.buchhaltung.example.de`): Das
   kostenlose Zertifikat von Cloudflare deckt nur `*.example.de` ab.
2. In der Konfiguration des Haben-Add-ons `url` auf genau diese Adresse setzen, etwa
   `https://buchhaltung-a.example.de`, und neu starten. Domains mit Umlaut in Punycode (`xn--…`) eintragen.
3. Damit „Firma wechseln“ in der Navigation erscheint, in **jedem** Mandanten-Add-on unter `umgebung`
   dieselbe Liste eintragen, ohne Anführungszeichen:

   ```yaml
   umgebung:
     - HABEN_FIRMEN=Firma A|https://firma-a.example.de;Firma B|https://firma-b.example.de
   ```

   Die Liste geht nur mit `https://`-Adressen. Danach jedes Add-on neu starten.

Grenzen mit Cloudflare:

- Im kostenlosen Tarif nimmt Cloudflare je Anfrage höchstens 100 MB an. Ein größeres Umzugsarchiv aus
  Lexware Office oder sevDesk in kleinere Teile aufteilen. Der Umweg über `http://192.168.2.161:3000` im
  Heimnetz hilft nicht: Die Anmeldung gilt nur für die HTTPS-Adresse.
- Cloudflare entschlüsselt den Verkehr am Rand seines Netzes und sieht damit die Buchhaltungsdaten. Für die
  DSGVO ist Cloudflare Auftragsverarbeiter; den Auftragsverarbeitungsvertrag gibt es im Cloudflare-Dashboard.

## Weitere Einstellungen

Unter `umgebung` kannst du beliebige Umgebungsvariablen von Haben als `NAME=WERT` setzen, zum Beispiel:

```yaml
umgebung:
  - ANTHROPIC_API_KEY=sk-ant-…
  - EXTRACTION_BASE_URL=http://192.168.1.20:11434/v1
  - EXTRACTION_MODEL=qwen2.5vl:7b
```

Alle Variablen stehen in der [Haben-Doku](https://haben.app/installation-konfiguration.html).

## ELSTER auf ARM

ERiC, die ELSTER-Bibliothek, gibt es nur für x86-64. Auf einem Raspberry Pi oder HA Green/Yellow laufen
Prüfen und Senden in Haben deshalb nur simuliert. Die Abgabe über das Portal „Mein ELSTER“ geht weiter: Die
Browser-Erweiterung „Haben für Mein ELSTER“ (Chrome, Edge, Brave; ZIP im
[Release von Haben](https://github.com/Speicherstadt/haben/releases/latest)) trägt die Werte aus Haben in die
Formulare ein, auch Anlage EÜR und Einkommensteuer. Prüfen und Absenden macht man in Mein ELSTER selbst.
Anleitung: [Mein ELSTER mit Erweiterung](https://haben.app/elster-mit-erweiterung.html).

## Update

Eine neue Version erscheint als Update im Add-on-Store, sobald `version` in `config.yaml` und der Tag im
`Dockerfile` angehoben sind. Vor einem Update ein Backup anlegen; HA bietet das im Update-Dialog an.

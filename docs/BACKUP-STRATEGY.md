---
title: Live Setup – Backup und Recovery
aliases: []
project: Dream Setup
created-by: ChatGPT
created-at: 2026-12-24
updated:
  - by: ChatGPT
    at: 2026-12-24
    comment: Initial creation
version: 1.0.0
status: draft
tags: [backup, recovery, powershell]
sources:
  - scripts/maintenance/Backup-Mobius.ps1 (2.0.0, local checkout export)
  - docs/BACKUP-MOBIUS.md
  - Dream Setup project discussion
github-managed: true
github-repository: jfheinrich-eu/midi-control-fcb1010
---
# Backup und Recovery

## Ziel und Geltungsbereich

Konfigurationssicherung pro Rechner, nicht System-Image. Git bleibt Referenz für portable Konfiguration und Quelltext. Private Backups, Gerätepfade, Zugangsdaten und Audioaufnahmen gehören nicht ins Repository. Das bestehende Mobius-Einzelskript bleibt unverändert; sein ZIP-Format ist nicht das neue Gesamtformat.

## Inventar

Je Rechner eine private JSON-Datei nach `scripts/maintenance/LiveSetup.inventory.example.json` außerhalb des Repositorys anlegen. Nur verifizierte, disjunkte Verzeichnisse eintragen. Keine gesamten Benutzerprofile. Fehlende Quellen führen zum Abbruch. Das Beispiel ist bewusst kein vollständiges produktives Inventar.

| Komponente | Sicherungsobjekt | Rechner |
|---|---|---|
| Mobius | %LOCALAPPDATA%/Circular Labs/Mobius; externe User Library separat, falls vorhanden | Musik |
| Element | Session-Verzeichnis, globale Einstellungen | Musik |
| GENOME | Presets, Szenen, MIDI-Mappings | Musik |
| This Is The Voice, TempoFlow, Blue Cat Gain (falls eingesetzt) | Plugin-Zustand in Element-Session; externe Presets separat | Musik |
| Cubase | Einstellungen, MIDI Remote, Presets; Projekte separat | Musik |
| FCB1010 | Git-Quelltext und ggf. lokaler Export | Musik |
| ReaStream | Host-Plugin-Zustand bzw. OBS-Filter | Beide |
| rtpMIDI | Export der Netzwerksessions, sofern verfügbar; sonst manuelle Dokumentation | Beide |
| OBS | Profile, Szenen, Hotkeys (Windows-Kandidat: %APPDATA%/obs-studio) | OBS |
| MIDI2Key | Regeldateien bzw. Export | OBS |

Nur der Mobius-Standardpfad ist durch das vorhandene Skript belegt. Andere tatsächliche Pfade und Exportverfahren sind lokal zu bestätigen. Einzeldateien/Registry-Exporte müssen in dedizierten Verzeichnissen bereitgestellt werden. Keine automatische Registry-Sicherung, kein Installer-Backup. Plugin-Versionen und Treiber separat dokumentieren.

## Ablauf

```mermaid
flowchart TD
  A[Anwendungen beenden] --> B[Inventar und Quellen prüfen]
  B --> C[Staging pro Komponente]
  C --> D[Manifest und ZIP]
  D --> E[SHA256 schreiben und erneut prüfen]
  E --> F[Externe Kopie und Restore-Test]
```

```mermaid
flowchart TD
  A[ZIP und SHA256] --> B[Prüfen und temporär entpacken]
  B --> C[Lokales Zielinventar prüfen]
  C --> D[WhatIf / Bestätigung]
  D --> E[Neue Verzeichnisse vorbereiten]
  E --> F[Alte Verzeichnisse umbenennen]
  F --> G[Neue Verzeichnisse einsetzen]
  G --> H[Funktionstest]
  F -. Fehler .-> R[Rollback versuchen]
  G -. Fehler .-> R
```

## Betrieb

Vor Backup und Restore Element, Mobius, Cubase, OBS und betroffene Hilfsprogramme schließen. Kein automatischer Prozessabbruch. PowerShell 5.1/7 ist Zielplattform; Linux mit expliziten Pfaden vorgesehen, nicht getestet. Beispiel:

```powershell
.\scripts\maintenance\Backup-LiveSetup.ps1 -Configuration C:\Private\music.json -BackupRoot D:\Backups\Music
.\scripts\maintenance\Restore-LiveSetup.ps1 -Archive D:\Backups\Music\LiveSetup_example.zip -Configuration C:\Private\music.json -WhatIf
.\scripts\maintenance\Restore-LiveSetup.ps1 -Archive D:\Backups\Music\LiveSetup_example.zip -Configuration C:\Private\music.json -Component Mobius
```

Archivnamen ersetzen. Restore ersetzt komplette ausgewählte Verzeichnisse, kein Merge. Elternverzeichnisse müssen existieren. WhatIf prüft und entpackt temporär, ändert aber keine Zielverzeichnisse. Alte Verzeichnisse bleiben als `.rollback-<id>` erhalten. Nach erfolgreichem Funktionstest manuell entfernen. Bei Stromausfall oder Rollback-Fehler anhand dieser Verzeichnisse manuell wiederherstellen. Keine atomare Transaktion über mehrere Verzeichnisse.

## Aufbewahrung (Vorschlag)

Vor Änderungen und nach Abnahme sichern, zusätzlich wöchentlich bei Nutzung. 7 tägliche (sofern vorhanden), 4 wöchentliche und 3 monatliche Stände behalten. Keine automatische Löschung. 3-2-1: Arbeitsdaten, lokale Sicherung auf anderem Datenträger, verschlüsselte externe/offline Kopie. ZIP und SHA256 immer gemeinsam kopieren. SHA256 erkennt Beschädigung, keine Authentizität. Nur vertrauenswürdige Archive verwenden. ZIP ist nicht verschlüsselt. Zugriff auf private Daten beschränken.

## Abnahme – offen

- [ ] PowerShell 5.1 und 7: Syntax und Ausführung.
- [ ] Testinventar mit zwei Verzeichnissen, versteckten Dateien und leeren Ordnern sichern.
- [ ] SHA256 mit sha256sum prüfen; manipuliertes ZIP muss abgelehnt werden.
- [ ] WhatIf: Ziel unverändert; selektiver Restore in Testverzeichnisse.
- [ ] Fehlende Quelle, doppelte IDs, überlappende Pfade, Links und Traversal ablehnen.
- [ ] Fehler beim zweiten Ziel simulieren; erstes Ziel zurückrollen.
- [ ] Musik-PC und OBS-PC Inventar vervollständigen und separat abnehmen.
- [ ] Element Graph, Mobius Tracks/Bindings, GENOME, Cubase, OBS Szenen/Hotkeys, ReaStream und rtpMIDI praktisch testen.

Keine Sicherung von ACLs, NTFS Alternate Data Streams oder vollständigem Betriebssystem. Keine garantierte Konsistenz bei laufenden Anwendungen. Freier Speicher muss für Staging, ZIP und Restore-Kopien reichen. Laufzeitprüfung der Skripte steht aus.

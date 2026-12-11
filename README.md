# MacBookPro13,2 unter Omarchy

Dokumentation und reproduzierbare Fixes für ein **MacBook Pro 13" von 2016**
(Modell `MacBookPro13,2`, Touch Bar, Apple T1) mit **Omarchy 4.6.1**,
**Hyprland 0.57.2** und **Linux 7.3.6-17-omarchy**.

Stand: 11. Dezember 2026. Alles hier ist auf der laufenden Maschine entstanden
und getestet. Die Skripte sind idempotent, legen Backups an und ändern nichts in
`/usr/share/omarchy/` (das gehört dem Paket und wird bei Updates überschrieben).

## Was am Ende funktioniert

| Komponente | Status | Lösung |
|---|---|---|
| Interne Lautsprecher, Kopfhörer, Mikrofon | ✅ | DKMS-Modul `snd-hda-macbookpro` für den CS8409/CS42L83-Codec |
| Touch Bar (Display + alle Buttons) | ✅ | T1Bridge-Stack + Start nach dem Session-Import |
| Tastaturbeleuchtung + HUD | ✅ | Read-only `status`-Modus in Omarchys Helfer, per pacman-Hook gesichert |
| Touch ID (sudo, polkit, Sperrbildschirm) | ✅ | T1Bridge-`libfprint`/`fprintd` + PAM, Passwort-Fallback bleibt |
| Lautstärke/Helligkeit/Medien auf der Touch Bar | ✅ | `t1bridge-omarchy` Desktop-Provider |
| Dusky-Keybindings | ✅ | `~/.config/hypr/bindings.lua` (siehe [docs/05](docs/05-keybindings.md)) |
| Niri-artiges Scrolling-Layout | ✅ | Hyprland-`scrolling`-Layout als Standard (siehe [docs/06](docs/06-scrolling-layout.md)) |

## Die vier Hardware-Probleme in Kurzform

1. **Kein Ton** – Der Intel-HDA-Treiber im Hauptline-Kernel bedient den
   Cirrus-Logic-**CS8409** mit **CS42L83**-Companion auf diesem Board nicht
   vollständig. Gelöst mit dem gepatchten Apple-Codec aus
   [`davidjo/snd_hda_macbookpro`](https://github.com/davidjo/snd_hda_macbookpro)
   als lokal gebautes DKMS-Modul. Details: [docs/01-audio.md](docs/01-audio.md)
2. **Touch Bar bleibt dunkel** – Der Renderer startete vor dem Import der
   Wayland-Umgebung und meldete `configured desktop provider is unavailable`.
   Gelöst mit dem Start-Hook von `t1bridge-omarchy` nach dem Login.
   Details: [docs/02-touchbar.md](docs/02-touchbar.md)
3. **Tastaturbeleuchtung springt auf 0** – Omarchys Helfer
   `omarchy-brightness-keyboard` kannte keinen `status`-Modus. Der unbekannte
   Aufruf fiel in den „dunkler“-Zweig, setzte die Beleuchtung auf 0 und gab
   nichts aus, worauf das HUD aufgab. Gelöst mit einem rein lesenden
   `status`-Zweig plus pacman-Hook, der den Patch nach Omarchy-Updates erneut
   anwendet. Details: [docs/03-keyboard-backlight.md](docs/03-keyboard-backlight.md)
4. **Touch ID geht nicht** – Es braucht die T1Bridge-Varianten von `libfprint`
   und `fprintd` (der T1 ist kein Standard-Fingerprintsensor) sowie passende
   PAM-Stacks. Stock-Pakete und der Omarchy-Fingerprint-Assistent würden das
   Setup ersetzen. Details: [docs/04-touch-id.md](docs/04-touch-id.md)

## Schnellstart auf einer frischen Installation

```bash
git clone https://github.com/satchmom1/macbookpro13-2-omarchy.git && cd macbookpro13-2-omarchy

./install.sh check          # nur prüfen, ändert nichts
sudo ./install.sh backlight # Patch + pacman-Hook (Tastaturbeleuchtung)
./install.sh touchbar       # Start-Hook für die Touch Bar
./install.sh keybindings    # Dusky-Bindings + Smart-Float-Skript
```

Touch ID/PAM wird **nicht** automatisch installiert – die PAM-Stacks sind
sicherheitsrelevant und stehen mit genauen Schritten in
[docs/04-touch-id.md](docs/04-touch-id.md).

Voraussetzungen: Omarchy mit Hyprland, `jq`, `brightnessctl`, `tesseract`
(für OCR), die T1Bridge-Pakete und – für Audio – das DKMS-Modul. Die
Paketquellen stehen in den jeweiligen Docs.

## Repo-Aufbau

```
README.md                     Übersicht und Einstieg
install.sh                    idempotenter Installer (check/backlight/touchbar/keybindings/all)
verify.sh                     Status aller Komponenten, ohne root
docs/01-audio.md              CS8409/CS42L83, DKMS, Prüfung, Wartung
docs/02-touchbar.md           T1Bridge, Dienste, Start-Hook, EFI-Warnung
docs/03-keyboard-backlight.md Ursache, Patch, pacman-Hook, Rückbau
docs/04-touch-id.md           Pakete, Enrollment, PAM, Grenzen
docs/05-keybindings.md        Dusky-Kern, ersetzte Omarchy-Tasten, Validierung
docs/06-scrolling-layout.md   Scrolling-Layout aktivieren/zurückstellen
docs/07-maintenance.md        Update-Checkliste, bekannte Grenzen
files/                        die eigentlichen Skripte und Konfigurationen
```

## Nach jedem Update

```bash
./verify.sh
```

Das prüft Audio-Codec, Touch-Bar-Dienste, Backlight-Status, Fingerprints,
Keybindings und Layout. Die vollständige Checkliste steht in
[docs/07-maintenance.md](docs/07-maintenance.md).

## Wichtig: nicht anfassen

- `/boot/EFI/APPLE/EMBEDDEDOS/` enthält T1-Firmware und `FDRData`. **Nicht
  löschen und die EFI-Partition nicht neu formatieren**, sonst verliert die
  Touch Bar ihre Grundlage.
- `/usr/share/omarchy/` ist Paketbesitz. Anpassungen gehören nach
  `~/.config/` oder – wie der Backlight-Patch – in ein eigenes Verzeichnis
  unter `/usr/local/`.
- `omarchy-setup-security-fingerprint` nicht auf diesem Setup ausführen: Es
  würde das Stock-`fprintd` installieren und `fprintd-t1bridge` ersetzen.

## Quellen und Danksagung

- T1Bridge: [standardagents/t1bridge](https://github.com/standardagents/t1bridge)
  und die signierte Paketquelle
  [Standard Agents](https://linux.standardagents.ai/arch/standardagents/x86_64/PRERELEASE.md)
- Apple-HDA-Codec: [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro),
  Commit `89b22ff90b86468b186706861dd18663562defa7`, GPL-2.0
- Omarchy: [omarchy.org](https://omarchy.org/), Keybindings-Konventionen aus
  `default/hypr/`
- Hyprland Scrolling-Layout:
  [wiki.hypr.land](https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/)
- Dusky (Vorlage für die Keybindings):
  [dusklinux/dusky](https://github.com/dusklinux/dusky)

Der Audio-Treiber ist GPL-2.0 und wird hier **nicht** mitgeliefert; dieses Repo
enthält nur Dokumentation, eigene Skripte und Konfiguration unter MIT-Lizenz.

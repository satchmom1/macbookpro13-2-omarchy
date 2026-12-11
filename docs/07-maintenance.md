# Wartung und Fehlerbehebung

## Nach jedem Update

```bash
omarchy update
./verify.sh
```

`verify.sh` prüft alle Komponenten ohne root. Zusätzlich lohnt ein Blick auf:

```bash
hyprctl configerrors
omarchy-brightness-keyboard status    # Zahl, keine Änderung der Helligkeit
```

## Checkliste nach Kernel-Update

1. **DKMS:**
   ```bash
   dkms status
   ```
   Erwartet: `snd-hda-macbookpro` und `t1bridge-dkms` sind für den neuen Kernel
   `installed`. Fehlt der Eintrag oder steht dort `built`/`broken`, hilft:
   ```bash
   sudo dkms autoinstall
   ```
2. **Neustart** (Kernelmodule lassen sich nicht sauber im laufenden Betrieb
   tauschen).
3. **Audio:** `aplay -l | grep CS8409` und eine leise Wiedergabe über PipeWire.
4. **Touch Bar:** `/usr/lib/t1bridge-omarchy/desktop-provider v1 status` muss
   `T1BRIDGE-DESKTOP 1 ...` liefern.
5. **Touch ID:** `fprintd-list "$USER"` und `sudo -k && sudo true`.

## Nach einem Omarchy-Update

Der Backlight-Patch wird vom pacman-Hook automatisch erneut angewendet:

```bash
# Prüfen, ob der Patch noch drin ist
grep -n 't1bridge-patch' /usr/bin/omarchy-brightness-keyboard
omarchy-brightness-keyboard status
```

Meldet der Status weiterhin eine Zahl und ändert die Beleuchtung nicht, ist
alles gut. Mögliche Fälle:

| Beobachtung | Ursache | Lösung |
|---|---|---|
| `status` gibt nichts aus / Helligkeit sinkt | Patch fehlt | `sudo /usr/local/share/omarchy-patches/keyboard-backlight-status.sh` |
| Patch-Skript bricht mit „unexpected layout“ ab | Omarchy hat den Helfer umgebaut | Hook deaktivieren, Patch anpassen; siehe [docs/03](03-keyboard-backlight.md) |
| pacman-Hook schlägt fehl | Skript/Datei fehlt | Skript nach `/usr/local/share/omarchy-patches/` installieren, Hook prüfen |

## Touch Bar nach dem Login leer

```bash
systemctl --user restart t1-touchbar.service
# oder:
/usr/lib/t1bridge-omarchy/session-start --autostart
```

Wenn das hilft, ist es der bekannte Startzeitpunkt. Prüfen, ob der Hook noch
existiert:

```bash
ls -l ~/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy
```

## Touch ID nach Suspend

Bekannte Grenze des T1: Nach dem Aufwachen ist der Sensor oft nicht ansprechbar.
Das Passwort funktioniert weiter. Wenn es dauerhaft klemmt:

```bash
systemctl restart fprintd
fprintd-list "$USER"
```

## Nach einem größeren Update: Fingerprint-Assistent

**Nicht** `omarchy-setup-security-fingerprint` ausführen. Er würde das
Stock-`fprintd` installieren und `fprintd-t1bridge` ersetzen. Wenn du PAM
ändern willst, nur die `pam_fprintd.so`-Zeile bzw. die Datei
`/etc/pam.d/omarchy-lock-fingerprint` anfassen und vorher sichern:

```bash
sudo cp -a /etc/pam.d/sudo /etc/pam.d/sudo.bak.$(date +%s)
```

## EFI-Partition

`/boot/EFI/APPLE/EMBEDDEDOS/` enthält T1-Firmware und `FDRData`. Niemals
löschen, formatieren oder „bereinigen“. Ein `os-prober`/Bootloader-Aufräumen
sollte diese Apple-Daten in Ruhe lassen.

## Diagnose-Sammlung

```bash
omarchy-debug --no-sudo --print
uname -r
dkms status
aplay -l
systemctl --user status t1-touchbar.service
journalctl --user -u t1-touchbar.service -b --no-pager | tail -50
journalctl -u t1-touchbar-hw.service -b --no-pager | tail -50
fprintd-list "$USER"
```

## Sinnvolle Vorbereitung vor großen Updates

- Omarchy-Snapshot anlegen (`omarchy snapshot`), insbesondere vor
  Kernel-Sprüngen.
- Backups der angepassten Dateien:
  - `/var/backups/omarchy-brightness-keyboard.orig`
  - `~/.config/hypr/bindings.lua.bak.*`
  - `~/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy`
  - `/etc/pam.d/sudo`, `/etc/pam.d/polkit-1`, `/etc/pam.d/omarchy-lock-fingerprint`

## Wenn nichts mehr geht

1. In einen TTY wechseln (`CTRL+ALT+F3`) und einloggen.
2. `hyprctl configerrors` prüfen (falls Hyprland noch läuft).
3. Bei kaputter `bindings.lua`: Backup zurückkopieren oder
   `omarchy refresh hyprland` (setzt alle Hyprland-Dateien zurück).
4. Bei fehlendem Ton nach Kernel-Update: `dkms autoinstall`, neu starten.
5. Bei fehlender Touch Bar: `session-start --autostart`, sonst
   `systemctl --user status t1-touchbar`.
6. Notfalls mit dem vorherigen Kernel booten (Omarchy/Grub hält ihn vor) und
   das DKMS-Modul neu bauen.

Das Repo ändert bewusst nichts an `/usr/share/omarchy/`; alle Anpassungen sind
nach einem `omarchy reinstall` bzw. `omarchy refresh hyprland` erneut
installierbar.

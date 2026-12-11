# Touch Bar (Apple T1)

## Symptom

Die Touch Bar blieb dunkel. Der Renderer lief zwar, meldete aber
`configured desktop provider is unavailable` und zeigte keine Inhalte. Später
kam ein zweites Symptom dazu: Beim Drücken der Helligkeitstasten wurde die
Tastaturbeleuchtung ausgeschaltet und das HUD blieb leer (siehe
[docs/03](03-keyboard-backlight.md) – derselbe Provider ist beteiligt).

## Ursache

Die Touch Bar hängt am **Apple T1**. T1Bridge stellt Hardware, Kernelmodule und
einen Renderer; `t1bridge-omarchy` liefert den Desktop-Provider, der
Lautstärke, Stumm, Medien und Helligkeits-HUDs an Omarchy weiterreicht.

Das Problem war der **Startzeitpunkt**: Der Renderer startete über
`default.target`, bevor UWSM die grafische Sitzung importiert hatte. Damit
fehlten `WAYLAND_DISPLAY` und `OMARCHY_PATH`. Der Provider erkennt das und
meldet sich als nicht verfügbar; die Touch Bar bleibt leer. Das ist
T1Bridge-Issue **#35** (Provider-Umgebung) bzw. **#34** (dunkles Panel).

## Der Stack

| Paket | Version | Aufgabe |
|---|---|---|
| `t1bridge` | 0.1.12-1 | Userspace-Daemon, Renderer |
| `t1bridge-dkms` | 0.1.12-1 | Kernelmodule (`t1_cfgsel`, `appletbdrm`, `apple_t1_ncm`, `uvcvideo`-T1) |
| `t1bridge-omarchy` | 0.2.2-1 | Desktop-Provider, Session-Start, Auto-Helligkeit |
| `libfprint-t1bridge` | 1.94.100-20 | Fingerprint-Treiber für den T1 |
| `fprintd-t1bridge` | 1.94.5-17 | fprintd-Daemon dazu |

Quellen:

- Upstream: <https://github.com/standardagents/t1bridge>
- Signierte Omarchy-Integration:
  <https://linux.standardagents.ai/arch/standardagents/x86_64/PRERELEASE.md>
- `t1bridge-omarchy` ist „Unknown Packager“ und stammt aus dieser Quelle.

## Dienste

```bash
# Hardware-Initialisierung (system)
systemctl status t1-touchbar-hw.service

# Renderer (Benutzer)
systemctl --user status t1-touchbar.service

# Touch ID / Keybag
systemctl status t1-touchid-auth.socket t1bridge-fingerprint.socket
```

Alle vier sind auf dieser Maschine `enabled` und aktiv.

## Der Fix

`t1bridge-omarchy` 0.2.2 bringt einen XDG-Autostart mit, der den Renderer
**nach** dem Import der grafischen Umgebung startet:

```
/etc/xdg/autostart/t1bridge-omarchy.desktop
/usr/lib/t1bridge-omarchy/session-start --autostart
```

Zusätzlich liegt hier der manuelle Post-Boot-Hook, der denselben Helfer ca.
zwei Sekunden nach dem Hyprland-Start ausführt:

```
~/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy
```

Inhalt:

```bash
#!/bin/bash
exec /usr/lib/t1bridge-omarchy/session-start --autostart
```

Der Helfer importiert `PATH`, `OMARCHY_PATH`, `WAYLAND_DISPLAY`, `DISPLAY`,
`XDG_RUNTIME_DIR`, `XDG_CURRENT_DESKTOP`, `DBUS_SESSION_BUS_ADDRESS` und
`HYPRLAND_INSTANCE_SIGNATURE` in den User-Systemd-Manager und startet nur einen
**enabled** Renderer neu. Ein deaktivierter oder maskierter Renderer bleibt
unangetastet.

Mit 0.2.2 ist der Hook streng genommen redundant (der XDG-Autostart reicht).
Er schadet nicht – im schlimmsten Fall startet der Renderer zweimal kurz
hintereinander. Wenn du aufräumen willst:

```bash
# Nur wenn der Hook eine Kopie dieses Repos ist:
rm ~/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy
```

Danach neu einloggen und prüfen, ob die Touch Bar weiterhin Inhalte zeigt.

## Prüfen

```bash
# Provider-Status (ohne eine Aktion auszuführen)
/usr/lib/t1bridge-omarchy/desktop-provider v1 status
# -> T1BRIDGE-DESKTOP 1 <capabilities> <volume> <muted>

# Umgebung des Renderers
systemctl --user show t1-touchbar.service -p Environment
# -> T1BRIDGE_DESKTOP_PROVIDER=/usr/lib/t1bridge-omarchy/desktop-provider

# Renderer neu starten (z. B. nach einem Update)
/usr/lib/t1bridge-omarchy/session-start --autostart
```

## Diagnose

`/etc/t1bridge/diagnostics.conf` enthält:

```ini
T1BRIDGE_DIAGNOSTICS=1
```

Das schaltet ausführliche Logs ein. Ansehen mit:

```bash
journalctl --user -u t1-touchbar.service -b --no-pager | tail -50
journalctl -u t1-touchbar-hw.service -b --no-pager | tail -50
```

Wenn du keine Diagnose mehr brauchst, die Datei löschen oder den Wert auf `0`
setzen und `systemctl --user restart t1-touchbar.service`.

## EFI-Daten nicht anfassen

```
/boot/EFI/APPLE/EMBEDDEDOS/
```

Dort liegen die T1-Firmware und `FDRData`. Diese Partition **nicht** löschen,
nicht neu formatieren und nicht „aufräumen“. Ohne sie verliert die Touch Bar
(einschließlich Touch ID) ihre Grundlage.

## Bekannte Grenzen

- **Suspend/Resume:** Touch ID und T1-Zustand sind nach dem Aufwachen nicht
  verlässlich; das Passwort ist der Fallback. Die Touch-Bar-Anzeige selbst
  kommt normalerweise zurück.
- **Kaltstart:** Die Akzeptanz des neuen XDG-Autostarts beim allerersten Login
  ist upstream noch als offen markiert. Der zusätzliche Hook hier fängt das ab.
- **Kein Provider:** Wenn der Provider „unavailable“ meldet, zuerst prüfen, ob
  `WAYLAND_DISPLAY` in der Unit-Umgebung steht, dann `session-start
  --autostart` erneut ausführen.

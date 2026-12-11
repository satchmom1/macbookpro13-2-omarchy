# Tastaturbeleuchtung: der `status`-Bug

## Symptom

Beim Drücken von `XF86KbdBrightnessUp`/`Down` (bzw. über die Touch Bar) wurde
die Tastaturbeleuchtung **dunkler statt heller** und sprang schließlich auf 0.
Gleichzeitig blieb das Helligkeits-HUD leer und der Touch-Bar-Provider meldete
zeitweise `configured desktop provider is unavailable`.

## Ursache

Omarchy 4.6.1 liefert `/usr/bin/omarchy-brightness-keyboard` mit diesem
Aufruf-Vertrag:

```
omarchy-brightness-keyboard [--no-osd] <up|down|cycle|off|restore>
```

Der T1Bridge-Desktop-Provider fragt für das HUD aber **`status`** ab:

```bash
# /usr/lib/t1bridge-omarchy/desktop-provider, Zeile 75 ff.
show_keyboard_backlight() {
  percent=$(omarchy-brightness-keyboard status) || exit 1
  omarchy-osd -i keyboard -p "$percent"
}
```

`status` war nicht implementiert. Der Helfer prüft `off`/`restore`/`cycle`/`up`
und fällt für alles andere in den letzten `else`-Zweig – den **„dunkler“**-Zweig:

```bash
else
  new_brightness=$(( current_brightness - step ))
  (( new_brightness < 0 )) && new_brightness=0
fi
brightnessctl -d "$device" set "$new_brightness" >/dev/null
(( no_osd )) || omarchy-osd -i keyboard -p "$(( new_brightness * 100 / max_brightness ))"
```

Ein `status`-Aufruf hat also:

1. die Beleuchtung um eine Stufe **verringert** (bei 0 blieb sie 0),
2. auf **stdout nichts** geschrieben (die Prozentzahl ging ans OSD),
3. mit Exit-Code 0 geendet.

Der Provider bekam damit einen leeren String und konnte kein HUD zeichnen.
Das erklärt beide Symptome: Beleuchtung geht runter, Anzeige bleibt leer.

## Der Fix

Der Helfer bekommt einen **rein lesenden** `status`-Zweig, direkt nach der
Geräte-Erkennung:

```bash
if [[ $direction == "status" ]]; then
  # t1bridge-patch: keyboard backlight status
  # Read-only: report the current backlight percentage without changing it.
  status_max="$(brightnessctl -d "$device" max)" || exit 1
  status_current="$(brightnessctl -d "$device" get)" || exit 1
  [[ $status_max =~ ^[0-9]+$ && $status_max -gt 0 ]] || exit 1
  [[ $status_current =~ ^[0-9]+$ ]] || exit 1
  echo $(( status_current * 100 / status_max ))
  exit 0
fi
```

Eigenschaften:

- **read-only**: `brightnessctl get`, kein `set`.
- Gibt eine ganze Zahl 0–100 auf stdout aus, passend zu `omarchy-osd -p`.
- Bei ungültigen Werten Exit 1, damit der Provider sauber abbricht.
- Idempotent über den Marker `t1bridge-patch: keyboard backlight status`.

Verifiziert auf dieser Maschine (`spi::kbd_backlight`, Maximum 255):

| Rohwert | Ausgabe |
|---|---|
| 0 | 0 |
| 51 | 20 |
| 102 | 40 |
| 255 | 100 |

## Dateien

| Datei | Zweck |
|---|---|
| `/usr/local/share/omarchy-patches/keyboard-backlight-status.sh` | idempotenter Patch |
| `/etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook` | wendet den Patch nach jedem `omarchy`-Update erneut an |
| `/var/backups/omarchy-brightness-keyboard.orig` | Originaldatei vor dem ersten Patch |

Der pacman-Hook:

```ini
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = omarchy

[Action]
Description = Reapplying keyboard-backlight status patch to omarchy-brightness-keyboard...
When = PostTransaction
Exec = /usr/local/share/omarchy-patches/keyboard-backlight-status.sh
```

## Prüfen

```bash
# Aktueller Prozentwert, ohne die Beleuchtung zu ändern
omarchy-brightness-keyboard status

# Beweis, dass status nichts verändert
before=$(brightnessctl -d spi::kbd_backlight get); omarchy-brightness-keyboard status; after=$(brightnessctl -d spi::kbd_backlight get); echo "$before -> $after"
```

Erwartet: eine Zahl wie `31`, und `before` = `after`.

## Patch manuell erneut anwenden

```bash
sudo /usr/local/share/omarchy-patches/keyboard-backlight-status.sh
```

Das Skript bricht sauber ab, wenn der Marker schon vorhanden ist, und meldet
sich, wenn der Aufbau der Datei nicht mehr passt (dann hat Omarchy den Helfer
umgebaut – siehe unten).

## Rückbau / wenn Omarchy das upstream behebt

Wenn `omarchy-brightness-keyboard status` irgendwann von Omarchy selbst
unterstützt wird:

```bash
sudo rm /etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook
sudo cp -a /var/backups/omarchy-brightness-keyboard.orig /usr/bin/omarchy-brightness-keyboard
sudo rm /usr/local/share/omarchy-patches/keyboard-backlight-status.sh
```

Wichtig: Das gepatchte `omarchy-brightness-keyboard` ist eine **paketeigene
Datei**. Deshalb liegt der Patch außerhalb von `/usr/share/omarchy/` und wird
per pacman-Hook nach Upgrades erneut angewendet. Wenn ein Omarchy-Update die
Datei strukturell ändert, schlägt der Patch bewusst fehl, statt blind zu
editieren – dann Hook deaktivieren und Fix prüfen.

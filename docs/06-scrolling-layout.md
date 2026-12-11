# Scrolling-Layout (niri-artig)

Hyprland 0.57 bringt neben `dwindle` und `floating` ein **`scrolling`**-Layout
mit: Fenster liegen in Spalten, die Seite scrollt horizontal, Fokus wandert
von Spalte zu Spalte. Omarchy kann das pro Arbeitsbereich verwalten.

## Aktivieren

```bash
# Standard für alle Arbeitsbereiche ohne eigene Wahl
omarchy hyprland workspace layout default scrolling

# Aktuellen Arbeitsbereich sofort umstellen
omarchy hyprland workspace layout toggle scrolling
```

Auf dieser Maschine ist beides passiert: Standard = `scrolling`, und
Arbeitsbereich 1 läuft ebenfalls im Scrolling-Layout. Neue Arbeitsbereiche
übernehmen den Standard automatisch.

## Prüfen

```bash
omarchy hyprland workspace layout default    # -> scrolling
omarchy hyprland workspace layout current    # Layout des aktiven Bereichs
hyprctl activeworkspace -j | jq -r '.tiledLayout'
```

## Wie Omarchy das speichert

Unter `~/.local/state/omarchy/workspace-layouts/`:

```
default.lua        # o.workspace_mode({ default = "scrolling" })
<id>.lua           # eigene Wahl eines Arbeitsbereichs, z. B. 3.lua
```

Ein Arbeitsbereich ohne eigene Datei folgt `default.lua`. Wechselt man mit
`SUPER+L` (bzw. dem Layout-Menü) durch, wird die Wahl pro Arbeitsbereich
gespeichert; landet sie wieder auf dem Standard, wird die Datei entfernt.

Wichtig beim Ändern des Standards: Arbeitsbereiche mit Fenstern behalten ihr
Layout (sie werden als eigene Wahl gespeichert), damit laufende Arbeit nicht
umsortiert wird. Nur leere bzw. neue Bereiche übernehmen den neuen Standard
sofort.

## Feintuning

In `~/.config/hypr/looknfeel.lua`:

```lua
-- Nur eine Spalte pro Bildschirm statt zwei (Omarchy-Default: 0.49)
hl.config({
  scrolling = {
    column_width = 0.97,
  },
})
```

Weitere Optionen (`direction`, `focus_fit_method`, `follow_focus`,
`wrap_focus`, …) stehen in der
[Hyprland-Dokumentation](https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/).
Nach Änderungen:

```bash
hyprctl reload
hyprctl configerrors
```

## Zusammenspiel mit den Keybindings

- `SUPER+h/j/k/l` fokussiert links/unten/oben/rechts – im Scrolling-Layout
  bedeutet das: zwischen Spalten und innerhalb einer Spalte bewegen.
- `SUPER+Shift+h/j/k/l` verschiebt Fenster entsprechend.
- `SUPER+←/→` ändert die Breite (im Scrolling-Layout praktisch die
  Spaltenbreite), `SUPER+↑/↓` die Höhe.
- **`SUPER+L` wechselt das Layout nicht mehr** (das ist jetzt „Fokus rechts“).
  Layout durchwechseln: `XF86Display` (Taste mit Bildschirmsymbol), das
  Layout-Menü in der Leiste, oder:
  ```bash
  omarchy hyprland workspace layout toggle
  ```
  Rückwärts bleibt `SUPER+ALT+L`.

## Zurück zu Dwindle

```bash
omarchy hyprland workspace layout default dwindle
omarchy hyprland workspace layout toggle dwindle
```

Damit folgen neue Bereiche wieder Dwindle; der aktive Bereich wird sofort
umgestellt. Die gespeicherten Layout-Dateien werden dabei aufgeräumt.

## Warum Scrolling?

- Niri-artiges Arbeiten: neue Fenster öffnen sich als Spalte rechts, nichts
  wird ungefragt umverteilt.
- Auf dem 13"-Retina-Display mit zwei Spalten (`column_width = 0.49`) bleibt
  der Kontext sichtbar.
- Die Dusky-Vim-Bindings (`h/j/k/l`) passen gut zu spaltenbasierter Navigation.

Falls dir das Verhalten zu „weich“ ist oder Anwendungen beim Vollbild zicken:
zurück auf `dwindle`; die Keybindings funktionieren in beiden Layouts.

# Keybindings: Dusky-Kern auf Omarchy

Die Belegung stammt aus dem Dusky-Linux-Workflow
([dusklinux/dusky](https://github.com/dusklinux/dusky)) und liegt in
`~/.config/hypr/bindings.lua`. Omarchy lädt seine Defaults zuerst, diese Datei
danach – deshalb reichen `o.bind` (neu) und `o.rebind` (Default ersetzen).

## Belegung

### Apps

| Taste | Aktion | vorher |
|---|---|---|
| `SUPER+Q` | Terminal | Fenster schließen |
| `SUPER+W` | Browser | Fenster schließen |
| `SUPER+E` | Dateimanager | – |
| `SUPER+R` | Editor | – |

### Fenster

| Taste | Aktion | vorher |
|---|---|---|
| `SUPER+C` | Fenster schließen | Universell kopieren |
| `SUPER+A` | Vollbild | Alles auswählen |
| `SUPER+Shift+A` | Maximieren (volle Breite) | ChatGPT |
| `SUPER+Y` | Fensterteilung umschalten | – |
| `SUPER+D` | Smart Float (90 %, zentriert; erneut = kacheln) | – |
| `SUPER+Z` | Scratchpad umschalten | – |
| `SUPER+Shift+Z` | Ins Scratchpad verschieben | – |

### Fokus, Verschieben, Größe

| Taste | Aktion | vorher |
|---|---|---|
| `SUPER+h/j/k/l` | Fokus links/unten/oben/rechts | K: Tastenkürzel, J: Split, L: Layoutwechsel |
| `SUPER+Shift+h/j/k/l` | Fenster verschieben | – |
| `SUPER+←/→` | Breite verkleinern/vergrößern | Fokus links/rechts |
| `SUPER+↑/↓` | Höhe verkleinern/vergrößern | Fokus oben/unten |

### System

| Taste | Aktion | vorher |
|---|---|---|
| `ALT+1` | Netzwerk-Panel | – |
| `ALT+2` | Bluetooth-Panel | – |
| `ALT+3` | Audio-Panel | – |
| `ALT+Shift+Space` | Power-Menü | – |
| `Ctrl+Shift+Escape` | btop | – |
| `SUPER+Shift+K` | Tastenkürzel-Übersicht | – (Ersatz für `SUPER+K`) |

### Screenshots und OCR

| Taste | Aktion | vorher |
|---|---|---|
| `SUPER+S` | Screenshot: Bereich → Zwischenablage | Scratchpad |
| `SUPER+Shift+S` | Screenshot: Bereich speichern | Google Maps |
| `SUPER+T` | OCR: Bereich → Zwischenablage | Fenster floaten/kacheln |
| `SUPER+Shift+T` | OCR: ganzer Bildschirm → Zwischenablage | Aktivität |

`PRINT` bleibt Omarchys Screenshot. `SUPER+Shift+T` nutzt `grim` + `tesseract`
und die Sprachen aus `OMARCHY_OCR_LANGS` (Standard: `eng`).

## Bewusst nicht übernommen

Diese Omarchy-Tasten bleiben, weil sie hier besser passen oder Doppelbelegungen
vermeiden:

- `ALT+Space` – Diktat (Superwhisper)
- `ALT+Tab` – Fensterwechsel
- `SUPER+V` – Einfügen (Dusky hätte dort den Clipboard-Verlauf)
- `SUPER+M` – ins Dock minimieren (Dusky hätte dort Sperren)
- `SUPER+Escape` – Systemmenü
- `SUPER+Space` – Omarchy-Menü

## Wohin die ersetzten Funktionen gewandert sind

| Funktion | Neue Taste |
|---|---|
| Fenster schließen | `SUPER+C` (vorher Q/W) |
| Tastenkürzel-Übersicht | `SUPER+Shift+K` (vorher K) |
| Fensterteilung | `SUPER+Y` (vorher J) |
| Floaten | `SUPER+D` (Smart Float, vorher T) |
| Scratchpad | `SUPER+Z` (vorher S) |
| Layout durchwechseln | `XF86Display` bzw. `SUPER+Alt+L` (rückwärts); vorher `SUPER+L` |
| Fokus | `SUPER+hjkl` (vorher Pfeile) |
| „Alles auswählen“ | keine globale Taste mehr; in Apps `CTRL+A` |

## Technische Details

- **Hyprland 0.57** benutzt Lua-Dispatcher (`hl.dsp.window.close()`,
  `hl.dsp.focus({ direction = "l" })`, …). Die Datei nutzt dieselbe API wie
  Omarchys Defaults.
- `o.rebind` ruft intern `hl.unbind` auf und ersetzt die Taste sauber; es
  bleiben keine Doppelbelegungen zurück.
- Smart Float ist ein eigenes Skript:
  `~/.local/bin/hypr-smart-float`. Es floatet das aktive Fenster auf 90 % des
  Monitors und zentriert es; ein zweiter Druck kachelt es wieder.
- Beschreibungen sind deutsch, damit sie im Keybindings-Menü so erscheinen.

## Validieren

Nach jeder Änderung:

```bash
hyprctl reload
hyprctl configerrors          # muss leer sein
omarchy menu keybindings --print
```

Doppelbelegungen finden:

```bash
omarchy menu keybindings --print |
  awk -F'→' '{k=$1; gsub(/[ \t]+$/,"",k); c[k]++} END {for (k in c) if (c[k]>1) print c[k], "x", k}'
```

Übrig bleiben nur Omarchys gewollte Paare (`ALT+Space` Press/Release für das
Diktat, `ALT+Tab`/`Shift+Alt+Tab` für Fensterwechsel, `Alt_R`/`ISO_Level3_Shift`
für Push-to-Talk).

## Installieren / Zurücksetzen

```bash
./install.sh keybindings
```

Das sichert eine vorhandene `bindings.lua` als `bindings.lua.bak.<timestamp>`,
kopiert die Repo-Version und lädt Hyprland neu. Zum Zurücksetzen einfach das
Backup zurückkopieren und `hyprctl reload` ausführen. Ein kompletter Reset
wäre `omarchy refresh hyprland` (setzt **alle** Hyprland-Dateien zurück).

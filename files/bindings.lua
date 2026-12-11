-- Persönliche Keybindings: Dusky-Kern auf Omarchy.
--
-- Übernommen aus der Dusky-Linux-Belegung (github.com/dusklinux/dusky):
-- Apps auf SUPER+Q/W/E/R, vim-Fokus auf hjkl, Fensteraktionen, ALT+1/2/3 für
-- Netzwerk/Bluetooth/Audio, Power-Menü, btop, Screenshots und OCR.
--
-- Bewusst bei Omarchy geblieben: ALT+SPACE (Diktat), ALT+TAB (Fensterwechsel),
-- SUPER+V (Einfügen), SUPER+M (ins Dock minimieren), SUPER+ESCAPE (Systemmenü).
--
-- Aktuelle Belegung anzeigen:
--   omarchy menu keybindings --print

local home = os.getenv("HOME")

-- ---------------------------------------------------------------------------
-- Apps (Dusky: SUPER+Q/W/E/R)
-- ---------------------------------------------------------------------------

o.rebind("SUPER + Q", "Terminal", o.launch_terminal())          -- war: Fenster schließen
o.rebind("SUPER + W", "Browser", { omarchy = "browser" })       -- war: Fenster schließen
o.bind("SUPER + E", "Dateimanager", { omarchy = "files" })
o.bind("SUPER + R", "Editor", { omarchy = "editor" })

-- ---------------------------------------------------------------------------
-- Fenster (Dusky: C schließen, A Vollbild, Shift+A maximieren, Y Split,
--          D Float, Z Scratchpad)
-- ---------------------------------------------------------------------------

o.rebind("SUPER + C", "Fenster schließen", hl.dsp.window.close())          -- war: Universell kopieren
o.rebind("SUPER + A", "Vollbild", hl.dsp.window.fullscreen({ mode = "fullscreen" })) -- war: Alles auswählen
o.rebind("SUPER + SHIFT + A", "Maximieren (volle Breite)", hl.dsp.window.fullscreen({ mode = "maximized" })) -- war: ChatGPT
o.bind("SUPER + Y", "Fensterteilung umschalten", hl.dsp.layout("togglesplit"))
o.bind("SUPER + D", "Schweben (90 %, zentriert)", home .. "/.local/bin/hypr-smart-float")
o.bind("SUPER + Z", "Scratchpad umschalten", hl.dsp.workspace.toggle_special("scratchpad"))
o.bind("SUPER + SHIFT + Z", "Ins Scratchpad verschieben", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

-- SUPER+K ist jetzt "Fokus oben"; die Tastenkürzel-Übersicht liegt auf SUPER+Shift+K.
o.bind("SUPER + SHIFT + K", "Tastenkürzel", { menu = "learn.keybindings" })

-- ---------------------------------------------------------------------------
-- Vim-Fokus (Dusky: SUPER+hjkl)
-- ---------------------------------------------------------------------------

o.bind("SUPER + H", "Fokus links", hl.dsp.focus({ direction = "l" }), { repeating = true })
o.rebind("SUPER + J", "Fokus unten", hl.dsp.focus({ direction = "d" }), { repeating = true })  -- war: Fensterteilung umschalten
o.rebind("SUPER + K", "Fokus oben", hl.dsp.focus({ direction = "u" }), { repeating = true })   -- war: Tastenkürzel-Menü
o.rebind("SUPER + L", "Fokus rechts", hl.dsp.focus({ direction = "r" }), { repeating = true }) -- war: Arbeitsbereich-Layout wechseln

-- Fenster verschieben (Dusky: SUPER+Shift+hjkl)
o.bind("SUPER + SHIFT + H", "Fenster nach links", hl.dsp.window.move({ direction = "l" }), { repeating = true })
o.bind("SUPER + SHIFT + J", "Fenster nach unten", hl.dsp.window.move({ direction = "d" }), { repeating = true })
o.bind("SUPER + SHIFT + K", "Fenster nach oben", hl.dsp.window.move({ direction = "u" }), { repeating = true })
o.bind("SUPER + SHIFT + L", "Fenster nach rechts", hl.dsp.window.move({ direction = "r" }), { repeating = true })

-- Größe ändern (Dusky: SUPER+Pfeiltasten)
o.rebind("SUPER + LEFT", "Breite verkleinern", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })  -- war: Fokus links
o.rebind("SUPER + RIGHT", "Breite vergrößern", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { repeating = true })   -- war: Fokus rechts
o.rebind("SUPER + UP", "Höhe verkleinern", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })     -- war: Fokus oben
o.rebind("SUPER + DOWN", "Höhe vergrößern", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { repeating = true })     -- war: Fokus unten

-- ---------------------------------------------------------------------------
-- Systempanels (Dusky: ALT+1/2/3)
-- ---------------------------------------------------------------------------

o.bind("ALT + 1", "Netzwerk", { panel = "omarchy.network" })
o.bind("ALT + 2", "Bluetooth", { panel = "omarchy.bluetooth" })
o.bind("ALT + 3", "Audio", { panel = "omarchy.audio" })

-- Power-Menü (Dusky: ALT+Shift+Space) und Systemmonitor (Dusky: Ctrl+Shift+Escape)
o.bind("ALT + SHIFT + SPACE", "Power-Menü", { menu = "system" })
o.bind("CTRL + SHIFT + ESCAPE", "Systemmonitor (btop)", { tui = "btop" })

-- ---------------------------------------------------------------------------
-- Screenshots und OCR (Dusky: SUPER+S / SUPER+Shift+S / SUPER+T)
-- ---------------------------------------------------------------------------

o.rebind("SUPER + S", "Screenshot: Bereich in Zwischenablage", "omarchy capture screenshot region copy")        -- war: Scratchpad
o.rebind("SUPER + SHIFT + S", "Screenshot: Bereich speichern", "omarchy capture screenshot region save")        -- war: Google Maps
o.rebind("SUPER + T", "OCR: Bereich als Text kopieren", "omarchy capture text") -- war: Fenster schwebend/kachelnd umschalten
o.rebind("SUPER + SHIFT + T", "OCR: ganzer Bildschirm als Text", [[grim - | tesseract stdin stdout --oem 1 --psm 6 -l "${OMARCHY_OCR_LANGS:-eng}" --dpi 300 2>/dev/null | wl-copy]]) -- war: Aktivität

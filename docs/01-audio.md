# Audio: CS8409 / CS42L83

## Symptom

Nach der Installation von Omarchy gab es nur HDMI-Audio. Die internen
Lautsprecher, die Kopfhörerbuchse und das Mikrofon fehlten, weil der
HDA-Codec des Boards nicht vollständig gebunden wurde.

## Ursache

Das MacBookPro13,2 nutzt einen **Cirrus Logic CS8409** mit **CS42L83**-Companion.
Der Hauptline-Treiber `snd-hda-codec-cs8409` kann diesen Verbund nicht allein
initialisieren: Apple-spezifische Pin-Belegungen, Sense-Fixups und die
Codec-Konfiguration fehlen. Ohne sie erscheint keine „CS8409/CS42L83 Analog“-
Karte, sondern nur HDMI.

Die Lösung ist der gepflegte Apple-Codec aus
[`davidjo/snd_hda_macbookpro`](https://github.com/davidjo/snd_hda_macbookpro)
(Commit `89b22ff90b86468b186706861dd18663562defa7`, GPL-2.0), gebaut als
DKMS-Modul gegen den laufenden Kernel.

## Was auf dieser Maschine installiert ist

| Ding | Wert |
|---|---|
| DKMS-Modul | `snd-hda-macbookpro` **0.1.20261205** |
| Quelle | `/usr/src/snd-hda-macbookpro-0.1.20261205` |
| Kernel | `7.3.6-17-omarchy` |
| Gebautes Modul | `snd-hda-codec-cs8409` (DKMS, `updates/dkms`) |
| Paketverwaltung | **nicht** in pacman – reines DKMS aus lokalem Quellbaum |

Der Quellbaum enthält zwei HDA-Bäume (`hda-7.2`, `hda-7.3`) und wählt beim Bau
den passenden. Gebaut wird mit:

```make
CFLAGS_MODULE='-DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1'
```

Die Herkunft und die Patch-Historie stehen ausführlich in
`/usr/src/snd-hda-macbookpro-0.1.20261205/PROVENANCE.md`. Kurzfassung:

- `0.1.20261101`: Resume-Reinitialisierung nach S3 (Lautsprecher waren nach
  Suspend stumm) und Fix für einen zweiten Probe (`-EINVAL`).
- `0.1.20261205`: Linux-7.3-HDA-Baum, Anpassung an die neue
  `jacktbl`-Linked-List-API. **Nur kompiliert getestet**, Hardware-Test auf
  dieser Maschine lief positiv.

## Prüfen

```bash
# Codec und Module
aplay -l | grep -i 'CS8409'
lsmod | grep cs8409
dkms status | grep snd-hda-macbookpro

# PipeWire
pactl list short sinks | grep analog
systemctl --user is-active pipewire wireplumber
```

Erwartet:

```
Karte 0: PCH [HDA Intel PCH], Gerät 0: CS8409/CS42L83 Analog [CS8409/CS42L83 Analog]
snd-hda-macbookpro/0.1.20261205, 7.3.6-17-omarchy, x86_64: installed
alsa_output.pci-0000_00_1f.3.analog-stereo  PipeWire ...
```

## Tests

**Wichtig:** Nie direkt auf `hw:0,0` oder `plughw:0,0` spielen. Der Apple-Codec
hat keine direkte Hardware-Lautstärkeregelung; ein voller Pegel kann die
Lautsprecher belasten. Immer über PipeWire und leise anfangen.

```bash
# Leise, über den Standard-Sink (PipeWire)
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%
speaker-test -c 2 -t sine -l 1

# Mikrofon
arecord -d 5 -f cd /tmp/mic-test.wav
aplay /tmp/mic-test.wav
```

Lautstärke und Stummschaltung danach wie gewohnt über die Medientasten, das
Audio-Panel (`SUPER+CTRL+A`) oder `wpctl`.

## Wartung

- **Jeder Kernel-Update:** DKMS baut automatisch neu. Prüfen mit
  `dkms status`. Schlägt der Bau fehl, fehlt nach dem Neustart der Ton.
- **Kernel-Sprung auf eine neue Major/Minor-Version:** Der Quellbaum ist gegen
  die HDA-API von 7.2/7.3 gebaut. Bei einem größeren Sprung muss der Baum
  aktualisiert werden (Upstream-Commit ziehen, `hda-<version>` ergänzen,
  `dkms.conf` anpassen, neu bauen). Nicht blind weiterverwenden.
- **Nach Suspend:** Der lokale Patch initialisiert den Codec beim Resume neu.
  Falls der Ton trotzdem fehlt: einmal `sudo modprobe -r snd_hda_intel &&
  sudo modprobe snd_hda_intel` oder neu starten.
- **Kopfhörer:** Rauschen und Sleep-Verhalten sind laut PROVENANCE nicht
  vollständig verifiziert. Bei Auffälligkeiten erst leise testen.

## Warum kein Paket?

Der Quellbaum wurde lokal als DKMS-Modul registriert; es gibt (Stand heute)
kein pacman-Paket dafür auf dieser Maschine. Dadurch taucht es in
`pacman -Qm` nicht auf, wird aber von `dkms` verwaltet und bei Kernel-Updates
automatisch neu gebaut. Wenn du es reproduzierbarer willst: ein kleines
PKGBUILD mit dem Quellbaum als `source=()` und `dkms install` wäre der nächste
Schritt; die Doku hier beschreibt den funktionierenden Ist-Zustand.

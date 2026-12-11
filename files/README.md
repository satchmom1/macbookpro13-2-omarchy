# Dateien in diesem Ordner

Kopien der Dateien, die auf der Maschine tatsächlich in Betrieb sind. Sie sind
so abgelegt, wie `install.sh` sie erwartet.

| Datei | Ziel auf der Maschine | installiert von |
|---|---|---|
| `keyboard-backlight-status.sh` | `/usr/local/share/omarchy-patches/keyboard-backlight-status.sh` | `./install.sh backlight` |
| `90-omarchy-brightness-keyboard.hook` | `/etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook` | `./install.sh backlight` |
| `40-t1bridge-omarchy` | `~/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy` | `./install.sh touchbar` |
| `bindings.lua` | `~/.config/hypr/bindings.lua` | `./install.sh keybindings` |
| `hypr-smart-float` | `~/.local/bin/hypr-smart-float` | `./install.sh keybindings` |
| `pam/omarchy-lock-fingerprint` | `/etc/pam.d/omarchy-lock-fingerprint` | manuell, siehe [docs/04](../docs/04-touch-id.md) |
| `pam/sudo.example` | Referenz für `/etc/pam.d/sudo` | manuell |
| `pam/polkit-1.example` | Referenz für `/etc/pam.d/polkit-1` | manuell |
| `t1bridge-diagnostics.conf` | optional `/etc/t1bridge/diagnostics.conf` | manuell |
| `snd-hda-macbookpro.dkms.conf` | Referenz für `/usr/src/snd-hda-macbookpro-<version>/dkms.conf` | siehe [docs/01](../docs/01-audio.md) |

Die PAM-Dateien sind **Beispiele**, keine Drop-in-Dateien: Sie enthalten
Omarchys eigenen Lid-Check (`omarchy-hw-laptop-closed`) und den
`system-auth`-Stack dieser Maschine. Wer sie übernimmt, sollte die eigene
`/etc/pam.d/sudo` vorher sichern und Zeile für Zeile vergleichen.

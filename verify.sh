#!/bin/bash
# Prüft den Zustand aller Komponenten. Ändert nichts, braucht kein root.
set -u

fail=0

section() {
  printf '\n== %s ==\n' "$1"
}

ok() {
  printf '  ok    %s\n' "$1"
}

bad() {
  printf '  FEHLT %s\n' "$1"
  fail=1
}

check() {
  local label=$1
  shift
  if "$@" >/dev/null 2>&1; then ok "$label"; else bad "$label"; fi
}

check_shell() {
  local label=$1 command=$2
  if bash -c "$command" >/dev/null 2>&1; then ok "$label"; else bad "$label"; fi
}

section "System"
printf '  Omarchy:   %s\n' "$(omarchy version 2>/dev/null || echo '?')"
printf '  Kernel:    %s\n' "$(uname -r)"
printf '  Hyprland:  %s\n' "$(hyprctl version 2>/dev/null | head -1 || echo '?')"
printf '  Modell:    %s\n' "$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo '?')"

section "Audio (CS8409/CS42L83)"
check_shell "Codec CS8409/CS42L83 sichtbar" "aplay -l | grep -q 'CS8409/CS42L83'"
check_shell "Modul snd_hda_codec_cs8409 geladen" "lsmod | grep -q '^snd_hda_codec_cs8409'"
check_shell "DKMS-Modul installiert" "dkms status | grep -q '^snd-hda-macbookpro/.*installed'"
check "PipeWire läuft" systemctl --user is-active --quiet pipewire
check "WirePlumber läuft" systemctl --user is-active --quiet wireplumber

section "Touch Bar (T1Bridge)"
check "t1-touchbar-hw.service" systemctl is-active --quiet t1-touchbar-hw.service
check "t1-touchbar.service (user)" systemctl --user is-active --quiet t1-touchbar.service
check "t1-touchid-auth.socket" systemctl is-active --quiet t1-touchid-auth.socket
check "t1bridge-fingerprint.socket" systemctl is-active --quiet t1bridge-fingerprint.socket
check_shell "Desktop-Provider verfügbar" "/usr/lib/t1bridge-omarchy/desktop-provider v1 status | grep -q '^T1BRIDGE-DESKTOP 1'"
check "Post-Boot-Hook installiert" test -x "$HOME/.config/omarchy/hooks/post-boot.d/40-t1bridge-omarchy"

section "Tastaturbeleuchtung"
check_shell "status liefert Prozentwert" "omarchy-brightness-keyboard status | grep -Eq '^[0-9]+\$'"
check_shell "Patch-Marker vorhanden" "grep -q 't1bridge-patch' /usr/bin/omarchy-brightness-keyboard"
check "pacman-Hook installiert" test -f /etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook
printf '  aktuell:   %s %%\n' "$(omarchy-brightness-keyboard status 2>/dev/null || echo '?')"

section "Touch ID"
check "libfprint-t1bridge" pacman -Qq libfprint-t1bridge
check "fprintd-t1bridge" pacman -Qq fprintd-t1bridge
check_shell "Fingerprint enrollt" "fprintd-list \"\$USER\" | grep -qE '^[[:space:]]+- #'"
check_shell "PAM sudo mit pam_fprintd" "grep -q 'pam_fprintd.so' /etc/pam.d/sudo"
check_shell "PAM polkit mit pam_fprintd" "grep -q 'pam_fprintd.so' /etc/pam.d/polkit-1"
check "Sperrbildschirm-PAM vorhanden" test -f /etc/pam.d/omarchy-lock-fingerprint

section "Keybindings und Layout"
check "bindings.lua vorhanden" test -f "$HOME/.config/hypr/bindings.lua"
check "Smart-Float ausführbar" test -x "$HOME/.local/bin/hypr-smart-float"
check_shell "Hyprland ohne Konfigurationsfehler" '[ -z "$(hyprctl configerrors 2>/dev/null)" ]'
printf '  Standard-Layout:   %s\n' "$(omarchy hyprland workspace layout default 2>/dev/null || echo '?')"
printf '  Aktueller Bereich:  %s\n' "$(omarchy hyprland workspace layout current 2>/dev/null || echo '?')"

printf '\n'
if (( fail )); then
  echo "Mindestens eine Prüfung ist fehlgeschlagen. Details: docs/07-maintenance.md"
  exit 1
fi

echo "Alles in Ordnung."

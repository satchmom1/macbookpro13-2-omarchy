#!/bin/bash
# Idempotenter Installer für die Fixes aus diesem Repo.
#
#   ./install.sh check          Status prüfen (kein root nötig)
#   ./install.sh backlight      Backlight-Patch + pacman-Hook (root)
#   ./install.sh touchbar       Post-Boot-Hook für die Touch Bar
#   ./install.sh keybindings    Dusky-Bindings + Smart-Float-Skript
#   ./install.sh layout         Scrolling-Layout aktivieren
#   ./install.sh all            alles außer PAM (siehe docs/04)
#   ./install.sh pam            nur die PAM-Anleitung anzeigen
#
# PAM wird bewusst nicht automatisch verändert. Die Schritte stehen in
# docs/04-touch-id.md und unter "./install.sh pam".

set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
action=${1:-help}

usage() {
  sed -n '2,14p' "$here/install.sh" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

require_user() {
  if (( EUID == 0 )); then
    echo "Diesen Schritt als Desktop-Benutzer ausführen, nicht mit sudo." >&2
    exit 1
  fi
}

install_backlight() {
  local patch_dir=/usr/local/share/omarchy-patches
  local patch=$patch_dir/keyboard-backlight-status.sh
  local hook=/etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook
  local helper=/usr/bin/omarchy-brightness-keyboard

  if (( EUID != 0 )); then
    exec sudo -- "$0" backlight
  fi

  [[ -f $helper ]] || { echo "Fehler: $helper fehlt (kein Omarchy?)" >&2; exit 1; }

  install -d -m 0755 "$patch_dir"
  install -m 0755 "$here/files/keyboard-backlight-status.sh" "$patch"

  if [[ ! -f /var/backups/omarchy-brightness-keyboard.orig ]]; then
    install -d -m 0755 /var/backups
    cp -a "$helper" /var/backups/omarchy-brightness-keyboard.orig
    echo "Original gesichert: /var/backups/omarchy-brightness-keyboard.orig"
  fi

  "$patch"
  install -m 0644 "$here/files/90-omarchy-brightness-keyboard.hook" "$hook"

  echo -n "Backlight-Status jetzt: "
  "$helper" status || echo "n/a"
  echo "Patch und pacman-Hook installiert."
}

install_touchbar() {
  require_user

  local dir=$HOME/.config/omarchy/hooks/post-boot.d
  local target=$dir/40-t1bridge-omarchy

  install -d -m 0755 "$dir"
  if [[ -f $target ]] && ! cmp -s "$here/files/40-t1bridge-omarchy" "$target"; then
    cp -a "$target" "$target.bak.$(date +%s)"
    echo "Vorhandenen Hook gesichert: $target.bak.*"
  fi
  install -m 0755 "$here/files/40-t1bridge-omarchy" "$target"
  echo "Touch-Bar-Hook installiert: $target"

  if [[ -n ${OMARCHY_PATH:-} && -n ${WAYLAND_DISPLAY:-} && -x /usr/lib/t1bridge-omarchy/session-start ]]; then
    /usr/lib/t1bridge-omarchy/session-start --autostart || true
  else
    echo "Hinweis: außerhalb einer grafischen Sitzung wird der Hook erst beim nächsten Login aktiv."
  fi
}

install_keybindings() {
  require_user

  local bindings=$HOME/.config/hypr/bindings.lua

  install -d -m 0755 "$HOME/.local/bin"
  install -m 0755 "$here/files/hypr-smart-float" "$HOME/.local/bin/hypr-smart-float"

  if [[ -f $bindings ]] && cmp -s "$here/files/bindings.lua" "$bindings"; then
    echo "bindings.lua ist bereits aktuell."
  else
    if [[ -f $bindings ]]; then
      cp -a "$bindings" "$bindings.bak.$(date +%s)"
      echo "Vorhandene bindings.lua gesichert: $bindings.bak.*"
    fi
    install -d -m 0755 "$(dirname "$bindings")"
    install -m 0644 "$here/files/bindings.lua" "$bindings"
    echo "Keybindings installiert: $bindings"
  fi

  if command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl reload >/dev/null 2>&1 || true
    sleep 1
    local errors
    errors=$(hyprctl configerrors 2>/dev/null || true)
    if [[ -n $errors ]]; then
      echo "Hyprland meldet Konfigurationsfehler:" >&2
      echo "$errors" >&2
      exit 1
    fi
    echo "Hyprland neu geladen, keine Konfigurationsfehler."
  fi
}

install_layout() {
  require_user

  omarchy hyprland workspace layout default scrolling
  if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    omarchy hyprland workspace layout toggle scrolling
  fi
  echo "Scrolling-Layout aktiv (Standard und aktueller Arbeitsbereich)."
}

show_pam() {
  cat <<'EOF'
Touch ID / PAM wird nicht automatisch verändert. Die vollständigen Schritte
stehen in docs/04-touch-id.md. Kurzfassung:

1. Pakete prüfen (T1Bridge-Varianten müssen installiert sein):

     pacman -Q libfprint-t1bridge fprintd-t1bridge

   NICHT `omarchy-setup-security-fingerprint` ausführen, es würde das
   Stock-fprintd installieren und fprintd-t1bridge ersetzen.

2. In /etc/pam.d/sudo und /etc/pam.d/polkit-1 je eine Zeile ergänzen,
   direkt nach dem omarchy-hw-laptop-closed-Check und vor dem Passwort-Stack:

     auth      sufficient pam_fprintd.so

   Vorher sichern:

     sudo cp -a /etc/pam.d/sudo /etc/pam.d/sudo.bak.$(date +%s)
     sudo cp -a /etc/pam.d/polkit-1 /etc/pam.d/polkit-1.bak.$(date +%s)

3. Für den Sperrbildschirm (nur wenn Fingerprints dort erlaubt sein sollen):

     sudo cp files/pam/omarchy-lock-fingerprint /etc/pam.d/omarchy-lock-fingerprint
     sudo chmod 0644 /etc/pam.d/omarchy-lock-fingerprint

4. Finger enrollen und testen:

     fprintd-enroll
     fprintd-verify
     sudo -k && sudo true

Referenzdateien: files/pam/sudo.example, files/pam/polkit-1.example,
files/pam/omarchy-lock-fingerprint
EOF
}

case $action in
  check|verify)
    exec "$here/verify.sh"
    ;;
  backlight)
    install_backlight
    ;;
  touchbar)
    install_touchbar
    ;;
  keybindings)
    install_keybindings
    ;;
  layout)
    install_layout
    ;;
  pam)
    show_pam
    ;;
  all)
    require_user
    install_backlight
    install_touchbar
    install_keybindings
    install_layout
    "$here/verify.sh" || true
    ;;
  help|-h|--help)
    usage 0
    ;;
  *)
    echo "Unbekannter Befehl: $action" >&2
    usage 1
    ;;
esac

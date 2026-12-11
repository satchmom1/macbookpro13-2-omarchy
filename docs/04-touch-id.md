# Touch ID (Apple T1)

## Warum eigene Pakete?

Der Fingerprintsensor im MacBook Pro 2016 hängt am **T1**. Standard-
`libfprint` kann ihn nicht ansprechen, weil die T1-Bridge den Sensor über eine
eigene Schnittstelle bereitstellt. Deshalb kommen auf dieser Maschine die
T1Bridge-Varianten zum Einsatz:

| Paket | Version | ersetzt / stellt bereit |
|---|---|---|
| `libfprint-t1bridge` | 1.94.100-20 | `libfprint=1.94.100`, `libfprint-2.so=2-64` |
| `fprintd-t1bridge` | 1.94.5-17 | `fprintd=1.94.5` |

Stock-`libfprint` und Stock-`fprintd` wurden hier **nie** installiert. Die
T1Bridge-Pakete sind „Unknown Packager“ (lokal gebaut) und stammen aus dem
T1Bridge-Projekt.

## Enrollment

Auf dieser Maschine ist **`right-index-finger`** enrollt:

```bash
fprintd-list "$USER"
# Fingerprints for user ... on Apple Touch ID (press):
#  - #0: right-index-finger
```

Neu enrollen:

```bash
fprintd-enroll          # fordert mehrere Berührungen an
fprintd-verify          # testet den Sensor
fprintd-delete right-index-finger   # nur wenn du neu anfangen willst
```

Der Sensor ist ein „press“-Sensor: Finger auflegen, kurz warten, abheben, bei
Bedarf wiederholen. Die Daten liegen unter `/var/lib/fprint/` und gehören
`fprintd`; nicht löschen.

## PAM: sudo, polkit, Sperrbildschirm

Die Authentifizierung läuft über `pam_fprintd.so` **vor** dem Passwort-Stack.
Der Passwort-Fallback bleibt erhalten, weil der Modul-Stack mit `sufficient`
arbeitet: Schlägt der Finger ab oder ist kein Sensor da, geht es normal mit
dem Passwort weiter.

### `/etc/pam.d/sudo`

```pam
auth      [success=1 default=ignore] pam_exec.so quiet /usr/bin/omarchy-hw-laptop-closed
auth      sufficient pam_fprintd.so
#%PAM-1.0
auth		include		system-auth
account		include		system-auth
session		include		system-auth
session		optional	pam_systemd.so class=none
```

### `/etc/pam.d/polkit-1`

```pam
auth      [success=1 default=ignore] pam_exec.so quiet /usr/bin/omarchy-hw-laptop-closed
auth      sufficient pam_fprintd.so
auth      include system-auth

account   include system-auth
password  include system-auth
session   include system-auth
```

Die Zeile mit `omarchy-hw-laptop-closed` ist Omarchys eigener Lid-Check und
bleibt unverändert. Wichtig ist nur die zweite Zeile.

### `/etc/pam.d/omarchy-lock-fingerprint`

Diese Datei existiert nur, wenn Fingerprints am Sperrbildschirm erlaubt sein
sollen. Omarchy prüft beim Sperren, ob die Datei da ist **und**
`fprintd-list "$USER"` einen Finger findet; erst dann wird der Finger-Service
verwendet.

```pam
#%PAM-1.0
auth       required    pam_fprintd.so max-tries=3 timeout=10
account    include     system-local-login
```

Der Sperrbildschirm nutzt weiterhin `/etc/pam.d/omarchy-lock-password` als
Passwort-Fallback (siehe Omarchys `lock/Service.qml`).

## Prüfen

```bash
# Sensor und enrollte Finger
fprintd-list "$USER"
fprintd-verify

# sudo wirklich testen (Passwort-Cache leeren)
sudo -k && sudo true

# Dienste
systemctl status fprintd t1bridge-fingerprint.socket t1-touchid-auth.socket
```

Beim `sudo`-Test den Finger auflegen; danach sollte `sudo` ohne Passwort
durchlaufen. Alternativ das Passwort eingeben – auch das muss weiterhin gehen.

## Was du nicht tun solltest

**Nicht** `omarchy-setup-security-fingerprint` ausführen. Das Skript installiert
(in dieser Omarchy-Version) `libfprint-git fprintd usbutils`. Es erkennt zwar,
dass `libfprint` bereits von `libfprint-t1bridge` bereitgestellt wird, installiert
aber trotzdem das Stock-`fprintd`. Da `fprintd-t1bridge` `fprintd=1.94.5`
bereitstellt, würde pacman das T1Bridge-Paket ersetzen – Touch ID wäre kaputt.
Die PAM-Stacks werden hier bewusst manuell gepflegt.

Ebenso nicht:

- `pacman -S libfprint fprintd` (Stock) – ersetzt die T1Bridge-Varianten.
- `/etc/pam.d/sudo` komplett ersetzen – der Lid-Check und der Rest des
  Omarchy-Stacks gehören dazu.
- Fingerprint-Daten in `/var/lib/fprint` löschen.

## Bekannte Grenzen

- **Suspend/Resume:** Nach dem Aufwachen funktioniert Touch ID oft nicht
  zuverlässig (T1-Zustand). Passwort verwenden oder neu einloggen.
- **Nach größeren Updates:** Das erste Enrollment kann einmal fehlschlagen.
  Einfach erneut `fprintd-enroll` ausführen; die T1-Bridge braucht manchmal
  einen zweiten Anlauf.
- **Kein Sensor gefunden:** `systemctl status fprintd` und
  `journalctl -u fprintd -b` prüfen. Oft hilft
  `systemctl restart fprintd` bzw. ein Neustart.
- **Keybag:** `t1bridge-keybag.service` ist deaktiviert; die Keybag-Funktion
  läuft über `t1-touchid-auth.socket`. Wenn die Entsperrung hängt, zuerst
  `systemctl status t1-touchid-auth.socket` ansehen.

Die Referenzdateien liegen unter `files/pam/` in diesem Repo.

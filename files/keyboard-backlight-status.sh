#!/bin/bash
# Idempotent patch: add a read-only "status" operation to Omarchy's
# keyboard-backlight helper. Without it, `omarchy-brightness-keyboard status`
# falls through to the "down" branch and turns the backlight off (and reports
# 0 to the Touch Bar OSD).
#
# Re-applied automatically after an "omarchy" package upgrade by the pacman
# hook in /etc/pacman.d/hooks/90-omarchy-brightness-keyboard.hook.

set -euo pipefail

target=/usr/bin/omarchy-brightness-keyboard

if grep -q 't1bridge-patch: keyboard backlight status' "$target"; then
    exit 0
fi

python3 - "$target" <<'PY'
import os
import sys
import tempfile

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as handle:
    source = handle.read()

needle = 'fi\n\n# The level from before'
if needle not in source:
    raise SystemExit("unexpected layout of omarchy-brightness-keyboard")

block = '''fi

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

# The level from before'''

source = source.replace(needle, block, 1)

mode = os.stat(path).st_mode
descriptor, temporary = tempfile.mkstemp(
    dir=os.path.dirname(path), prefix=".omarchy-brightness-keyboard."
)
try:
    with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
        handle.write(source)
    os.chmod(temporary, mode)
    os.replace(temporary, path)
except BaseException:
    try:
        os.unlink(temporary)
    except OSError:
        pass
    raise
PY

echo "Patched $target: added read-only 'status' operation."

#!/usr/bin/env bash
# psportaljb - check / obtain root ADB on the Portal (Linux/macOS host).
# First make the Portal visible:
#   USB:      on the Portal, Quick Settings -> "USB Hub" tile -> switch to "USB-C"
#   Wireless: Developer options -> Wireless debugging (pair first with code+pairing port,
#              then use the connect IP:port from the main screen)
set -euo pipefail

SERIAL="${1:-}"
if [ -z "$SERIAL" ]; then
  mapfile -t DEVS < <(adb devices | awk 'NR>1 && $2=="device" {print $1}')
  for d in "${DEVS[@]:-}"; do
    if adb -s "$d" shell getprop ro.product.model 2>/dev/null | grep -q "PlayStation Portal"; then
      SERIAL="$d"; break
    fi
  done
fi

if [ -z "${SERIAL:-}" ]; then
  echo "No PlayStation Portal found by adb."
  echo "USB:      on the Portal pull down Quick Settings and tap the 'USB Hub' tile until it says 'USB-C' (sys.qhen.usb_device_mode=1)."
  echo "Wireless: Developer options -> Wireless debugging -> pair (code + pairing port), then use the main screen's IP:port."
  adb devices -l || true
  exit 1
fi

echo "Portal: $SERIAL"
UIDLINE="$(adb -s "$SERIAL" shell id 2>&1 | head -1)"
echo "before: $UIDLINE"
if ! echo "$UIDLINE" | grep -q 'uid=0(root)'; then
  echo "running adb root..."
  adb -s "$SERIAL" root 2>&1 || true
  sleep 3
  UIDLINE="$(adb -s "$SERIAL" shell id 2>&1 | head -1)"
  echo "after:  $UIDLINE"
fi
if echo "$UIDLINE" | grep -q 'uid=0(root)'; then
  echo "ROOT OK"
else
  echo "Not root. ro.debuggable should be 1 on the Q-HEN GSI; check 'adb -s $SERIAL shell getprop ro.debuggable'."
  exit 2
fi

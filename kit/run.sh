#!/usr/bin/env bash
# psportaljb kit - macOS/Linux server launcher
# Ports 53/443 need elevation on macOS/Linux: run with sudo if binding fails.
set -euo pipefail
KIT="$(cd "$(dirname "$0")" && pwd)"

PY="python3"
[ -x "$KIT/.venv/bin/python" ] && PY="$KIT/.venv/bin/python"

"$PY" "$KIT/stage.py"

# LAN IPv4 (first non-loopback)
LANIP="$($PY - <<'EOF'
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    s.connect(("8.8.8.8", 80)); print(s.getsockname()[0])
except OSError:
    print("127.0.0.1")
EOF
)"

echo ""
echo "Server gateway: $LANIP"
echo "On the Portal (manual Wi-Fi setup):  DNS primary = $LANIP"
echo "Leave this running. Ctrl+C to stop."
echo ""
exec "$PY" "$KIT/server/pspp_server.py" --gw "$LANIP" --root "$KIT/server"

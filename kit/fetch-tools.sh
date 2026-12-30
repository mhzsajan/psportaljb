#!/usr/bin/env bash
# psportaljb kit - macOS/Linux tool setup
set -euo pipefail
KIT="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$KIT/tools"
OS="$(uname -s)"

echo "== Installing Python packages (mitmproxy, cryptography) =="
if python3 -m venv "$KIT/.venv" 2>/dev/null; then
  "$KIT/.venv/bin/pip" install --upgrade mitmproxy cryptography
else
  echo "(venv unavailable - installing to user site instead)"
  python3 -m pip install --user --break-system-packages mitmproxy cryptography || \
  python3 -m pip install --user mitmproxy cryptography
fi

echo "== Downloading Android platform-tools =="
mkdir -p "$TOOLS"
case "$OS" in
  Darwin) ZIPNAME="platform-tools-latest-darwin.zip" ;;
  *)      ZIPNAME="platform-tools-latest-linux.zip" ;;
esac
curl -fL -o "/tmp/$ZIPNAME" "https://dl.google.com/android/repository/$ZIPNAME"
python3 -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "/tmp/$ZIPNAME" "$TOOLS"
"$TOOLS/platform-tools/adb" version

echo "== Creating your ADB keypair =="
"$TOOLS/platform-tools/adb" start-server >/dev/null 2>&1 || true

echo "== Staging exploit payload with your key =="
python3 "$KIT/stage.py"

echo ""
echo "Tools ready. Next: run ./run.sh (sudo may be needed for ports 53/443)."

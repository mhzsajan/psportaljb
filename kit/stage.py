#!/usr/bin/env python3
"""Inject YOUR adb public key into the kit exploit payload.

Run this once after `adb` has created ~/.android/adbkey.pub
(run the kit fetch script first, or just run `adb start-server` once).
The Portal's jailbreak writes this public key to the device, and only
the matching private key (on this computer) can then connect over ADB.
"""
import pathlib, re, sys

home = pathlib.Path.home()
key_file = home / ".android" / "adbkey.pub"
payload = pathlib.Path(__file__).parent / "server" / "serve_www" / "root_adb_payload.js"

if not key_file.is_file():
    sys.exit(f"missing {key_file}\n"
             "Run the kit fetch script first (it installs adb and creates "
             "this key), or run:  adb start-server   then re-run this script.")
if not payload.is_file():
    sys.exit(f"missing {payload}")

key = key_file.read_text().strip().split()[0]
txt = payload.read_text()
new = re.sub(r"(adbPubKey:\s*\")[^\"]*(\")", rf"\g<1>{key}\g<2>", txt, count=1)
if new == txt:
    m = re.search(r'adbPubKey:\s*"([^"]+)"', txt)
    if m and m.group(1).split()[0] == key:
        print("already staged with your key:", key[:24] + "...")
        sys.exit(0)
    sys.exit("could not find adbPubKey in payload - corrupt kit copy?")
payload.write_text(new)
print("staged payload with your adb public key:", key[:24] + "...")

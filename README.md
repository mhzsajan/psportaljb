# psportaljb — Android 15 on your PlayStation Portal

![PlayStation Portal running Android 15](assets/psportal-android15.jpg)
*Photo: [@Y2JINGX](https://x.com/Y2JINGX) — Q-HEN Android 15 on PlayStation Portal, via [X post](https://x.com/Y2JINGX/status/2138076692040266117)*

Turn a PlayStation Portal into a full **Android 15** handheld — real
Android apps, Play Store, Moonlight/Steam Link/Chiaki streaming, PSP
emulation, and remote control for music gear like the Behringer WING.

Built on **[Q-HEN](https://github.com/TheOfficialFloW/Q-HEN)** by
[TheOfficialFloW](https://github.com/TheOfficialFloW), using the
temporary-root chain from
[milh0usec/psportal-6.0.0-root](https://github.com/milh0usec/psportal-6.0.0-root)
(originally Sy1ens' qLiteOut). This repo is a **reworked, field-tested
walkthrough**: every step was executed end-to-end on real hardware
(Portal `CFI-Y1001`, firmware 7.0.2), including fixes for the problems
we actually hit. All credit for the underlying work belongs to the
upstream authors above. Not affiliated with Sony.

> 🆕 **New here?** Start with the plain-language
> **[Beginner Guide](EASY-GUIDE.md)** (Linux PC) or the
> **[No-Linux Kit Guide](kit/NO-LINUX-GUIDE.md)** (Windows/Mac).
> This README is the complete reference both guides are built on.

---

## Choose your path

| | **A. Windows/Mac kit (easiest)** | **B. Linux full build** |
|---|---|---|
| You need | Windows or Mac + Python 3.10+ | Linux PC + Docker |
| Download | [`kit/`](kit/) + prebuilt GSI from [Releases](https://github.com/mhzsajan/psportaljb/releases) | Clone Q-HEN + exploit repo, build in Docker |
| Building Android | **None** — prebuilt GSI zip | You decrypt the firmware and build the GSI yourself |
| Time | ~1 hour | 2–3 hours |
| Guide | [kit/NO-LINUX-GUIDE.md](kit/NO-LINUX-GUIDE.md) | Steps 1–14 below |

Both paths converge at the same unlock + recovery sideload steps.

## Will it work on your Portal?

| Requirement | Details |
|---|---|
| Model | ✅ `CFI-Y1000` / `CFI-Y1001` / `CFI-Y1016` · ❌ `CFI-Y2100` / `Y2105` / `CFIJ-18100` (128 GB) |
| Firmware | ✅ **7.3.0 or older** · ❌ 7.3.2+ (eMudhra flaw patched), 8.0.0 (ABL flaw patched) |
| Host computer | Path A: Windows/Mac with Python · Path B: Linux x86_64 with Docker, ~25 GB free disk |
| Network | Portal must **never** join an unproxied Wi-Fi until Android is installed |

## ⛔ Golden rules

1. **Never tap Download** on a Sony system-update screen. **View Details** is the button we want.
2. **Never factory-reset the Portal** as part of this process — a reset
   traps you in a setup loop that can't finish while the exploit server
   is intercepting updates. (Learned the hard way.)
3. **Never unplug/power off during the bootloader unlock** (Step 11) —
   keep the Portal plugged into power. It reboots itself 3 times.
4. **Bootloader unlock wipes everything** and permanently shows
   *"Your device has loaded a different operating system"* — intended.
   There is no EDL/fastboot recovery if firmware partitions are corrupted;
   only ever flash `system`, `vbmeta_system`, `userdata`, `cache` after
   unlock, never bootloader/AVB/kernel/vendor partitions directly.

---

## Path A — Windows/Mac kit (no Linux, no building)

1. Download this repo as ZIP, unzip anywhere.
2. Run `kit\fetch-tools.ps1` (Windows, PowerShell) or `./kit/fetch-tools.sh`
   — installs `adb` + Python deps and stages the exploit with **your** ADB key.
3. Run `kit\run.ps1` **as Administrator** (or `sudo ./kit/run.sh`) — a small
   Python server pretends to be Sony's update server for your Portal only.
   It auto-mints its TLS certificate on first run and auto-selects the
   correct signed manifest for your Portal's product chain.
4. On the Portal: manual Wi-Fi setup with **DNS = your computer's IP**
   (full taps in the [kit guide](kit/NO-LINUX-GUIDE.md)).
5. Tap **Jailbreak** (View Details / Legal Notices / Sign-In page — Step 7
   below), verify root ADB, then continue with **Steps 10–12** using the
   prebuilt GSI from [Releases](https://github.com/mhzsajan/psportaljb/releases/tag/v0.1.0)
   instead of Steps 8–9.

## Path B — Linux full build

### 1. Build Q-HEN in Docker

```sh
git clone https://github.com/TheOfficialFloW/Q-HEN
git clone https://github.com/milh0usec/psportal-6.0.0-root
cd Q-HEN
sudo docker buildx build --target export -o . .
```

Notes: install Ubuntu's `docker-buildx` package (legacy builder rejects
`-o`); point Docker's `data-root` at a secondary drive via
`/etc/docker/daemon.json` if disk is tight. Artifacts (`qhen_serve`,
`qhen_ota_build`, `qhen_unlock`, `qhen_pup_decrypt`, APKs) land in-tree.

### 2. Stage the exploit (fw73 chain)

Use the **latest** `psportal-6.0.0-root` — the Dec 2026 adbd re-arm fix is
essential (older copies jailbreak but `adb root` is refused, `svc=0`):

```sh
cd ..
python3 - <<'EOF'
import pathlib, re, sys
root = pathlib.Path("psportal-6.0.0-root")
sys.path.insert(0, str(root / "tools"))
import build_and_flash as bf
variant = bf.stage_fw73_variant(with_apk=False)
key = (pathlib.Path.home() / ".android/adbkey.pub").read_text().strip()
p = variant / "root_adb_payload.js"
p.write_text(re.sub(r"(adbPubKey:\s*\")[^\"]*(\")", rf"\g<1>{key}\g<2>", p.read_text(), count=1))
r = variant / "root_adb.js"
r.write_text(r.read_text().replace(
    '"#!/system/bin/sh",',
    '"#!/system/bin/sh",\n'
    '  "F=/dev/__properties__/u:object_r:build_prop:s0; '
    'O=$(grep -a -b -o ro.debuggable $F | head -1 | cut -d: -f1); '
    'case $O in \\"\\"|*[!0-9]*) O=0;; esac; '
    'if [ $O -gt 92 ]; then printf 1 | dd of=$F bs=1 seek=$((O-92)) conv=notrunc; fi",', 1))
idx = variant / "index.html"
idx.write_text(idx.read_text().replace("v=20261224v267", "v=20261230v270"))  # fresh cache-bust
EOF
```

### 3. Host runtime tools

```sh
sudo apt install -y adb
curl -fsSL https://downloads.mitmproxy.org/12.3.1/mitmproxy-12.3.1-linux-x86_64.tar.gz \
  | sudo tar -xz -C /usr/local/bin
mitmdump --version   # confirm 12.3.1 + --emudhra support
```

### 4. Connect the Portal through the exploit server

**AP mode (recommended, fresh/no-profile Portals)** — the PC becomes the
`Q-HEN` Wi-Fi (needs AP-capable adapter + `dnsmasq-base`, `iptables`,
NetworkManager):

```sh
./Q-HEN/host/qhen_serve/qhen_serve --iface wlp2s0 \
  --web-dir psportal-6.0.0-root/build/www_fw73
```

**Proxy mode (already set-up Portals on your home Wi-Fi):**

```sh
./Q-HEN/host/qhen_serve/qhen_serve --proxy \
  --web-dir psportal-6.0.0-root/build/www_fw73
```

Portal: Settings → Network → Set Up Internet Connection → scroll to the
bottom of the list → **Set Up Manually** (tapping the SSID auto-connects
with no proxy options) → IP/DNS **Automatic**, Proxy **Use** →
`<host-ip>:8080`, security per your Wi-Fi (e.g. WPA2-PSK).

> ⚠️ Firewall gotcha: UFW's default-deny silently drops the Portal's
> `:8080` SYNs. Allow it from the Portal's IP only:
> `sudo ufw allow from <portal-ip> to any port 8080 proto tcp`

### 5. The update-check manifest (important patch)

Stock `qhen_serve` forwards the *real* Sony `info.json` and blocks
`.pup` downloads > 6.0.0. That's fine below 6.0.0, but a factory-fresh
7.0.2 Portal loops on "cannot connect" in setup. Our patch
([`patches/qhen-info-manifest.patch`](patches/qhen-info-manifest.patch))
serves a **local signed manifest selected by product ID** — the fw73
manifest (`M1zrj…` chain) or the default one. Serving the wrong
product's manifest triggers error **`0x8320020A`**. The kit server
(`kit/server/`) ships this logic built in; the Docker path applies the
patch in Step 4 above and rebuilds. Never `#` inside the regex class —
mitmproxy's map parser splits on it.

### 6. Tap Jailbreak

Any of these opens the exploit page: **System Software Update → View
Details**, **Settings → Legal Notices → Other Documents → any
playstation.com link** (bottom of Settings; PS-logo gear opens the same
list), or the **PSN Sign-In page** (`SigninMode::Page` serves the exploit
page there). Tap **Jailbreak** once, wait ~60 s. A frozen "Jailbreaking…"
page is normal — success is `[REPORT] raw.verdict: SHELL_OK` in the
server log. Reboot the Portal between failed attempts (same-boot retries
degrade the exploit).

### 7. Verify root ADB

```sh
adb connect <PORTAL_IP>:5555
adb shell id   # expect uid=0(root), context=u:r:su:s0
adb root       # expect "adbd is already running as root"
```

Refused with `svc=0` markers ⇒ pre-fix exploit copy — update and re-stage.

### 8. Decrypt the 8.0.0 firmware on the Portal

`qhen_serve` blocks the 8.0.0 pup download *from the Portal*, so fetch it
on the host and push the local file (`qhen_pup_decrypt` accepts paths):

```sh
curl -fL -o PS_Portal_remote_player_8.0.0.pup \
  http://dwc.dl.playstation.net/dwc/prod/M1zrjgm2VFNiAdesQ9RJWXY5ILZkhE0o/package/2026_1116/3443b923502bd29b5ab564c8e9b5e6772120933fd413b3c9bf1e599e8fce03bd/PS_Portal_remote_player_8.0.0.pup
adb push android/qhen_pup_decrypt/qhen_pup_decrypt /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_pup_decrypt
adb shell mkdir -p /data/ota_package
adb push PS_Portal_remote_player_8.0.0.pup /data/ota_package/
adb shell '/data/local/tmp/qhen_pup_decrypt -i /data/ota_package/PS_Portal_remote_player_8.0.0.pup -o /data/ota_package/PS_Portal_remote_player_8.0.0.zip'
adb pull /data/ota_package/PS_Portal_remote_player_8.0.0.zip .
adb shell rm /data/ota_package/PS_Portal_remote_player_8.0.0.zip
```

Verify the pulled size matches the device copy before deleting it there.
(Skip this step entirely on Path A — use the prebuilt GSI.)

### 9. Build the GSI

```sh
./host/qhen_ota_build/qhen_ota_build --gsi \
  -i PS_Portal_remote_player_8.0.0.zip -o PS_Portal_remote_player_8.0.0_gsi.zip
```

Hash-verifies the payload, swaps in Google's Android 15 GSI (GMS),
patches recovery/init_boot, re-signs AVB. Do this *before* unlocking so
its success is proven while everything is still reversible. (Path A:
download the prebuilt GSI from [Releases](https://github.com/mhzsajan/psportaljb/releases/tag/v0.1.0).)

### 10. Unlock the bootloader ⚠️

```sh
adb push android/qhen_unlock/qhen_unlock /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_unlock
adb shell /data/local/tmp/qhen_unlock --install
```

Wipes the device, switches slot `_a → _b` with patched init_boot/recovery,
**reboots 3 times — never interrupt it** (Portal plugged into power).
AVB cold-verification must pass before the slot switch. Afterwards every
boot shows *"Your device has loaded a different operating system"* —
intended.

### 11. Recovery sideload

Power fully off → hold **Volume Up (+)**, press/hold **Power** until the
recovery menu appears → **Apply update from ADB** → plug USB-C into the
host (sideload enumerates over USB only, shows as `… sideload` in
`adb devices`) →

```sh
adb sideload PS_Portal_remote_player_8.0.0_gsi.zip
```

Then **Reboot system now** in recovery. First Android boot takes minutes.

> 🔐 **Losing root / recovering the Portal:** root is `adb root` (works because the
> GSI sets `ro.debuggable=1`) and is lost on reboot. Re-gain it, and how to recover
> if Android won't boot (recovery sideload), is documented in
> [docs/ROOT-AND-RECOVERY.md](docs/ROOT-AND-RECOVERY.md) — helper:
> `./kit/root-check.sh`.

### 12. First boot, Wi-Fi, wireless ADB, and USB ADB

Finish Android setup, then join your normal Wi-Fi — safe now (the Sony
updater is gone). For wireless debugging: **pairing port ≠ connect port**.
Pair with the dialog's code+port first, then read the fresh connect
IP:port from the main Wireless debugging screen (it rotates on network
switches; mDNS may not cross your AP — just read it off the Portal).

**USB ADB gotcha (not a bug — by design):** with the Portal plugged into
a PC over USB-C and USB debugging enabled, the PC still won't see the
device at first. The Portal's USB-C port is in **USB host mode** by
default (`sys.qhen.usb_device_mode=0`) because the built-in DualSense
controls and the PlayStation Link adapter sit behind the same USB-C mux
hub. To make the PC see the Portal:

1. Pull down **Quick Settings** on the Portal
2. Find the **“USB Hub”** tile (subtitle **“DualSense”**) and tap it once
   → subtitle changes to **“USB-C”** (`sys.qhen.usb_device_mode=1`)
3. The PC now enumerates the Portal as `18d1:4e11` and `adb devices` shows
   e.g. `37f4ac6  device  product:bengal_515 model:PlayStation_Portal`;
   `adb root` then works (`restarting adbd as root` → `uid=0`, context
   `u:r:su:s0`)

Why: Q-HEN's `UsbModeTileService.java` says the tile toggles the internal
USB hub between *DualSense mode* (built-in DualSense + PS Link active)
and *USB-C mode* (USB-C peripheral ADB/MTP active). In USB-C mode the
built-in controller/PS Link hub is powered off — switch the tile back to
**DualSense** to use the built-in controls again. Recovery stage is
different: `install-ios.bin`/sideload exposes USB-ADB directly without
this toggle.

### 13. Recommended apps

### 13. Recommended apps

| App | For | Source |
|---|---|---|
| **Chiaki** | PS5 streaming (incl. jailbroken, LAN) | F-Droid `com.metallic.chiaki` |
| **Moonlight** | PC streaming (Sunshine) | GitHub `moonlight-stream/moonlight-android` |
| **PPSSPP** | PSP emulation | F-Droid `org.ppsspp.ppsspp` |
| **Steam Link / YouTube** | Steam streaming / video | Play Store only |
| **WING-Q** | Behringer WING console remote | Play Store `musictribe.q.wapp` (WING firmware ≥ 3.1, same LAN) |
| Chrome / Files / Play Store | Stock GMS GSI | Preinstalled |

```sh
adb install -r moonlight.apk ppsspp.apk chiaki.apk   # one at a time
adb shell am start -a android.intent.action.VIEW \
  -d "market://details?id=com.valvesoftware.steamlink"   # tap Install on-device
```

**Chiaki pairing to a jailbroken PS5:** Chiaki's Account ID field wants
**base64, 8 bytes** (e.g. `dp93cWlY034=` — mind `l` vs `I` vs `1`).
Generate the registration PIN on the PS5 last (loader toolbox Remote
Play screen, e.g. etaHEN/nexHEN/AniketosHEN, or Settings → System →
Remote Play) — it expires in ~a minute; type it in and pair immediately.
PlayStation Link on the Portal is wireless *audio* (PULSE headsets),
not game streaming.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| Connection test fails, SYNs to `:8080` unanswered | Host firewall — `ufw allow from <portal-ip> port 8080` |
| `adb root` refused, `svc=0` markers | Pre-fix exploit copy — pull latest `psportal-6.0.0-root`, re-stage, reboot between attempts |
| Error `0x8320020A` | Wrong-product manifest served — select by product ID (Step 5 / kit server does this) |
| Update check loops "cannot connect" | Real manifest offers a pup the guard 404s — serve the local signed manifest (Step 5) |
| Frozen "Jailbreaking…" page | Normal — check server log for `SHELL_OK` |
| Lock screen "invalid refresh token (4159)", dead buttons | Proxy refuses token refresh by design; force-off (hold Power ~10 s) and reboot — don't factory-reset |
| `adb sideload` → device offline | USB in recovery only; confirm `sideload` in `adb devices`, clear stale network entries |
| Wireless ADB connect refused / no popup | You used the pairing port, or it rotated — pair first (code+port together, quickly), then re-read the connect port |

## Roadmap

- [x] Beginner guide ([EASY-GUIDE.md](EASY-GUIDE.md))
- [x] No-Linux kit (`kit/` — Windows/Mac Python server, auto-minted certs)
- [x] Prebuilt GSI on GitHub Releases (v0.1.0)
- [ ] One-download kit zip (server + tools + GSI link) for non-GitHub users
- [ ] Windows end-to-end test of the kit on a physical Portal
- [ ] Regression notes for firmware 7.3.0 devices

## Credits

- [TheOfficialFloW/Q-HEN](https://github.com/TheOfficialFloW/Q-HEN) — Android 15 GSI, unlock, patched recovery
- [milh0usec/psportal-6.0.0-root](https://github.com/milh0usec/psportal-6.0.0-root) — temporary-root chain (incl. adbd re-arm fix)
- [Sy1ens/qLiteOut](https://codeberg.org/Sy1ens/qLiteOut) — original ESP32/hostspot chain
- [Chiaki](https://sr.ht/~thestr4ng3r/chiaki/) — open-source Remote Play client

## Disclaimer

Independent guide for personally owned devices and technical research.
Not affiliated with or endorsed by Sony Interactive Entertainment or the
upstream authors. Comply with local laws and Sony's terms; warranty/PSN
implications are yours. This repo's guide text, scripts and patches are
MIT-licensed (see [LICENSE](LICENSE)); upstream code keeps its own
licenses.

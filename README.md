# psportaljb — Android 15 on PlayStation Portal, step by step

![PlayStation Portal running Android 15](assets/psportal-android15.jpg)

> 🆕 **New to this? Start with the plain-language
> [Beginner/Easy Guide](EASY-GUIDE.md)** — click-by-click steps a normal
> user can follow, with a check at every stage.

Turn a PlayStation Portal into a full **Android 15** handheld using
**[Q-HEN](https://github.com/TheOfficialFloW/Q-HEN)** by
[TheOfficialFloW](https://github.com/TheOfficialFloW), on top of the
temporary-root exploit chain from
[milh0usec/psportal-6.0.0-root](https://github.com/milh0usec/psportal-6.0.0-root)
(originally Sy1ens' qLiteOut).

This repo is a **reworked, field-tested walkthrough**: every step below was
executed end-to-end on real hardware (Portal `CFI-Y1001`, firmware **7.0.2**,
Ubuntu 26.04 host, MikroTik router), including the fixes we had to make along
the way. Credit for the underlying work belongs to FloW, milh0usec and
Sy1ens — see [Credits](#credits). This is an independent guide, not affiliated
with Sony or the upstream authors.

> ⚠️ **Use at your own risk.** Bootloader unlocking wipes the device and the
> tooling patches firmware partitions. There is no public EDL/fastboot
> recovery — a mistake can brick the Portal permanently. Read every warning
> box before tapping anything.

---

## 0. Will it work on your Portal? (check first)

| Requirement | Details |
|---|---|
| Model | `CFI-Y1000` / `CFI-Y1001` / `CFI-Y1016` (original Portal) |
| Not supported | `CFI-Y2100` / `CFI-Y2105` / `CFIJ-18100` (128 GB models) |
| Firmware | **7.3.0 or earlier.** 7.3.2 patches the eMudhra MITM flaw; 8.0.0 patches the ABL unlock flaw |
| Host PC | Linux x86_64 (this guide was tested on Ubuntu 26.04) with Docker, ~20 GB free disk (use a secondary drive if available) |
| Network | The Portal must **never** join an unproxied Wi-Fi network until Android is installed — it could download a patched firmware |

**Do not factory-reset the Portal as part of this process.** A reset drops
you into first-time setup, where the mandatory update check cannot complete
once the exploit proxy is intercepting it. If your Portal is already set up
(signed in / unlocked normally), keep it that way and use the
[Legal Notices](#7-tap-jailbreak) entry point below.

---

## Overview

1. Build Q-HEN host + Android tools in Docker
2. Stage the exploit web assets (fw73 chain) with your ADB key
3. Install host runtime tools (`adb`, mitmproxy 12.3+ with `--emudhra`)
4. Start `qhen_serve` — AP mode (recommended on a fresh device) or proxy mode
5. Tap **Jailbreak** on the Portal → temporary root + root ADB
6. Download the 8.0.0 `.pup` on the host, decrypt it **on the Portal**
7. Build the signed Android 15 GSI OTA on the host
8. Unlock the bootloader (`qhen_unlock`) — **wipes device, 3 reboots**
9. Recovery → `adb sideload` the GSI
10. Boot Android 15, set up Wi-Fi normally, optionally stream your PS5 with Chiaki

---

## No Linux computer? Use the Windows/Mac kit

No Docker build and no Linux required: the [`kit/`](kit/) folder contains a
pure-Python jailbreak server (adapted `pspp_server.py`, per-product manifest
selection, auto-minted eMudhra leaf certificate), fetch/run scripts for
Windows and macOS/Linux, the `qhen_unlock` binary, and a beginner walkthrough
in [`kit/NO-LINUX-GUIDE.md`](kit/NO-LINUX-GUIDE.md). The flow uses a
**prebuilt GSI** from this repo's [Releases](https://github.com/mhzsajan/psportaljb/releases)
instead of building it locally:

Windows: `kit\fetch-tools.ps1` → `kit\run.ps1` (as Administrator) → Portal
manual DNS = your PC → Jailbreak → unlock → recovery sideload.

## 1. Build Q-HEN (Docker, recommended)

```sh
git clone https://github.com/TheOfficialFloW/Q-HEN
git clone https://github.com/milh0usec/psportal-6.0.0-root
cd Q-HEN
sudo docker buildx build --target export -o . .
```

Notes from the field:

- On Ubuntu, install `docker-buildx` too — the legacy builder can't handle
  `docker build -o .` (you'll get `unknown shorthand flag: 'o'`).
- Use a secondary disk for Docker's data if your system drive is small:
  `/etc/docker/daemon.json` → `{"data-root": "/mnt/storage/docker"}`, then
  restart Docker. (Containerd's cache may still live on the system drive.)
- First build takes ~5–15 minutes. Artifacts land back in the repo
  (`host/qhen_serve/qhen_serve`, `host/qhen_ota_build/qhen_ota_build`,
  `android/qhen_unlock/qhen_unlock`, `android/qhen_pup_decrypt/…`, APKs).

## 2. Stage the exploit (fw73 chain)

Pull the **latest** `psportal-6.0.0-root` — the root-ADB re-arm fix
(`root_adb: re-arm adbd after ro.debuggable patch`, Dec 2026) is essential;
with older copies you get `SHELL_OK` but `adb root` is refused and
`svc=0` in the markers (see [Troubleshooting](#troubleshooting)).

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
p.write_text(re.sub(r"(adbPubKey:\s*\")[^\"]*(\")", rf"\g<1>{key}\g<2>",
                    p.read_text(), count=1))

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

Verify: payload `adbPubKey` == `~/.android/adbkey.pub`, and
`service.adb.root` + `ctl.restart adbd` re-arm strings exist in
`root_adb.js`.

## 3. Host runtime tools

`qhen_serve` needs `mitmdump` (≥12.3, with `--emudhra`) in `PATH`; `adb`
for everything after root:

```sh
sudo apt install -y adb
curl -fsSL https://downloads.mitmproxy.org/12.3.1/mitmproxy-12.3.1-linux-x86_64.tar.gz \
  | sudo tar -xz -C /usr/local/bin
mitmdump --version   # confirm 12.3.1
mitmdump --help | grep emudhra
```

## 4. Connect the Portal through the exploit server

Pick **one** mode. Keep `qhen_serve` running through the jailbreak and
unlock steps.

### Mode A — AP mode (recommended for fresh/no-profile Portals)

The PC becomes a Wi-Fi AP named `Q-HEN` (`10.42.0.1/24`). No Portal-side
proxy settings needed. Requires a Wi-Fi card with AP support
(`iw list | grep AP`), plus `dnsmasq-base`, `iptables`, NetworkManager.

```sh
./Q-HEN/host/qhen_serve/qhen_serve --iface wlp2s0 \
  --web-dir psportal-6.0.0-root/build/www_fw73
# [+] AP 'Q-HEN' is up on wlp2s0 (gateway: 10.42.0.1)
```

On the Portal's network setup, join **`Q-HEN`** (open network).

### Mode B — Proxy mode (Portal already set up, joins your normal Wi-Fi)

```sh
./Q-HEN/host/qhen_serve/qhen_serve --proxy \
  --web-dir psportal-6.0.0-root/build/www_fw73
# [+] Configure HTTP proxy on Portal: 192.168.88.254:8080
```

On the Portal: **Settings → Network → Set Up Internet Connection**, scroll
to the bottom of the network list and tap **Set Up Manually** (tapping the
SSID name directly auto-connects with no proxy options). Set SSID +
security (e.g. WPA2-PSK), IP **Automatic**, DNS **Automatic**, Proxy
**Use** → `<host-ip>:8080`.

> ⚠️ **Firewall gotcha (bit us):** if the Portal's connection test fails
> with repeated SYNs to `:8080` and no reply, your host firewall is dropping
> it. Allow the port from the Portal's IP only:
> `sudo ufw allow from <portal-ip> to any port 8080 proto tcp`

## 5. The update check — and the manifest patch

`qhen_serve` intercepts the Portal's `dwc.dl.playstation.net/.../info.json`
update check. Stock behaviour forwards the real Sony manifest and blocks
`.pup` downloads newer than 6.0.0 — fine for devices below 6.0.0, but a
factory-fresh 7.0.2 Portal loops forever on "cannot connect to servers"
in first-time setup.

**Our patch** (in `host/qhen_serve/src/mitm.rs`, `build_map_remote_rules`):
serve a local signed manifest for `info.json` requests to the dwc host:

```rust
format!(r"#(?i)^https?://dwc\.dl\.playstation\.net(/[^?//][^?]*?/info/info\.json(?:\?.*)?)$#{base}/info.json")
```

…with the manifest for **your Portal's product ID** placed at
`<web-dir>/info.json`. Product IDs matter — serving the 5.x-product 6.0.0
manifest (`93rM7fmP…`) to a 6/7.x-chain Portal (`M1zrjgm2…`) triggers
**error `0x8320020A`** and blocks the update WebView. For the `M1zrj…`
chain use the signed fw73 manifest (`info.json.jwt.fw73`, release 8.0.0
for that product): the Portal then shows the System Software Update
screen with **View Details** (the `.pup` itself stays blocked by the pup
guard — never tap **Download**).

Rebuild after patching: `docker buildx build --target export -o . .`
then relaunch `qhen_serve`. (Avoid `#` inside the regex character class —
mitmproxy's map parser splits on it.)

## 6. Tap Jailbreak

Entry points (any one opens the exploit page):

- **System Software Update → View Details** (setup wizard / update screen)
- **Settings → Legal Notices → Other Documents → any playstation.com link**
  (scroll Settings to the very bottom; the PS-logo quick menu's gear opens
  the same Settings)
- **PSN Sign-In page** — in AP mode the sign-in WebView start URL serves
  the exploit page (`SigninMode::Page` is the `qhen_serve` default)

Tap **Jailbreak** once and wait ~30–60 s. The page may freeze on
"Jailbreaking…" — that's normal ("Done" is usually never painted).
Success = `[REPORT] raw.verdict: SHELL_OK` in the `qhen_serve` log.
Retries in the same boot degrade the exploit — reboot the Portal between
attempts.

## 7. Verify root ADB

```sh
adb connect <PORTAL_IP>:5555
adb shell id        # expect uid=0(root) context=u:r:su:s0
adb root            # expect "adbd is already running as root"
```

`ro.build.type` will still say `user`; root comes from the patched
`ro.debuggable=1` + adbd re-arm. If `adb root` says "cannot run as root in
production builds" with `svc=0` markers, your exploit copy is pre-fix —
update `psportal-6.0.0-root` and re-stage (Step 2).

## 8. Decrypt the 8.0.0 firmware (on the Portal)

`qhen_serve`'s pup guard blocks the 8.0.0 `.pup` download from the Portal,
so fetch it on the host instead and push the local file (`qhen_pup_decrypt`
accepts a local path):

```sh
# on the host — URL/size from the signed manifest for your product chain
curl -fL -o PS_Portal_remote_player_8.0.0.pup \
  http://dwc.dl.playstation.net/dwc/prod/M1zrjgm2VFNiAdesQ9RJWXY5ILZkhE0o/package/2026_1116/3443b923502bd29b5ab564c8e9b5e6772120933fd413b3c9bf1e599e8fce03bd/PS_Portal_remote_player_8.0.0.pup
sha256sum PS_Portal_remote_player_8.0.0.pup   # must match the manifest hash

# on the Portal (root ADB)
adb push android/qhen_pup_decrypt/qhen_pup_decrypt /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_pup_decrypt
adb shell mkdir -p /data/ota_package
adb push PS_Portal_remote_player_8.0.0.pup /data/ota_package/
adb shell '/data/local/tmp/qhen_pup_decrypt \
  -i /data/ota_package/PS_Portal_remote_player_8.0.0.pup \
  -o /data/ota_package/PS_Portal_remote_player_8.0.0.zip'
adb pull /data/ota_package/PS_Portal_remote_player_8.0.0.zip .
adb shell rm /data/ota_package/PS_Portal_remote_player_8.0.0.zip
```

Verify the pulled zip's byte size against the device copy before deleting
it there. (~5 min push + ~3.5 min decrypt at Wi-Fi speeds.)

## 9. Build the GSI (on the host, before unlocking)

```sh
./host/qhen_ota_build/qhen_ota_build --gsi \
  -i PS_Portal_remote_player_8.0.0.zip \
  -o PS_Portal_remote_player_8.0.0_gsi.zip
```

This verifies payload hashes, swaps in Google's Android 15 GSI (with GMS),
patches recovery/init_boot, and re-signs AVB. Do this **before** unlocking
so you know the image builds while everything is still reversible.

## 10. Unlock the bootloader ⚠️ one-way step

```sh
adb push android/qhen_unlock/qhen_unlock /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_unlock
adb shell /data/local/tmp/qhen_unlock --install
```

- Requires `uid=0` (`qhen_unlock requires root (uid 0)` otherwise)
- **Wipes all device data**; device reboots **3 times automatically — never
  power it off mid-unlock** (keep it plugged into power)
- Every boot afterwards shows *"Your device has loaded a different
  operating system"* — intended
- Success looks like: preflight OK, slot `_a → _b` switched, cold AVB
  verification OK, exit 0

> Never flash/erase bootloader, firmware, AVB, kernel or vendor partitions
> (`vbmeta`, `init_boot`, `recovery`, `boot`, `vendor_boot`, `dtbo`,
> `vendor`, `abl`, `xbl`, …) over fastbootd/ADB — with no public EDL
> firehose, overwriting AVB-verified partitions bricks the device. Only
> Q-HEN's own flows touch partitions, and only `system`, `vbmeta_system`,
> `userdata`, `cache` are ever safe to flash afterwards.

## 11. Sideload the GSI from recovery

1. Power the Portal fully off (hold Power until black)
2. Hold **Volume Up (+)** and press/hold **Power** until the Android
   recovery menu appears; release Volume Up
3. Navigate with Volume keys, select with Power:
   **Apply update from ADB**
4. Plug the Portal into the host over **USB** (recovery ADB only enumerates
   over USB — it won't appear as a network device; the sideload device
   shows in `adb devices` as e.g. `37f4ac6  sideload`)
5. Host: `adb sideload PS_Portal_remote_player_8.0.0_gsi.zip`
6. On completion ("adb sideload complete"), select **Reboot system now**

First Android boot takes a few minutes. The *"different operating system"*
warning is expected.

## 12. First boot + wireless ADB

Finish the Android welcome setup. Developer options → **Wireless
debugging** is handy for future tinkering, with two traps we hit:

- The **pairing port** ≠ the **connect port**. `adb connect` to the pairing
  port fails silently; pairing needs the 6-digit code from the
  "Pair device with pairing code" dialog, used promptly (codes expire).
- After pairing, read the fresh **IP:port** from the main Wireless
  debugging screen — the old port refuses connections after network
  switches. mDNS discovery may not cross the AP, so read it off the screen.

From then on it's a normal Android device: join your normal Wi-Fi (the
Sony updater is gone), install apps from Play Store, USB for accessories.

## 13. Stream your (jailbroken) PS5 with Chiaki

The stock Portal OS is replaced, so use the open-source
[Chiaki](https://sr.ht/~thestr4ng3r/chiaki/) Android client
(`com.metallic.chiaki`, e.g. F-Droid 2.2.0) over your LAN — no PSN sign-in
needed, which suits a jailbroken PS5:

1. In Chiaki, add the console manually: host = your PS5's LAN IP
2. **Account ID**: the field expects **base64, 8 bytes** (e.g. paste
   `dp93cWlY034=`, not the decoded hex — watch `l` vs `I` vs `1`!)
3. **Registration PIN**: generated locally on the PS5 (etaHEN/nexHEN
   toolbox → Remote Play, or Settings → System → Remote Play). It expires
   in ~a minute — generate it **last**, then type it in and pair immediately.
   Jailbroken consoles typically need the loader's fake-signin/Remote Play
   plugin active for this to register.
4. Tap the console to stream; hide Chiaki's touch overlay in its in-stream
   menu so the Portal's built-in DualSense controls drive the game.

Note: **PlayStation Link** (the Portal's built-in wireless audio for
PULSE Explore/Elite) is audio-only — it doesn't stream gameplay.

---

## 14. Recommended apps

A good first app set (as seen on community Q-HEN Portals):

| App | What it's for | Source | Install |
|---|---|---|---|
| **Chiaki** | Stream your PS5 (incl. jailbroken, LAN pairing) | F-Droid `com.metallic.chiaki` 2.2.0 | `adb install chiaki_2.2.0.apk` |
| **Moonlight** | Stream your PC (Sunshine/Moonlight-host) | GitHub `moonlight-stream/moonlight-android` (e.g. v12.2 `app-nonRoot-release.apk`) | `adb install moonlight.apk` |
| **PPSSPP** | PSP emulator | F-Droid `org.ppsspp.ppsspp` | `adb install ppsspp.apk` |
| **Steam Link** | Stream Steam games from your PC | Play Store only (no official direct APK) | Open `market://details?id=com.valvesoftware.steamlink` on the Portal, tap Install |
| **YouTube** | Video | Play Store only | Open `market://details?id=com.google.android.youtube`, tap Install |
| Chrome / Files / Play Store / Settings | Stock GMS GSI apps | Preinstalled in the GMS GSI build | — |

Install over wireless ADB (Step 12 pairing first — remember the
**pairing port ≠ connect port**, and re-read the connect IP:port from the
main Wireless debugging screen after any network switch):

```sh
adb connect <PORTAL_IP>:<connect-port>
adb install -r moonlight.apk ppsspp.apk chiaki_2.2.0.apk   # one at a time as needed
adb shell am start -a android.intent.action.VIEW \
  -d "market://details?id=com.valvesoftware.steamlink"     # then tap Install on-device
```

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Portal connection test fails, repeated SYNs to `:8080`, no reply | Host firewall (UFW) dropping inbound 8080 — allow it from the Portal IP only |
| `adb root` → "cannot run as root in production builds", markers `svc=0` | Pre-fix exploit copy — update `psportal-6.0.0-root` (adbd re-arm fix) and re-stage; reboot Portal between exploit attempts |
| Error `0x8320020A` on update check | Wrong-product manifest served — each product ID needs its own signed `info.json` (see Step 5) |
| Update check loops "cannot connect to servers" | Real manifest offers a pup the guard blocks (404). For fresh-setup devices, serve the local signed manifest (Step 5) so the check completes |
| Frozen "Jailbreaking…" page | Normal — check the server log for `SHELL_OK` instead of the page |
| Lock screen "invalid refresh token (4159)", buttons dead | Token refresh is refused by the proxy/AP sign-in handling. Don't factory-reset to escape it unless necessary — and if you do, expect the mandatory setup update check (Step 5 patch) |
| `adb sideload` → "device offline" | Sideload is USB-only: plug USB in **while in recovery**, confirm `sideload` in `adb devices`, kill stale network ADB entries (`adb disconnect`/`kill-server`) |
| Wireless debugging: `adb connect` refused / no popup | You used the pairing port, or it rotated after a network switch — pair with the dialog's code+port first, then read the fresh connect port from the main screen |

## Roadmap

- [x] No-Linux kit (`kit/`): Python server for Windows/Mac, auto-minted
      certs, per-product manifest, fetch/run scripts (see
      [`kit/NO-LINUX-GUIDE.md`](kit/NO-LINUX-GUIDE.md))
- [ ] Prebuilt release zip (binaries + staged assets + manifest patch) —
      no Docker build needed
- [ ] One-command host scripts (AP/proxy launcher with firewall rules)
- [ ] Screenshot-rich wizard page (also planned for switchgod.com.np)
- [ ] Regression notes for fw 7.3.0 devices

## Credits

- [TheOfficialFloW/Q-HEN](https://github.com/TheOfficialFloW/Q-HEN) — Android 15 GSI, unlock, recovery
- [milh0usec/psportal-6.0.0-root](https://github.com/milh0usec/psportal-6.0.0-root) — temporary-root exploit chain (incl. the adbd re-arm fix)
- [Sy1ens/qLiteOut](https://codeberg.org/Sy1ens/qLiteOut) — original ESP32/hostspot jailbreak chain
- [Chiaki](https://sr.ht/~thestr4ng3r/chiaki/) — open-source Remote Play client used for PS5 streaming

## Disclaimer

Independent guide for personally owned devices and technical research.
Not affiliated with or endorsed by Sony Interactive Entertainment or the
upstream authors. Comply with local laws and Sony's terms; warranty/PSN
account implications are yours. Upstream code remains under its own
licenses (Q-HEN: MIT) — this repo's guide text and patches are provided
as-is, without warranty.

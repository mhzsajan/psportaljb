# No-Linux Guide — Windows / Mac (beginner friendly)

*Turn a PlayStation Portal into Android 15 **without a Linux PC**.*
*Windows or macOS is enough. Takes about 1 hour, mostly waiting.*

> ⚠️ Read the golden rules in [../EASY-GUIDE.md](../EASY-GUIDE.md) first —
> especially: **never tap Download on update screens**, **never
> factory-reset the Portal**, and **never unplug it during the unlock
> step**. This guide ends with the same unlock step; the warnings there
> apply here in full.

**How it works:** a small program on *your* computer pretends to be
Sony's update server for the Portal only. The Portal thinks it's talking
to Sony; instead it loads our jailbreak page. No special Wi-Fi hotspot
or router setup is needed — your home Wi-Fi stays as it is.

---

## What you need

- [ ] PlayStation Portal, model `CFI-Y1000/Y1001/Y1016`, firmware **7.3.0 or older** (check: label on the back + Settings → System → System Software)
- [ ] Windows 10/11 PC **or** a Mac, on the same home Wi-Fi as the Portal
- [ ] Python 3.10+ — download from [python.org](https://www.python.org/downloads/) (Windows: tick **"Add python.exe to PATH"** during install)
- [ ] USB-C cable (the Portal's own cable works)
- [ ] ~30 minutes, Portal plugged into power at the end

## Step 1 — Get the kit (5 minutes)

Download this repo as a ZIP (green **Code** button → **Download ZIP** on
GitHub) and unzip it somewhere simple like `C:\psportaljb`.

## Step 2 — Install the tools (10 minutes)

**Windows:** open the unzipped `kit` folder, right-click
`fetch-tools.ps1` → **Run with PowerShell**.
**Mac:** open Terminal in the `kit` folder, run `./fetch-tools.sh`.

This downloads Google's `adb` tool and installs the Python packages the
server needs. It also creates *your* personal ADB key and puts it into
the jailbreak files.

**You should see:** `adb installed:` with a version number, and
`staged payload with your adb public key`.

## Step 3 — Start the server (2 minutes)

**Windows:** right-click `run.ps1` → **Run with PowerShell**
(if Windows complains, right-click and choose *Run as administrator* first —
the server needs ports 53 and 443).
**Mac:** `./run.sh` (use `sudo ./run.sh` if it says permission denied).

**You should see a line like:**

```
Server gateway: 192.168.1.50
On the Portal (manual Wi-Fi setup):  DNS primary = 192.168.1.50
```

Write down that number (it's *your* computer's address). **Leave this
window open.** A window titled with scrolling log lines like
`READY — on the Portal: ...` means it's working.

## Step 4 — Point the Portal at your computer (5 minutes)

On the **Portal**:

1. Open your home Wi-Fi **manually**: Settings → Network → Set Up
   Internet Connection → scroll to the bottom of the network list →
   **Set Up Manually** (do *not* just tap your Wi-Fi name — that skips
   the settings we need)
2. Fill in:
   - SSID: your home Wi-Fi name · Security: **WPA2-PSK** · Password: your Wi-Fi password
   - IP Address Settings: **Automatic**
   - DNS Settings: **Manual** → Primary DNS: **your computer's address from Step 3** (e.g. `192.168.1.50`), Secondary DNS: leave blank or `8.8.8.8`
   - Proxy Server: **Do Not Use**
3. Tap **Save** and connect.

**You should see:** Connected (an internet-test warning can be normal —
our server deliberately doesn't answer Sony's telemetry check).

## Step 5 — Tap Jailbreak (2 minutes)

On the Portal, open any of these:

- **Settings → System → System Software Update → View Details**, or
- **Settings → Legal Notices → Other Documents → tap a link** (scroll
  Settings to the very bottom), or
- the **PSN Sign-In** page (tap Sign In — it loads the jailbreak page)

**You should see:** a page with a **Jailbreak** button.
Tap it **once**. The page may freeze on "Jailbreaking…" — **normal**.
Don't tap anything else.

**How to know it worked:** your computer's server window shows
`[REPORT] raw.verdict: SHELL_OK`.

## Step 6 — Check root, then unlock (15 minutes) ⚠️

Open a **new** PowerShell/Terminal window (leave the server running).
Windows example (Mac: same commands without `.exe` / with `tools/platform-tools/`):

```powershell
.\tools\platform-tools\adb.exe connect <PORTAL-IP>:5555
.\tools\platform-tools\adb.exe shell id
```

**You should see:** `uid=0(root)`.

> ⛔ **Unlock warning:** the next command permanently unlocks the
> bootloader, **erases the Portal**, and reboots it 3 times by itself.
> **Plug the Portal into power first. Never unplug or turn it off
> mid-unlock.** Every boot afterwards shows *"Your device has loaded a
> different operating system"* — expected.

```powershell
.\tools\platform-tools\adb.exe push .\bin\qhen_unlock /data/local/tmp/
.\tools\platform-tools\adb.exe shell chmod 755 /data/local/tmp/qhen_unlock
.\tools\platform-tools\adb.exe shell /data/local/tmp/qhen_unlock --install
```

**You should see:** checks passing (`[+] Preflight OK`, `Cold AVB OK`),
then the Portal reboots itself several times. When it settles (language
screen is fine), continue.

## Step 7 — Install Android (10 minutes)

1. Download the ready-made Android file (1.3 GB) from the
   [psportaljb GitHub Release](https://github.com/mhzsajan/psportaljb/releases)
   — file: `PS_Portal_remote_player_8.0.0_gsi.zip`
   *(No building, no Linux, no decrypting — it's prebuilt.)*
2. On the Portal: **power fully off**, then hold **Volume Up (+)** and
   press/hold **Power** until the Android recovery menu appears.
3. Choose **Apply update from ADB** (Volume keys move, Power selects).
4. Plug the Portal into your computer with the USB-C cable.
5. On your computer:

   ```powershell
   .\tools\platform-tools\adb.exe devices   # should list: ... sideload
   .\tools\platform-tools\adb.exe sideload .\PS_Portal_remote_player_8.0.0_gsi.zip
   ```

6. When it says complete, choose **Reboot system now** in recovery.

## Step 8 — Finish Android setup (5 minutes)

It boots into stock **Android 15** (first boot takes a few minutes).
Pick your language, join your home Wi-Fi normally now (safe — the Sony
updater is gone), skip Google sign-in if offered, finish to the home
screen.

🎉 **Done.** Install apps from the Play Store — `Chiaki` for PS5
streaming, `Moonlight` for your PC, `PPSSPP`, YouTube, Steam Link, and
(shop-music gear) **WING-Q** for Behringer Wing consoles.

---

## If something goes wrong

| What you see | Fix |
|---|---|
| Server exits with "cannot listen … 53/443" | Not running as Administrator/sudo — relaunch elevated (Step 3) |
| Portal internet test fails, nothing in server log | Portal DNS isn't pointing at your computer — redo Step 4 carefully (DNS Manual, primary = Step 3 IP) |
| `adb root` refused / `uid=2000` | Re-run `fetch-tools` (Step 2) so *your* key is staged, reboot Portal, tap Jailbreak again |
| Frozen "Jailbreaking…" page | Normal — check server window for `SHELL_OK` |
| `adb sideload` says device offline | Sideload is **USB in recovery only** — plug cable in at Step 7.4, look for `sideload` in `adb devices` |
| Error `0x8320020A` | Wrong update manifest for your model — make sure you're using this kit's latest server (the kit auto-selects by Portal product ID) |
| Buttons dead on a Sony error screen | Hold Power ~10 s to force-off, wait 10 s, power on. **Do not factory-reset** |

*Full technical details, AP-mode alternative, and troubleshooting:
[../README.md](../README.md) and [../EASY-GUIDE.md](../EASY-GUIDE.md).*

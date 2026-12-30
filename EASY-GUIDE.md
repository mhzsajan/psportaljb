# Beginner Guide: Turn Your PlayStation Portal Into Android

*Plain-language version of the full guide in [README.md](README.md).
No experience needed — but follow the steps **in order** and don't skip
the checks. Total time: about 2–3 hours, mostly waiting for downloads.*

> This guide installs **Android 15** on a PlayStation Portal using the
> free, open-source **Q-HEN** project by TheOfficialFloW.
> It is not made by Sony. **Use at your own risk** — see the red warning
> boxes. If anything looks different from what this guide says, stop and
> copy the exact message you see — don't guess.

---

## Before you start — read this first

### ⛔ Golden rules (breaking these can break the Portal)

1. **Never join the Portal to your normal home Wi-Fi** until the very end
   (Android setup). Once it joins normally it can download a Sony update
   that permanently blocks this process.
2. **Do NOT factory-reset the Portal.** A reset traps you in a setup loop
   that cannot finish. (We learned this the hard way.)
3. **Never tap "Download"** on any system-update screen. **"View
   Details"** is the button we want — Download is not.
4. **During the bootloader-unlock step, never unplug or power off the
   Portal.** Keep it plugged into power. Power loss at that moment can
   brick it.

### 🧰 What you need

- [ ] A PlayStation Portal (check the model — Step 1)
- [ ] A computer running **Linux** (Ubuntu recommended), or Windows with
      **WSL2 + Ubuntu** installed (see Step 3)
- [ ] The computer needs internet + ~25 GB free disk space
- [ ] A USB-C cable (the one that came with the Portal works) + charger
- [ ] Your home Wi-Fi name and password
- [ ] Patience — downloads and building take time. Leave everything plugged in.

---

## Step 1 — Check your Portal can do this (2 minutes)

1. On the Portal, look at the **label on the back** (or the box). Find the
   model that starts with `CFI-Y`.
   - ✅ Works: `CFI-Y1000`, `CFI-Y1001`, `CFI-Y1016`
   - ❌ Does **not** work: `CFI-Y2100`, `CFI-Y2105`, `CFIJ-18100`
2. On the Portal, open **Settings → System → System Software** and read
   the version number.
   - ✅ Works: **7.3.0 or older** (e.g. 5.1.0, 6.0.0, 7.0.2)
   - ❌ Does not work: **7.3.2 or newer**

**You should see:** an accepted model + version. If either answer is ❌,
stop here — this guide cannot help that Portal.

---

## Step 2 — Prepare your computer (10 minutes)

You will type some commands. Don't worry about understanding them — copy,
paste, press Enter, and check the result matches "You should see".

**Installing the tools:**

```sh
sudo apt update
sudo apt install -y git curl unzip python3 adb docker.io docker-buildx
sudo systemctl enable --now docker
```

(WSL2 on Windows: open your Ubuntu app and run the same commands there.
On Windows you may be asked for your Windows password — that's normal.)

**You should see:** commands finishing with no red errors. If you see
`sudo` asking for a password, type it and press Enter (the cursor won't
move while typing — that's normal).

---

## Step 3 — Download and build (15–30 minutes, mostly waiting)

```sh
git clone https://github.com/TheOfficialFloW/Q-HEN
git clone https://github.com/milh0usec/psportal-6.0.0-root
cd Q-HEN
sudo docker buildx build --target export -o .
```

**You should see:** a long download/build that ends with `EXIT` success
lines and files like `qhen_serve` appearing in the folders. If it says
`unknown shorthand flag: 'o'`, you forgot the `docker-buildx` package
from Step 2 — install it and run the build again.

---

## Step 4 — Prepare the jailbreak files (5 minutes)

Go back one folder (`cd ..`) and paste this whole block:

```sh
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
idx.write_text(idx.read_text().replace("v=20261224v267", "v=20261230v270"))
EOF
```

**You should see:** lines like `staged: .../build/www_fw73` and `sync OK`.
That folder is the jailbreak page your Portal will load.

Now install the internet-screen tool the jailbreak server needs:

```sh
curl -fsSL https://downloads.mitmproxy.org/12.3.1/mitmproxy-12.3.1-linux-x86_64.tar.gz \
  | sudo tar -xz -C /usr/local/bin
mitmdump --version
```

**You should see:** `Mitmproxy: 12.3.1`.

---

## Step 5 — Start the jailbreak server (2 minutes)

Easiest for most people: **proxy mode** (your Portal stays on your home
Wi-Fi, but its internet traffic passes through your computer).

On your computer, run:

```sh
./Q-HEN/host/qhen_serve/qhen_serve --proxy \
  --web-dir psportal-6.0.0-root/build/www_fw73
```

**You should see:**

```
[+] Configure HTTP proxy on Portal: 192.168.88.254:8080
```

(The numbers will be *your* computer's address — write them down.)
**Leave this window running. Do not close it.**

> If your computer has a firewall (it probably does), the Portal will
> silently fail to connect. Allow it, using only your Portal's address:
> `sudo ufw allow from <PORTAL-IP> to any port 8080 proto tcp`

---

## Step 6 — Connect the Portal through your computer (5 minutes)

On the **Portal**:

1. Open **Settings → Network → Set Up Internet Connection**
2. Scroll to the **bottom of the Wi-Fi list** and tap **Set Up Manually**
   ⚠️ *Do not tap your Wi-Fi name in the list — that connects without the
   proxy settings and won't work for this.*
3. Fill in:
   - SSID: your home Wi-Fi name
   - Security: **WPA2-PSK** (choose this in the security dropdown)
   - Password: your home Wi-Fi password
   - IP Address Settings: **Automatic**
   - DNS Settings: **Automatic**
   - Proxy Server: **Use** → Address = the computer address from Step 5,
     Port = `8080`
4. Tap **Save** / connect

**You should see:** Connected. (A warning about the internet test can be
normal — the jailbreak server deliberately blocks Sony's telemetry check.
The settings still save.)

---

## Step 7 — Tap Jailbreak (2 minutes)

On the **Portal**, open the jailbreak page by any of these doors:

- **Settings → System → System Software Update → View Details**, or
- **Settings → Legal Notices → Other Documents → tap any link**
  (scroll Settings to the very bottom — Legal Notices is the last item.
  The PS-logo quick menu's ⚙️ gear opens the same Settings), or
- the **PSN Sign-In** page (tap Sign In — it loads the jailbreak page
  instead of a sign-in form)

**You should see:** a page with a **Jailbreak** button.
Tap it **once** and wait a minute.

⚠️ The page may freeze on "Jailbreaking…" — **that's normal**, it usually
never shows "Done". Don't tap anything else, don't close it.

**How to know it worked:** on your computer's server window (Step 5),
look for `[REPORT] raw.verdict: SHELL_OK`. That line means the Portal is
temporarily rooted.

---

## Step 8 — Check root worked (2 minutes)

On your computer, in a **new** terminal window (leave the server running):

```sh
adb connect <PORTAL-IP>:5555
adb shell id
```

**You should see:** `uid=0(root)` — you are in.

If it says `uid=2000(shell)` or "cannot run as root": your exploit copy is
out of date. Re-download `psportal-6.0.0-root` (Step 4), redo Step 4,
reboot the Portal, and tap Jailbreak again.

---

## Step 9 — Download and decrypt the firmware (30 minutes of waiting)

You don't need to understand this part — the Portal decrypts Sony's
firmware file for us, and we build Android from it.

On your computer:

```sh
curl -fL -o PS_Portal_remote_player_8.0.0.pup \
  http://dwc.dl.playstation.net/dwc/prod/M1zrjgm2VFNiAdesQ9RJWXY5ILZkhE0o/package/2026_1116/3443b923502bd29b5ab564c8e9b5e6772120933fd413b3c9bf1e599e8fce03bd/PS_Portal_remote_player_8.0.0.pup
```

Then send it to the Portal and decrypt it there:

```sh
adb push Q-HEN/android/qhen_pup_decrypt/qhen_pup_decrypt /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_pup_decrypt
adb shell mkdir -p /data/ota_package
adb push PS_Portal_remote_player_8.0.0.pup /data/ota_package/
adb shell '/data/local/tmp/qhen_pup_decrypt -i /data/ota_package/PS_Portal_remote_player_8.0.0.pup -o /data/ota_package/PS_Portal_remote_player_8.0.0.zip'
adb pull /data/ota_package/PS_Portal_remote_player_8.0.0.zip .
adb shell rm /data/ota_package/PS_Portal_remote_player_8.0.0.zip
```

**You should see:** a progress bar reaching 100% and a
`PS_Portal_remote_player_8.0.0.zip` file on your computer (about 1.3 GB).
The sending and decrypting are slow — that's normal.

---

## Step 10 — Build the Android file (5 minutes)

```sh
./Q-HEN/host/qhen_ota_build/qhen_ota_build --gsi \
  -i PS_Portal_remote_player_8.0.0.zip \
  -o PS_Portal_remote_player_8.0.0_gsi.zip
```

**You should see:** `Successfully wrote signed PlayStation Portal OTA`
and a `..._gsi.zip` file. Do this *before* the unlock step, so you know
the Android file is good while everything is still reversible.

---

## Step 11 — Unlock the bootloader ⚠️ (the serious step)

> ⛔ **Read this twice.** This step:
> - **Erases everything** on the Portal (there's nothing to keep after a
>   reset — but if the Portal has your games/accounts, they'll be gone)
> - Makes the Portal reboot **3 times by itself** — never unplug it or
>   press power during this (~2 minutes)
> - Afterwards every boot shows *"Your device has loaded a different
>   operating system"* — that's expected and permanent
> - **Cannot be undone** with a normal reset. A power failure here can
>   brick the Portal. Plug it into power first.

When you're plugged in and ready:

```sh
adb push Q-HEN/android/qhen_unlock/qhen_unlock /data/local/tmp/
adb shell chmod 755 /data/local/tmp/qhen_unlock
adb shell /data/local/tmp/qhen_unlock --install
```

**You should see:** checks passing, partitions being prepared, slot
switched, then the Portal reboots by itself. Let all the reboots finish
(watch for the "different operating system" message) without touching it.

---

## Step 12 — Install Android from its recovery screen (10 minutes)

1. **Turn the Portal fully off** (hold Power until the screen is black)
2. **Hold Volume Up (+)** on top of the Portal, then **press and hold
   Power** until a text recovery menu appears. Let go of Volume Up.
3. Use **Volume Down** to move the highlight to **Apply update from ADB**
   (or **Apply update → Apply from ADB**), press **Power** to choose it.
4. **Plug the Portal into your computer with the USB-C cable.**
5. On your computer:

   ```sh
   adb devices        # you should see a device listed as: sideload
   adb sideload PS_Portal_remote_player_8.0.0_gsi.zip
   ```

6. **You should see:** a percentage climbing to 100% on the computer, and
   "adb sideload complete" (or similar) on the Portal.
7. In the recovery menu, choose **Reboot system now**.

**You should see:** the Portal booting into Android. First boot takes a
few minutes — be patient.

---

## Step 13 — Finish Android setup (5 minutes)

1. Pick your language → **Start**
2. Connect to your home Wi-Fi normally now (it's safe — Android, not the
   Sony system, is running now)
3. Google sign-in / copy apps: **Skip** if offered (add accounts later)
4. Finish to the home screen

**You should see:** a normal Android home screen with app icons.
Open the **Play Store** to confirm the internet works.

🎉 **Done — your Portal is now an Android 15 handheld.**

---

## Bonus — Play your PS5 on it (Chiaki)

1. Install **Chiaki** from the Play Store (search "Chiaki"), or ask us —
   it's also a free download (`com.metallic.chiaki`)
2. Make sure the **PS5 and Portal are on the same home Wi-Fi**
3. In Chiaki, add your PS5: tap **+**, enter the PS5's IP address
   (find it in your router's device list)
4. Chiaki asks for two things:
   - **Account ID** — paste it **exactly in the base64 format it shows**
     (8 bytes, ends with `=`). Watch out: `l` (lowercase L) vs `I` vs `1`.
     On a jailbroken PS5 this comes from your loader's toolbox
     (etaHEN/nexHEN → Remote Play / Account).
   - **Registration PIN** — open that same Remote Play screen on the PS5
     to get a fresh 8-digit PIN. It expires in about a minute, so type it
     into Chiaki **immediately** and tap Pair/Register.
5. Tap your PS5 in Chiaki to stream. Hide the touch-overlay buttons from
   Chiaki's in-stream menu so only the real controls show.

Note: the Portal's built-in **PlayStation Link** is wireless *audio*
(PULSE headsets) — it doesn't stream games by itself.

---

## Bonus B — Recommended apps to install

These are the apps most Q-HEN Portals in photos/communities have. Your
Portal already comes with Chrome, Files, Play Store and Settings.

| App | What it does | How to get it |
|---|---|---|
| **Moonlight** | Stream games from your PC | Ask us to install it for you, or download `app-nonRoot-release.apk` from GitHub `moonlight-stream/moonlight-android` |
| **PPSSPP** | Play PSP games | Ask us, or download from F-Droid (`org.ppsspp.ppsspp`) |
| **Steam Link** | Stream Steam games from your PC | **Play Store only** — search "Steam Link" in the Play Store app on the Portal and tap Install |
| **YouTube** | Watch videos | **Play Store only** — search "YouTube" in the Play Store and tap Install |

To install an downloaded `.apk` file from your computer (needs the
wireless-debugging connection from Step 13):

```sh
adb connect <PORTAL-IP>:<port-from-wireless-debugging-screen>
adb install -r <file>.apk
# "You should see: Success"
```

> Two traps: (1) the **pairing port** (in the "Pair device with pairing
> code" popup) is **not** the connection port — read the IP:port from the
> top of the main Wireless debugging screen; (2) that port **changes**
> when you switch Wi-Fi networks, so read it again after reconnecting.

---

## If something goes wrong

| What you see | What to do |
|---|---|
| Portal won't connect / test fails | Your computer's firewall is blocking port 8080 — run the `ufw allow` command in Step 5 using the Portal's IP |
| Error code `0x8320020A` | Wrong update manifest for your Portal model — see the full README's manifest patch section |
| `adb root` refused / `uid=2000` | Out-of-date exploit copy — redo Step 4 with a fresh download, reboot Portal, tap Jailbreak again |
| Jailbreak page freezes | Normal — look for `SHELL_OK` in the server window (Step 7) |
| `adb sideload` says "device offline" | Sideload only works over **USB in recovery** — plug the cable in, check `adb devices` shows `sideload`, close any other ADB windows |
| Android is running but USB to PC isn't detected (`adb devices` empty, `lsusb` has no Sony/Google device) | The Portal's USB-C port is in **USB host mode** by default. On the Portal: open Quick Settings, tap the **“USB Hub”** tile (it says **DualSense**) so it changes to **USB-C**. The PC then sees it as `18d1:4e11` and `adb devices` shows `product:bengal_515 model:PlayStation_Portal`; `adb root` works too. Tapping the tile back to DualSense re-enables the built-in controller/PS Link audio. |
| Buttons dead on a Sony error screen | The screen froze — hold Power ~10 seconds to force-off, wait 10 s, turn back on. **Don't factory-reset** to escape — reboot is enough |
| Anything else | Stop. Copy the exact message (and a phone photo helps). Don't keep tapping — most failures here are fixed by redoing one step, not by pressing buttons at random |

## Still stuck?

The full technical guide (with every command explained) is in
[README.md](README.md) in this repo. For hands-on help, contact
SwitchGod — a guided remote setup is available.

*Based on [Q-HEN](https://github.com/TheOfficialFloW/Q-HEN) by
TheOfficialFloW and the temporary-root chain by
[milh0usec](https://github.com/milh0usec/psportal-6.0.0-root).
Not affiliated with Sony. Use at your own risk.*

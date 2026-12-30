# Root access & recovery (for the Android 15 GSI)

## How root works on the Portal now

- Q-HEN's GSI build sets **`ro.debuggable=1`** in
  `/system/build.prop` and `/system/product/etc/build.prop`
  (`BUILD_PROP_OVERRIDES` in Q-HEN `host/qhen_ota_build/src/gsi/config.rs`).
  With that, Android's `adbd` accepts **`adb root`** (restarts `adbd` as
  uid 0 in SELinux context `u:r:su:s0`).
- `adb root` gives root **until the next reboot or `adb unroot`**.
- This is independent of the original Q-HEN jailbreak (which was RAM-only).
  Once Android is running, we do NOT need the Sony exploit again to get
  root: just `adb root`.
- Authorised ADB keys are stored in `/data/misc/adb/adb_keys` (your PC's
  key was already authorised), so no "Allow debugging?" prompt is expected
  again.

## Getting root again after a reboot (USB)

1. Plug the Portal into the PC with the USB-C cable.
2. On the Portal: pull down **Quick Settings** and tap the **“USB Hub”**
   tile so it says **“USB-C”** (this sets `sys.qhen.usb_device_mode=1`;
   the default at boot is `0` = DualSense/USB-host mode, in which the PC
   sees nothing).
3. On the PC:
   ```sh
   adb devices                 # should list e.g. 37f4ac6  device  ... model:PlayStation_Portal
   adb root                    # "restarting adbd as root"
   adb shell id               # uid=0(root) ... context=u:r:su:s0
   ```
   Or simply run: `./kit/root-check.sh`

## Getting root again after a reboot (wireless, no cable)

1. On the Portal: Developer options → **Wireless debugging** → ON, then
   **Pair device with pairing code** (note the 6-digit code and the
   `IP:port` shown in that dialog — it is NOT the connect port).
2. On the PC:
   ```sh
   adb pair <IP>:<pairing-port> <6-digit-code>
   adb connect <IP>:<connect-port>   # from the main Wireless debugging screen
   adb root
   adb shell id
   ```

## Is the Portal currently rooted?

```sh
adb devices -l
adb -s <serial> shell id
# uid=0(root) ... context=u:r:su:s0  -> rooted
# uid=2000(shell)                    -> run: adb -s <serial> root
```

## If Android fails to boot / looks broken (recovery, NOT a brick)

The bootloader is unlocked and Q-HEN's patched recovery still works. To
restore a known-good system:

1. Power the Portal fully off (hold Power until black).
2. Hold **Volume Up (+)**, press/hold **Power** until the recovery menu
   appears.
3. In recovery: **Apply update from ADB**.
4. Plug the USB-C cable into the PC, then:
   ```sh
   adb devices            # should show: <serial>  sideload
   adb sideload /path/to/PS_Portal_remote_player_8.0.0_gsi.zip
   ```
   Known-good copy on this PC:
   `/mnt/storage/qhen/PS_Portal_remote_player_8.0.0_gsi.zip`
   (same file as the GitHub Release asset).
5. When recovery says complete, choose **Reboot system now**.

This rewrites only the system/AVB-system payload as prepared by Q-HEN's
build; it does not touch bootloader partitions.

## Brick-risk notes

- Safe to change (recoverable by recovery sideload or a settings change):
  - Settings values (`settings put ...`), wallpaper, installed apps, files
    on `/sdcard`
  - System files **only if** we do them as part of a rebuilt GSI that we
    sideload (recovery restores the previous known-good GSI zip if the new
    one fails to boot)
- **Never** flash/erase bootloader/firmware/AVB/kernel/vendor partitions
  (`vbmeta`, `init_boot`, `recovery`, `boot`, `vendor_boot`, `dtbo`,
  `vendor`, `abl`, `xbl`, `tz`, `super`, `misc`, …) — with no public EDL
  firehose, breaking AVB on those can permanently brick the device.
- Live root changes to the read-only `/system` are not possible (dm-verity,
  `adb remount` not available on this GSI); system-level theming must go
  through a rebuilt GSI + recovery sideload.

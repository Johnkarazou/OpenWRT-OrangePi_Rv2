# OpenWrt v2.0.0 for Orange Pi RV2 — mainline kernel (testing)

The first build of this firmware on the **mainline Linux kernel (6.18)** and
the upstream-bound `spacemit/k1` OpenWrt target, instead of the vendor `ky`
tree with kernel 6.6. **This is a pre-release for testing.** The v1.0.x line
(branch `25.12`) stays the stable release.

### 🌟 What's New in this Release

*   **Mainline kernel 6.18, `spacemit/k1` target:**
    Built on the SpacemiT K1 support that is on its way into official OpenWrt
    ([openwrt/openwrt#23231](https://github.com/openwrt/openwrt/pull/23231)).
*   **Wi-Fi works (first time on this firmware):**
    The onboard AP6256 (BCM43456) runs on 5 GHz VHT80 at about 220/260 Mbit/s
    down/up. This needs SpacemiT's SD/SDIO fixes, backported here until they
    are merged upstream.
*   **Wi-Fi NVRAM is downloaded on first internet access:**
    The board's Wi-Fi calibration file has no redistribution licence, so it is
    not in the image. The first time the router gets internet (WAN up), it
    downloads the file from Orange Pi's own GitHub repository, checks its
    sha256 and reloads the Wi-Fi chip, with no reboot and without dropping the
    internet. If the chip still does not appear, it reboots **once** (never
    more). Then go to **Network → Wireless**, set your network and enable it.
    The file is kept across sysupgrades. No internet on WAN = no Wi-Fi yet.
*   **Settings are never lost silently on upgrade:**
    if the settings backup would not fit on the new boot partition, the
    upgrade stops before writing anything and tells you why.
*   **GitHub-integrated Attended Sysupgrade:**
    The update check looks at this repository's releases and only offers
    releases of the same line (v2.x on this image), compared by version number.

### ⚠️ Known limitations

*   **Ports:** WAN = `eth0`, LAN = `eth1`, as on v1.0.x (no recabling).
*   **Different target than v1.0.x:** a v1.0.x sysupgrade image does not fit
    this firmware and vice versa. Moving between the two lines means flashing
    the SD card again (settings are not carried over).
*   **Packages:** installable from this repository's feed for v2.0.0
    (`apk update && apk add <package>`).

### 📦 Which Image Should I Download?

#### 1. Fixed vs Autoresize
*   **Fixed (`*-generic-erofs-sdcard.img.gz`):** boot 128 MB + root 2048 MB,
    the rest of the card stays untouched.
*   **Autoresize (`*-generic-autoresize-erofs-sdcard.img.gz`):** on boot the
    root partition grows to fill the **entire card** (anything on the card
    after the image is consumed).

#### 2. Image type
*   **`*-erofs-sdcard.img.gz`:** write it to an SD card (balenaEtcher, Rufus or
    `dd`). This is the one for most people.
*   **`*-erofs-emmc.img.gz`:** for installing to the board's eMMC.
*   **`*-erofs-other.img.gz`:** for other boot media (e.g. NVMe/USB), advanced.
*   **`*-initramfs.itb`:** RAM-only image for testing or recovery; nothing is
    written to storage.

### ⚙️ Upgrade Instructions

**Within the v2.x line:**
1. Download the new `*-erofs-sdcard.img.gz`.
2. Log into LuCI → **System → Backup / Flash Firmware**.
3. Upload the file under **Flash new firmware image**, keep
   **"Keep settings and retain the current configuration"** checked.
4. Click **Flash image...** and wait for the reboot.

**From v1.0.x:** flash the SD card again with the sdcard image.

*Remember to download the `sha256sums` file and verify your downloads before flashing!*

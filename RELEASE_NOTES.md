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
*   **One image per card size**, from 512 MiB up to "32 GB card", plus a
    FULLSIZE image that grows to the whole card (read the warning below).
*   **GitHub-integrated Attended Sysupgrade:**
    The update check looks at this repository's releases and only offers
    releases of the same line (v2.x on this image), compared by version number.

### ⚠️ Known limitations

*   **Ports:** WAN = `eth0`, LAN = `eth1`, as on v1.0.x (no recabling).
*   **Different target than v1.0.x:** a v1.0.x sysupgrade image does not fit
    this firmware and vice versa. Moving between the two lines means flashing
    the SD card again (settings are not carried over).
*   **Packages:** install extra software from LuCI (**System → Software**)
    or with `apk update && apk add <package>`. The feed is hosted at
    [gitlab.com/johnkarazou/openwrt-rv2-packages](https://gitlab.com/johnkarazou/openwrt-rv2-packages).

### 📦 Which Image Should I Download?

#### 1. Size

| SD card image (`*-erofs-sdcard-<size>.img.gz`) | Boot | Root | Card needed |
|---|---|---|---|
| `rootfs-512mb` | 128 MiB | 512 MiB | 1 GB or bigger |
| `rootfs-1gb` | 128 MiB | 1024 MiB | 2 GB or bigger |
| `rootfs-2gb` (recommended) | 128 MiB | 2048 MiB | 4 GB or bigger |
| `for-8gb-card` | 128 MiB | 7168 MiB | 8 GB or bigger |
| `for-16gb-card` | 128 MiB | 14336 MiB | 16 GB or bigger |
| `for-32gb-card` | 128 MiB | 28672 MiB | 32 GB or bigger |
| `FULLSIZE-autoresize` | 128 MiB | **the whole card** | any (see the warning) |

The `for-*-card` sizes are smaller than the number on the card on purpose:
a card sold as "32 GB" holds about 29 GiB, so the image leaves room for the
smallest card of each class.

> ### ⚠️⚠️ WARNING: `FULLSIZE-autoresize` ⚠️⚠️
> * On the first boot it **grows the root partition to the end of the card**.
>   Anything stored on the card after the image is **destroyed**.
> * **Every sysupgrade of a FULLSIZE install writes the whole image and does
>   NOT keep your settings**, even with "Keep settings" ticked. Before every
>   upgrade: **System → Backup / Flash Firmware → Generate archive**; after
>   it: **Restore backup**.
> * If you are not sure, take `rootfs-2gb`.

**Keeping settings on upgrade:** upgrading to the **same size** image keeps
your settings (tested on the maintainer's router). Switching to a **different
size** rewrites the whole card and the settings are **not** kept: back up
first (System → Backup / Flash Firmware → Generate archive) and restore after.

#### 2. Image type
*   **`*-erofs-sdcard-<size>.img.gz`:** write it to an SD card (balenaEtcher, Rufus or
    `dd`). This is the one for most people.
*   **`*-erofs-emmc.img.gz`:** for installing to the board's eMMC (`rootfs-2gb` layout).
*   **`*-erofs-other.img.gz`:** for other boot media (e.g. NVMe/USB), advanced.
*   **`*-initramfs.itb`:** RAM-only image for testing or recovery; nothing is
    written to storage.

### ⚙️ Upgrade Instructions

**Within the v2.x line:**
1. Download the new image of the **same size** you installed (for example
   `*-erofs-sdcard-rootfs-2gb.img.gz` again). A different size, or a
   FULLSIZE install, does **not** keep your settings (see above).
2. Log into LuCI → **System → Backup / Flash Firmware**.
3. Upload the file under **Flash new firmware image**, keep
   **"Keep settings and retain the current configuration"** checked.
4. Click **Flash image...** and wait for the reboot.

**From v1.0.x:** flash the SD card again with the sdcard image.

*Remember to download the `sha256sums` file and verify your downloads before flashing!*

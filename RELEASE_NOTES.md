# OpenWrt v2.0.1 for Orange Pi RV2 — mainline kernel

A stable pre-release of OpenWrt for the **Orange Pi RV2**, built on the
**mainline Linux kernel (6.18)**. I am working on this firmware to help bring
the Orange Pi RV2 into official OpenWrt. It replaces the v1.0.x line.

Please report problems in
[Issues](https://github.com/Johnkarazou/OpenWRT-OrangePi_Rv2/issues).

> **Disclaimer:** this firmware is provided as is, without any warranty. You
> flash it at your own risk: I am not responsible for any damage, data loss or
> bricked devices. Keep a backup of your settings and of your SD card before
> flashing.

### What's New in v2.0.1

A small fix release. If you run v2.0.0, update with the image of the **same
size** and keep your settings (see **Updating** below).

*   **No more false error at boot:** the boot log no longer shows
    `F2FS-fs (mmcblk1p4): Magic Mismatch`. It was harmless.
*   **`sha256sums` lists every image under its real file name.**

### Highlights of v2.x

*   **Mainline Linux kernel 6.18.**
*   **Built-in Wi-Fi works** (about 220/260 Mbit/s down/up measured on
    5 GHz).
*   **Install any extra software from the web interface:** more than 5,000
    packages (VPN, ad blocking, SQM, USB drivers, ...) under
    **System → Software**. I build and host them on my GitLab:
    [gitlab.com/johnkarazou/openwrt-rv2-packages](https://gitlab.com/johnkarazou/openwrt-rv2-packages).
*   **Update notifications:** the web interface tells you when a newer v2.x
    release is out.
*   **One image per SD card size,** plus one that uses the whole card.

### Which Image Should I Download?

Pick the SD card image that matches your card. If you are not sure, take
**`rootfs-2gb`**.

| File name ends with | Space for settings and software | Card needed |
|---|---|---|
| `sdcard-rootfs-512mb.img.gz` | 512 MB | 1 GB or bigger |
| `sdcard-rootfs-1gb.img.gz` | 1 GB | 2 GB or bigger |
| `sdcard-rootfs-2gb.img.gz` (recommended) | 2 GB | 4 GB or bigger |
| `sdcard-for-8gb-card.img.gz` | 7 GB | 8 GB or bigger |
| `sdcard-for-16gb-card.img.gz` | 14 GB | 16 GB or bigger |
| `sdcard-for-32gb-card.img.gz` | 28 GB | 32 GB or bigger |
| `sdcard-FULLSIZE-autoresize.img.gz` | the whole card | any (read the warning) |

A card sold as "32 GB" really holds about 29 GB, so the card images leave
some room on purpose.

> ### WARNING: `FULLSIZE-autoresize`
> * On the first start it grows to fill the **whole card**. Anything else on
>   the card is **erased**.
> * **Updating a FULLSIZE install does NOT keep your settings**, even with
>   "Keep settings" ticked. Before every update: **System → Backup / Flash
>   Firmware → Generate archive**. After it: **Restore backup**.
> * If you are not sure, take `rootfs-2gb` instead.

Other files: `emmc.img.gz` installs to the board's eMMC instead of an SD
card. `other.img.gz` and `initramfs.itb` are for advanced users.

### First Setup

1. Write the image to the SD card with
   [balenaEtcher](https://etcher.balena.io/), Rufus or `dd`.
2. Put the card in the board and power it on.
3. Plug the internet cable into **`eth0`** (WAN) and your computer into
   **`eth1`** (LAN).
4. Open **http://192.168.1.1**, log in as `root` with an empty password and
   set a password.
5. **Wi-Fi:** wait until the router has internet once (see below), then go to
   **Network → Wireless**, set up your network and enable it.

### About Wi-Fi

The Wi-Fi chip needs a small calibration file from Orange Pi that we are not
allowed to include in the image. The router downloads it **by itself** the
first time it has internet, and Wi-Fi appears a few seconds later (in rare
cases the router restarts once). No internet yet = no Wi-Fi yet. The file is
kept when you update.

### Updating

**From another v2.x release:**
1. Download the new image of the **same size** you installed (for example
   `sdcard-rootfs-2gb.img.gz` again).
2. **System → Backup / Flash Firmware → Flash new firmware image**, keep
   **"Keep settings"** ticked, upload the file and confirm.
3. Wait for the restart. Your settings stay.

A **different size**, or a **FULLSIZE** install, does **not** keep your
settings: make a backup first (**Generate archive**) and restore it after.

**From v1.0.x:** the update button cannot move you to v2.x. Write the new
image to the SD card instead and set the router up again.

### Good to Know

*   Ports: **`eth0` = internet (WAN)**, **`eth1` = local network (LAN)**, the
    same as v1.0.x.
*   Kernel modules (drivers) in **System → Software** only work on this exact
    release; after updating, install them again from the new list.

*Download `sha256sums` too and check your files before flashing.*

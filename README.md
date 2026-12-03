# OpenWrt — Orange Pi RV2 (SpacemiT K1, mainline kernel)

Branch **`mainline`**: OpenWrt for the **Orange Pi RV2** on the mainline Linux
kernel (6.18) with the `spacemit/k1` target that is being upstreamed to
OpenWrt ([openwrt/openwrt#23231](https://github.com/openwrt/openwrt/pull/23231)).
GPL-2.0, as upstream.

> **Disclaimer:** this firmware is provided as is, without any warranty. You
> flash it at your own risk: I am not responsible for any damage, data loss or
> bricked devices. Keep a backup of your settings and of your SD card before
> flashing.

This branch (v2.x, mainline kernel) replaces the v1.0.x line (branch `25.12`).
I am working on it to help bring the Orange Pi RV2 into official OpenWrt.

## Download

Images are on the [Releases](https://github.com/Johnkarazou/OpenWRT-OrangePi_Rv2/releases)
page (v2.x), one SD card image per size:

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

The `*-erofs-emmc.img.gz`, `*-erofs-other.img.gz` and `*-initramfs.itb` images
use the `rootfs-2gb` layout. Upgrade from LuCI (System → Backup / Flash
Firmware). If the settings backup would not fit on the boot partition, the
upgrade stops before writing anything.

## Wi-Fi: how it comes up (read this)

The Wi-Fi driver needs a small board calibration file (NVRAM) from Orange Pi.
Orange Pi publishes it without a redistribution licence, so **it is not inside
the image**. Instead the router downloads it itself:

1. Flash the image and connect the **WAN port to the internet** (on first boot
   Wi-Fi is not there yet: this is expected).
2. As soon as WAN is up, `rv2-wifi-nvram` downloads the file from
   [Orange Pi's GitHub](https://github.com/orangepi-xunlong/firmware)
   (pinned commit), checks its **sha256** and installs it.
3. It reloads the Wi-Fi chip: **no reboot, internet stays up**. If the chip
   still does not appear, it reboots **once** (never more) and Wi-Fi comes up
   on the next boot.
4. Go to **Network → Wireless**, set your network name/password and **enable**
   the radio (OpenWrt ships radios disabled).

The file is kept across sysupgrades, so this happens only once. Logs:
`logread -e rv2-wifi-nvram`. No internet on WAN means no Wi-Fi until it is.

## What's in the image (vs upstream)

- **Ports:** WAN = `eth0` (`cac80000`), LAN = `eth1`, the same roles as the
  v1.0.x firmware (upstream puts both ports in LAN with no WAN).
- **Wi-Fi:** onboard AP6256 (BCM43456) on sdhci1, enabled in the device tree;
  SpacemiT's pending SD/SDIO driver series backported
  (`target/linux/spacemit/patches-6.18/015*`). Measured about 220/260 Mbit/s
  down/up on 5 GHz VHT80 on the maintainer's router.
- **Wi-Fi firmware:** `brcmfmac-firmware-43456-sdio`, fetched at build time
  from Raspberry Pi's firmware-nonfree (Synaptics redistribution licence).
- **Wi-Fi NVRAM:** the board file from Orange Pi has no redistribution licence,
  so it is not in the image. `rv2-wifi-nvram` downloads it from Orange Pi's
  GitHub (pinned commit, sha256 checked) as soon as the router has internet (any interface with a default route, whatever its name) and brings the
  radio up. Then configure it under Network → Wireless.
- **Updates:** LuCI Attended Sysupgrade is patched
  (`patches/luci/`) to check this repo's GitHub Releases, considering only
  releases of the running major line (v2.x), compared numerically.
- Two defconfigs, as on `25.12`: `orangepi_rv2_defconfig` (**default**,
  router + the community's recommended packages) and
  `orangepi_rv2_advanced_defconfig` (default plus the maintainer's app-server
  stack: PHP 8 fpm, Python 3 + uwsgi, ttyd).

## Build

Debian 13 build dependencies as listed on branch `25.12`, or the
`Dockerfile.debian13` from there.

```bash
git clone https://github.com/Johnkarazou/OpenWRT-OrangePi_Rv2.git -b mainline
cd OpenWRT-OrangePi_Rv2
rv2/prepare.sh            # pinned feeds + feed patches (updater)
rv2/build.sh default      # or: advanced; optional 2nd arg: a size label from rv2/lib.sh
```

Images land in `bin/targets/spacemit/k1/`, packages in `bin/packages/riscv64_generic/`.
`rv2/build.sh` refuses to build with a `files/` overlay present, so personal
configuration never ends up in a public image.

## Versioning and releases

The version lives in **one place: the `VERSION` file**. `rv2/build.sh`
injects it into the build (`CONFIG_VERSION_NUMBER`, `CONFIG_VERSION_REPO`);
the defconfigs never contain version lines. The git tag, the release title
and the package-repo folder are all taken from the same file.

Release (maintainer):

```bash
echo v2.0.1 > VERSION && git commit -am "release: v2.0.1"
rv2/build-release.sh      # every size in rv2/lib.sh RV2_SIZES
git push origin mainline
rv2/release.sh --dry-run  # every check, nothing pushed
rv2/release.sh
```

`rv2/release.sh` runs in this order and stops at the first failure:

1. preflight: clean tree, pushed, tag not used yet
2. `rv2/verify.sh`: version in `.config`, `profiles.json` and image names, then
   opens the **real sdcard image** and checks `/etc/openwrt_release`,
   distfeeds, the updater, Wi-Fi firmware + NVRAM fetcher, the signing key
   and that the Orange Pi NVRAM is *not* shipped
3. publish the packages (`rv2/publish-packages.sh`)
4. wait until the package indexes are downloadable from GitHub
5. tag
6. GitHub pre-release with the images and `sha256sums`

So an image is never announced before the packages it points at exist.

## Package repository

v2.x packages live in a separate GitLab project,
<https://gitlab.com/johnkarazou/openwrt-rv2-packages> (branch `mainline`),
under `<version>/` (`<version>/targets/spacemit/k1/packages`,
`<version>/packages/riscv64_generic/...`). It is separate because a full
package set is 1-2 GB per version, too big for this GitHub repository.
Images point there from first boot (`CONFIG_VERSION_REPO`, set in
`rv2/lib.sh`), so LuCI **System → Software** works out of the box. Kmods
install only on the matching image version. v1.x keeps using the `packages`
branch of this repository.

## Signing

Same as `25.12`: indexes and images are signed with the maintainer's key
(`private-key.pem` / `public-key.pem`, gitignored, never committed). A fork
builds with its own generated key and must publish its own package repository
(change `RV2_PKG_GIT` / `RV2_REPO_BASE` in `rv2/lib.sh`).

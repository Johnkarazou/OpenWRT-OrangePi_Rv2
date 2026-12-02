# OpenWrt — Orange Pi RV2 (SpacemiT K1, mainline kernel)

Branch **`mainline`**: OpenWrt for the **Orange Pi RV2** on the mainline Linux
kernel (6.18) with the `spacemit/k1` target that is being upstreamed to
OpenWrt ([openwrt/openwrt#23231](https://github.com/openwrt/openwrt/pull/23231)).
GPL-2.0, as upstream.

> The stable line is branch **`25.12`** (vendor `ky` target, kernel 6.6,
> releases v1.0.x). This branch releases **v2.x** as GitHub *pre-releases*
> while it is being tested.

## Download

Images are on the [Releases](https://github.com/Johnkarazou/OpenWRT-OrangePi_Rv2/releases)
page (v2.x), in two variants:

- **`*-generic-erofs-sdcard.img.gz` (fixed):** boot partition 128 MB, root
  partition 2048 MB, the rest of the card is left untouched.
- **`*-generic-autoresize-erofs-sdcard.img.gz` (autoresize):** on boot the
  root partition grows to the **whole card** (`rv2-resize-rootfs`), before the
  writable overlay is created. Anything on the card after the image is lost.

Within v2.x, upgrade from LuCI (System → Backup / Flash Firmware, keep
settings). If the settings backup would not fit on the new boot partition,
the upgrade now stops **before** writing anything, instead of silently
dropping your settings (keep large data such as `/www` out of
`/etc/sysupgrade.conf`).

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
rv2/build.sh default      # or: advanced; optional 2nd arg fixed|autoresize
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
rv2/build-release.sh      # autoresize + fixed images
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

Published on the `packages` branch under `<version>/`
(`<version>/targets/spacemit/k1/packages`, `<version>/packages/riscv64_generic/...`),
next to the v1.x folders of branch `25.12`. Images point there from first
boot (`CONFIG_VERSION_REPO=.../packages/%v`). Kmods install only on the
matching image build.

## Signing

Same as `25.12`: indexes and images are signed with the maintainer's key
(`private-key.pem` / `public-key.pem`, gitignored, never committed). A fork
builds with its own generated key and must publish its own `packages` branch.

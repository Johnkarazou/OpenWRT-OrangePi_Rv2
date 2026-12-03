#!/bin/bash
# desc: build an RV2 image: defconfig (default|advanced) + size label (rv2/lib.sh RV2_SIZES) + version from VERSION, then make; checks version and rootfs size in .config
#
# Usage: rv2/build.sh <default|advanced> [size-label] [jobs]
# The sdcard image is renamed to *-erofs-sdcard-<size-label>.img.gz.
# FULLSIZE-autoresize adds rv2-resize-rootfs. For a release use
# rv2/build-release.sh.
# Every build selects all kernel modules as packages (CONFIG_ALL_KMODS),
# so every image size has the SAME kernel (vermagic) and every kmod in the
# feed installs on every image. RV2_ALL_PACKAGES=1 then runs a second pass
# (make -k package/compile, CONFIG_ALL) that builds every userspace package
# for the feeds and skips the ones that fail; images are not touched.
# Run rv2/prepare.sh first. Refuses to build with a files/ overlay present
# (public images must not carry anyone's personal configuration).

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

profile="${1:-}"; size="${2:-$RV2_DEFAULT_SIZE}"; jobs="${3:-$(nproc)}"
mib="$(rv2_size_mib "$size")"
defconfig="$(rv2_defconfig "$profile")"
version="$(rv2_version)"

[ ! -e files ] || die "files/ overlay present: public builds must not include it (move it away)"
[ -f private-key.pem ] || echo "WARNING: no private-key.pem: a NEW signing key will be generated and published packages will not verify on released images" >&2

{
	cat "$defconfig"; echo; rv2_version_config
	echo "CONFIG_TARGET_ROOTFS_PARTSIZE=$mib"
	[ "$size" = FULLSIZE-autoresize ] && echo "CONFIG_PACKAGE_rv2-resize-rootfs=y"
	echo "CONFIG_ALL_KMODS=y"
	true
} > .config
make defconfig >/dev/null

[ "$(rv2_config_value CONFIG_VERSION_NUMBER)" = "$version" ] || die ".config version is not $version after defconfig"
[ "$(rv2_config_value CONFIG_VERSION_REPO)" = "${RV2_REPO_BASE}/%v" ] || die ".config VERSION_REPO mismatch"
[ "$(rv2_config_value CONFIG_TARGET_ROOTFS_PARTSIZE)" = "$mib" ] || die ".config ROOTFS_PARTSIZE is not $mib after defconfig"
ok "config: $profile, $size (rootfs $mib MiB), $version"

make -j"$jobs" download IGNORE_ERRORS=m
make -j"$jobs" world IGNORE_ERRORS=m

rev="$(rv2_build_rev)"
src="$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-erofs-sdcard.img.gz"
[ -f "$src" ] || die "missing $src"
mv -f "$src" "$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-erofs-sdcard-$size.img.gz"
ok "sdcard image: $(basename "$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-erofs-sdcard-$size.img.gz")"

if [ "${RV2_ALL_PACKAGES:-0}" = 1 ]; then
	kern="$(ls "$RV2_BIN"/packages/kernel-*.apk)"
	printf '%s\n' CONFIG_ALL=y CONFIG_ALL_NONSHARED=y >> .config
	make defconfig >/dev/null
	[ "$(rv2_config_value CONFIG_ALL)" = y ] || die "CONFIG_ALL did not stick after defconfig"
	make -j"$jobs" -k download IGNORE_ERRORS=m || true
	make -j"$jobs" -k package/compile IGNORE_ERRORS=m || true
	make -j1 package/index
	[ "$(ls "$RV2_BIN"/packages/kernel-*.apk)" = "$kern" ] || die "the kernel package changed in the package pass (kmods would not match the images)"
	ok "all packages: $(find bin/packages "$RV2_BIN/packages" -name '*.apk' | wc -l) apk, kernel unchanged"
fi
make -j1 checksum
ok "build finished: $(ls "$RV2_BIN"/*-sdcard-*.img.gz 2>/dev/null | wc -l) sdcard image(s) in bin/targets/${RV2_TARGET}"

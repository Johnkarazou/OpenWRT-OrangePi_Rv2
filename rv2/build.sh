#!/bin/bash
# desc: build an RV2 image: defconfig (default|advanced) + variant (fixed|autoresize) + version from VERSION, then make; checks the version landed in .config
#
# Usage: rv2/build.sh <default|advanced> [fixed|autoresize] [jobs]
# autoresize adds rv2-resize-rootfs and renames its sdcard/emmc images to
# *-generic-autoresize-erofs-*; for a release use rv2/build-release.sh.
# Run rv2/prepare.sh first. Refuses to build with a files/ overlay present
# (public images must not carry anyone's personal configuration).

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

profile="${1:-}"; variant="${2:-fixed}"; jobs="${3:-$(nproc)}"
case "$variant" in fixed|autoresize) ;; *) die "variant must be fixed or autoresize" ;; esac
defconfig="$(rv2_defconfig "$profile")"
version="$(rv2_version)"

[ ! -e files ] || die "files/ overlay present: public builds must not include it (move it away)"
[ -f private-key.pem ] || echo "WARNING: no private-key.pem: a NEW signing key will be generated and published packages will not verify on released images" >&2

{ cat "$defconfig"; echo; rv2_version_config; [ "$variant" = autoresize ] && echo "CONFIG_PACKAGE_rv2-resize-rootfs=y"; true; } > .config
make defconfig >/dev/null

[ "$(rv2_config_value CONFIG_VERSION_NUMBER)" = "$version" ] || die ".config version is not $version after defconfig"
[ "$(rv2_config_value CONFIG_VERSION_REPO)" = "${RV2_REPO_BASE}/%v" ] || die ".config VERSION_REPO mismatch"
ok "config: $profile, $variant, $version"

make -j"$jobs" download
make -j"$jobs" world

if [ "$variant" = autoresize ]; then
	rev="$(rv2_build_rev)"
	for t in sdcard emmc; do
		src="$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-erofs-$t.img.gz"
		[ -f "$src" ] || die "missing $src"
		mv -f "$src" "$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-autoresize-erofs-$t.img.gz"
	done
	ok "autoresize images renamed"
fi
ok "build finished: $(ls "$RV2_BIN"/*sdcard.img.gz 2>/dev/null | wc -l) sdcard image(s) in bin/targets/${RV2_TARGET}"

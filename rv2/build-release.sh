#!/bin/bash
# desc: build every release size from rv2/lib.sh RV2_SIZES; the default size is built last (with every package for the feeds; its metadata, emmc/other/initramfs images and sha256sums over all files are what get released)
#
# Usage: rv2/build-release.sh [jobs]

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"
jobs="${1:-$(nproc)}"

rm -f "$RV2_BIN"/openwrt-*
for e in $RV2_SIZES; do
	[ "${e%%:*}" = "$RV2_DEFAULT_SIZE" ] || "$RV2_TOP/rv2/build.sh" default "${e%%:*}" "$jobs"
done
# last: the default size, with every package for the feeds
RV2_ALL_PACKAGES=1 "$RV2_TOP/rv2/build.sh" default "$RV2_DEFAULT_SIZE" "$jobs"
ok "release build done: run rv2/verify.sh"

#!/bin/bash
# desc: build both release variants in the right order: autoresize first (renamed), then fixed (last build = metadata, sha256sums cover both)
#
# Usage: rv2/build-release.sh [jobs]

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"
jobs="${1:-$(nproc)}"

rm -f "$RV2_BIN"/openwrt-*
"$RV2_TOP/rv2/build.sh" default autoresize "$jobs"
"$RV2_TOP/rv2/build.sh" default fixed "$jobs"
ok "release build done: run rv2/verify.sh"

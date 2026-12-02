#!/bin/bash
# desc: update+install the pinned feeds and apply this repo's feed patches (patches/<feed>/*.patch); idempotent
#
# Usage: rv2/prepare.sh
# Feeds are pinned in feeds.conf.default. Patches for a feed live in
# patches/<feed>/ and are applied on a clean checkout of the touched files,
# so running this twice gives the same tree.

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

[ ! -e feeds.conf ] || die "feeds.conf exists and would override the pinned feeds.conf.default; remove it"

./scripts/feeds update -a
./scripts/feeds install -a

for dir in patches/*/; do
	feed="$(basename "$dir")"
	[ -d "feeds/$feed/.git" ] || die "patches/$feed/ exists but feeds/$feed is not a git checkout"
	for p in "$dir"*.patch; do
		[ -e "$p" ] || continue
		# reset exactly the files this patch touches, then apply
		git -C "feeds/$feed" apply --numstat "$RV2_TOP/$p" | awk '{print $3}' |
			xargs -r git -C "feeds/$feed" checkout --
		git -C "feeds/$feed" apply "$RV2_TOP/$p" || die "patch $p does not apply to feeds/$feed"
		ok "applied $p"
	done
done

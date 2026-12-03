#!/bin/bash
# desc: verify a finished RV2 build before release: version everywhere (incl. inside the real sdcard image), updater, WiFi firmware, signing key, package indexes, checksums
#
# Usage: rv2/verify.sh
# Exits non-zero on the first failed check. Optional: ~/.config/rv2/private-words
# (one extended regex per line, kept outside the repo) is grepped against the
# image's /etc to catch personal data leaking into a public image.

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

version="$(rv2_version)"
echo "Verifying build for $version"

# 1. config
[ "$(rv2_config_value CONFIG_VERSION_NUMBER)" = "$version" ] || die ".config CONFIG_VERSION_NUMBER != $version"
[ "$(rv2_config_value CONFIG_VERSION_REPO)" = "${RV2_REPO_BASE}/%v" ] || die ".config CONFIG_VERSION_REPO mismatch"
ok ".config version + repo"

# 2. build metadata
pj="$RV2_BIN/profiles.json"
[ -f "$pj" ] || die "no $pj (build not finished?)"
pv="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version_number"])' "$pj")"
[ "$pv" = "$version" ] || die "profiles.json version_number is '$pv', expected $version"
ok "profiles.json version_number"

rev="$(head -1 "$RV2_BIN/version.buildinfo")"
head="$(git -C "$RV2_TOP" rev-parse --short=10 HEAD)"
[ "${rev##*-}" = "$head" ] || die "images were built from $rev, not from the current commit $head: rebuild"
sdimg() { echo "$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-erofs-sdcard-$1.img.gz"; }
for e in $RV2_SIZES; do
	[ -f "$(sdimg "${e%%:*}")" ] || die "missing $(basename "$(sdimg "${e%%:*}")") (run rv2/build-release.sh)"
done
for f in erofs-emmc.img.gz erofs-other.img.gz initramfs.itb; do
	[ -f "$RV2_BIN/openwrt-$version-$rev-spacemit-k1-generic-$f" ] || die "missing openwrt-$version-$rev-spacemit-k1-generic-$f"
done
stale="$(ls "$RV2_BIN"/openwrt-* 2>/dev/null | grep -v -F -e "openwrt-$version-$rev-" | grep -v -E 'u-boot' || true)"
[ -z "$stale" ] || die "stale images from another build in $RV2_BIN (delete them): $(echo "$stale" | xargs -n1 basename | tr '\n' ' ')"
ok "all $(echo $RV2_SIZES | wc -w) sdcard sizes + emmc/other/initramfs for $version $rev"

[ "$(grep -c -F "openwrt-$version-$rev-" "$RV2_BIN/sha256sums")" -ge 4 ] || die "sha256sums does not list the $rev images"
( cd "$RV2_BIN" && grep -F "openwrt-$version-$rev-" sha256sums | sha256sum -c --quiet ) || die "sha256sums check failed"
ok "sha256sums"

# 3. package indexes (what the image's distfeeds will point at)
for f in "packages/${RV2_ARCH}/base/packages.adb" "packages/${RV2_ARCH}/luci/packages.adb" \
         "packages/${RV2_ARCH}/packages/packages.adb" "targets/${RV2_TARGET}/packages/packages.adb"; do
	[ -s "bin/$f" ] || die "missing bin/$f"
done
ok "package indexes"

check_image() { # <size-label>
	local variant="$1" img mib sizes R k want found rel
	img="$(sdimg "$variant")"; mib="$(rv2_size_mib "$variant")"
	echo "-- $variant: $(basename "$img")"
	rm -rf "$work/root" "$work/rootfs.part" "$work/sizes"
	python3 -I - "$img" "$work/rootfs.part" "$work/sizes" <<'EOF'
import struct, sys, zlib
img, out, sizes = sys.argv[1], sys.argv[2], sys.argv[3]
class Member:
    """Read only the first gzip member (OpenWrt appends sysupgrade metadata after it)."""
    def __init__(self, path):
        self.f = open(path, 'rb'); self.d = zlib.decompressobj(16 + zlib.MAX_WBITS)
        self.buf = b''; self.pos = 0
    def read(self, n):
        while len(self.buf) < n and not self.d.eof:
            chunk = self.f.read(1 << 20)
            if not chunk:
                break
            self.buf += self.d.decompress(chunk)
        out, self.buf = self.buf[:n], self.buf[n:]; self.pos += len(out); return out
    def seek(self, off):
        while self.pos < off:
            if not self.read(min(off - self.pos, 1 << 20)):
                break
    def __enter__(self): return self
    def __exit__(self, *a): self.f.close()
with Member(img) as f:
    head = f.read(512 * 34)
    assert head[512:520] == b'EFI PART', 'no GPT header'
    lba, n, size = struct.unpack_from('<QII', head, 512 + 72)
    for i in range(n):
        e = head[lba * 512 + i * size: lba * 512 + (i + 1) * size]
        if len(e) < 128 or e[:16] == b'\0' * 16:
            continue
        first, last = struct.unpack_from('<QQ', e, 32)
        name = e[56:128].decode('utf-16le').rstrip('\0')
        mib = (last - first + 1) * 512 // 1048576
        if name == 'bootfs':
            open(sizes, 'a').write('bootfs %d\n' % mib)
        if name == 'rootfs':
            open(sizes, 'a').write('rootfs %d\n' % mib)
            f.seek(first * 512)
            if f.pos != first * 512:
                sys.exit('image ends before the rootfs partition')
            with open(out, 'wb') as o:
                left = (last - first + 1) * 512
                while left > 0:
                    b = f.read(min(left, 1 << 20))
                    if not b:
                        break
                    o.write(b); left -= len(b)
            break
    else:
        sys.exit('no rootfs partition in GPT')
EOF
	"$RV2_TOP/staging_dir/host/bin/fsck.erofs" --extract="$work/root" "$work/rootfs.part" >/dev/null 2>&1 || die "cannot extract erofs rootfs from $img"
	R="$work/root"
	ok "extracted rootfs from the sdcard image"

	rel="$(sed -n "s/^DISTRIB_RELEASE='\(.*\)'$/\1/p" "$R/etc/openwrt_release")"
	[ "$rel" = "$version" ] || die "image /etc/openwrt_release DISTRIB_RELEASE is '$rel', expected $version"
	ok "image /etc/openwrt_release = $version"

	grep -q "${RV2_REPO_BASE}/${version}/" "$R/etc/apk/repositories.d/distfeeds.list" || die "image distfeeds.list does not point at ${RV2_REPO_BASE}/${version}/"
	ok "image distfeeds -> packages/${version}"

	grep -q 'rv2_releases_api' "$R/www/luci-static/resources/view/attendedsysupgrade/overview.js" 2>/dev/null || die "GitHub updater patch missing from image (run rv2/prepare.sh)"
	grep -q 'rv2_releases_api' "$R/www/luci-static/resources/view/status/include/11_upgrades.js" 2>/dev/null || die "GitHub updater notification patch missing from image"
	ok "image has the GitHub updater"

	for f in brcmfmac43456-sdio.bin brcmfmac43456-sdio.clm_blob; do
		[ -s "$R/lib/firmware/brcm/$f" ] || die "image misses /lib/firmware/brcm/$f"
	done
	ok "image has WiFi firmware"

	[ -x "$R/usr/libexec/rv2-wifi-nvram" ] && [ -f "$R/etc/hotplug.d/iface/90-rv2-wifi-nvram" ] || die "image misses rv2-wifi-nvram (WiFi would never come up)"
	if ls "$R"/lib/firmware/brcm/*orangepi-rv2*.txt >/dev/null 2>&1; then
		die "image contains the Orange Pi NVRAM (no redistribution licence): remove it"
	fi
	ok "image fetches the NVRAM at runtime and does not ship it"

	grep -A2 '^xunlong,orangepi-rv2)' "$R/etc/board.d/02_network" | grep -q "ucidef_set_interfaces_lan_wan 'eth1' 'eth0'" || die "image port roles are not WAN=eth0 / LAN=eth1"
	ok "image ports: WAN=eth0, LAN=eth1"

	[ -f public-key.pem ] || die "no public-key.pem in the tree"
	want="$(sha256sum < public-key.pem | cut -d' ' -f1)"
	found=0
	for k in "$R"/etc/apk/keys/*; do
		[ "$(sha256sum < "$k" | cut -d' ' -f1)" = "$want" ] && found=1
	done
	[ "$found" = 1 ] || die "image does not trust this tree's public-key.pem (package signatures would fail)"
	ok "image trusts the release signing key"

	pw="$HOME/.config/rv2/private-words"
	if [ -s "$pw" ]; then
		if grep -r -I -l -i -E -f "$pw" "$R/etc" >/dev/null 2>&1; then
			die "private words found in image /etc: $(grep -r -I -l -i -E -f "$pw" "$R/etc" | sed "s|$R||" | head -5 | tr '\n' ' ')"
		fi
		ok "no private words in image /etc"
	else
		echo "  --  no ~/.config/rv2/private-words: personal-data scan skipped" >&2
	fi

	[ -s "$R/lib/apk/db/installed" ] || die "$variant: no /lib/apk/db/installed in the image"
	sed -n 's/^P://p' "$R/lib/apk/db/installed" | sort > "$work/pkgs-$variant"
	sed -n '/^P:kernel$/{n;s/^V://p}' "$R/lib/apk/db/installed" > "$work/kernel-$variant"

	sizes="$(tr '\n' ' ' < "$work/sizes")"
	[ "$sizes" = "bootfs 128 rootfs $mib " ] || die "$variant: GPT has '$sizes', expected bootfs 128 rootfs $mib MiB"
	ok "GPT: bootfs 128 MiB, rootfs $mib MiB"

	if [ "$variant" = FULLSIZE-autoresize ]; then
		[ -x "$R/usr/libexec/rv2-resize-rootfs" ] && [ -f "$R/lib/preinit/78_rv2_resize_rootfs" ] || die "FULLSIZE image misses rv2-resize-rootfs"
		grep -q '^\. /lib/functions.sh' "$R/usr/libexec/rv2-resize-rootfs" || die "rv2-resize-rootfs does not source /lib/functions.sh (cannot find the disk)"
		ok "grows the rootfs to the whole card on boot"
	else
		[ ! -e "$R/usr/libexec/rv2-resize-rootfs" ] || die "$variant image contains rv2-resize-rootfs"
		ok "fixed layout, no resize"
	fi
}

work="$(mktemp -d "$RV2_TOP/tmp/rv2-verify.XXXXXX")"
trap 'rm -rf "$work"' EXIT
for e in $RV2_SIZES; do
	check_image "${e%%:*}"
done

# every image must hold the same packages (the default size is built with
# every package for the feeds; none of them may end up in its image)
ref="$work/pkgs-rootfs-512mb"
for e in $RV2_SIZES; do
	v="${e%%:*}"
	if [ "$v" = FULLSIZE-autoresize ]; then
		extra="$(comm -13 "$ref" "$work/pkgs-$v" | tr '\n' ' ')"
		missing="$(comm -23 "$ref" "$work/pkgs-$v" | tr '\n' ' ')"
		[ -z "$missing" ] || die "$v image misses packages: $missing"
		for x in $extra; do
			case "$x" in rv2-resize-rootfs|sfdisk|libfdisk*|libncursesw*|terminfo) ;; *) die "$v image has unexpected package $x" ;; esac
		done
	else
		cmp -s "$ref" "$work/pkgs-$v" || die "$v image packages differ from rootfs-512mb: $(diff "$ref" "$work/pkgs-$v" | grep '^[<>]' | head -5 | tr '\n' ' ')"
	fi
done
for e in $RV2_SIZES; do
	cmp -s "$work/kernel-rootfs-512mb" "$work/kernel-${e%%:*}" || die "${e%%:*} has kernel $(cat "$work/kernel-${e%%:*}"), rootfs-512mb has $(cat "$work/kernel-rootfs-512mb"): kmods would not fit every image"
done
grep -q -F "kernel-$(cat "$work/kernel-rootfs-512mb")" <(ls "$RV2_BIN/packages") || die "feed kernel package does not match the images' kernel $(cat "$work/kernel-rootfs-512mb")"
ok "same kernel in every image and in the feed: $(cat "$work/kernel-rootfs-512mb")"
ok "all images hold the same $(wc -l < "$ref") packages (FULLSIZE: + rv2-resize-rootfs, sfdisk and its libraries)"

# 5. release notes
grep -q -F "$version" RELEASE_NOTES.md || die "RELEASE_NOTES.md does not mention $version"
ok "RELEASE_NOTES.md mentions $version"

echo "All checks passed for $version"

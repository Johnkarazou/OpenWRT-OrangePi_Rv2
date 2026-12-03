#!/bin/bash
# desc: release VERSION in the safe order: verify build -> publish packages -> confirm packages are downloadable -> tag -> GitHub release with images
#
# Usage: rv2/release.sh [--latest] [--dry-run]
# --dry-run: run every check and stage the packages commit locally, but push
#            nothing, create no tag and no release.
# Default creates a GitHub *pre-release*, so it never becomes "latest" for
# images whose updater still asks for /releases/latest (the 25.12 v1.x line).
# Pass --latest only once the v1.x line is retired.
# Needs: a finished build (rv2/build.sh), gh logged in, clean committed tree
# already pushed to origin.

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

latest=0; dry=0
for a in "$@"; do
	case "$a" in
	--latest) latest=1 ;;
	--dry-run) dry=1 ;;
	*) die "unknown option $a" ;;
	esac
done
run() { if [ "$dry" = 1 ]; then echo "  DRY $*"; else "$@"; fi; }
version="$(rv2_version)"
# never pop a GUI password prompt (ksshaskpass); GitHub auth goes through gh
export GIT_ASKPASS= SSH_ASKPASS=
branch="$(git branch --show-current)"

echo "== 1/6 preflight ($version)"
command -v gh >/dev/null || die "gh not installed"
gh auth status >/dev/null 2>&1 || die "gh not logged in"
[ -z "$(git status --porcelain --untracked-files=no)" ] || die "uncommitted changes: commit first"
git fetch -q origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2>/dev/null || [ "$dry" = 1 ] || die "origin/$branch does not exist: push the branch first"
if ! git rev-parse -q --verify "origin/$branch" >/dev/null || [ "$(git rev-parse HEAD)" != "$(git rev-parse "origin/$branch")" ]; then
	[ "$dry" = 1 ] && echo "  DRY (would stop here: HEAD is not pushed to origin/$branch)" || die "HEAD is not pushed to origin/$branch"
fi
! git rev-parse -q --verify "refs/tags/$version" >/dev/null || die "tag $version already exists locally: bump VERSION"
! git ls-remote --exit-code --tags origin "refs/tags/$version" >/dev/null 2>&1 || die "tag $version already exists on GitHub: bump VERSION"
ok "tree clean, pushed, tag $version is free"

echo "== 2/6 verify build"
"$RV2_TOP/rv2/verify.sh"

echo "== 3/6 publish packages"
if [ "$dry" = 1 ]; then "$RV2_TOP/rv2/publish-packages.sh" --dry-run; else "$RV2_TOP/rv2/publish-packages.sh"; fi

echo "== 4/6 confirm packages are downloadable"
for f in "packages/${RV2_ARCH}/base/packages.adb" "targets/${RV2_TARGET}/packages/packages.adb"; do
	u="${RV2_REPO_BASE}/${version}/$f"
	if [ "$dry" = 1 ]; then echo "  DRY would wait for $u"; continue; fi
	for i in $(seq 1 30); do
		curl -fsI "$u" >/dev/null 2>&1 && break
		[ "$i" = 30 ] && die "not reachable after 5 min: $u (release NOT created)"
		sleep 10
	done
	ok "$u"
done

echo "== 5/6 tag"
run git tag -a "$version" -m "Orange Pi RV2 OpenWrt $version (mainline)"
run git push -q origin "refs/tags/$version"
[ "$dry" = 1 ] || ok "tag $version pushed"

echo "== 6/6 GitHub release"
assets=()
rev="$(rv2_build_rev)"
while IFS= read -r f; do assets+=("$RV2_BIN/$f"); done < <(cd "$RV2_BIN" && ls openwrt-"$version"-"$rev"-*.img.gz openwrt-"$version"-"$rev"-*.itb 2>/dev/null)
n_sizes="$(echo $RV2_SIZES | wc -w)"
[ "${#assets[@]}" -eq $((n_sizes + 3)) ] || die "expected $((n_sizes + 3)) images ($n_sizes sdcard sizes + emmc, other, initramfs) for $rev, found ${#assets[@]}"
grep -F -e "openwrt-$version-$rev-" "$RV2_BIN/sha256sums" > "$RV2_TOP/tmp/sha256sums"
[ "$(wc -l < "$RV2_TOP/tmp/sha256sums")" -ge $((n_sizes + 3)) ] || die "sha256sums does not list the images"
flag=--prerelease; [ "$latest" = 1 ] && flag=--latest
if [ "$dry" = 1 ]; then
	echo "  DRY gh release create $version $flag with:"; printf '        %s\n' "${assets[@]##*/}" sha256sums
	echo "DRY RUN complete: nothing was pushed, tagged or released."
	exit 0
fi
gh release create "$version" -R "$RV2_GH_REPO" $flag --verify-tag \
	--title "OpenWrt $version for Orange Pi RV2 (mainline kernel)" \
	--notes-file RELEASE_NOTES.md "${assets[@]}" "$RV2_TOP/tmp/sha256sums"
n="$(gh release view "$version" -R "$RV2_GH_REPO" --json assets -q '.assets | length')"
[ "$n" = "$(( ${#assets[@]} + 1 ))" ] || die "release has $n assets, expected $(( ${#assets[@]} + 1 ))"
ok "release $version published with $n assets"

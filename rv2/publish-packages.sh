#!/bin/bash
# desc: publish the built, signed APK feeds to the GitLab packages project (RV2_PKG_GIT, branch RV2_PKG_BRANCH) under <VERSION>/ (other versions are kept)
#
# Usage: rv2/publish-packages.sh [--dry-run]
# Layout (matches CONFIG_VERSION_REPO=${RV2_REPO_BASE}/%v):
#   <version>/packages/riscv64_generic/{base,luci,packages}/...
#   <version>/targets/spacemit/k1/packages/...
# v1.x (25.12 tree) stays on the GitHub repo's 'packages' branch.

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

dry=0; [ "${1:-}" = "--dry-run" ] && dry=1
version="$(rv2_version)"
url="$RV2_PKG_GIT"; branch="$RV2_PKG_BRANCH"

[ -s "bin/packages/${RV2_ARCH}/base/packages.adb" ] || die "no built indexes under bin/: build first"
[ "$(rv2_config_value CONFIG_VERSION_NUMBER)" = "$version" ] || die "bin/ was not built for $version"
rev="$(head -1 "$RV2_BIN/version.buildinfo")"

tmp="$(mktemp -d "$RV2_TOP/tmp/rv2-pub.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

git ls-remote --exit-code --heads "$url" "$branch" >/dev/null 2>&1 || die "no branch $branch on $url"
git clone -q --depth 1 -b "$branch" "$url" "$tmp/repo"

dst="$tmp/repo/$version"
rm -rf "$dst"
mkdir -p "$dst/packages/${RV2_ARCH}" "$dst/targets/${RV2_TARGET}"
cp -a "bin/packages/${RV2_ARCH}/." "$dst/packages/${RV2_ARCH}/"
cp -a "$RV2_BIN/packages" "$dst/targets/${RV2_TARGET}/"

cd "$tmp/repo"
git add -A
if git diff --cached --quiet; then
	ok "packages/$version already up to date"
	exit 0
fi
git -c user.name="$(git -C "$RV2_TOP" config user.name)" \
    -c user.email="$(git -C "$RV2_TOP" config user.email)" \
    commit -q -m "packages: $version ($rev, ${RV2_TARGET})"
if [ "$dry" = 1 ]; then
	echo "  DRY would push to $url $branch:"; git show --stat --format="        %s" HEAD | tail -3
	echo "  DRY version folders on branch: $(ls -d v* 2>/dev/null | tr '\n' ' ')"
	exit 0
fi
git push -q origin "$branch"
ok "published $version ($rev) to $url $branch"

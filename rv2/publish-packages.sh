#!/bin/bash
# desc: publish the built, signed APK feeds to the repo's 'packages' branch under <VERSION>/ (other versions are kept)
#
# Usage: rv2/publish-packages.sh [remote] [--dry-run]
# Layout on the packages branch (matches CONFIG_VERSION_REPO=.../packages/%v):
#   <version>/packages/riscv64_generic/{base,luci,packages}/...
#   <version>/targets/spacemit/k1/packages/...
# The 25.12 tree publishes v1.x the same way, so both lines coexist.

source "$(dirname "$0")/lib.sh"
cd "$RV2_TOP"

remote="${1:-origin}"; dry=0; [ "${2:-}" = "--dry-run" ] && dry=1
version="$(rv2_version)"
url="$(git remote get-url "$remote")"

[ -s "bin/packages/${RV2_ARCH}/base/packages.adb" ] || die "no built indexes under bin/: build first"
[ "$(rv2_config_value CONFIG_VERSION_NUMBER)" = "$version" ] || die "bin/ was not built for $version"
rev="$(head -1 "$RV2_BIN/version.buildinfo")"

tmp="$(mktemp -d "$RV2_TOP/tmp/rv2-pub.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

if git ls-remote --exit-code --heads "$url" packages >/dev/null 2>&1; then
	git clone -q --depth 1 -b packages "$url" "$tmp/repo"
else
	git init -q -b packages "$tmp/repo"
	git -C "$tmp/repo" remote add origin "$url"
fi

dst="$tmp/repo/$version"
rm -rf "$dst"
mkdir -p "$dst/packages/${RV2_ARCH}" "$dst/targets/${RV2_TARGET}"
cp -a "bin/packages/${RV2_ARCH}/." "$dst/packages/${RV2_ARCH}/"
cp -a "$RV2_BIN/packages" "$dst/targets/${RV2_TARGET}/"
touch "$tmp/repo/.nojekyll"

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
	echo "  DRY would push packages branch commit:"; git show --stat --format="        %s" HEAD | tail -3
	echo "  DRY version folders on branch: $(ls -d v* 2>/dev/null | tr '\n' ' ')"
	exit 0
fi
git push -q origin packages
ok "published packages/$version ($rev)"

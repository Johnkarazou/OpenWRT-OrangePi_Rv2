# shellcheck shell=bash
# desc: shared helpers for the rv2/ build+release scripts (sourced, not run)
#
# Single source of truth for the firmware version: the VERSION file in the
# repo root. Everything else (image version, package-repo path, git tag,
# release title) is derived from it here.

set -euo pipefail

RV2_TOP="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RV2_GH_REPO="Johnkarazou/OpenWRT-OrangePi_Rv2"
RV2_REPO_BASE="https://raw.githubusercontent.com/${RV2_GH_REPO}/packages"
RV2_TARGET="spacemit/k1"
RV2_ARCH="riscv64_generic"
RV2_BIN="${RV2_TOP}/bin/targets/${RV2_TARGET}"

die() { echo "ERROR: $*" >&2; exit 1; }
ok()  { echo "  ok  $*"; }

rv2_version() {
	local v
	[ -f "${RV2_TOP}/VERSION" ] || die "missing VERSION file"
	v="$(tr -d ' \t\r\n' < "${RV2_TOP}/VERSION")"
	[[ "$v" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "VERSION '$v' is not vMAJOR.MINOR.PATCH"
	echo "$v"
}

rv2_defconfig() {
	case "${1:-}" in
	default)  echo "${RV2_TOP}/orangepi_rv2_defconfig" ;;
	advanced) echo "${RV2_TOP}/orangepi_rv2_advanced_defconfig" ;;
	*) die "profile must be 'default' or 'advanced'" ;;
	esac
}

# Version lines appended to the defconfig. Never put these in the
# defconfig files themselves (that is how two copies drift apart).
rv2_version_config() {
	local v; v="$(rv2_version)"
	cat <<EOF
CONFIG_VERSIONOPT=y
CONFIG_VERSION_NUMBER="${v}"
CONFIG_VERSION_REPO="${RV2_REPO_BASE}/%v"
CONFIG_VERSION_HOME_URL="https://github.com/${RV2_GH_REPO}"
CONFIG_VERSION_SUPPORT_URL="https://github.com/${RV2_GH_REPO}/issues"
EOF
}

rv2_config_value() { # $1 = CONFIG_ name, prints its value without quotes
	sed -n "s/^$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}$/\1/p" "${RV2_TOP}/.config" | tail -1
}

rv2_build_rev() { # revision string of the current build, as used in image names
	head -1 "${RV2_BIN}/version.buildinfo"
}

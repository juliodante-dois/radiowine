#!/usr/bin/env bash
# Install a prebuilt radiowine release. Per-user by default; --system installs for all users.
set -euo pipefail

REPO=juliodante-dois/radiowine
MODE=user
VERSION=latest
TARBALL=
UNINSTALL=

usage() {
    cat <<USAGE
Usage: install.sh [options]

Install a prebuilt radiowine from GitHub releases (sha256 verified).

  --system          Install to /opt/radiowine (needs root; uses sudo when not root)
  --version TAG     Release tag, e.g. v1-wine-11.23 (default: latest)
  --tarball FILE    Install a local tarball; FILE.sha256 must sit next to it
  --uninstall NAME  Remove NAME (e.g. wine-11.23-r1) and 'current' if it points there
  -h, --help        Show this help

User install:   \$XDG_DATA_HOME/radiowine/<name>, radiostrap finds it automatically.
System install: /opt/radiowine/<name>, radiostrap falls back to it.
USAGE
}

die() { echo "radiowine-install: $*" >&2; exit 1; }

while (($#)); do
    case $1 in
        --system) MODE=system ;;
        --version) VERSION=${2:?--version needs a value}; shift ;;
        --tarball) TARBALL=${2:?--tarball needs a value}; shift ;;
        --uninstall) UNINSTALL=${2:?--uninstall needs a value}; shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

if [[ $MODE == system ]]; then
    DATA=/opt/radiowine
    SUDO=
    ((EUID == 0)) || { command -v sudo >/dev/null || die "need root or sudo for --system"; SUDO=sudo; }
else
    DATA=${XDG_DATA_HOME:-$HOME/.local/share}/radiowine
    SUDO=
fi

if [[ -n $UNINSTALL ]]; then
    [[ $UNINSTALL != */* && $UNINSTALL != . && $UNINSTALL != .. && -n $UNINSTALL ]] || die "invalid name: $UNINSTALL"
    [[ -d $DATA/$UNINSTALL ]] || die "not installed: $DATA/$UNINSTALL"
    if [[ -L $DATA/current && $(readlink "$DATA/current") == "$DATA/$UNINSTALL" ]]; then
        $SUDO rm -f "$DATA/current"
    fi
    $SUDO rm -rf "${DATA:?}/$UNINSTALL"
    echo "removed $DATA/$UNINSTALL"
    exit 0
fi

[[ $(uname -m) == x86_64 ]] || die "only x86_64 builds are published"
for tool in tar sha256sum; do command -v "$tool" >/dev/null || die "missing: $tool"; done

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [[ -z $TARBALL ]]; then
    command -v curl >/dev/null || die "missing: curl"
    if [[ $VERSION == latest ]]; then
        base=https://github.com/$REPO/releases/latest/download
    else
        base=https://github.com/$REPO/releases/download/$VERSION
    fi
    asset=radiowine-x86_64.tar.gz
    curl -fL --proto '=https' --tlsv1.2 -o "$TMP/$asset" "$base/$asset"
    curl -fL --proto '=https' --tlsv1.2 -o "$TMP/$asset.sha256" "$base/$asset.sha256"
    TARBALL=$TMP/$asset
fi
[[ -f $TARBALL && -f $TARBALL.sha256 ]] || die "need $TARBALL and $TARBALL.sha256"

expected=$(cut -d' ' -f1 <"$TARBALL.sha256")
actual=$(sha256sum "$TARBALL" | cut -d' ' -f1)
[[ $expected == "$actual" ]] || die "sha256 mismatch for $TARBALL"

name=$(tar -tzf "$TARBALL" | head -1 | cut -d/ -f1)
[[ $name =~ ^wine-[0-9A-Za-z.]+-r[0-9]+$ ]] || die "unexpected tarball layout: $name"
tar -tzf "$TARBALL" | grep -q -E '(^/|\.\./)' && die "unsafe paths in tarball"
[[ -z $(tar -tzf "$TARBALL" | grep -v "^$name/" || true) ]] || die "tarball has entries outside $name/"

$SUDO mkdir -p "$DATA"
$SUDO rm -rf "${DATA:?}/$name"
$SUDO tar -xzf "$TARBALL" -C "$DATA"
$SUDO ln -sfn "$DATA/$name" "$DATA/current"
echo "installed $DATA/$name ($DATA/current)"

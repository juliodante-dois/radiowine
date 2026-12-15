#!/usr/bin/env bash
# Build a patched Wine (portal file dialogs + owned-window move fix) into ~/.local/share/radiowine.
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=VERSION
. "$HERE/VERSION"

REF=$WINE_REF
JOBS=$(nproc)
KEEP=0
UNINSTALL=
WORK=${XDG_CACHE_HOME:-$HOME/.cache}/radiowine
DATA=${XDG_DATA_HOME:-$HOME/.local/share}/radiowine
WINE_GIT=https://gitlab.winehq.org/wine/wine.git

usage() {
    cat <<EOF
Usage: ./build.sh [options]

Build Wine $WINE_REF with radiowine's patches and install it to
$DATA/<ref>-r$RADIOWINE_REV, pointing $DATA/current at it.

Options:
  --ref TAG          Wine tag to build (default: $WINE_REF)
  --jobs N           Parallel make jobs (default: $(nproc))
  --keep             Keep the build directory afterwards
  --uninstall NAME   Remove $DATA/NAME (and 'current' if it points there)
  -h, --help         Show this help
EOF
}

die() { echo "radiowine: $*" >&2; exit 1; }

parse_args() {
    while (($#)); do
        case $1 in
            --ref) REF=${2:?--ref needs a value}; shift ;;
            --jobs) JOBS=${2:?--jobs needs a value}; shift ;;
            --keep) KEEP=1 ;;
            --uninstall) UNINSTALL=${2:?--uninstall needs a value}; shift ;;
            -h|--help) usage; exit 0 ;;
            *) usage >&2; exit 2 ;;
        esac
        shift
    done
}

uninstall() {
    local name=$1 target=$DATA/$1
    [[ $name != */* && $name != . && $name != .. && -n $name ]] || die "invalid name: $name"
    [[ -d $target ]] || die "not installed: $target"
    if [[ -L $DATA/current && $(readlink "$DATA/current") == "$target" ]]; then
        rm -f "$DATA/current"
    fi
    rm -rf "$target"
    echo "removed $target"
}

preflight() {
    local missing=() tool
    for tool in git make gcc flex bison pkg-config x86_64-w64-mingw32-gcc i686-w64-mingw32-gcc; do
        command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
    done
    if ((${#missing[@]})); then
        echo "missing: ${missing[*]}" >&2
        die "install them: sudo pacman -S --needed base-devel git mingw-w64-gcc"
    fi
    pkg-config --exists dbus-1 || echo "radiowine: warning: dbus-1 headers missing; native dialogs need them" >&2
}

fetch_source() {
    local src=$WORK/src-$REF
    mkdir -p "$WORK"
    if [[ -d $src/.git ]]; then
        git -C "$src" checkout -- .
        git -C "$src" clean -fdq
    else
        git clone --depth 1 --branch "$REF" "$WINE_GIT" "$src"
    fi
}

apply_patches() {
    local p
    for p in "$HERE"/patches/*.patch; do
        echo "applying $(basename "$p")"
        patch -d "$WORK/src-$REF" -p1 --forward --fuzz=0 -s <"$p" || die "patch failed: $(basename "$p")"
    done
}

build() {
    local build=$WORK/build-$REF
    local -a cc=()
    if command -v ccache >/dev/null 2>&1; then
        cc=(CC="ccache gcc" CROSSCC="ccache x86_64-w64-mingw32-gcc")
    fi
    mkdir -p "$build"
    (
        cd "$build"
        "../src-$REF/configure" --prefix="$DEST" --enable-archs=i386,x86_64 --disable-tests "${cc[@]}"
        make -j"$JOBS"
        make install
    )
}

finish() {
    mkdir -p "$DEST/share/radiowine"
    echo "$REF-r$RADIOWINE_REV patches:$(ls "$HERE/patches" | tr '\n' ' ')" >"$DEST/share/radiowine/build-info"
    ln -sfn "$DEST" "$DATA/current"
    ((KEEP)) || rm -rf "$WORK/build-$REF"
    echo "installed $DEST ($DATA/current)"
}

main() {
    parse_args "$@"
    if [[ -n $UNINSTALL ]]; then
        uninstall "$UNINSTALL"
        return
    fi
    DEST=$DATA/$REF-r$RADIOWINE_REV
    preflight
    fetch_source
    apply_patches
    build
    finish
}

main "$@"

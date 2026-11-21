#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="$ROOT/build/Build/Products/Release/Ice.app"
TARGET="/Applications/Ice.app"
BACKUP=""
STAGING=""
INSTALLED=false

if [[ $# -ne 0 ]]; then
    printf 'Usage: %s\n' "$0" >&2
    exit 2
fi
if [[ ! -d "$SOURCE" ]]; then
    printf 'Build the application first: %s\n' "$SOURCE" >&2
    exit 1
fi
if [[ -L "$TARGET" || ( -e "$TARGET" && ! -d "$TARGET" ) ]]; then
    printf 'Refusing to replace an unexpected installation: %s\n' "$TARGET" >&2
    exit 1
fi
if [[ ! -w /Applications ]]; then
    printf 'No write access to /Applications; install manually or adjust access.\n' >&2
    exit 1
fi

cleanup() {
    local status=$?
    trap - EXIT
    if [[ "$INSTALLED" == false && -n "$BACKUP" && -d "$BACKUP/Ice.app" && ! -e "$TARGET" ]]; then
        if ! mv "$BACKUP/Ice.app" "$TARGET"; then
            printf 'Restore the previous app manually from: %s/Ice.app\n' "$BACKUP" >&2
        fi
    fi
    if [[ -n "$STAGING" && "$STAGING" == /Applications/.ice-install.* ]]; then
        rm -rf "$STAGING"
    fi
    exit "$status"
}
trap cleanup EXIT

codesign --verify --deep --strict "$SOURCE"
STAGING="$(mktemp -d /Applications/.ice-install.XXXXXX)"
ditto "$SOURCE" "$STAGING/Ice.app"
codesign --verify --deep --strict "$STAGING/Ice.app"

is_running() {
    pgrep -f '^/Applications/Ice\.app/Contents/MacOS/Ice([[:space:]]|$)' >/dev/null
}
if is_running; then
    osascript -e 'tell application "/Applications/Ice.app" to quit'
    for ((attempt = 0; attempt < 100; attempt++)); do
        if ! is_running; then break; fi
        sleep 0.1
    done
    if is_running; then
        printf 'Ice is still running; quit it before installing.\n' >&2
        exit 1
    fi
fi

if [[ -d "$TARGET" ]]; then
    mkdir -p "$ROOT/build/install-backups"
    BACKUP="$(mktemp -d "$ROOT/build/install-backups/$(date +%Y%m%d-%H%M%S).XXXXXX")"
    mv "$TARGET" "$BACKUP/Ice.app"
fi
mv "$STAGING/Ice.app" "$TARGET"
INSTALLED=true
codesign --verify --deep --strict "$TARGET"
printf '\nInstalled application: %s\n' "$TARGET"
if [[ -n "$BACKUP" ]]; then
    printf 'Previous application: %s/Ice.app\n' "$BACKUP"
fi

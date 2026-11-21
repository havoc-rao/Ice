#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$ROOT/LocalSigning.xcconfig"
APP="$ROOT/build/Build/Products/Release/Ice.app"
INSTALL=true

case "${1:-}" in
    "") ;;
    --build-only) INSTALL=false ;;
    *) printf 'Usage: %s [--build-only]\n' "$0" >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    printf 'Usage: %s [--build-only]\n' "$0" >&2
    exit 2
fi

if [[ ! -f "$CONFIG" ]]; then
    printf 'Missing local signing configuration: %s\n' "$CONFIG" >&2
    exit 1
fi

xcodebuild \
    -project "$ROOT/Ice.xcodeproj" \
    -scheme Ice \
    -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath "$ROOT/build" \
    -xcconfig "$CONFIG" \
    build

codesign --verify --deep --strict "$APP"
printf '\nBuilt signed application: %s\n' "$APP"

if [[ "$INSTALL" == true ]]; then
    bash "$ROOT/scripts/install-local.sh"
fi

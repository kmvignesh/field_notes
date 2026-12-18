#!/usr/bin/env bash
# Host library for `flutter test`; mobile apps bundle it through the plugin.
# Keep this version aligned with objectbox and objectbox_flutter_libs.
set -euo pipefail
cd "$(dirname "$0")/.."
version=5.3.2
case "$(uname -s)" in
  Darwin) platform=macos-universal; extension=zip; library=libobjectbox.dylib ;;
  Linux)
    case "$(uname -m)" in
      x86_64) architecture=x64 ;;
      aarch64|arm64) architecture=aarch64 ;;
      *) echo 'Use ObjectBox’s official installer for this Linux architecture.' >&2; exit 1 ;;
    esac
    platform="linux-$architecture"; extension=tar.gz; library=libobjectbox.so ;;
  MINGW*|MSYS*|CYGWIN*) platform=windows-x64; extension=zip; library=objectbox.dll ;;
  *) echo 'Unsupported host. See https://docs.objectbox.io/getting-started' >&2; exit 1 ;;
esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl --fail --location --retry 2 --connect-timeout 15 --max-time 180 \
  "https://github.com/objectbox/objectbox-c/releases/download/v${version}/objectbox-${platform}.${extension}" \
  --output "$work/archive.$extension"
if [ "$extension" = zip ]; then
  unzip -q "$work/archive.$extension" -d "$work/unpacked"
else
  mkdir -p "$work/unpacked"
  tar -xzf "$work/archive.$extension" -C "$work/unpacked"
fi
mkdir -p lib
cp "$work/unpacked/lib/$library" "lib/$library"
echo "Installed ObjectBox $version locally at lib/$library (no system changes)."

#!/usr/bin/env bash
# Build the OfficeAPI MCP Bundle (.mcpb) for one platform from a release archive.
#
#   build-mcpb.sh --platform darwin-arm64 --version 2612.1.0 \
#                 --archive officeapi-macos-aarch64.tar.gz --fonts officeapi-fonts-v1.zip \
#                 [--manifest manifest.json] [--icon icon.png] [--out dist/]
#
# Output: <out>/officeapi-mcp-<platform>.mcpb and <out>/officeapi-mcp-<platform>.mcpb.sha256
# ("<sha256>  <file name>", the format of `shasum -a 256` / `sha256sum`).
#
# Platforms: darwin-arm64 darwin-x64 linux-x64 linux-arm64 windows-x64 windows-arm64
# Archive:   .tar.gz/.tgz or .zip containing the officeapi binary (bin/officeapi, or
#            bin/officeapi.exe for Windows; anywhere in the archive if there is exactly one).
# Fonts:     officeapi-fonts-v1.zip (release officeapi-fonts-v1), the officeapi-fonts-v1
#            directory, or a directory that contains it.
#
# The bundle layout is fixed because the binary finds its fonts at <exe dir>/../fonts:
#   manifest.json  icon.png  bin/officeapi[.exe]  fonts/officeapi-fonts-v1/...
#
# Requirements: bash, tar, unzip (for .zip), node, shasum or sha256sum, and the mcpb packer:
# MCPB_BIN=<path to an installed mcpb>, or npx (runs @anthropic-ai/mcpb, pinned by MCPB_VERSION). Run it on Linux or macOS: `mcpb pack` only
# stores Unix permissions when it runs on a Unix host, and the darwin/linux bundles
# need the executable bit on the binary. Windows bundles can be built on Linux too.
#
# The binary is copied byte for byte (a signed and notarized macOS binary stays valid).
# Each pack writes a new zip timestamp, so the sha256 changes on every run: publish the
# sha256 of the exact file you upload.
set -euo pipefail

MCPB_VERSION=${MCPB_VERSION:-2.1.2}
FONTS_NAME=officeapi-fonts-v1   # the binary looks for <exe dir>/../fonts/$FONTS_NAME
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

platform="" version="" archive="" fonts="" out="."
manifest="$HERE/manifest.json"
icon="$HERE/icon.png"

die() { echo "build-mcpb: $*" >&2; exit 1; }
usage() { sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --platform) platform=${2:-}; shift 2 ;;
    --version)  version=${2:-}; shift 2 ;;
    --archive)  archive=${2:-}; shift 2 ;;
    --fonts)    fonts=${2:-}; shift 2 ;;
    --manifest) manifest=${2:-}; shift 2 ;;
    --icon)     icon=${2:-}; shift 2 ;;
    --out)      out=${2:-}; shift 2 ;;
    -h|--help)  usage 0 ;;
    *) echo "build-mcpb: unknown argument: $1" >&2; usage 2 ;;
  esac
done

[ -n "$platform" ] && [ -n "$version" ] && [ -n "$archive" ] && [ -n "$fonts" ] || usage 2

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*|Windows_NT) die "run on Linux or macOS: mcpb pack drops the executable bit on Windows" ;;
esac

case "$platform" in
  darwin-arm64|darwin-x64)   os=darwin exe=officeapi ;;
  linux-x64|linux-arm64)     os=linux  exe=officeapi ;;
  windows-x64|windows-arm64) os=win32  exe=officeapi.exe ;;
  *) die "unknown platform '$platform' (darwin-arm64 darwin-x64 linux-x64 linux-arm64 windows-x64 windows-arm64)" ;;
esac

# MCPB requires a semver version; the release numbers (e.g. 2612.1.0) already are.
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.+-]+)?$ ]] || die "version '$version' is not semver"
[ -f "$archive" ]  || die "archive not found: $archive"
[ -f "$manifest" ] || die "manifest template not found: $manifest"
[ -f "$icon" ]     || die "icon not found: $icon"
command -v node >/dev/null || die "node is required"
[ -n "${MCPB_BIN:-}" ] || command -v npx >/dev/null || die "npx is required (or set MCPB_BIN)"
if command -v sha256sum >/dev/null; then sha256() { sha256sum "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null; then sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }
else die "sha256sum or shasum is required"; fi

archive=$(cd "$(dirname "$archive")" && pwd)/$(basename "$archive")
mkdir -p "$out"; out=$(cd "$out" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/officeapi-mcpb.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/x" "$work/f" "$work/stage/bin" "$work/stage/fonts"

# 0. Find the font pack (a .zip is unpacked first).
case "$fonts" in
  *.zip) [ -f "$fonts" ] || die "fonts not found: $fonts"
         command -v unzip >/dev/null || die "unzip is required for a fonts .zip"
         unzip -q "$fonts" -d "$work/f"; fonts=$work/f ;;
esac
if [ -f "$fonts/manifest.json" ] && [ "$(basename "$fonts")" = "$FONTS_NAME" ]; then
  fontdir=$fonts
elif [ -f "$fonts/$FONTS_NAME/manifest.json" ]; then
  fontdir=$fonts/$FONTS_NAME
else
  die "fonts: expected a $FONTS_NAME directory (with manifest.json) at or under $fonts"
fi

# 1. Unpack the release archive and find the binary.
case "$archive" in
  *.tar.gz|*.tgz) tar -xzf "$archive" -C "$work/x" ;;
  *.zip) command -v unzip >/dev/null || die "unzip is required for .zip archives"
         unzip -q "$archive" -d "$work/x" ;;
  *) die "archive must be .tar.gz, .tgz or .zip: $archive" ;;
esac
if [ -f "$work/x/bin/$exe" ]; then
  bin=$work/x/bin/$exe
else
  found=$(find "$work/x" -type f -name "$exe")
  [ -n "$found" ] || die "no $exe in $archive"
  [ "$(printf '%s\n' "$found" | wc -l | tr -d ' ')" = 1 ] || die "more than one $exe in $archive"
  bin=$found
fi

# 2. Stage the bundle. cp -p keeps the bytes and mode; nothing else touches the binary.
cp -p "$bin" "$work/stage/bin/$exe"
[ "$os" = win32 ] || chmod 755 "$work/stage/bin/$exe"
cp -R "$fontdir" "$work/stage/fonts/$FONTS_NAME"
cp "$icon" "$work/stage/icon.png"

# 3. Per-platform manifest: version, platform, entry point.
node - "$manifest" "$work/stage/manifest.json" "$version" "$os" "$platform" "$exe" <<'EOF'
const fs = require("fs");
const [src, dst, version, os, platform, exe] = process.argv.slice(2);
const m = JSON.parse(fs.readFileSync(src, "utf8"));
m.version = version;
m.compatibility = { ...(m.compatibility || {}), platforms: [os] };
m.server.entry_point = `bin/${exe}`;
m.server.mcp_config.command = `\${__dirname}/bin/${exe}`;
if (os === "darwin") {
  // Claude Desktop for macOS may unpack every file as 0600 (modelcontextprotocol/mcpb#294),
  // so restore the executable bit before starting the binary.
  const c = m.server.mcp_config;
  c.args = ["-c", 'chmod u+x "$0" && exec "$0" "$@"', c.command, ...c.args];
  c.command = "/bin/sh";
}
m._meta = { ...(m._meta || {}), "ai.officeapi": { platform } };
fs.writeFileSync(dst, JSON.stringify(m, null, 2) + "\n");
EOF

# 4. Validate and pack.
mcpb() {
  if [ -n "${MCPB_BIN:-}" ]; then "$MCPB_BIN" "$@"; else npx -y "@anthropic-ai/mcpb@$MCPB_VERSION" "$@"; fi
}
mcpb validate "$work/stage/manifest.json"
name=officeapi-mcp-$platform.mcpb
rm -f "$out/$name" "$out/$name.sha256"
mcpb pack "$work/stage" "$out/$name"

# 5. Check the packed bundle: binary present (and executable outside Windows), fonts present.
command -v unzip >/dev/null && {
  listing=$(unzip -Z "$out/$name")
  line=$(printf '%s\n' "$listing" | awk -v f="bin/$exe" '$NF == f')
  [ -n "$line" ] || die "bin/$exe missing from $name"
  # mcpb stores only the permission bits, so zipinfo shows the file type as "?".
  [ "$os" = win32 ] || case "$line" in ?rwx*) ;; *) die "bin/$exe is not executable in $name: $line" ;; esac
  grep -q " fonts/$FONTS_NAME/manifest.json\$" <<< "$listing" || die "fonts missing from $name"
}

hash=$(sha256 "$out/$name")
printf '%s  %s\n' "$hash" "$name" > "$out/$name.sha256"
size=$(wc -c < "$out/$name" | tr -d ' ')
echo "OK $out/$name"
echo "size $size bytes"
echo "sha256 $hash"

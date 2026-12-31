#!/usr/bin/env bash
# Attach the .mcpb bundles (darwin-arm64, darwin-x64, windows-x64) to a GitHub release of
# officesdk/OfficeAPI, then publish it to the MCP Registry (ai.officeapi/officeapi). The registry
# has no field for the CPU architecture, so it lists only the darwin-arm64 bundle.
#
#   TAG=v2612.1.2 sync-registry.sh <step>
#
# Steps, in order (mcp-registry.yml runs the same ones):
#   check        TAG is a CLI release (vX.Y.Z), not a draft or prerelease, and GitHub's Latest
#   wait         wait until the three archives and SHA256SUMS are uploaded (WAIT_MINUTES, default 30)
#   tools        install mcpb (package-lock.json)
#   bundle       for each platform, reuse the release's .mcpb or build it, then test it; all three
#                must pass. The Windows program is only compared here: run windows_test.py on Windows
#   upload       attach the missing .mcpb files (never overwrites), then check what users download.
#                Needs WINDOWS_TESTED_SHA256, printed by windows_test.py
#   publisher    install mcp-publisher (pinned, checksum verified)
#   server-json  write server.json for this version and validate it
#   publish      log in and publish; skipped if the registry already has this version
#   confirm      check that the registry's latest version is this one, with the same sha256
#
# Every step can be run again. DRY_RUN=1 makes upload and publish print their commands only
# (confirm then reports what the registry has, without failing).
#
# `bundle` needs an Apple silicon Mac with Rosetta; the steps after it also run on Linux x64.
# Tools: gh (GH_TOKEN), node + npm, python3, jq, curl, shasum. `publish` reads the Ed25519 key (hex)
# from MCP_PRIVATE_KEY, or from the file named by MCP_PRIVATE_KEY_FILE.
# Files go to WORK (default: ./work).
set -euo pipefail

REPO=officesdk/OfficeAPI
SERVER=ai.officeapi/officeapi
DOMAIN=officeapi.ai
REGISTRY=https://registry.modelcontextprotocol.io
PLATFORMS="darwin-arm64 darwin-x64 windows-x64"
REGISTRY_PLATFORM=darwin-arm64   # the only bundle in server.json
TEAM_ID=Z35T9799TW
FONTS_TAG=officeapi-fonts-v1
FONTS_SHA256=00c94af83681c0049170bee3c1564fd1095410d639b3d506e6debb4f96fcb799
PUBLISHER_VERSION=1.8.41   # change the sha256 values below with it
PUBLISHER_SHA256_DARWIN_ARM64=5cca0ffa65b5364bc36827802a3b7917aceb22184cc0c271424b999d2afd16bc
PUBLISHER_SHA256_LINUX_AMD64=19c312e8ca959461cdcd66dd64439a0cbfba0ba0ad546faf9ab2b69d66955821

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TAG=${TAG:-}
DRY_RUN=${DRY_RUN:-0}
NOTARY_TRIES=${NOTARY_TRIES:-6}
NOTARY_WAIT=${NOTARY_WAIT:-20}   # seconds between tries
WORK=${WORK:-work}

die() { echo "sync-registry: $*" >&2; exit 1; }
sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }
verify() { [ "$(sha256 "$1")" = "$2" ] || die "sha256 mismatch: $1 (expected $2)"; }
release() { gh api "repos/$REPO/releases/tags/$TAG"; }

[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "TAG '$TAG' is not a CLI release tag (vX.Y.Z)"
VERSION=${TAG#v}
mkdir -p "$WORK/dl" "$WORK/tools" "$WORK/out"
WORK=$(cd "$WORK" && pwd)
PUBLISHER=$WORK/tools/mcp-publisher
TESTED=$WORK/out/tested.sha256   # written when all bundles pass; `shasum -c` format
DOWNLOADS=https://github.com/$REPO/releases/download/$TAG

bundle_name() { echo "officeapi-mcp-$1.mcpb"; }
archive_name() {
  case "$1" in
    darwin-arm64) echo officeapi-macos-aarch64.tar.gz ;;
    darwin-x64)   echo officeapi-macos-x86_64.tar.gz ;;
    windows-x64)  echo officeapi-windows-x86_64.zip ;;
    *) die "unknown platform '$1'" ;;
  esac
}
# The sha256 of a file listed in a checksum file; nothing if it is not listed.
listed_sha256() { awk -v f="$2" '$2 == f || $2 == "*" f { print $1 }' "$1"; }

# Prints the registry's entry for a version ("latest" works too); nothing if there is none.
registry_entry() {
  local code
  code=$(curl -sS --retry 3 --max-time 30 -o "$WORK/entry.json" -w '%{http_code}' \
    "$REGISTRY/v0.1/servers/${SERVER/\//%2F}/versions/$1") || die "cannot reach the registry"
  case "$code" in
    200) jq -c .server "$WORK/entry.json" ;;
    404) ;;
    *) die "the registry answered HTTP $code" ;;
  esac
}

# The digest GitHub computed for a platform's uploaded .mcpb; nothing if the release has none.
uploaded_sha256() {
  release | jq -r --arg n "$(bundle_name "$1")" \
    '.assets[] | select(.name == $n and .state == "uploaded") | .digest // "" | ltrimstr("sha256:")'
}

step_check() {
  local latest
  release | jq -e '(.draft or .prerelease) | not' >/dev/null || die "$TAG is a draft or prerelease"
  latest=$(gh api "repos/$REPO/releases/latest" --jq .tag_name)
  [ "$latest" = "$TAG" ] || die "GitHub's Latest is $latest, not $TAG"
  echo "OK $TAG"
}

step_wait() {
  local end names missing p f
  end=$(( $(date +%s) + ${WAIT_MINUTES:-30} * 60 ))
  while :; do
    names=$(release | jq -r '.assets[] | select(.state == "uploaded") | .name')
    missing=""
    for p in $PLATFORMS; do
      f=$(archive_name "$p")
      grep -qx "$f" <<< "$names" || missing="$missing $f"
    done
    grep -qx SHA256SUMS <<< "$names" || missing="$missing SHA256SUMS"
    [ -n "$missing" ] || { echo "OK the archives and SHA256SUMS are uploaded"; return; }
    [ "$(date +%s)" -lt "$end" ] || die "timed out waiting for$missing on $TAG"
    sleep 20
  done
}

step_tools() {
  mkdir -p "$WORK/tools/mcpb"
  cp "$HERE/mcpb-cli/package.json" "$HERE/mcpb-cli/package-lock.json" "$WORK/tools/mcpb/"
  (cd "$WORK/tools/mcpb" && npm ci --ignore-scripts --no-audit --no-fund)
}

step_publisher() {
  local tgz=$WORK/tools/mcp-publisher.tar.gz os sum
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) os=darwin_arm64 sum=$PUBLISHER_SHA256_DARWIN_ARM64 ;;
    Linux-x86_64) os=linux_amd64 sum=$PUBLISHER_SHA256_LINUX_AMD64 ;;
    *) die "no pinned mcp-publisher for $(uname -s) $(uname -m)" ;;
  esac
  curl -fsSL --retry 3 -o "$tgz" "https://github.com/modelcontextprotocol/registry/releases/download/v$PUBLISHER_VERSION/mcp-publisher_$os.tar.gz"
  verify "$tgz" "$sum"
  tar -xzf "$tgz" -C "$WORK/tools" mcp-publisher
  "$PUBLISHER" --version
}

# Gatekeeper's first online lookup can wrongly say "Unnotarized", so try a few times.
check_notarized() {
  local i out
  for (( i = 1; i <= NOTARY_TRIES; i++ )); do
    if out=$(spctl -a -t open --context context:primary-signature -vv "$1" 2>&1) &&
      grep -qx 'source=Notarized Developer ID' <<< "$out"; then
      echo "$out"; return
    fi
    echo "notarization check $i of $NOTARY_TRIES failed: $out"
    [ "$i" = "$NOTARY_TRIES" ] || sleep "$NOTARY_WAIT"
  done
  die "not notarized after $NOTARY_TRIES checks: $1"
}

# Start the unpacked bundle as an MCP host does. $1 = the platform's directory, $2 = log name.
drive() {
  HOME=$1/home python3 -I "$HERE/bundle_drive.py" "$1/x" "$1/ws" | tee "$1/$2.txt"
  grep -qx 'MANIFEST TOOLS MATCH True' "$1/$2.txt" || die "the tool list changed: update manifest.json"
  grep -qx 'EXIT 0' "$1/$2.txt" || die "the MCP server did not exit cleanly"
}

# Check `officeapi --version` output: accepts both the legacy `officeapi <VERSION>` format
# (2612.1.0 / 2612.1.2 / 2612.1.3) and `officeapi <VERSION> (build YYYY.MM.N)` (1.0.4+).
check_version_output() {
  local out=$1 ver_re re
  [ "$out" = "officeapi $VERSION" ] && return 0
  ver_re=${VERSION//./\\.}
  re="^officeapi ${ver_re} \\(build 20(2[6-9]|[3-9][0-9])\\.(0[1-9]|1[0-2])\\.[1-9][0-9]*\\)$"
  [[ "$out" != *$'\n'* && "$out" =~ $re ]]
}

# Get and test one platform's bundle.
bundle_one() {
  local p=$1 dir=$WORK/$1 name archive os=darwin exe=officeapi bin sum uploaded ver
  name=$(bundle_name "$p"); archive=$(archive_name "$p")
  case "$p" in windows-*) os=win32 exe=officeapi.exe ;; esac
  rm -rf "$dir"; mkdir -p "$dir/rel" "$dir/x" "$dir/ws" "$dir/home"

  gh release download "$TAG" -R "$REPO" -p "$archive" -D "$WORK/dl" --clobber
  sum=$(listed_sha256 "$WORK/dl/SHA256SUMS" "$archive")
  [ -n "$sum" ] || die "$archive is not listed in SHA256SUMS"
  verify "$WORK/dl/$archive" "$sum"

  uploaded=$(uploaded_sha256 "$p")
  if [ -n "$uploaded" ]; then
    echo "$TAG already has $name; using it"
    gh release download "$TAG" -R "$REPO" -p "$name" -D "$WORK/out" --clobber
    verify "$WORK/out/$name" "$uploaded"
  else
    MCPB_BIN=$WORK/tools/mcpb/node_modules/.bin/mcpb "$HERE/build-mcpb.sh" \
      --platform "$p" --version "$VERSION" --archive "$WORK/dl/$archive" \
      --fonts "$WORK/dl/$FONTS_TAG.zip" --out "$WORK/out"
  fi

  # Test the packed file: manifest, and the same program as in the release archive.
  unzip -q "$WORK/out/$name" -d "$dir/x"
  bin=$dir/x/bin/$exe
  jq -e --arg v "$VERSION" --arg p "$p" --arg os "$os" --arg exe "bin/$exe" \
    '.version == $v and .compatibility.platforms == [$os] and .server.entry_point == $exe
     and ([.server.mcp_config.command, .server.mcp_config.args[]] | index("${__dirname}/" + $exe) != null)
     and ._meta["ai.officeapi"].platform == $p' "$dir/x/manifest.json" >/dev/null ||
    die "$name: wrong version, platform or program name in manifest.json"
  tar -xf "$WORK/dl/$archive" -C "$dir/rel"   # macOS tar also reads .zip
  cmp "$(find "$dir/rel" -type f -name "$exe")" "$bin" || die "$name: the program is not the released one"

  if [ "$os" = darwin ]; then
    ver=$(HOME=$dir/home "$bin" --version)
    check_version_output "$ver" || die "the bundled program is not $VERSION (got '$ver')"
    codesign --verify --deep --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$TEAM_ID\"" "$bin"
    check_notarized "$bin"
    drive "$dir" drive
    # Claude Desktop may unpack every file as 0600 (modelcontextprotocol/mcpb#294).
    find "$dir/x" -type f -exec chmod 600 {} +
    [ ! -x "$bin" ] || die "$bin is still executable"
    echo "All files are 0600 now; starting again"
    drive "$dir" drive-0600
  fi
  echo "OK $name $(sha256 "$WORK/out/$name")"
}

step_bundle() {
  local p sum pids="" failed="" build=0
  rm -f "$TESTED"
  arch -x86_64 /usr/bin/true 2>/dev/null ||
    die "Rosetta is needed for darwin-x64: softwareupdate --install-rosetta --agree-to-license"
  for p in $PLATFORMS; do
    sum=$(uploaded_sha256 "$p")
    [ -n "$sum" ] || build=1
  done
  gh release download "$TAG" -R "$REPO" -p SHA256SUMS -D "$WORK/dl" --clobber
  if [ "$build" = 1 ]; then
    gh release download "$FONTS_TAG" -R "$REPO" -p "$FONTS_TAG.zip" -D "$WORK/dl" --clobber
    verify "$WORK/dl/$FONTS_TAG.zip" "$FONTS_SHA256"
  fi

  for p in $PLATFORMS; do
    bundle_one "$p" > "$WORK/$p.log" 2>&1 &
    pids="$pids $p:$!"
  done
  for p in $pids; do
    wait "${p#*:}" || failed="$failed ${p%:*}"
    echo "===== ${p%:*}"; cat "$WORK/${p%:*}.log"
  done
  [ -z "$failed" ] || die "failed:$failed"
  (cd "$WORK/out" && for p in $PLATFORMS; do shasum -a 256 "$(bundle_name "$p")"; done) > "$TESTED"
  echo "===== all bundles passed"; cat "$TESTED"
}

step_upload() {
  local p name sum uploaded missing=""
  [ -f "$TESTED" ] || die "no tested bundles: run the bundle step first"
  [ "$DRY_RUN" = 1 ] ||
    [ "${WINDOWS_TESTED_SHA256:-}" = "$(listed_sha256 "$TESTED" "$(bundle_name windows-x64)")" ] ||
    die "this windows-x64 bundle has not passed windows_test.py (WINDOWS_TESTED_SHA256)"
  # Look at all three before uploading any.
  for p in $PLATFORMS; do
    name=$(bundle_name "$p")
    sum=$(listed_sha256 "$TESTED" "$name")
    [ -n "$sum" ] || die "$name was not tested"
    verify "$WORK/out/$name" "$sum"
    uploaded=$(uploaded_sha256 "$p")
    if [ -z "$uploaded" ]; then
      missing="$missing $name"
    else
      [ "$uploaded" = "$sum" ] || die "$TAG already has another $name"
      echo "$TAG already has $name; not uploading"
    fi
  done
  if [ -n "$missing" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      echo "DRY RUN: gh release upload $TAG -R $REPO$missing"
      return
    fi
    # shellcheck disable=SC2086 # a list of names; no --clobber: never overwrite
    (cd "$WORK/out" && gh release upload "$TAG" -R "$REPO" $missing)
  fi
  # Hash what users will download, not the local copies.
  for p in $PLATFORMS; do
    name=$(bundle_name "$p")
    curl -fsSL --retry 5 --retry-all-errors -o "$WORK/uploaded.mcpb" "$DOWNLOADS/$name"
    verify "$WORK/uploaded.mcpb" "$(listed_sha256 "$TESTED" "$name")"
    echo "OK $DOWNLOADS/$name"
  done
}

# The sha256 of the bundle that the registry lists.
registry_sha256() {
  local sum=""
  [ ! -f "$TESTED" ] || sum=$(listed_sha256 "$TESTED" "$(bundle_name "$REGISTRY_PLATFORM")")
  [ -n "$sum" ] || die "no tested bundles: run the bundle step first"
  echo "$sum"
}

step_server_json() {
  local sum
  sum=$(registry_sha256)
  jq --arg v "$VERSION" --arg url "$DOWNLOADS/$(bundle_name "$REGISTRY_PLATFORM")" --arg sha "$sum" \
    '.version = $v | .packages[0] |= (.version = $v | .identifier = $url | .fileSha256 = $sha)' \
    "$HERE/server.json" > "$WORK/server.json"
  "$PUBLISHER" validate "$WORK/server.json"
}

step_publish() {
  local entry sum
  sum=$(registry_sha256)
  entry=$(registry_entry "$VERSION")
  if [ -n "$entry" ]; then
    [ "$(jq -r '.packages[0].fileSha256' <<< "$entry")" = "$sum" ] ||
      die "the registry has $VERSION with another sha256; a published version cannot be changed"
    echo "The registry already has $VERSION; not publishing"
    return
  fi
  if [ "$DRY_RUN" = 1 ]; then
    echo "DRY RUN: mcp-publisher login http --domain $DOMAIN   (key from MCP_PRIVATE_KEY)"
    echo "DRY RUN: mcp-publisher publish $WORK/server.json"
    return
  fi
  if [ -n "${MCP_PRIVATE_KEY_FILE:-}" ]; then
    "$PUBLISHER" login http --domain "$DOMAIN" --private-key-file "$MCP_PRIVATE_KEY_FILE"
  else
    [ -n "${MCP_PRIVATE_KEY:-}" ] || die "MCP_PRIVATE_KEY is not set"
    "$PUBLISHER" login http --domain "$DOMAIN"   # reads MCP_PRIVATE_KEY itself
  fi
  "$PUBLISHER" publish "$WORK/server.json"
}

step_confirm() {
  local entry sum i
  sum=$(registry_sha256)
  for i in 1 2 3 4 5 6 7 8 9 10; do
    entry=$(registry_entry latest)
    if jq -e --arg v "$VERSION" --arg s "$sum" \
      '.version == $v and .packages[0].fileSha256 == $s' <<< "${entry:-null}" >/dev/null; then
      echo "OK the registry's latest is $VERSION ($sum)"; return
    fi
    [ "$DRY_RUN" != 1 ] || { echo "DRY RUN: the registry's latest is $(jq -r .version <<< "${entry:-null}")"; return; }
    [ "$i" = 10 ] || sleep 15
  done
  die "the registry's latest is $(jq -r .version <<< "${entry:-null}"), expected $VERSION"
}

case "${1:-}" in
  check|wait|tools|bundle|upload|publisher|publish|confirm) "step_$1" ;;
  server-json) step_server_json ;;
  *) die "unknown step '${1:-}' (check wait tools bundle upload publisher server-json publish confirm)" ;;
esac

#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RELEASE_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PROJECT_DIR=$(CDPATH= cd -- "$RELEASE_DIR/.." && pwd)
VERSION=$(awk '/^agentkey-usb-demo / { print $2; exit }' "$RELEASE_DIR/VERSION")

die() {
  echo "$*" >&2
  exit 1
}

[ -n "$VERSION" ] || die "Could not read AgentKey version from $RELEASE_DIR/VERSION"
[ -d "$RELEASE_DIR/AgentKey-USB" ] || die "Missing AgentKey-USB payload."

find "$RELEASE_DIR" -name '._*' -type f -delete 2>/dev/null || true
rm -rf "$RELEASE_DIR/AgentKey-USB/agentkey/home/.codex/tmp" 2>/dev/null || true
find "$RELEASE_DIR/AgentKey-USB" -type f -name '*.pyc' -delete 2>/dev/null || true
find "$RELEASE_DIR/AgentKey-USB" -type d -name '__pycache__' -empty -delete 2>/dev/null || true

LEAKS=$(
  find "$RELEASE_DIR/AgentKey-USB" \
    -name '._*' \
    -o -path '*/secrets.env.age' \
    -o -path '*/home/.codex/tmp/*' \
    -o -path '*/sessions/*' \
    -o -path '*/archived_sessions/*' \
    -o -path '*/state_*.sqlite*' \
    -o -path '*/logs_*.sqlite*' \
    -o -path '*/goals_*.sqlite*' \
    -o -path '*/__pycache__/*' \
    -o -name '*.pyc' \
    2>/dev/null || true
)

if [ -n "$LEAKS" ]; then
  echo "$LEAKS" >&2
  die "Release payload contains user data or generated state."
fi

for _script in \
  "$RELEASE_DIR/install-to-usb.sh" \
  "$RELEASE_DIR/scripts/build-release.sh" \
  "$RELEASE_DIR/scripts/publish-github-release.sh" \
  "$RELEASE_DIR/scripts/test-release.sh" \
  "$RELEASE_DIR/AgentKey-USB/start" \
  "$RELEASE_DIR/AgentKey-USB/agent" \
  "$RELEASE_DIR/AgentKey-USB/activate" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-setup" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-secrets" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-update" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-doctor" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-profile" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-status" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-provider-test" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-runtime-fetch" \
  "$RELEASE_DIR/AgentKey-USB/codex" \
  "$RELEASE_DIR/AgentKey-USB/codex-deepseek" \
  "$RELEASE_DIR/AgentKey-USB/install-agent-command" \
  "$RELEASE_DIR/AgentKey-USB/sync-local-codex"
do
  [ -f "$_script" ] || die "Missing script: $_script"
  sh -n "$_script" || die "Shell syntax check failed: $_script"
done

chmod +x \
  "$RELEASE_DIR/install-to-usb.sh" \
  "$RELEASE_DIR/scripts/build-release.sh" \
  "$RELEASE_DIR/scripts/publish-github-release.sh" \
  "$RELEASE_DIR/scripts/test-release.sh" \
  "$RELEASE_DIR/AgentKey-USB/start" \
  "$RELEASE_DIR/AgentKey-USB/agent" \
  "$RELEASE_DIR/AgentKey-USB/activate" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-setup" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-secrets" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-update" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-doctor" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-profile" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-status" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-provider-test" \
  "$RELEASE_DIR/AgentKey-USB/agentkey-runtime-fetch" \
  "$RELEASE_DIR/AgentKey-USB/codex" \
  "$RELEASE_DIR/AgentKey-USB/codex-deepseek" \
  "$RELEASE_DIR/AgentKey-USB/install-agent-command" \
  "$RELEASE_DIR/AgentKey-USB/sync-local-codex" 2>/dev/null || true

build_archive() {
  _variant=$1
  _archive="$PROJECT_DIR/agentkey-usb-demo-$VERSION-$_variant.tar.gz"
  rm -f "$_archive"

  case "$_variant" in
    full)
      COPYFILE_DISABLE=1 tar -czf "$_archive" -C "$PROJECT_DIR" "$(basename "$RELEASE_DIR")"
      ;;
    macos)
      COPYFILE_DISABLE=1 tar -czf "$_archive" \
        --exclude 'agentkey-release/AgentKey-USB/agentkey/bin/linux-*' \
        -C "$PROJECT_DIR" "$(basename "$RELEASE_DIR")"
      ;;
    linux)
      COPYFILE_DISABLE=1 tar -czf "$_archive" \
        --exclude 'agentkey-release/AgentKey-USB/agentkey/bin/darwin-*' \
        -C "$PROJECT_DIR" "$(basename "$RELEASE_DIR")"
      ;;
    lite)
      COPYFILE_DISABLE=1 tar -czf "$_archive" \
        --exclude 'agentkey-release/AgentKey-USB/agentkey/bin/*' \
        -C "$PROJECT_DIR" "$(basename "$RELEASE_DIR")"
      ;;
    *)
      die "Unknown build variant: $_variant"
      ;;
  esac

  echo "Built $_variant release archive:"
  echo "  $_archive"
  du -sh "$_archive" 2>/dev/null || true
}

write_checksums() {
  _checksums="$PROJECT_DIR/SHA256SUMS"
  rm -f "$_checksums"
  for _archive in "$PROJECT_DIR"/agentkey-usb-demo-"$VERSION"-*.tar.gz; do
    [ -f "$_archive" ] || continue
    if command -v shasum >/dev/null 2>&1; then
      (cd "$PROJECT_DIR" && shasum -a 256 "$(basename "$_archive")") >> "$_checksums"
    elif command -v sha256sum >/dev/null 2>&1; then
      (cd "$PROJECT_DIR" && sha256sum "$(basename "$_archive")") >> "$_checksums"
    else
      die "shasum or sha256sum is required to write SHA256SUMS."
    fi
  done
  echo "Wrote checksums:"
  echo "  $PROJECT_DIR/SHA256SUMS"
}

if [ $# -gt 0 ]; then
  for _variant in "$@"; do
    build_archive "$_variant"
  done
else
  build_archive full
  build_archive macos
  build_archive linux
  build_archive lite
fi

write_checksums

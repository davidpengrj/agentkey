#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RELEASE_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PROJECT_DIR=$(CDPATH= cd -- "$RELEASE_DIR/.." && pwd)
VERSION=$(awk '/^agentkey-usb-demo / { print $2; exit }' "$RELEASE_DIR/VERSION")
TMP_ROOT=

die() {
  echo "$*" >&2
  exit 1
}

cleanup() {
  [ -z "${TMP_ROOT:-}" ] || rm -rf "$TMP_ROOT"
}
trap cleanup EXIT INT TERM

[ -n "$VERSION" ] || die "Could not read AgentKey version."

if command -v python3 >/dev/null 2>&1; then
  PYTHON=python3
elif command -v python >/dev/null 2>&1; then
  PYTHON=python
else
  die "Python is required for release tests."
fi

echo "Testing AgentKey release $VERSION"

sh -n \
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

"$PYTHON" -m py_compile \
  "$RELEASE_DIR/AgentKey-USB/agentkey/proxy/responses_gateway.py" \
  "$RELEASE_DIR/AgentKey-USB/agentkey/proxy/deepseek_responses_proxy.py"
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
[ -z "$LEAKS" ] || {
  echo "$LEAKS" >&2
  die "Release payload contains generated state or secrets."
}

TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/agentkey-release-test.XXXXXX")
EXTRACT="$TMP_ROOT/extract"
TARGET="$TMP_ROOT/target"
UPDATE_TARGET="$TMP_ROOT/update-target"
mkdir -p "$EXTRACT" "$TARGET" "$UPDATE_TARGET"

case "$(uname -s)" in
  Darwin) ARCHIVE="$PROJECT_DIR/agentkey-usb-demo-$VERSION-macos.tar.gz" ;;
  Linux) ARCHIVE="$PROJECT_DIR/agentkey-usb-demo-$VERSION-linux.tar.gz" ;;
  *) ARCHIVE="$PROJECT_DIR/agentkey-usb-demo-$VERSION-full.tar.gz" ;;
esac

[ -f "$ARCHIVE" ] || die "Expected archive not found: $ARCHIVE. Run scripts/build-release.sh first."
tar -xzf "$ARCHIVE" -C "$EXTRACT"
"$EXTRACT/agentkey-release/install-to-usb.sh" "$TARGET"

AGENTKEY_NO_UNLOCK=1 "$TARGET/agent" status >/dev/null
AGENTKEY_NO_UNLOCK=1 "$TARGET/agent" doctor >/dev/null

FAKE_CODEX="$TMP_ROOT/fake-codex"
FAKE_AGENTS="$TMP_ROOT/fake-agents"
mkdir -p "$FAKE_CODEX/skills/demo" "$FAKE_CODEX/memories" "$FAKE_AGENTS/skills/agent-demo"
printf '# Demo skill\n' > "$FAKE_CODEX/skills/demo/SKILL.md"
printf 'memory\n' > "$FAKE_CODEX/memories/demo.md"
printf '# Agent demo skill\n' > "$FAKE_AGENTS/skills/agent-demo/SKILL.md"
cat > "$FAKE_CODEX/config.toml" <<'EOF'
[features]
demo = true

[mcp_servers.demo]
command = "demo"
EOF
SRC_CODEX_HOME="$FAKE_CODEX" SRC_AGENTS_HOME="$FAKE_AGENTS" "$TARGET/agent" sync >/dev/null
grep -q 'Last sync:' "$TARGET/agentkey/home/.codex/agentkey-sync-manifest.txt"
grep -q 'root = "."' "$TARGET/agentkey/profile.toml"

"$TARGET/agent" profile export "$TMP_ROOT/profile.tar.gz" >/dev/null
tar -tzf "$TMP_ROOT/profile.tar.gz" | grep -q 'AgentKey-profile/agentkey/profile.toml'
tar -tzf "$TMP_ROOT/profile.tar.gz" | grep -q 'AgentKey-profile/agentkey/home/.codex/skills/demo/SKILL.md'

cp -R "$TARGET/." "$UPDATE_TARGET/"
mkdir -p "$UPDATE_TARGET/agentkey/secrets" "$UPDATE_TARGET/agentkey/home/.codex/skills/demo" "$UPDATE_TARGET/agentkey/home/.codex/memories"
printf 'fake encrypted vault\n' > "$UPDATE_TARGET/agentkey/secrets/secrets.env.age"
printf 'demo skill\n' > "$UPDATE_TARGET/agentkey/home/.codex/skills/demo/SKILL.md"
printf 'memory\n' > "$UPDATE_TARGET/agentkey/home/.codex/memories/demo.md"
printf '0.0.0\n' > "$UPDATE_TARGET/agentkey/VERSION"
"$UPDATE_TARGET/agentkey-update" --from "$PROJECT_DIR/agentkey-usb-demo-$VERSION-full.tar.gz" >/dev/null
grep -q "$VERSION" "$UPDATE_TARGET/agentkey/VERSION"
grep -q 'fake encrypted vault' "$UPDATE_TARGET/agentkey/secrets/secrets.env.age"
grep -q 'demo skill' "$UPDATE_TARGET/agentkey/home/.codex/skills/demo/SKILL.md"
grep -q 'memory' "$UPDATE_TARGET/agentkey/home/.codex/memories/demo.md"

for _archive in "$PROJECT_DIR"/agentkey-usb-demo-"$VERSION"-*.tar.gz; do
  [ -f "$_archive" ] || continue
  BAD=$(tar -tzf "$_archive" | grep -E 'secrets\.env\.age|/home/\.codex/tmp/|/sessions/|/archived_sessions/|state_[0-9].*\.sqlite|logs_[0-9].*\.sqlite|goals_[0-9].*\.sqlite|/__pycache__/|\.pyc$|/\._' || true)
  [ -z "$BAD" ] || {
    echo "$BAD" >&2
    die "Archive contains generated state or secrets: $_archive"
  }
done

if [ -f "$PROJECT_DIR/SHA256SUMS" ]; then
  if command -v shasum >/dev/null 2>&1; then
    (cd "$PROJECT_DIR" && shasum -a 256 -c SHA256SUMS)
  elif command -v sha256sum >/dev/null 2>&1; then
    (cd "$PROJECT_DIR" && sha256sum -c SHA256SUMS)
  fi
else
  die "Missing SHA256SUMS. Run scripts/build-release.sh."
fi

echo "Release test: ok"

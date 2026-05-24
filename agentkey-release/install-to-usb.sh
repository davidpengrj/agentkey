#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PAYLOAD_DIR="$SCRIPT_DIR/AgentKey-USB"
TARGET=${1:-}
PRESERVE_DIR=

usage() {
  cat <<'EOF'
AgentKey USB installer

Usage:
  ./install-to-usb.sh
  ./install-to-usb.sh /Volumes/USB
  ./install-to-usb.sh /media/$USER/USB

With no path, the installer searches common macOS/Linux USB mount points.

After install:
  cd /Volumes/USB
  ./start
EOF
}

die() {
  echo "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "${PRESERVE_DIR:-}" ] && [ -d "$PRESERVE_DIR" ]; then
    rm -rf "$PRESERVE_DIR"
  fi
}
trap cleanup EXIT INT TERM

is_root_path() {
  _path=$1
  _physical=$(CDPATH= cd -- "$_path" 2>/dev/null && pwd -P) || return 1
  [ "$_physical" = "/" ]
}

candidate_targets() {
  for _base in /Volumes "/media/${USER:-}" "/run/media/${USER:-}" /mnt; do
    [ -d "$_base" ] || continue
    for _dir in "$_base"/*; do
      [ -d "$_dir" ] || continue
      [ -w "$_dir" ] || continue
      is_root_path "$_dir" && continue
      case "$_dir" in
        */.Trashes|*/.Spotlight-V100|*/System\ Volume\ Information) continue ;;
      esac
      printf '%s\n' "$_dir"
    done
  done | awk '!seen[$0]++'
}

choose_target() {
  [ -n "$TARGET" ] && return 0

  _candidates=$(candidate_targets || true)
  _count=$(printf '%s\n' "$_candidates" | sed '/^$/d' | wc -l | tr -d ' ')

  case "$_count" in
    0)
      die "No writable USB mount was found. Run: ./install-to-usb.sh /Volumes/USB"
      ;;
    1)
      TARGET=$(printf '%s\n' "$_candidates" | sed -n '1p')
      echo "Detected USB target: $TARGET"
      ;;
    *)
      echo "Writable removable targets found:"
      printf '%s\n' "$_candidates" | awk '{ printf "  %d) %s\n", NR, $0 }'
      printf 'Choose target number: '
      IFS= read -r _choice || _choice=
      case "$_choice" in
        *[!0-9]*|"") die "Invalid choice: $_choice" ;;
      esac
      TARGET=$(printf '%s\n' "$_candidates" | sed -n "${_choice}p")
      [ -n "$TARGET" ] || die "Invalid choice: $_choice"
      ;;
  esac
}

copy_payload() {
  _src=$1
  _dst=$2
  if command -v rsync >/dev/null 2>&1; then
    rsync -a "$_src/" "$_dst/"
  else
    (cd "$_src" && tar cf - .) | (cd "$_dst" && tar xf -)
  fi
}

preserve_path() {
  _src=$1
  _dst=$2
  [ -e "$_src" ] || return 0
  mkdir -p "$(dirname "$_dst")"
  if [ -d "$_src" ]; then
    mkdir -p "$_dst"
    copy_payload "$_src" "$_dst"
  else
    cp "$_src" "$_dst"
  fi
}

preserve_existing_user_data() {
  [ -e "$TARGET/agentkey" ] || return 0

  PRESERVE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/agentkey-preserve.XXXXXX")
  preserve_path "$TARGET/agentkey/secrets" "$PRESERVE_DIR/agentkey/secrets"
  preserve_path "$TARGET/agentkey/home/.codex" "$PRESERVE_DIR/agentkey/home/.codex"
  preserve_path "$TARGET/agentkey/home/.cache" "$PRESERVE_DIR/agentkey/home/.cache"
  preserve_path "$TARGET/agentkey/profile.toml" "$PRESERVE_DIR/agentkey/profile.toml"
  preserve_path "$TARGET/agentkey/profile-backups" "$PRESERVE_DIR/agentkey/profile-backups"
}

restore_existing_user_data() {
  [ -n "${PRESERVE_DIR:-}" ] || return 0
  [ -d "$PRESERVE_DIR" ] || return 0
  copy_payload "$PRESERVE_DIR" "$TARGET"
}

remove_existing_agentkey_files() {
  rm -rf \
    "$TARGET/agentkey" \
    "$TARGET/start" \
    "$TARGET/agent" \
    "$TARGET/activate" \
    "$TARGET/agentkey-setup" \
    "$TARGET/agentkey-secrets" \
    "$TARGET/agentkey-update" \
    "$TARGET/agentkey-doctor" \
    "$TARGET/agentkey-profile" \
    "$TARGET/agentkey-status" \
    "$TARGET/agentkey-provider-test" \
    "$TARGET/agentkey-runtime-fetch" \
    "$TARGET/agentkey-secrets.ps1" \
    "$TARGET/codex" \
    "$TARGET/codex.cmd" \
    "$TARGET/codex.ps1" \
    "$TARGET/codex-deepseek" \
    "$TARGET/codex-deepseek.cmd" \
    "$TARGET/codex-deepseek.ps1" \
    "$TARGET/install-agent-command" \
    "$TARGET/sync-local-codex" \
    "$TARGET/README-AgentKey.txt"
}

run_self_check() {
  echo "Running install self-check..."

  for _script in start agent activate agentkey-setup agentkey-secrets agentkey-update agentkey-doctor agentkey-profile agentkey-status agentkey-provider-test agentkey-runtime-fetch codex codex-deepseek install-agent-command sync-local-codex; do
    [ -f "$TARGET/$_script" ] || die "Missing installed file: $_script"
    sh -n "$TARGET/$_script" || die "Shell syntax check failed: $_script"
  done

  if AGENTKEY_NO_UNLOCK=1 "$TARGET/codex" --version >/dev/null 2>&1; then
    echo "Codex runtime: ok"
  elif [ -x "$TARGET/agentkey-runtime-fetch" ]; then
    echo "Codex runtime missing for this platform; fetching it now..."
    "$TARGET/agentkey-runtime-fetch"
    AGENTKEY_NO_UNLOCK=1 "$TARGET/codex" --version >/dev/null 2>&1 || die "Codex runtime check failed after fetch."
    echo "Codex runtime: ok"
  else
    die "Codex runtime check failed. Try running: $TARGET/codex --version"
  fi

  if command -v python3 >/dev/null 2>&1 || command -v python >/dev/null 2>&1; then
    echo "Python runtime: ok"
  else
    echo "Warning: Python 3 was not found on this computer. Install Python 3 before first run."
  fi
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ] || [ "${1:-}" = "help" ]; then
  usage
  exit 0
fi

choose_target

if [ ! -d "$PAYLOAD_DIR" ]; then
  die "Payload directory not found: $PAYLOAD_DIR"
fi

if [ ! -d "$TARGET" ]; then
  die "Target directory not found: $TARGET"
fi

if [ ! -w "$TARGET" ]; then
  die "Target is not writable: $TARGET"
fi

if [ -e "$TARGET/agentkey" ] || [ -e "$TARGET/start" ] || [ -e "$TARGET/agent" ]; then
  printf 'Existing AgentKey files found on %s. Update and preserve API keys/skills/memory? [Y/n] ' "$TARGET"
  IFS= read -r answer || answer=
  case "$answer" in
    ""|y|Y|yes|YES) ;;
    *)
      echo "Install cancelled."
      exit 1
      ;;
  esac
  preserve_existing_user_data
  remove_existing_agentkey_files
fi

echo "Installing AgentKey to: $TARGET"

copy_payload "$PAYLOAD_DIR" "$TARGET"
restore_existing_user_data

chmod +x \
  "$TARGET/start" \
  "$TARGET/agent" \
  "$TARGET/activate" \
  "$TARGET/agentkey-setup" \
  "$TARGET/agentkey-secrets" \
  "$TARGET/agentkey-update" \
  "$TARGET/agentkey-doctor" \
  "$TARGET/agentkey-profile" \
  "$TARGET/agentkey-status" \
  "$TARGET/agentkey-provider-test" \
  "$TARGET/agentkey-runtime-fetch" \
  "$TARGET/codex" \
  "$TARGET/codex-deepseek" \
  "$TARGET/install-agent-command" \
  "$TARGET/sync-local-codex" 2>/dev/null || true

find "$TARGET" -name '._*' -type f -delete 2>/dev/null || true

run_self_check

echo "AgentKey installed."
echo "Next:"
echo "  cd $TARGET"
echo "  ./start"

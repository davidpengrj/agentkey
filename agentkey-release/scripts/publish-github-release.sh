#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RELEASE_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PROJECT_DIR=$(CDPATH= cd -- "$RELEASE_DIR/.." && pwd)
VERSION=$(awk '/^agentkey-usb-demo / { print $2; exit }' "$RELEASE_DIR/VERSION")
REPO=${1:-}
TAG=${2:-"v$VERSION"}
NOTES="$RELEASE_DIR/GITHUB_RELEASE_NOTES.md"

set -- \
  "$PROJECT_DIR/agentkey-usb-demo-$VERSION-full.tar.gz" \
  "$PROJECT_DIR/agentkey-usb-demo-$VERSION-macos.tar.gz" \
  "$PROJECT_DIR/agentkey-usb-demo-$VERSION-linux.tar.gz" \
  "$PROJECT_DIR/agentkey-usb-demo-$VERSION-lite.tar.gz" \
  "$PROJECT_DIR/SHA256SUMS"

usage() {
  cat <<'EOF'
Publish AgentKey to GitHub Releases

Usage:
  ./scripts/publish-github-release.sh owner/repo
  ./scripts/publish-github-release.sh owner/repo v0.3.3

Requires:
  gh auth login
EOF
}

die() {
  echo "$*" >&2
  exit 1
}

if [ -z "$REPO" ] || [ "$REPO" = "-h" ] || [ "$REPO" = "--help" ]; then
  usage
  [ -z "$REPO" ] && exit 1 || exit 0
fi

command -v gh >/dev/null 2>&1 || die "GitHub CLI is required: gh"
gh auth status >/dev/null 2>&1 || die "GitHub CLI is not authenticated. Run: gh auth login"

MISSING=0
for _archive in "$@"; do
  [ -f "$_archive" ] || MISSING=1
done

if [ "$MISSING" -eq 1 ]; then
  "$SCRIPT_DIR/build-release.sh"
fi

[ -f "$NOTES" ] || die "Release notes not found: $NOTES"
for _archive in "$@"; do
  [ -f "$_archive" ] || die "Release archive not found: $_archive"
done

if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  gh release upload "$TAG" "$@" --repo "$REPO" --clobber
else
  gh release create "$TAG" "$@" \
    --repo "$REPO" \
    --title "AgentKey USB Demo $VERSION" \
    --notes-file "$NOTES"
fi

echo "Published GitHub release:"
echo "  https://github.com/$REPO/releases/tag/$TAG"

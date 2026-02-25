#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MIRROR_DIR="$ROOT_DIR/.claude/skills/starkzap-sdk"
META_FILE="$MIRROR_DIR/.mirror-source.env"

DEFAULT_REPO="keep-starknet-strange/starknet-agentic"
DEFAULT_PATH="skills/starkzap-sdk"
DEFAULT_TRACKING_REF="main"

if [[ -f "$META_FILE" ]]; then
  # shellcheck source=/dev/null
  source "$META_FILE"
fi

UPSTREAM_REPO="${UPSTREAM_REPO:-$DEFAULT_REPO}"
UPSTREAM_PATH="${UPSTREAM_PATH:-$DEFAULT_PATH}"
TRACKING_REF="${1:-${UPSTREAM_TRACKING_REF:-$DEFAULT_TRACKING_REF}}"
TRACKING_REF_TO_SAVE="${UPSTREAM_TRACKING_REF:-$DEFAULT_TRACKING_REF}"

if [[ $# -gt 0 && ! "$1" =~ ^[0-9a-fA-F]{40}$ ]]; then
  TRACKING_REF_TO_SAVE="$1"
fi

if ! command -v git >/dev/null 2>&1; then
  echo "error: git is required" >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "error: curl is required" >&2
  exit 1
fi

if [[ "$TRACKING_REF" =~ ^[0-9a-fA-F]{40}$ ]]; then
  RESOLVED_COMMIT="$TRACKING_REF"
else
  RESOLVED_LINE="$(git ls-remote "https://github.com/${UPSTREAM_REPO}.git" "$TRACKING_REF" | head -n 1 || true)"
  if [[ -z "$RESOLVED_LINE" ]]; then
    echo "error: could not resolve ref '$TRACKING_REF' from $UPSTREAM_REPO" >&2
    exit 1
  fi
  RESOLVED_COMMIT="${RESOLVED_LINE%%[[:space:]]*}"
fi
TMP_DIR="$(mktemp -d /tmp/starkzap-skill-sync.XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARCHIVE_PATH="$TMP_DIR/source.tar.gz"
curl -fsSL "https://codeload.github.com/${UPSTREAM_REPO}/tar.gz/${RESOLVED_COMMIT}" -o "$ARCHIVE_PATH"

TOP_DIR="$(tar -tzf "$ARCHIVE_PATH" | head -n 1 | cut -d/ -f1)"
tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"

SOURCE_DIR="$TMP_DIR/$TOP_DIR/$UPSTREAM_PATH"
if [[ ! -d "$SOURCE_DIR" ]]; then
  echo "error: source path '$UPSTREAM_PATH' not found in $UPSTREAM_REPO@$RESOLVED_COMMIT" >&2
  exit 1
fi

mkdir -p "$MIRROR_DIR"
rsync -a --delete --exclude=".mirror-source.env" "$SOURCE_DIR/" "$MIRROR_DIR/"

cat > "$META_FILE" <<EOF
UPSTREAM_REPO=$UPSTREAM_REPO
UPSTREAM_PATH=$UPSTREAM_PATH
UPSTREAM_TRACKING_REF=$TRACKING_REF_TO_SAVE
UPSTREAM_SYNCED_REF=$RESOLVED_COMMIT
SYNCED_AT_UTC=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
EOF

echo "synced .claude/skills/starkzap-sdk from $UPSTREAM_REPO@$RESOLVED_COMMIT"

#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MIRROR_DIR="$ROOT_DIR/.claude/skills/starkzap-sdk"
META_FILE="$MIRROR_DIR/.mirror-source.env"

if [[ ! -f "$META_FILE" ]]; then
  echo "error: missing $META_FILE" >&2
  echo "run: npm run skill:starkzap:sync" >&2
  exit 1
fi

# shellcheck source=/dev/null
source "$META_FILE"

if [[ -z "${UPSTREAM_REPO:-}" || -z "${UPSTREAM_PATH:-}" || -z "${UPSTREAM_SYNCED_REF:-}" ]]; then
  echo "error: invalid mirror metadata in $META_FILE" >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "error: curl is required" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d /tmp/starkzap-skill-check.XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARCHIVE_PATH="$TMP_DIR/source.tar.gz"
curl -fsSL "https://codeload.github.com/${UPSTREAM_REPO}/tar.gz/${UPSTREAM_SYNCED_REF}" -o "$ARCHIVE_PATH"

TOP_DIR="$(tar -tzf "$ARCHIVE_PATH" | head -n 1 | cut -d/ -f1)"
tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"

SOURCE_DIR="$TMP_DIR/$TOP_DIR/$UPSTREAM_PATH"
if [[ ! -d "$SOURCE_DIR" ]]; then
  echo "error: source path '$UPSTREAM_PATH' not found in $UPSTREAM_REPO@$UPSTREAM_SYNCED_REF" >&2
  exit 1
fi

DIFF_PATH="$TMP_DIR/skill.diff"
if ! diff -ru --exclude=".mirror-source.env" "$SOURCE_DIR" "$MIRROR_DIR" > "$DIFF_PATH"; then
  echo "error: mirrored skill drift detected against $UPSTREAM_REPO@$UPSTREAM_SYNCED_REF" >&2
  echo "run: npm run skill:starkzap:sync" >&2
  cat "$DIFF_PATH" >&2
  exit 1
fi

echo "ok: .claude/skills/starkzap-sdk matches $UPSTREAM_REPO@$UPSTREAM_SYNCED_REF"

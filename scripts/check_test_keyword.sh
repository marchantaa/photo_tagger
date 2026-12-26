#!/bin/zsh
# Read-only check that the OSA test keyword is gone from the Photos library.
# Usage: scripts/check_test_keyword.sh [keyword] [library path]
# Needs Full Disk Access for the host app (Xcode/Claude Code/Terminal) to open Photos.sqlite.
# Exit codes: 0 = keyword absent, 1 = keyword still present, 2 = could not check.

KEYWORD="${1:-PhotoTaggerOSATest}"
LIB="${2:-$HOME/Pictures/Photos Library.photoslibrary}"
DB="$LIB/database/Photos.sqlite"

if [[ ! -f "$DB" ]]; then
  echo "UNKNOWN: database not found at $DB"; exit 2
fi

# Copy DB + WAL to a temp dir so we never touch the live library and see recent writes.
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if ! cp "$DB" "$TMP/Photos.sqlite" 2>/dev/null; then
  echo "UNKNOWN: cannot read $DB (grant Full Disk Access to this terminal/app)"; exit 2
fi
[[ -f "$DB-wal" ]] && cp "$DB-wal" "$TMP/Photos.sqlite-wal"
[[ -f "$DB-shm" ]] && cp "$DB-shm" "$TMP/Photos.sqlite-shm"

Q="$KEYWORD"
KW_ROWS="$(sqlite3 -readonly "$TMP/Photos.sqlite" \
  "select Z_PK, ZTITLE from ZKEYWORD where ZTITLE = '$Q' collate nocase;" 2>&1)" || {
  echo "UNKNOWN: query failed: $KW_ROWS"; exit 2; }

if [[ -n "$KW_ROWS" ]]; then
  echo "FOUND: keyword '$KEYWORD' still in ZKEYWORD:"; echo "$KW_ROWS"
  echo "Remove it in Photos: Window > Keyword Manager (Option-Cmd-K), select it, click minus."
  exit 1
fi

echo "OK: keyword '$KEYWORD' is not in the library keyword list."

# Also confirm via AppleScript that the last two items carry no such keyword.
TAG_OUT="$(osascript <<EOF
tell application "Photos"
  set n to count of media items
  set out to ""
  repeat with i from (n - 1) to n
    set kws to keywords of media item i
    if kws is missing value then set kws to {}
    if kws contains "$KEYWORD" then set out to out & "item " & i & " still tagged" & linefeed
  end repeat
  if out is "" then return "OK: last two items are not tagged."
  return out
end tell
EOF
)" || { echo "UNKNOWN: osascript failed: $TAG_OUT"; exit 2; }

echo "$TAG_OUT"
# Any "still tagged" line means a test tag was left on an item.
if [[ "$TAG_OUT" == *"still tagged"* ]]; then
  exit 1
fi

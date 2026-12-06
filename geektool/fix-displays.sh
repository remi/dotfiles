#!/bin/bash
# Move all GeekTool geeklets to a specific display
#
# GeekTool attaches each geeklet to a numeric display ID, which macOS can
# change when a display is reconnected (eg. through another port or dock).
# When that happens, geeklets become invisible. This script reattaches them
# to the display whose name matches the given pattern.
#
# If no display matches the pattern (eg. no external screen connected), the
# script falls back to the laptop’s built-in display so widgets stay visible.
#
# Usage:
# $ bash fix-displays.sh [DISPLAY_NAME_PATTERN] (default: "LG")
# $ bash fix-displays.sh [DISPLAY_NAME_PATTERN] [FALLBACK_PATTERN] (default: "Built-in|Color LCD")
#
# Output:
# ➜  Moving geeklets to “LG HDR 4K” (display ID 2)
# ✓  Spotify
# ✓  Airthings

set -euo pipefail

PATTERN="${1:-LG}"
FALLBACK_PATTERN="${2:-Built-in|Color LCD}"
PREFERENCES="$HOME/Library/Preferences"
PLISTS=(org.tynsoe.geeklet.shell org.tynsoe.geeklet.file org.tynsoe.geeklet.web)
HELPER="/Applications/GeekTool.app/Contents/PlugIns/GeekTool.prefPane/Contents/Resources/GeekTool Helper.app"
PLISTBUDDY="/usr/libexec/PlistBuddy"

# List connected displays as “ID<TAB>Name”
list_displays() {
  osascript -l JavaScript -e '
    ObjC.import("AppKit");
    const screens = $.NSScreen.screens;
    const lines = [];
    for (let i = 0; i < screens.count; i++) {
      const screen = screens.objectAtIndex(i);
      lines.push(screen.deviceDescription.objectForKey("NSScreenNumber").js + "\t" + screen.localizedName.js);
    }
    lines.join("\n");
  '
}

DISPLAYS=$(list_displays)
MATCH=$(echo "$DISPLAYS" | grep -i -- "$PATTERN" | head -n 1 || true)

if [ -z "$MATCH" ]; then
  # No external display connected: fall back to the laptop’s built-in screen
  MATCH=$(echo "$DISPLAYS" | grep -iE -- "$FALLBACK_PATTERN" | head -n 1 || true)
  if [ -z "$MATCH" ]; then
    echo "✗  No connected display matches “${PATTERN}” or fallback “${FALLBACK_PATTERN}”. Connected displays:" >&2
    echo "$DISPLAYS" | sed 's/^\([0-9]*\)\t/   \1 · /' >&2
    exit 1
  fi
  echo "ℹ︎  No display matching “${PATTERN}”, falling back to the laptop screen" >&2
fi

DISPLAY_ID=$(echo "$MATCH" | cut -f 1)
DISPLAY_NAME=$(echo "$MATCH" | cut -f 2)

echo "➜  Moving geeklets to “${DISPLAY_NAME}” (display ID ${DISPLAY_ID})"

# Remember whether the GeekTool preferences app was open, then quit everything
# so it doesn’t overwrite our changes
GEEKTOOL_WAS_RUNNING=$(pgrep -x GeekTool >/dev/null && echo 1 || echo 0)
killall GeekTool "GeekTool Helper" 2>/dev/null || true
sleep 2

for PLIST in "${PLISTS[@]}"; do
  FILE="$PREFERENCES/$PLIST.plist"
  [ -f "$FILE" ] || continue

  # Each geeklet is a top-level dictionary keyed by its UUID
  UUIDS=$($PLISTBUDDY -c "Print" "$FILE" | grep -a -E '^    [A-F0-9-]{36} = Dict' | awk '{ print $1 }' || true)

  for UUID in $UUIDS; do
    # Only touch geeklets that are attached to a display
    $PLISTBUDDY -c "Print :$UUID:DisplayID" "$FILE" >/dev/null 2>&1 || continue

    NAME=$($PLISTBUDDY -c "Print :$UUID:Name" "$FILE" 2>/dev/null || echo "(unnamed $UUID)")
    $PLISTBUDDY -c "Set :$UUID:DisplayID $DISPLAY_ID" "$FILE"
    echo "✓  $NAME"
  done
done

# Make sure macOS doesn’t serve stale cached preferences
killall cfprefsd 2>/dev/null || true
sleep 1

open "$HELPER"
[ "$GEEKTOOL_WAS_RUNNING" = "1" ] && open -a GeekTool

exit 0

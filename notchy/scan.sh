#!/bin/sh
# Finds every Notchy bundle on this Mac and says which are worth keeping.
# Read-only: it does not delete anything. It prints the commands to do that.
set -u
# Find the real app rather than assuming where it was first installed.
# Getting this wrong told the user to delete their own app.
KEEP=""
for C in "/Applications/NotchyDive/Notchy Dive.app" \
         "/Applications/Notchy Dive.app" \
         "$HOME/Applications/Notchy Dive.app" \
         "$HOME/Desktop/NotchyFixed/NotchyDive/Notchy Dive.app"; do
  [ -d "$C" ] && { KEEP="$C"; break; }
done
if [ -z "$KEEP" ]; then
  KEEP=$(mdfind -name "Notchy Dive" 2>/dev/null | grep '\.app$' |
         grep -v '\.previous\.app$' | head -1)
fi
BACKUP="$(dirname "$KEEP")/Notchy Dive.previous.app"
RUNNING=$(ps -Ao args= | grep -i "Notchy Dive.app/Contents/MacOS" | grep -v grep | head -1 | sed 's|/Contents/MacOS.*||')

LIST=$({ mdfind -name "Notchy Dive" 2>/dev/null
         find "$HOME/Desktop" "$HOME/Downloads" "$HOME/Documents" "$HOME/Applications" \
              /Applications /tmp -maxdepth 5 -name "Notchy Dive*.app" 2>/dev/null
       } | grep '\.app$' | sort -u)

if [ -z "$KEEP" ]; then
  echo "I could not find an installed Notchy. Delete nothing below."
fi
echo "=== scan v2 - keeping: ${KEEP:-NONE FOUND} ==="
echo "=== every Notchy bundle on this Mac ==="
printf '%s\n' "$LIST" | while read -r A; do
  [ -d "$A" ] || continue
  V=$(defaults read "$A/Contents/Info.plist" CFBundleVersion 2>/dev/null || echo "?")
  S=$(du -sh "$A" 2>/dev/null | cut -f1)
  case "$A" in
    "$KEEP")   WHY="KEEP - this is the one you launch" ;;
    "$BACKUP") WHY="KEEP - the one-step rollback" ;;
    /tmp/*)    WHY="junk - built by the check script, gone on restart" ;;
    *)         WHY="not needed - a stray copy" ;;
  esac
  [ "$A" = "$RUNNING" ] && WHY="$WHY   <<< RUNNING NOW"
  printf '  %-12s %-6s %s\n        %s\n' "$V" "$S" "$WHY" "$A"
done
[ -z "$RUNNING" ] && echo "  (Notchy is not running at the moment)"

echo
echo "=== other leftovers ==="
find "$HOME/Desktop" "$HOME/Downloads" -maxdepth 3 \
     \( -name 'notchy-*.zip' -o -name '*.backup' -o -name 'NotchyDive*.zip' \) 2>/dev/null |
while read -r F; do
  printf '  %-6s %s\n' "$(du -sh "$F" 2>/dev/null | cut -f1)" "$F"
done

echo
echo "=== to delete the ones you do not need, copy these lines ==="
printf '%s\n' "$LIST" | while read -r A; do
  [ -d "$A" ] || continue
  case "$A" in
    "$KEEP"|"$BACKUP"|/tmp/*) ;;
    *) [ -n "$KEEP" ] && printf '  rm -rf "%s"\n' "$A" ;;
  esac
done
echo "  (nothing was deleted - these are just the commands)"

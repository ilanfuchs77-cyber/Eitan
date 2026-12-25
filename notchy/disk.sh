#!/bin/sh
# Finds what is using disk space on this Mac. Read-only: deletes nothing.
set -u
echo "=== free space ==="
df -h / | tail -1 | awk '{print "  free: "$4"   used: "$3" of "$2}'
echo "  (macOS counts some of the used space as purgeable and frees it"
echo "   on its own when a disk fills up, so it is not all really lost)"

echo
echo "=== Time Machine local snapshots ==="
# These are the usual reason free space drops with nothing to show for it.
SNAPS=$(tmutil listlocalsnapshots / 2>/dev/null | grep -c 'com.apple')
echo "  $SNAPS snapshot(s) on the startup disk"
tmutil listlocalsnapshots / 2>/dev/null | grep 'com.apple' | sed 's/^/    /'
[ "$SNAPS" -gt 0 ] && echo "  These are purgeable. macOS deletes them as space runs low."

echo
echo "=== local AI models (the big one, usually) ==="
if [ -d "$HOME/.ollama/models" ]; then
  du -sh "$HOME/.ollama/models" 2>/dev/null | awk '{print "  total: "$1}'
  ollama list 2>/dev/null | sed 's/^/    /'
else
  echo "  no ollama models directory"
fi

echo
echo "=== build leftovers from our work ==="
for D in /tmp/nm "$HOME/Library/Developer/Xcode/DerivedData" "$HOME/Library/Caches"; do
  [ -e "$D" ] && du -sh "$D" 2>/dev/null | sed 's/^/  /'
done
[ -f "$HOME/Desktop/notchy-chess.log" ] && du -sh "$HOME/Desktop/notchy-chess.log" | sed 's/^/  /'

echo
echo "=== your biggest folders ==="
du -sh "$HOME"/* 2>/dev/null | sort -rh | head -12 | sed 's/^/  /'

echo
echo "=== biggest single files anywhere in your home (top 15) ==="
find "$HOME" -type f -size +300M 2>/dev/null -exec du -h {} + 2>/dev/null |
  sort -rh | head -15 | sed 's/^/  /'

echo
echo "=== nothing was deleted ==="

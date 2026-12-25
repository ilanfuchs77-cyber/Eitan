#!/bin/sh
# Builds the newest published Notchy build in /tmp and runs its self-tests.
# Touches nothing in /Applications and nothing you have installed.
set -u
FEED="https://raw.githubusercontent.com/ilanfuchs77-cyber/Eitan/main/notchy/manifest.json"
# GitHub's edge caches the manifest for a few minutes per location, which
# silently tests the previous build. Ask for it fresh every time.
M=$(curl -sL -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' "$FEED?t=$(date +%s)")
B=$(printf '%s' "$M" | sed -n 's/.*"build": *\([0-9]*\).*/\1/p')
SRC=$(printf '%s' "$M" | sed -n 's/.*"source": *"\([^"]*\)".*/\1/p')
if [ -z "$B" ] || [ -z "$SRC" ]; then
  echo "Could not read the update feed."
  exit 1
fi
echo "=== build $B ==="
# Step out of /tmp/nm first: deleting the directory the shell is standing in
# makes every later command complain that it cannot find where it is.
cd / 2>/dev/null || true
rm -rf /tmp/nm
mkdir -p /tmp/nm
cd /tmp/nm || exit 1
curl -sL "$SRC" -o s.zip || { echo "Download failed."; exit 1; }
unzip -q s.zip || { echo "That zip would not open."; exit 1; }
cd NotchyDive || exit 1
echo "=== compiling (a minute or so) ==="
sh build.sh --local 2>&1 | grep -E "error:" | head -40
echo "=== compiler errors above, if any ==="
APP="./Notchy Dive.app/Contents/MacOS/NotchyDive"
if [ ! -x "$APP" ]; then
  echo "It did not build, so there is nothing to test."
  exit 1
fi
echo "=== the app you are actually running ==="
# The app can live anywhere - it was moved to /Applications - so look for
# it rather than assuming the folder it was first installed into.
INSTALLED=""
for C in "/Applications/NotchyDive/Notchy Dive.app" \
         "/Applications/Notchy Dive.app" \
         "$HOME/Applications/Notchy Dive.app" \
         "$HOME/Desktop/NotchyFixed/NotchyDive/Notchy Dive.app"; do
  [ -f "$C/Contents/Info.plist" ] && { INSTALLED="$C/Contents/Info.plist"; break; }
done
if [ -z "$INSTALLED" ]; then
  C=$(mdfind -name "Notchy Dive" 2>/dev/null | grep '\.app$' | grep -v '\.previous\.app$' | head -1)
  [ -n "$C" ] && INSTALLED="$C/Contents/Info.plist"
fi
if [ -f "$INSTALLED" ]; then
  echo "at: $(dirname "$(dirname "$INSTALLED")")"
  HAVE=$(defaults read "$INSTALLED" CFBundleVersion 2>/dev/null || echo "unreadable")
  echo "installed: $HAVE"
  echo "newest:    $B"
  if [ "$HAVE" = "$B" ]; then
    echo "-> up to date"
  else
    echo "-> OUT OF DATE. Nothing tested below is running yet."
    echo "-> Use Check for Updates, then Update and Restart."
  fi
else
  echo "no installed app found anywhere on this Mac"
fi

echo "=== every copy of Notchy on this Mac ==="
# Seven entries in Spotlight means seven bundles on disk, in different
# folders. Only one of them is the one the dock and Spotlight launch.
RUNNING=$(ps -Ao args= | grep -i "Notchy Dive.app/Contents/MacOS" | grep -v grep | head -1 | sed 's|/Contents/MacOS.*||')
{ mdfind -name "Notchy Dive" 2>/dev/null
  find "$HOME/Desktop" "$HOME/Downloads" "$HOME/Applications" /Applications /tmp \
       -maxdepth 4 -name "Notchy Dive*.app" 2>/dev/null
} | grep '\.app$' | sort -u | while read -r A; do
  V=$(defaults read "$A/Contents/Info.plist" CFBundleVersion 2>/dev/null || echo "?")
  MARK=""
  [ "$A" = "$RUNNING" ] && MARK="   <<< THIS ONE IS RUNNING NOW"
  echo "  $V  $A$MARK"
done
if [ -z "$RUNNING" ]; then
  echo "  (Notchy is not running at the moment)"
fi

echo "=== self tests ==="
"$APP" --test-model
"$APP" --test-webchess
"$APP" --test-control
echo "=== the Hebrew question, asked the way the panel asks it ==="
i=1
while [ $i -le 3 ]; do
  printf '%d: ' "$i"
  "$APP" --ask "מה הבירה של יפן" 2>/dev/null | head -c 150
  echo
  i=$((i + 1))
done

echo "=== modelling apps on this Mac ==="
"$APP" --apps
echo "=== done: build $B ==="

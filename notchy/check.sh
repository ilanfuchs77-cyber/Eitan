#!/bin/sh
# Builds the newest published Notchy build in /tmp and runs its self-tests.
# Touches nothing in /Applications and nothing you have installed.
set -u
FEED="https://raw.githubusercontent.com/ilanfuchs77-cyber/Eitan/main/notchy/manifest.json"
M=$(curl -sL "$FEED")
B=$(printf '%s' "$M" | sed -n 's/.*"build": *\([0-9]*\).*/\1/p')
SRC=$(printf '%s' "$M" | sed -n 's/.*"source": *"\([^"]*\)".*/\1/p')
if [ -z "$B" ] || [ -z "$SRC" ]; then
  echo "Could not read the update feed."
  exit 1
fi
echo "=== build $B ==="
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
echo "=== self tests ==="
"$APP" --test-model
echo "=== modelling apps on this Mac ==="
"$APP" --apps
echo "=== done: build $B ==="

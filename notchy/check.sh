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
INSTALLED="$HOME/Desktop/NotchyFixed/NotchyDive/Notchy Dive.app/Contents/Info.plist"
if [ -f "$INSTALLED" ]; then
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
  echo "no installed app found at ~/Desktop/NotchyFixed/NotchyDive"
fi

echo "=== self tests ==="
"$APP" --test-model
"$APP" --test-webchess
"$APP" --test-control
echo "=== can the local model answer in Hebrew at all ==="
MODEL=$(curl -s http://127.0.0.1:11434/api/tags 2>/dev/null \
  | python3 -c "import sys,json
try:
    names=[m['name'] for m in json.load(sys.stdin).get('models',[])]
except Exception:
    names=[]
text=[n for n in names if 'embed' not in n and 'vl' not in n.lower()]
print(text[0] if text else '')" 2>/dev/null)
if [ -z "$MODEL" ]; then
  echo "Ollama is not running, or has no models. Start Ollama and run this again."
else
  echo "model: $MODEL"
  for THINK in false true; do
    printf 'think=%s -> ' "$THINK"
    curl -s http://127.0.0.1:11434/api/chat \
      -d "{\"model\":\"$MODEL\",\"stream\":false,\"think\":$THINK,\"keep_alive\":\"30m\",\"messages\":[{\"role\":\"user\",\"content\":\"\\u05de\\u05d4 \\u05d4\\u05d1\\u05d9\\u05e8\\u05d4 \\u05e9\\u05dc \\u05d9\\u05e4\\u05df\"}]}" \
      | python3 -c "import sys,json
try:
    reply=json.load(sys.stdin)['message']['content'].strip().replace(chr(10),' ')
except Exception as e:
    reply='(no answer: %s)' % e
print(reply[:160] if reply else '(empty)')" 2>/dev/null || echo "(request failed)"
  done
fi

echo "=== modelling apps on this Mac ==="
"$APP" --apps
echo "=== done: build $B ==="

#!/bin/bash
# Builds the demo for macOS with Igor (VM) and runs its self-test in the logged-in desktop session:  bash tools/mac/run_mac.sh [work folder]
# Igor's last step, signing the .app, fails over SSH (the keychain is locked), but the game data is done by then and the
# runner needs only that.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; N=GMWater; WORK="${1:-/tmp/gmwater}"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
BIN="$WORK/bin"; OUT="$WORK/out"; SAVE="$HOME/Library/Application Support/com.yoyogames.macyoyorunner"
rm -rf "${WORK:?}"; mkdir -p "$BIN" "$OUT" "$WORK/proj"; cp -R "$ROOT/source/GMWater_gml/." "$WORK/proj/"
(cd "$WORK" && "$RT/bin/igor/osx/arm64/Igor" -j=4 "--project=$WORK/proj/$N.yyp" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$WORK/cache" "--temp=$WORK/temp" \
    "--of=$BIN/game.ios" "--tf=$BIN/game.zip" -r=VM -- mac PackageZip > "$OUT/igor.log" 2>&1)
[ -f "$BIN/assets/game.ios" ] || { echo "COMPILE FAILED"; grep -i error "$OUT/igor.log" | head -20; exit 1; }
cp "$BIN/assets/game.ios" "$BIN/game.ios"; DATA="$BIN/game.ios"
find "$HOME/Library/Application Support" -maxdepth 2 -name 'gmwater_*' -delete 2>/dev/null
open -n -a "$RT/mac/YoYo Runner.app" --env GMWATER_AUTOTEST=1 --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$DATA"
for i in $(seq 1 "${SECONDS_MAX:-240}"); do sleep 1; LOG=$(find "$HOME/Library/Application Support" -maxdepth 2 -name gmwater_log.txt 2>/dev/null | head -1); [ -n "$LOG" ] && grep -q "RESULT=" "$LOG" && break; done
sleep 1; pkill -f "game $DATA"
[ -n "${LOG:-}" ] || { echo "NO LOG"; tail -30 "$OUT/runner.log"; exit 1; }
cp "$(dirname "$LOG")"/gmwater_* "$OUT/"; rm -f "$(dirname "$LOG")"/gmwater_*
cat "$OUT/gmwater_log.txt"

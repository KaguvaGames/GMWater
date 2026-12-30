#!/bin/bash
# Renders the showcase's film on the Mac, after run_mac.sh has built it: pictures in the runner's save folder, show/0000.png...
#     bash tools/mac/show_mac.sh 1|quick
D=/tmp/gmwater/bin/game.ios; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1); L=/tmp/gmwater/show.log
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/gmwater_show"; rm -rf "$S"; rm -f "$L"
open -n -a "$RT/mac/YoYo Runner.app" --stdout "$L" --stderr "$L" --env GMWATER_SHOW=${1:-1} --args -game "$D"
sleep 4; for i in $(seq 1500); do pgrep -f "game $D" >/dev/null || break; grep -q "ERROR in action\|###game_end" "$L" && break; sleep 1; done
grep -A9 "ERROR in action" "$L" | head -12; pkill -f "game $D"; echo "film done"

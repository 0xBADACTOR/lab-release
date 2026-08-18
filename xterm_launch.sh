#!/bin/bash
# Launch demo terminals with xterm: green-on-black, 9pt, wide cols (fits crack hex lines)
# ROOT = command/crack pane · EARWIG = sniff/airodump pane
export DISPLAY=:0
killwin() { xdotool search --name "$1" | head -1 | xargs -r xdotool windowkill 2>/dev/null; }
relaunch() {
  TITLE=$1; SES=$2; GEO=$3; W=$4; H=$5; X=$6; Y=$7
  killwin "$TITLE"
  sleep 1
  setsid nohup xterm -T "$TITLE" -fa 'DejaVu Sans Mono' -fs 9 -bg black -fg '#22c55e' -geometry "$GEO" -e tmux attach -t "$SES" >/dev/null 2>&1 < /dev/null &
  sleep 2
  WID=$(xdotool search --name "$TITLE" | head -1)
  [ -n "$WID" ] && xdotool windowsize "$WID" "$W" "$H" && xdotool windowmove "$WID" "$X" "$Y" && echo "$TITLE up ($GEO)"
}
# ensure sessions exist
tmux new-session -d -s root -x 100 -y 28 2>/dev/null
tmux new-session -d -s earwig -x 100 -y 34 2>/dev/null
tmux new-session -d -s lab 2>/dev/null
# ROOT (command pane, top) + EARWIG (sniff pane, bottom)
relaunch ROOT root 100x28 635 400 645 5
relaunch EARWIG earwig 100x34 635 560 645 480
echo "XTERM-10PT-DONE"

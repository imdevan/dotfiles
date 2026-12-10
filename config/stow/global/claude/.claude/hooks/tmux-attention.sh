#!/usr/bin/env bash
# Claude Code hook: flag the tmux window when Claude needs attention,
# restore it when you reply.
#   tmux-attention.sh on   -> play sound, suffix window name with 🔔
#   tmux-attention.sh off [pane]  -> restore original window name
#   (pane arg is used by tmux focus hooks, which have no $TMUX_PANE)
[[ -t 0 ]] || cat >/dev/null # drain hook JSON from stdin

mode="${1:-on}"
SOUND="/usr/share/sounds/freedesktop/stereo/complete.oga"
MARK=" 🔔"

if [[ "$mode" == "on" ]]; then
  (pw-play "$SOUND" 2>/dev/null || paplay "$SOUND" 2>/dev/null) &
fi

pane="${2:-$TMUX_PANE}"
[[ -n "$pane" ]] || exit 0
win=$(tmux display-message -p -t "$pane" '#{window_id}') || exit 0
orig=$(tmux show-options -wqv -t "$win" @claude_orig_name)

case "$mode" in
  on)
    if [[ -z "$orig" ]]; then
      name=$(tmux display-message -p -t "$win" '#{window_name}')
      tmux set-option -wq -t "$win" @claude_orig_name "$name"
      tmux rename-window -t "$win" "${name}${MARK}"
    fi
    ;;
  off)
    if [[ -n "$orig" ]]; then
      tmux rename-window -t "$win" "$orig"
      tmux set-option -wqu -t "$win" @claude_orig_name
    fi
    ;;
esac
exit 0

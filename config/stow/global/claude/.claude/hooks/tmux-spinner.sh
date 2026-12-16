#!/usr/bin/env bash
# Claude Code hook: animate a nerd font spinner in the tmux window name area
# while Claude is working.
#   tmux-spinner.sh start  -> (UserPromptSubmit / PostToolUse) start spinning
#   tmux-spinner.sh stop   -> (Stop / Notification / SessionEnd) clear spinner
# The spinner is exposed as the window option @claude_spin, which the
# window-status formats in ~/.tmux/scripts/responsive.sh render.
[[ -t 0 ]] || cat >/dev/null # drain hook JSON from stdin

mode="${1:-start}"
pane="$TMUX_PANE"
[[ -n "$pane" ]] || exit 0
win=$(tmux display-message -p -t "$pane" '#{window_id}' 2>/dev/null) || exit 0

# nerd font spinner (U+EE06-U+EE0B), listed per OS
if [[ "$(uname -s)" == Darwin ]]; then
  # literal glyphs: macOS bash 3.2 has no $'\uXXXX' support
  FRAMES=('' '' '' '' '' '')
else
  FRAMES=($'\uee06' $'\uee07' $'\uee08' $'\uee09' $'\uee0a' $'\uee0b')
fi
INTERVAL=0.15
pidfile="${XDG_RUNTIME_DIR:-/tmp}/claude-spinner-${win#@}.pid"

stop() {
  if [[ -f "$pidfile" ]]; then
    kill "$(cat "$pidfile")" 2>/dev/null
    rm -f "$pidfile"
  fi
  tmux set-option -wqu -t "$win" @claude_spin 2>/dev/null
}

# find the claude process that ran this hook, so the loop dies with it
claude_pid() {
  local p=$PPID
  while [[ -n "$p" && "$p" -gt 1 ]]; do
    [[ "$(ps -o comm= -p "$p")" == claude ]] && { echo "$p"; return; }
    p=$(ps -o ppid= -p "$p" | tr -d ' ')
  done
}

case "$mode" in
  stop)
    stop
    ;;
  start)
    # already spinning for this window
    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
      exit 0
    fi
    cpid=$(claude_pid)
    (
      trap 'tmux set-option -wqu -t "$win" @claude_spin 2>/dev/null; rm -f "$pidfile"' EXIT
      i=0
      while [[ -z "$cpid" ]] || kill -0 "$cpid" 2>/dev/null; do
        tmux set-option -wq -t "$win" @claude_spin "${FRAMES[i]}" 2>/dev/null || break
        i=$(((i + 1) % ${#FRAMES[@]}))
        sleep "$INTERVAL"
      done
    ) </dev/null >/dev/null 2>&1 &
    echo $! >"$pidfile"
    disown
    ;;
esac
exit 0

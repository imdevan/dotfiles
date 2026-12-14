#!/usr/bin/env bash
# Claude Code hook: ding once when Claude finishes a task you're not looking at,
# flag the tmux window, and restore it when you reply / focus it.
#   tmux-attention.sh arm    -> (UserPromptSubmit) a real task started
#   tmux-attention.sh done   -> (Stop) if armed and pane not focused: ding + 🔔
#   tmux-attention.sh mark   -> (Notification) 🔔 only, no sound, if not focused
#   tmux-attention.sh disarm -> (SessionStart / SessionEnd) e.g. after /clear
#   tmux-attention.sh off [pane] -> restore original window name
#   (pane arg is used by tmux focus hooks, which have no $TMUX_PANE)

mode="${1:-done}"
input=""
[[ -t 0 ]] || input=$(cat)
field() { [[ -n "$input" ]] && jq -r ".$1 // empty" <<<"$input" 2>/dev/null; }

SOUND="/usr/share/sounds/freedesktop/stereo/complete.oga"
MARK=" 🔔"
pane="${2:-$TMUX_PANE}"

sid=$(field session_id)
armfile="${XDG_RUNTIME_DIR:-/tmp}/claude-armed-${sid:-${pane#%}}"

# true when the pane is the active pane of the active window and a focused
# tmux client is showing it
focused() {
  [[ -n "$pane" ]] || return 1
  local active sess
  read -r active sess < <(tmux display-message -p -t "$pane" \
    '#{&&:#{pane_active},#{window_active}} #{session_name}' 2>/dev/null) || return 1
  [[ "$active" == 1 ]] || return 1
  tmux list-clients -t "$sess" -F '#{client_flags}' 2>/dev/null | grep -qw focused
}

mark_on() {
  [[ -n "$pane" ]] || return
  local win name
  win=$(tmux display-message -p -t "$pane" '#{window_id}') || return
  [[ -z "$(tmux show-options -wqv -t "$win" @claude_orig_name)" ]] || return
  name=$(tmux display-message -p -t "$win" '#{window_name}')
  tmux set-option -wq -t "$win" @claude_orig_name "$name"
  tmux rename-window -t "$win" "${name}${MARK}"
}

mark_off() {
  [[ -n "$pane" ]] || return
  local win orig
  win=$(tmux display-message -p -t "$pane" '#{window_id}') || return
  orig=$(tmux show-options -wqv -t "$win" @claude_orig_name)
  [[ -n "$orig" ]] || return
  tmux rename-window -t "$win" "$orig"
  tmux set-option -wqu -t "$win" @claude_orig_name
}

case "$mode" in
  arm)
    mark_off
    # local slash commands don't run a task worth a ding
    prompt=$(field prompt)
    if [[ "$prompt" =~ ^/(clear|compact|config|model|help|cost|status|resume|memory|permissions|hooks|context|usage|login|logout|theme|exit|rename|fast)([[:space:]]|$) ]]; then
      rm -f "$armfile"
    else
      : >"$armfile"
    fi
    ;;
  done)
    [[ -f "$armfile" ]] || exit 0 # nothing ran since the last ding
    rm -f "$armfile"
    focused && exit 0
    (pw-play "$SOUND" 2>/dev/null || paplay "$SOUND" 2>/dev/null) &
    mark_on
    ;;
  mark)
    focused || mark_on
    ;;
  disarm)
    rm -f "$armfile"
    ;;
  off)
    mark_off
    ;;
esac
exit 0

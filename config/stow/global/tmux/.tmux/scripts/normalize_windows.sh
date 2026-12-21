#!/bin/sh
# Renumber a session's windows so they're contiguous from base-index, keeping their order.
#   1 asdf  2 foo  5 bar  8 cars  ->  1 asdf  2 foo  3 bar  4 cars
#
# Usage: normalize_windows.sh [session]   (defaults to the current session)
# Called from the after-new-window hook in tmux.conf; window closes are handled
# by `renumber-windows on`.

session="${1:-$(tmux display-message -p '#{session_id}')}"

tmux move-window -r -t "$session" 2>/dev/null

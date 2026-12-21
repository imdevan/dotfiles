#!/usr/bin/env bash
# Open the URL under the mouse in the default browser.
# Usage: open_url_at_mouse.sh <pane_id> <mouse_x> <mouse_y> [hyperlink]
# Exits 0 if a URL was opened, 1 otherwise.

pane=$1 x=$2 y=$3 link=$4

open() { setsid -f xdg-open "$1" >/dev/null 2>&1; exit 0; }

# OSC 8 hyperlink under the mouse (e.g. ls --hyperlink, gcc, delta)
[[ -n $link ]] && open "$link"

[[ $x =~ ^[0-9]+$ && $y =~ ^[0-9]+$ ]] || exit 1

line=$(tmux capture-pane -p -t "$pane" -S "$y" -E "$y")
re='(https?|ftp|file)://[^][:space:]<>"`'\''(){}]+|www\.[^][:space:]<>"`'\''(){}]+'

offset=0
rest=$line
while [[ $rest =~ $re ]]; do
  url=${BASH_REMATCH[0]}
  prefix=${rest%%"$url"*}
  start=$((offset + ${#prefix}))
  end=$((start + ${#url}))
  if ((x >= start && x < end)); then
    url=${url%%[.,;:!?\'\"]}            # strip trailing punctuation
    [[ $url == www.* ]] && url="https://$url"
    open "$url"
  fi
  offset=$end
  rest=${line:offset}
done
exit 1

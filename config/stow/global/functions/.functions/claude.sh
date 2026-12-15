#!/bin/zsh
# cle: write the first prompt in nvim (insert mode), then start claude with it
# Usage: cle [words...]  -> words prefill the prompt, cursor at end of line
cle() {
  local f=$(mktemp --suffix=.md)
  if (( $# )); then
    print -r -- "$*" >"$f"
    nvim + -c 'startinsert!' "$f"
  else
    nvim -c 'startinsert' "$f"
  fi
  if [[ -s "$f" ]]; then claude "$(<"$f")"; else claude; fi
  rm -f "$f"
}

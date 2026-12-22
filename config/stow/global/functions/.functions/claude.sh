#!/bin/zsh
# cle: write the first prompt in nvim (insert mode), then start claude with it
# Usage: cle [words...]  -> words prefill the prompt, cursor at end of line
cle() {
  # temp dir instead of `mktemp --suffix`, which is GNU-only (missing on macOS)
  local dir f
  dir=$(mktemp -d) || return 1
  f="$dir/prompt.md"
  if (( $# )); then
    print -r -- "$*" >"$f"
    nvim + -c 'startinsert!' "$f"
  else
    nvim -c 'startinsert' "$f"
  fi
  if [[ -s "$f" ]]; then claude "$(<"$f")"; else claude; fi
  rm -rf "$dir"
}

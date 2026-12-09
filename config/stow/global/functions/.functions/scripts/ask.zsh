#!/usr/bin/env zsh

# Script: ask
# Description: ask agy a general question. that is not regarding any code base on machine.
# Type: script
# Alias: ask

source "$HOME/.functions/shared/colors.sh"
source "$HOME/.functions/shared/validators.sh"
source "$HOME/.functions/shared/join_args.sh"

main() {
  one_arg_required "$@" || return 1

  local question
  if [ $# -gt 1 ]; then
    question=$(join_args "$@")
  else
    question=$1
  fi

  echo "question: $question"

  # Run from an empty scratch dir so agy has no codebase to pull into context
  local hole="$HOME/agy_hole"
  mkdir -p "$hole"
  cd "$hole" || return 1

  local preprompt="This is a general question, not about any codebase or files on this machine. \
Do not read, search, or modify files. Answer concisely and directly."

  agy -p "$preprompt

Question: $question"
}

main "$@"

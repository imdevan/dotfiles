#!/usr/bin/env zsh

# Script: stylus
# Description: go to stylus dir then create style if passed or open it
#   stylus                 -> cd to stylus dir
#   stylus <slug>          -> open src/<slug>.user.css if it exists,
#                             else arg must be a domain: npm run new <domain-as-slug> <domain> stylus
#                             (dots become dashes: github.com -> github-com)
#   stylus <slug> <domain> -> npm run new <slug> <domain> stylus
# Type: script
# Alias: stylus
#
# Note: the alias sources this (not executes it) so the cd sticks in the calling shell.
#   Everything runs in an anonymous function so nothing leaks into that shell.

() {
  local dir="$HOME/Projects/userstyles/stylus"
  # hostname: dot-separated labels of [a-z0-9-] (no leading/trailing dash), alpha TLD
  local domain_re='^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$'

  _stylus_err() { print -u2 "stylus: $*"; }
  {
    # go stylus dir
    if ! cd "$dir" 2>/dev/null; then
      _stylus_err "stylus dir not found: $dir"
      return 1
    fi
    [[ -n "$TMUX" ]] && tmux rename-window "styl"

    # no args: exit after navigation
    (( $# == 0 )) && return 0

    if (( $# > 2 )); then
      _stylus_err "usage: stylus [slug|domain] [domain]"
      return 1
    fi

    local slug="${1%.user.css}"
    local domain="${2:-$slug}"
    # one arg: slug derived from the domain (new.js rejects dots)
    (( $# == 1 )) && slug="${slug//./-}"
    local file="src/$slug.user.css"

    # existing style: open it
    if (( $# == 1 )) && [[ -f "$file" ]]; then
      ${=EDITOR:-nvim} "$file"
      return
    fi

    if [[ -f "$file" ]]; then
      _stylus_err "style already exists: $file"
      return 1
    fi

    if [[ ! "$domain" =~ $domain_re ]]; then
      if (( $# == 1 )); then
        _stylus_err "no style '$1' and it is not a valid domain"
      else
        _stylus_err "invalid domain: $domain"
      fi
      return 1
    fi

    npm run --silent new "$slug" "$domain" stylus || return 1
    ${=EDITOR:-nvim} "$file"
  } always {
    unfunction _stylus_err
  }
} "$@"

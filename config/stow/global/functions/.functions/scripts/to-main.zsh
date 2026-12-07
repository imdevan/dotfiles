#!/usr/bin/env zsh

# Script: to-main butty
# Description: use gh, set branch to main. create if doesn't exist. set main as default branch for the repo. locally and remotely (if there is a difference)
# - [x] switch to local `main`, or track `origin/main`, or create `main` from HEAD
# - [x] push `main` to the remote (with upstream) if the remote doesn't have it
# - [x] set `main` as the default branch on GitHub via `gh repo edit` (only if different)
# - [x] set local `origin/HEAD` to `main` via `git remote set-head` (only if different)
# - [x] skip remote/gh steps gracefully when there's no remote or gh isn't available
# Type: script
# Alias: to-main

source "$HOME/.functions/shared/gummy.sh"

BRANCH="main"

main() {
  if ! git rev-parse --is-inside-work-tree &>/dev/null; then
    g_error "Not inside a git repository"
    return 1
  fi

  local remote
  remote="$(git remote | grep -qx origin && echo origin || git remote | head -1)"

  # 1. Switch to main (create if it doesn't exist)
  local current
  current="$(git branch --show-current)"

  if [[ "$current" == "$BRANCH" ]]; then
    g_info "Already on $BRANCH"
  elif git show-ref --verify --quiet "refs/heads/$BRANCH"; then
    git switch "$BRANCH" || return 1
    g_info "Switched to existing $BRANCH"
  else
    if [[ -n "$remote" ]]; then
      git fetch --quiet "$remote" "$BRANCH" 2>/dev/null
    fi
    if [[ -n "$remote" ]] && git show-ref --verify --quiet "refs/remotes/$remote/$BRANCH"; then
      git switch --track "$remote/$BRANCH" || return 1
      g_info "Created $BRANCH tracking $remote/$BRANCH"
    else
      git switch -c "$BRANCH" || return 1
      g_info "Created $BRANCH from ${current:-HEAD}"
    fi
  fi

  if [[ -z "$remote" ]]; then
    g_warn "No remote configured; skipping remote default branch setup"
    return 0
  fi

  # 2. Ensure main exists on the remote
  if ! git ls-remote --exit-code --heads "$remote" "$BRANCH" &>/dev/null; then
    git push -u "$remote" "$BRANCH" || return 1
    g_info "Pushed $BRANCH to $remote"
  elif [[ -z "$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)" ]]; then
    git branch --set-upstream-to="$remote/$BRANCH" "$BRANCH" &>/dev/null
  fi

  # 3. Remote default branch (GitHub)
  if ! command -v gh &>/dev/null; then
    g_warn "gh not installed; skipping remote default branch"
  else
    local remote_default
    remote_default="$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null)"
    if [[ -z "$remote_default" ]]; then
      g_warn "Could not read default branch from GitHub; skipping"
    elif [[ "$remote_default" != "$BRANCH" ]]; then
      gh repo edit --default-branch "$BRANCH" || return 1
      g_info "Remote default branch: $remote_default -> $BRANCH"
    else
      g_info "Remote default branch already $BRANCH"
    fi
  fi

  # 4. Local default branch (origin/HEAD)
  local local_default
  local_default="$(git symbolic-ref --quiet --short "refs/remotes/$remote/HEAD" 2>/dev/null)"
  local_default="${local_default#$remote/}"
  if [[ "$local_default" != "$BRANCH" ]]; then
    git remote set-head "$remote" "$BRANCH" >/dev/null || return 1
    g_info "Local $remote/HEAD: ${local_default:-unset} -> $BRANCH"
  else
    g_info "Local $remote/HEAD already $BRANCH"
  fi

  g_suc "On $BRANCH; default branch set to $BRANCH"
}

main "$@"

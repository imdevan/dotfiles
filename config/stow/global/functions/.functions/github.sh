
# TODO: clean up. possibly remove gac,gap, for lazygit. or move to individual scripts


# source $dotfile_dir/.gitVars
DEFAULT_BRANCH='development'
DEFAULT_ORIGIN='origin'

# Helper function to get the name of a repo
get_repo_name() {
  one_arg_required "$@" || return 1

  # Get the URL 
  local url="$1"
  local repo_name

  # Remove .git suffix if present
  url="${url%.git}"

  # Extract the part after the last slash or colon
  repo_name="${url##*/}"
  repo_name="${repo_name##*:}"

  echo "$repo_name"
}

# Calls git add, and git commit
function git_add_commit() {
  one_arg_required "$@" || return 1
  git add ${2:-"."} &&
  git commit -m "${1}"
}
alias gac="git_add_commit"

# Calls git add, git commit, and git push
# Takes commit message
function git_add_push() {
  one_arg_required "$@" || return 1

  git_add_commit "$@" &&
  git push
}
alias gap="git_add_push"

# Calls git add, git commit, and git push
# Takes commit message
function git_add_push_update() {
  if g_confirm 'Proceed with git add + commit + push "update"?'; then 
    git_add_commit "update" && git push
  else 
    g_dang "Canceled"
  fi

  }
alias gapu="git_add_push_update"



# Pulls down pull request from upstream and creates branch
function pull_request() {
  git fetch upstream pull/${1}/head:pr-${1} &&
    git checkout pr-${1} &&
    git remote prune upstream
}
alias pr="pull_request"

function delete_branches() {
  for i in "$@"; do git branch -d $i; done
}
alias gbd="delete_branches"

function force_delete_branches() {
  for i in "$@"; do git branch -D $i; done
}
alias gbd!="force_delete_branches"

function new_repo() {
  local repo_name=${PWD##*/}
  local username=$(gh api user --jq '.login')
  local ORIGIN="git@github.com:${username}/${repo_name}.git"

  git init -b main
  git add .
  git commit -m 'first commit :tada:'
  git branch -M main

  # Create the repo on GitHub if it doesn't exist
  if ! gh repo view "${username}/${repo_name}" >/dev/null 2>&1; then
    gh repo create "$repo_name" "$visibility" --source=. || return 1
  else
    echo "Repository ${username}/${repo_name} already exists on GitHub. Skipping creation..."
  fi

  # Ensure origin exists and uses SSH URL
  if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$ORIGIN"
  else
    git remote add origin "$ORIGIN"
  fi

  git push -u origin main
  gh repo edit "${username}/${repo_name}" --default-branch main
  echo ${green}New Repo Created at $ORIGIN${reset}
}
alias gnr='new_repo'

function git_reset() {
  git fetch
  local _BRANCH=${DEFAULT_BRANCH}
  local _ORIGIN=${DEFAULT_ORIGIN}

  if [ -d "$1"]; then
    _BRANCH=$1
    if [ -d "$2"]; then
      _ORIGIN=$2
    fi
  fi

  echo `git reset --hard ${DEFAULT_ORIGIN}/${DEFAULT_BRANCH}`
  git reset --hard ${DEFAULT_ORIGIN}/${DEFAULT_BRANCH}
}
alias gr!="git_reset"

function git_clone() {
  one_arg_required "$@" || return 1

  local repo_input="${1}"
  local branch=""

  # Strip query parameters and hash fragments from the URL
  repo_input="${repo_input%%#*}"  # Remove everything from # onwards
  repo_input="${repo_input%%\?*}"  # Remove everything from ? onwards

  # If /tree/ is present, extract the branch and strip it from the URL
  if [[ "$repo_input" == */tree/* ]]; then
    branch="${repo_input#*/tree/}"
    repo_input="${repo_input%%/tree/*}"
  fi

  # Navigate to the directory
  local repo_name=""

  # If only one argument is passed, use the input and extract repo name from it
  if [ "$#" -eq 1 ]; then
    gh repo clone "$repo_input"
    repo_name=$(get_repo_name "$repo_input")
  # Otherwise use the first arg as repo input and second arg as directory name
  elif [ "$#" -eq 2 ]; then
    gh repo clone "$repo_input" "${2}"
    repo_name="${2}"
  fi

  # Navigate to repo
  cd "$repo_name" || return 1

  # If a branch was specified in the URL, check it out
  if [[ -n "$branch" ]]; then
    git checkout "$branch" && git pull
  fi
}
alias gcl="git_clone"

# Shows changed files (name only)
function git_changes() {
  # Print out changes in a nice format
  local changes=$(git ls-files -m)
  local additions=$(git ls-files -o --exclude-standard)
  
  if [ -z "$changes" ] && [ -z "$additions" ]; then
    echo "\n${green}No changes${reset} 🥳\n"
    return 0
  fi

  if [ -n "$changes" ]; then
    echo ""
    echo "Changes:"
    echo "--------------------------------"
    echo "${yellow}$changes${reset}"
    echo "--------------------------------"
  fi

  if [ -n "$additions" ]; then
    echo ""
    echo "Untracked:"
    echo "--------------------------------"
    echo "${green}$additions${reset}"
    echo "--------------------------------"
  fi
}
alias gch="git_changes"
alias changes="git_changes"

# function to lazily add commit and push 
function lazy_push() {
  # Check if argument is provided
  if [ -z "$1" ]; then
    echo "Usage: lazy_push <file_path>"
    echo "Example: lazy_push 'config/stow/aerospace/*'"
    return 1
  fi

  # Generate commit message based on file path
  local file_path="$1"
  local commit_message=""
  local fomatted_commit_message="" 

  # Remove trailing slash if present
  file_path=$(echo "$file_path" | sed 's/\/$//')
  # echo 'file path after removing trailing slash: ' $file_path
  # Remove trailing asterisks if present
  file_path=$(echo "$file_path" | sed 's/\*$//')
  # echo 'file path after removing asterisks: ' $file_path
  
  # Split the path into parts using parameter expansion
  path_parts=(${(s:/:)file_path})
  
  # echo 'path parts: ' ${path_parts[@]}
  
  # Get the last part (file or folder name)
  local last_part="${path_parts[-1]}"
  # echo 'last part: ' $last_part
  
  # Get the first part (first folder)
  local first_part="${path_parts[1]}"
  # echo 'first part: ' $first_part
  
  # Remove file extension from last part if it's a file
  last_part=$(echo "$last_part" | sed 's/\.[^.]*$//')
  # echo 'last part after removing file extension: ' $last_part
  
  # Generate commit message
  if [[ ${#path_parts[@]} -eq 1 ]]; then
    # Single file/folder
    commit_message="${last_part}"
  else
    # Multiple parts: "{last_part} {first_part}"
    commit_message="${last_part} ${first_part}"
  fi

  # Check if second argument is provided and modify commit message accordingly
  if [[ -n "$2" && ("$2" == "a" || "$2" == "add") ]]; then
    fomatted_commit_message="${blue}add ${reset}${commit_message#update }"
    commit_message="add ${commit_message#update }"
  elif [[ -n "$2" && ("$2" == "aa") ]]; then
    fomatted_commit_message="${blue}add ${reset}${commit_message#update }"
    commit_message="add ${commit_message#update }"

    # Remove trailing 's' from commit message if present
    fomatted_commit_message=$(echo "$fomatted_commit_message" | sed 's/s$//')
    commit_message=$(echo "$commit_message" | sed 's/s$//')
  elif [[ -n "$2" && ("$2" == "s" || "$2" == "sub" || "$2" == "subtract") ]]; then
    fomatted_commit_message="${red}remove ${reset}${commit_message#update }"
    commit_message="remove ${commit_message#update }"
  elif [[ -n "$2" ]]; then
    fomatted_commit_message="$2"
    commit_message="$2"
  else
    fomatted_commit_message="${yellow} update ${reset} ${commit_message#update }"
    commit_message="update ${commit_message#update }"
  fi


  # todo: probably a good candidate for go commander style cli tool to add flags  
  #  such that if -s or similar is passed it will remove the s from the "last_part" 
  #  before generating a a message

  # Add, commit, and push
  git add $1 &&
  git commit -m $commit_message &&
  git push 

  # Print out commit message
  echo " \n"
  echo "${green}Lazy pushed 🎉${reset}"
  echo "${orange}commit message: ${reset}${fomatted_commit_message}${reset}"
  echo " \n"
}
alias lgap="lazy_push"

# Function: lcs
# Description: Super lazy git management for stow files
# Usage: lcs [arguments]
# Alias: l
function lazy_push_config_stow() {
    lazy_push config/stow/$1
}
# alias lcs="lazy_push_config_stow"
alias clgap="lazy_push_config_stow"

# Function: push current branch
function push_current_branch() {
  # Ensure we're in a git repo
  if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "Not a git repository" >&2
    return 1
  fi

  # Get the current branch name
  branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD)

  # Ensure we actually got a branch name
  if [ -z "$branch" ]; then
    echo "Unable to determine branch name" >&2
    return 1
  fi

  echo "Pushing branch '$branch' to origin..."
  git push --set-upstream origin "$branch"
}
alias pcb="push_current_branch"

# Function: checkout_and_set_upstream
# Description: checkout branch and push to upstream branch with the same name
# Usage: checkout_and_set_upstream feature-branch-name
function checkout_and_set_upstream () {
  git checkout -b "$1"

  git push --set-upstream upstream "$1"
}
alias casu="checkout_and_set_upstream"


# Function: create_repo
# Description: 
#   Creates a new repo for the current project
#     then moves the current remote origin to upstream if present
#     then sets the current branch to origin / main of the new repo
#     then enables github pages a -p flag is passed
#     creates a private repo if --private or -r is passed (public by default)
# Usage:
#   create_repo new-repo-name [-p] [-r] # Creates new repo "new-repo-name"
#   create_repo -p new-repo-name        # Creates repo with pages enabled
#   create_repo --private new-repo-name # Creates a private repo
#
function create_repo () {
  local repo_name=""
  local enable_pages=false
  local visibility="--public"
  
  # Parse arguments for repo name and flags
  for arg in "$@"; do
    case "$arg" in
      -p) enable_pages=true ;;
      -r|--private) visibility="--private" ;;
      *) repo_name="$arg" ;;
    esac
  done
  
  if [ -z "$repo_name" ]; then
    echo "Usage: create_repo <repo-name> [-p] [-r|--private]"
    return 1
  fi
  
  
  # 1. Set current origin to upstream if present (before creating new origin)
  if git remote get-url origin > /dev/null 2>&1; then
    local old_origin=$(git remote get-url origin)
    if git remote get-url upstream > /dev/null 2>&1; then
      git remote remove upstream
    fi
    if git remote rename origin upstream; then
      echo "Moved existing origin to upstream: $old_origin"
    else
      echo "Failed to rename origin to upstream" >&2
      return 1
    fi
  fi

  # 2. Create the repo if it doesn't exist and set SSH remote
  local username=$(gh api user --jq '.login')
  if ! gh repo view "${username}/${repo_name}" >/dev/null 2>&1; then
    gh repo create "$repo_name" "$visibility" --source=. --remote=origin --push
    if [ $? -ne 0 ]; then
      echo "Failed to create repository"
      return 1
    fi
  else
    echo "Repository ${username}/${repo_name} already exists on GitHub. Skipping creation..."
  fi
  
  # Ensure origin exists and uses SSH URL
  if ! git remote get-url origin > /dev/null 2>&1; then
    git remote add origin "git@github.com:${username}/${repo_name}.git"
  else
    git remote set-url origin "git@github.com:${username}/${repo_name}.git"
  fi
  
  # Set main as default branch on GitHub
  gh repo edit "${username}/${repo_name}" --default-branch main
  
  # 3. Set created repo to origin main
  # The gh repo create command already sets up origin, so we just need to ensure main branch
  local current_branch=$(git symbolic-ref --short HEAD 2>/dev/null)
  if [ "$current_branch" != "main" ]; then
    git branch -M main
  fi
  git push -u origin main
  
  # 4. Enable GitHub Pages to build from GitHub Actions
  enable_pages "$repo_name"
  
  # 5. Optionally enable pages on repo if flag present (legacy support)
  if [ "$enable_pages" = true ]; then
    echo "GitHub Pages already enabled"
  fi
  
  echo "Repository created successfully: ${repo_name}"
}

alias gcr="create_repo"

function enable_pages () {
  local repo_name="$1"
  
  if [ -z "$repo_name" ]; then
    echo "Usage: enable_pages <repo-name>"
    return 1
  fi
  
  local username=$(gh api user --jq '.login')
  
  gh api \
    --method POST \
    -H "Accept: application/vnd.github+json" \
    "/repos/${username}/${repo_name}/pages" \
    -f build_type="workflow"
  
  if [ $? -eq 0 ]; then
    echo "GitHub Pages enabled from GitHub Actions at https://${username}.github.io/${repo_name}"
  else
    echo "Failed to enable GitHub Pages. It may already be enabled."
  fi
}

function git_to_ssh() {
  # convert current origin url to ssh url
  local origin_url=$(git remote get-url origin 2>/dev/null)

  if [ -z "$origin_url" ]; then
    echo "No origin remote found" >&2
    return 1
  fi

  if [[ "$origin_url" == git@* ]]; then
    echo "Origin already uses SSH: $origin_url"
    return 0
  fi

  if [[ ! "$origin_url" =~ ^(https?|ssh)://([^@/]+@)?([^/:]+)(:[0-9]+)?/(.+)$ ]]; then
    echo "Unrecognized origin URL: $origin_url" >&2
    return 1
  fi

  # bash uses BASH_REMATCH, zsh uses match (unless BASH_REMATCH is set)
  # note: don't name a variable `path` -- in zsh it's tied to $PATH
  local host repo_path
  if [ -n "$ZSH_VERSION" ] && [[ ! -o BASH_REMATCH ]]; then
    host="${match[3]}"
    repo_path="${match[5]}"
  else
    host="${BASH_REMATCH[3]}"
    repo_path="${BASH_REMATCH[5]}"
  fi

  repo_path="${repo_path%/}"
  [[ "$repo_path" == *.git ]] || repo_path="${repo_path}.git"

  local ssh_url="git@${host}:${repo_path}"
  git remote set-url origin "$ssh_url" || return 1
  g_suc "Origin updated: $origin_url -> $ssh_url"
}
alias gssh=git_to_ssh

function git_origin() {
  # with an argument: set it as the origin url (ssh or https only)
  # without: get origin url and copy to clipboard
  if [ $# -gt 0 ]; then
    local new_url="$1"
    local url_regex='^(https://([^@/[:space:]]+@)?[^/:[:space:]]+(:[0-9]+)?/|ssh://([^@/[:space:]]+@)?[^/:[:space:]]+(:[0-9]+)?/|git@[^/:[:space:]]+:)[^[:space:]]+/[^[:space:]]+$'

    if [[ ! "$new_url" =~ $url_regex ]]; then
      echo "Invalid git URL (expected SSH or HTTPS): $new_url" >&2
      return 1
    fi

    if git remote get-url origin >/dev/null 2>&1; then
      git remote set-url origin "$new_url" || return 1
    else
      git remote add origin "$new_url" || return 1
    fi

    g_suc "Origin set to: $new_url"
    return 0
  fi

  local origin_url=$(git remote get-url origin 2>/dev/null)
  
  if [ -z "$origin_url" ]; then
    echo "No origin remote found" >&2
    return 1
  fi
  
  echo "$origin_url" | omni_copy
  g_suc "Origin URL copied to clipboard: $origin_url"
}
alias gio=git_origin

alias copy_branch="git branch --show-current OC"
alias cb=copy_branch


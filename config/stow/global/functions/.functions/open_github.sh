#!/bin/sh

# Function: open_github
# Description: Opens the github url of the current repo
# Usage: open_github [arguments]
# Alias: og

function open_github() {
    local remote_arg=${1:-origin}
    local remote

    if [[ "$remote_arg" == "u" || "$remote_arg" == "up" ]]; then
        remote="upstream"
    else
        remote="$remote_arg"
    fi

    # Get the remote origin URL
    local remote_url=$(git config --get remote."$remote".url)

    if [ -z "$remote_url" ]; then
        echo "Error: Remote '$remote' not found."
        return 1
    fi

    # Convert SSH URL to HTTPS if needed
    if [[ $remote_url == *"git@"* ]]; then
        remote_url=${remote_url/git@github.com:/https://github.com/}
    fi

    # Remove .git suffix if present
    remote_url=${remote_url%.git}

    # Open URL in default browser
    if [[ "$OSTYPE" == "darwin"* ]]; then
        open "$remote_url"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        xdg-open "$remote_url"
    else
        echo "Unsupported operating system"
        return 1
    fi
}

# Create alias
alias og="open_github"

# Function: open_pages
# Description: Open github pages for project
# Usage: open_pages [arguments]
# Alias: op

function open_pages() {
    local remote_arg=${1:-origin}
    local remote

    if [[ "$remote_arg" == "u" || "$remote_arg" == "up" ]]; then
        remote="upstream"
    else
        remote="$remote_arg"
    fi

    local remote_url=$(git config --get remote."$remote".url)

    if [ -z "$remote_url" ]; then
        echo "Error: Remote '$remote' not found."
        return 1
    fi

    # Normalize to "owner/repo" (handles git@github.com:o/r, ssh://git@github.com/o/r, https://github.com/o/r)
    local path=${remote_url%.git}
    path=${path#*github.com[:/]}

    local owner=${path%%/*}
    local repo=${path#*/}

    if [[ -z "$owner" || -z "$repo" || "$owner" == "$path" ]]; then
        echo "Error: Could not parse GitHub owner/repo from '$remote_url'."
        return 1
    fi

    # User/org site repos (<owner>.github.io) are served from the root
    local owner_lc=$(printf '%s' "$owner" | tr '[:upper:]' '[:lower:]')
    local repo_lc=$(printf '%s' "$repo" | tr '[:upper:]' '[:lower:]')
    local pages_url
    if [[ "$repo_lc" == "$owner_lc.github.io" ]]; then
        pages_url="https://$repo_lc"
    else
        pages_url="https://$owner_lc.github.io/$repo"
    fi

    if [[ "$OSTYPE" == "darwin"* ]]; then
        open "$pages_url"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        xdg-open "$pages_url"
    else
        echo "Unsupported operating system"
        return 1
    fi
}

# Create alias
alias op="open_pages"

#!/usr/bin/env bash
# Set up a new machine (Fedora, Ubuntu, WSL). Asks before each action and
# skips what is already done, so it is safe to run again.
# On a new machine, without a clone:
#   curl -fsSL https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh | bash
# To undo everything, asking before each step (add: -s -- --undo):
#   curl -fsSL https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh | bash -s -- --undo
set -eu

REPO_URL=https://github.com/jotavare/dotfiles.git
DOTFILES=${DOTFILES:-$HOME/.dotfiles} # where the clone goes

export HOMEBREW_NO_ENV_HINTS=1 # hide "Hide these hints with ..." lines
BREW=/home/linuxbrew/.linuxbrew/bin/brew
BREW_LINE="eval \"\$($BREW shellenv)\""
BREW_NOTE="# Homebrew: lets this shell find brew and the tools it installs (added by bootstrap.sh)"
SETUP_NOTE="# Shell setup: aliases, prompt and tool hooks (added by bootstrap.sh)"

# ask "question" "y/n": asks until the answer is one of the choices, prints it.
ask() {
    local answer
    while true; do
        # Read from the keyboard: with "curl ... | bash", stdin is this script.
        if { exec 9</dev/tty; } 2>/dev/null; then
            while read -r -t 0.1 _ <&9; do :; done # drop keys pressed before the question
            read -rp "$1 [$2] " answer <&9 || exit 1 # no input: ends this $(ask) only, the caller reads "no"
            exec 9<&-
        else
            echo "$1 [$2] n (no terminal)" >&2; echo n; return # stdin may be this script
        fi
        # One of the choices exactly: "y/n" itself is not an answer.
        if [ -n "$answer" ] && [[ $answer != */* && "/$2/" == *"/$answer/"* ]]; then
            echo "$answer"
            return
        fi
        echo "Answer ${2//\// or }." >&2
    done
}

# The folder of this script when it runs from a file. Empty when it comes from
# curl: then the current folder must not count, even if it has a Brewfile.
here=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fi

# --undo: remove the ~/.bashrc and ~/.gitconfig lines this script added, asking
# before each one. Then print the commands to remove Homebrew and its tools, Docker, the
# data the tools left, and the repo: you run them. It keeps your git name and
# email, and the system packages Homebrew needs (git, gcc, ...): other programs
# may use them.
if [ "${1:-}" = --undo ]; then
    # From curl: hand over to the clone, so the undo matches what it installed.
    if [ -z "$here" ] && [ -f "$DOTFILES/bootstrap.sh" ]; then
        if { : </dev/tty; } 2>/dev/null; then exec bash "$DOTFILES/bootstrap.sh" --undo </dev/tty; fi
        exec bash "$DOTFILES/bootstrap.sh" --undo # no terminal: every question gets "n"
    fi
    # The repo: the folder of this script if it is a clone, else $DOTFILES.
    repo=$here
    [ -n "$repo" ] && [ -f "$repo/Brewfile" ] || repo=$DOTFILES
    setup_line="[ -f \"$repo/bashrc.sh\" ] && . \"$repo/bashrc.sh\""
    # Only the exact lines that this script writes, and the blank line before them.
    grep -qxF -e "$BREW_NOTE" -e "$BREW_LINE" -e "$SETUP_NOTE" -e "$setup_line" ~/.bashrc 2>/dev/null ||
        echo ".bashrc: no lines from this script (repo: $repo)"
    if grep -qxF -e "$BREW_NOTE" -e "$BREW_LINE" -e "$SETUP_NOTE" -e "$setup_line" ~/.bashrc 2>/dev/null &&
        [ "$(ask "Remove the Homebrew and shell setup lines from ~/.bashrc?" y/n)" = y ]; then
        tmp=$(mktemp)
        L1=$BREW_NOTE L2=$BREW_LINE L3=$SETUP_NOTE L4=$setup_line awk '
            BEGIN { for (i = 1; i <= 4; i++) drop[ENVIRON["L" i]] = 1 }
            $0 in drop { if (blanks) blanks--; next } # also drop the one blank line before it
            $0 == "" { blanks++; next }               # hold blank lines until the next line
            { for (; blanks; blanks--) print ""; print }
            END { for (; blanks; blanks--) print "" }' ~/.bashrc >"$tmp"
        cat "$tmp" >~/.bashrc # write into the same file: a symlink stays a symlink
        rm -f "$tmp"
        echo ".bashrc: lines removed"
    fi
    git config --global --get-all include.path 2>/dev/null | grep -qxF "$repo/gitconfig" ||
        echo ".gitconfig: no link from this script (repo: $repo)"
    if git config --global --get-all include.path 2>/dev/null | grep -qxF "$repo/gitconfig" &&
        [ "$(ask "Remove the link to the shared git settings from ~/.gitconfig?" y/n)" = y ]; then
        git config --global --fixed-value --unset include.path "$repo/gitconfig"
        echo ".gitconfig: link removed"
    fi
    # gh auth setup-git writes two entries per host: an empty helper, then gh's.
    if git config --global --get-all credential.https://github.com.helper 2>/dev/null | grep -q 'gh auth git-credential' &&
        [ "$(ask "Remove the GitHub login (gh) from ~/.gitconfig?" y/n)" = y ]; then
        for host in github.com gist.github.com; do
            key="credential.https://$host.helper"
            # Remove each "!<path>/gh auth git-credential" entry, by its exact text.
            git config --global --get-all "$key" 2>/dev/null | grep -E '^!(.*/)?gh auth git-credential$' |
                while IFS= read -r value; do
                    git config --global --fixed-value --unset-all "$key" "$value"
                done
            # The empty entry gh wrote before it: only if nothing else is left.
            if ! git config --global --get-all "$key" 2>/dev/null | grep -q .; then
                git config --global --unset-all "$key" 2>/dev/null || true
            fi
        done
        echo ".gitconfig: GitHub login removed"
    fi
    # Homebrew and every tool it installed: printed, you run it.
    brew_cmds=""
    if [ -x "$BREW" ]; then
        mapfile -t tools < <({ "$BREW" list -1 --formula --installed-on-request; "$BREW" list -1 --cask; } 2>/dev/null)
        listed=$(sed -nE 's/^(brew|cask) "([^"]*\/)?([^"]*)".*/\3/p' "$repo/Brewfile" 2>/dev/null || true)
        others=0
        for t in "${tools[@]}"; do
            grep -qxF -- "$t" <<<"$listed" || others=$((others + 1))
        done
        brew_cmds="Homebrew and ALL its tools (${#tools[@]}, of which $others not from Brewfile):"
    fi
    # Data the tools wrote in your home: settings, logins, caches. Only printed:
    # you decide what to delete.
    left=""
    for entry in starship:.cache/starship zoxide:.local/share/zoxide gh:.config/gh \
        helm:.cache/helm helm:.config/helm helm:.local/share/helm k9s:.config/k9s \
        k9s:.local/share/k9s lazygit:.config/lazygit az:.azure gcloud:.config/gcloud \
        go:go go:.cache/go-build uv:.cache/uv uv:.local/share/uv npm:.npm \
        dotnet:.dotnet dotnet:.nuget vault:.vault-token copilot:.copilot; do
        [ -e "$HOME/${entry#*:}" ] && left+=$(printf '\n  ~/%-22s (%s)' "${entry#*:}" "${entry%%:*}")
    done
    if [ -n "$left" ]; then
        echo
        echo "Data the tools left (settings, logins, caches). Delete what you do not want:$left"
        echo "  For example: rm -rf ~/.cache/starship"
    fi
    if [ -n "$brew_cmds" ] || [ -d /home/linuxbrew ]; then
        echo
        echo "${brew_cmds:-Homebrew leftovers:}"
        # shellcheck disable=SC2016 # printed for you to run, not run here
        [ -z "$brew_cmds" ] || echo '  bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/uninstall.sh)"'
        echo "  sudo rm -rf /home/linuxbrew    # what Homebrew leaves behind"
    fi
    # Docker: printed only if this script installed it (a marker in .git), with
    # the packages that are installed now. Docker you had before is not listed.
    me=$(id -un)
    if [ -f "$repo/.git/bootstrap-installed-docker" ]; then
        if command -v dpkg-query >/dev/null; then
            docker_pkgs=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 2>/dev/null |
                awk '$1 == "ii" && $2 ~ /^(docker-|containerd\.io$)/ { print $2 }' | paste -sd ' ')
            docker_rm="sudo apt-get purge $docker_pkgs"
            docker_repo="/etc/apt/sources.list.d/docker.list /etc/apt/keyrings/docker.asc"
        else
            docker_pkgs=$(rpm -qa --qf '%{NAME}\n' | grep -E '^(docker-|containerd\.io$)' | paste -sd ' ' || true)
            docker_rm="sudo dnf remove $docker_pkgs"
            docker_repo="/etc/yum.repos.d/docker-ce.repo /etc/yum.repos.d/docker-ce-staging.repo"
            docker_repo+=" /var/cache/libdnf5/docker-ce-* /usr/libexec/docker /usr/share/docker-ce"
        fi
        echo
        echo "Docker Engine (this script installed it):"
        [ -z "$docker_pkgs" ] || echo "  $docker_rm"
        echo "  sudo rm -rf /var/lib/docker /var/lib/containerd   # deletes ALL images, containers and volumes"
        echo "  sudo rm -rf $docker_repo   # Docker's package repository and what is left of it"
        getent group docker >/dev/null && echo "  sudo groupdel docker   # the docker group, with every member"
    elif [ -f "$repo/.git/bootstrap-added-docker-group" ] && id -nG "$me" | grep -qw docker; then
        echo
        echo "Docker group (this script added you; it gives root-level access):"
        echo "  sudo gpasswd -d $me docker"
    fi
    # The repo: you delete it yourself, so this script never removes your work.
    if [ -d "$repo/.git" ]; then
        unsafe=$(
            git -C "$repo" status --porcelain --ignored
            git -C "$repo" stash list
            # Branches with commits that are not on GitHub: ahead, gone, or no upstream.
            git -C "$repo" for-each-ref --format='%(upstream)|%(upstream:track)' refs/heads |
                grep -E '^\||ahead|gone' || true
        )
        echo
        [ -z "$unsafe" ] || echo "Warning: $repo has files or commits that rm would lose (changes, ignored files, stashes or unpushed branches)."
        echo "Last step, delete the repo yourself: rm -rf $(printf '%q' "$repo")"
    fi
    echo "Open a new terminal to finish."
    exit 0
fi

# 0. The repo: started from curl, this script has no Brewfile next to it.
#    Then clone the repo and run the clone's bootstrap.sh instead.
if [ -z "$here" ] || [ ! -f "$here/Brewfile" ]; then
    cd "$HOME" # the current folder may be gone, and git needs a real one
    if [ -e "$DOTFILES" ] && [ ! -f "$DOTFILES/bootstrap.sh" ]; then
        echo "$DOTFILES exists but is not this repo. Move it, or pick another folder:" >&2
        echo "  curl -fsSL https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh | DOTFILES=~/other-folder bash" >&2
        exit 1
    fi
    if [ -e "$DOTFILES" ]; then
        git -C "$DOTFILES" pull --ff-only || echo "Could not update $DOTFILES, using it as it is"
    else
        [ "$(ask "Clone the dotfiles to $DOTFILES?" y/n)" = y ] || exit 0
        if ! command -v git >/dev/null; then
            if command -v apt-get >/dev/null; then
                sudo apt-get update && sudo apt-get install -y git
            else
                sudo dnf install -y git
            fi
        fi
        git clone "$REPO_URL" "$DOTFILES"
    fi
    if { : </dev/tty; } 2>/dev/null; then exec "$DOTFILES/bootstrap.sh" </dev/tty; fi # the keyboard
    exec "$DOTFILES/bootstrap.sh" </dev/null # no terminal: every question gets "n"
fi
cd "$here"

# 1. Homebrew, and the system packages it needs.
if [ -x "$BREW" ]; then
    echo "Homebrew: already installed"
elif [ "$(ask "Install Homebrew?" y/n)" = y ]; then
    if command -v apt-get >/dev/null; then
        sudo apt-get update
        sudo apt-get install -y build-essential procps curl file git
    else
        sudo dnf install -y gcc gcc-c++ make procps-ng curl file git
    fi
    NONINTERACTIVE=1 bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
if [ ! -x "$BREW" ]; then # the next steps need Homebrew
    echo "No Homebrew, so the shell setup, tools and git steps are skipped. Run this again to add them."
    exit 0
fi

# 2. brew in every new terminal.
if grep -qxF "$BREW_LINE" ~/.bashrc 2>/dev/null; then
    echo ".bashrc: brew line already there"
elif [ "$(ask "Add brew to ~/.bashrc, so new terminals find it?" y/n)" = y ]; then
    printf '\n%s\n%s\n' "$BREW_NOTE" "$BREW_LINE" >>~/.bashrc
fi

# 3. Shell setup (aliases, prompt, fzf, zoxide, ...): bashrc.sh in this repo.
#    ~/.bashrc gets one line that loads it, so later changes need no new line.
SETUP_LINE="[ -f \"$PWD/bashrc.sh\" ] && . \"$PWD/bashrc.sh\""
if grep -qxF "$SETUP_LINE" ~/.bashrc 2>/dev/null; then
    echo ".bashrc: shell setup line already there"
elif [ "$(ask "Add shell setup to ~/.bashrc (aliases, prompt, fzf, zoxide)?" y/n)" = y ]; then
    printf '\n%s\n%s\n' "$SETUP_NOTE" "$SETUP_LINE" >>~/.bashrc
fi

# 4. Tools: every tool in Brewfile, as one gum list. Installed tools start
#    ticked; untick one to uninstall it (asks first).
eval "$("$BREW" shellenv)"
command -v gum >/dev/null || brew install gum

installed=$(
    brew list -1 --formula
    brew list -1 --cask
)
declare -A line_of
labels=() ticked=()
while IFS= read -r line; do
    full=$(sed -E 's/^[a-z]+ "([^"]*)".*/\1/' <<<"$line") # hashicorp/tap/vault
    name=${full##*/}                                      # vault
    note=$(sed -nE 's/.*# *//p' <<<"$line" | tr -d ,)     # gum splits --selected on commas
    label=$(printf '%-16s %s' "$name" "$note" | sed 's/ *$//')
    labels+=("$label")
    line_of[$label]=$line
    if grep -qx "$name" <<<"$installed"; then ticked+=("$label"); fi
done < <(grep -E '^(brew|cask) ' Brewfile)

chosen=$(gum choose --no-limit --height=25 --header="Tools" \
    --selected="$(
        IFS=,
        echo "${ticked[*]}"
    )" "${labels[@]}") || chosen=$(printf '%s\n' "${ticked[@]}") # Esc: change nothing

todo=""
while IFS= read -r label <&3; do
    [ -n "$label" ] || continue
    printf '%s\n' "${ticked[@]}" | grep -qxF "$label" && continue # already installed
    line=${line_of[$label]}
    full=$(sed -E 's/^[a-z]+ "([^"]*)".*/\1/' <<<"$line")
    case $full in */*/*) # from a vendor's tap: Homebrew loads it only if trusted
        tap=${full%/*}
        if [ "$(ask "$full comes from the $tap tap, not from Homebrew. Trust it?" y/n)" = n ]; then
            continue
        fi
        brew tap "$tap"
        if [ "${line%% *}" = cask ]; then brew trust --cask "$full"; else brew trust --formula "$full"; fi
        ;;
    esac
    todo+="$line"$'\n'
done 3<<<"$chosen"

if [ -n "$todo" ]; then
    # --verbose: brew bundle hides the install output until the end without it.
    printf '%s' "$todo" | awk 'NF && !seen[$0]++' | brew bundle --verbose --file=- ||
        echo "Tools: some were not installed (see the messages above)"
fi

# Unticked tools that are installed: ask, then uninstall.
for label in "${ticked[@]}"; do
    grep -qxF "$label" <<<"$chosen" && continue # still ticked
    name=${label%% *}
    [ "$(ask "Uninstall $name?" y/n)" = y ] || continue
    if [ "${line_of[$label]%% *}" = cask ]; then kind=--cask; else kind=--formula; fi
    brew uninstall "$kind" "$name" || echo "$name: not uninstalled (see the message above)"
done

# 5. Newer versions of installed tools: a gum list, all ticked.
mapfile -t outdated < <(brew outdated --verbose) # "curl (8.23.0) < 8.24.0"
if [ ${#outdated[@]} -eq 0 ]; then
    echo "Tools: all up to date"
else
    chosen=$(gum choose --no-limit --height=25 --header="Upgrade" --selected="*" "${outdated[@]}") || chosen="" # Esc: no upgrade
    names=$(awk '{print $1}' <<<"$chosen" | paste -sd ' ')
    # shellcheck disable=SC2086 # one word per tool name
    [ -z "$names" ] || brew upgrade $names
fi

# 6. Docker Engine and Compose, from docker.com: a system service, so not from
# Homebrew. Docker's own script adds its package repository and starts it.
# Markers in .git tell --undo what this script did, and go away with the repo.
mark() { if [ -d "$PWD/.git" ]; then : >"$PWD/.git/bootstrap-$1"; fi; }
me=$(id -un)
if command -v docker >/dev/null; then
    echo "Docker: already installed"
    docker compose version >/dev/null 2>&1 ||
        echo "  Docker Compose is missing: add it with your package manager, or remove this Docker and run again"
elif [ "$(ask "Install Docker Engine and Compose (from docker.com, needs sudo)?" y/n)" = y ]; then
    if ! docker_script=$(curl -fsSL https://get.docker.com); then
        echo "Docker: could not download the install script, nothing installed"
    elif ! sh -c "$docker_script" </dev/null; then
        echo "Docker: not installed (see the messages above)"
    else
        mark installed-docker
        # The service does not always start: on WSL, systemd can be off.
        if ! sudo docker info >/dev/null 2>&1; then
            echo "Docker: installed, but the Docker service is not running."
            if grep -qi microsoft /proc/version 2>/dev/null; then
                echo "  WSL: turn on systemd (/etc/wsl.conf: [boot] systemd=true, then wsl --shutdown in Windows), or use Docker Desktop."
            else
                echo "  Start it: sudo systemctl enable --now docker"
            fi
        fi
    fi
fi
# The docker group lets you run docker without sudo. It gives root-level access.
if command -v docker >/dev/null && getent group docker >/dev/null &&
    ! id -nG "$me" | grep -qw docker &&
    [ "$(ask "Let $me run docker without sudo (docker group, same power as root)?" y/n)" = y ]; then
    sudo usermod -aG docker "$me" && mark added-docker-group &&
        echo "Docker: log out and in again, then docker works without sudo"
fi

# 7. Git: shared settings from gitconfig in this repo. Name and email stay in
# ~/.gitconfig, because this repo is public.
if git config --global --get-all include.path | grep -qxF "$PWD/gitconfig"; then
    echo "Git: shared settings already linked"
elif [ "$(ask "Link ~/.gitconfig to the shared git settings (gitconfig)?" y/n)" = y ]; then
    git config --global --add include.path "$PWD/gitconfig"
fi
for key in user.name user.email; do
    if value=$(git config --global "$key"); then
        echo "Git: $key is $value (already set; change: git config --global $key \"...\")"
        continue
    fi
    # The GitHub noreply address keeps your real email out of public commits.
    { exec 9</dev/tty; } 2>/dev/null || continue # no terminal: skip
    while read -r -t 0.1 _ <&9; do :; done           # drop keys pressed before the question
    read -rp "Git $key (for your commits, empty to skip): " value <&9 || value=""
    exec 9<&-
    [ -z "$value" ] || git config --global "$key" "$value"
done
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    if git config --global --get-all credential.https://github.com.helper | grep -q 'gh auth'; then
        echo "Git: GitHub login already set up"
    elif [ "$(ask "Let git use your GitHub login (gh) for HTTPS?" y/n)" = y ]; then
        gh auth setup-git
    fi
elif command -v gh >/dev/null; then
    echo "Git: to push to GitHub without a password, run gh auth login, then bootstrap.sh again"
fi

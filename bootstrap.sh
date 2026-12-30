#!/usr/bin/env bash
#
# Set up a new machine: git, GitHub access, dotfiles.
# Supports Ubuntu/Debian, macOS and Amazon Linux 2023 or later.
# Safe to run again. Must stay compatible with bash 3.2 (macOS).

set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-pmarko1711/dotfiles}"
DOTFILES_DIR="$HOME/.dotfiles"
DEPLOY_KEY="$HOME/.ssh/dotfiles_deploy"
KNOWN_HOSTS="$HOME/.ssh/dotfiles_known_hosts"

MODE="full"
OS=""
SUDO=""
TMP=""

usage() {
    cat <<'USAGE'
Usage: bootstrap.sh [--read-only | --tools-only] [--help]

  (no option)   Install git and gh, log in to GitHub, set up dotfiles.
  --read-only   For servers. No GitHub login: uses an SSH key that can only
                read the dotfiles repo.
  --tools-only  Only install git and gh.

Environment:
  DOTFILES_REPO  owner/name of the dotfiles repo (default: pmarko1711/dotfiles)
USAGE
}

info() { printf '==> %s\n' "$*"; }
warn() { printf 'Warning: %s\n' "$*" >&2; }
die()  { printf 'Error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
has_tty() { (: </dev/tty) 2>/dev/null; }
# shellcheck disable=SC2329  # called by the trap in main
cleanup() { if [ -n "$TMP" ]; then rm -rf "$TMP"; fi; }

dot() { git --git-dir="$DOTFILES_DIR" --work-tree="$HOME" "$@"; }

# --- Operating system and packages -----------------------------------------

detect_os() {
    case "$(uname -s)" in
        Darwin) OS="macos"; return ;;
        Linux) ;;
        *) die "unsupported system: $(uname -s)" ;;
    esac
    [ -r /etc/os-release ] || die "cannot identify this Linux: /etc/os-release is missing"
    local id version
    # shellcheck disable=SC1091
    id="$(. /etc/os-release && printf '%s' "${ID:-}")"
    # shellcheck disable=SC1091
    version="$(. /etc/os-release && printf '%s' "${VERSION_ID:-0}")"
    case "$id" in
        ubuntu|debian) OS="debian" ;;
        amzn)
            [ "${version%%.*}" -ge 2023 ] || die "Amazon Linux $version is not supported, only 2023 or later"
            OS="amazon" ;;
        *) die "unsupported Linux: ${id:-unknown}. Install git and gh yourself, then run this again" ;;
    esac
}

# Call before anything that needs root. $1: what the user must install.
need_root() {
    if [ "$(id -u)" -eq 0 ]; then
        SUDO=""
    elif have sudo; then
        SUDO="sudo"
    else
        die "$1 is missing and there is no sudo. Ask an administrator to install it, then run this again"
    fi
}

install_packages() {
    need_root "$*"
    info "Installing $*"
    case "$OS" in
        debian)
            $SUDO apt-get update -q
            $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$@" ;;
        amazon) $SUDO dnf install -y -q "$@" ;;
    esac
}

ensure_git() {
    if [ "$OS" = "macos" ]; then
        # /usr/bin/git always exists on macOS, but only works with these tools.
        xcode-select -p >/dev/null 2>&1 ||
            die "git needs Apple's command line tools. Run 'xcode-select --install', wait for it to finish, then run this again"
    fi
    have git || install_packages git
}

ensure_ssh() {
    if have ssh && have ssh-keygen; then return; fi
    case "$OS" in
        debian) install_packages openssh-client ;;
        amazon) install_packages openssh-clients ;;
        *) die "ssh is missing" ;;
    esac
}

ensure_gh() {
    if have gh; then return; fi
    case "$OS" in
        macos)
            local brew=""
            if have brew; then brew="brew"
            elif [ -x /opt/homebrew/bin/brew ]; then brew="/opt/homebrew/bin/brew"
            elif [ -x /usr/local/bin/brew ]; then brew="/usr/local/bin/brew"
            else die "gh is missing. Install Homebrew (https://brew.sh) or gh (https://cli.github.com), then run this again"
            fi
            info "Installing gh"
            "$brew" install gh
            PATH="$("$brew" --prefix)/bin:$PATH" ;;
        debian)
            need_root gh
            info "Adding GitHub's package repository"
            curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o "$TMP/gh.gpg"
            printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
                "$(dpkg --print-architecture)" >"$TMP/gh.list"
            $SUDO mkdir -p -m 755 /etc/apt/keyrings
            $SUDO install -m 644 "$TMP/gh.gpg" /etc/apt/keyrings/githubcli-archive-keyring.gpg
            $SUDO install -m 644 "$TMP/gh.list" /etc/apt/sources.list.d/github-cli.list
            install_packages gh ;;
        amazon)
            need_root gh
            info "Adding GitHub's package repository"
            curl -fsSL https://cli.github.com/packages/rpm/gh-cli.repo -o "$TMP/gh-cli.repo"
            $SUDO install -m 644 "$TMP/gh-cli.repo" /etc/yum.repos.d/gh-cli.repo
            install_packages gh ;;
    esac
    have gh || die "gh was installed but is not on the PATH"
}

# --- GitHub access ---------------------------------------------------------

login_github() {
    # The dotfiles track ~/.gitconfig, so gh must write its git settings to
    # ~/.gitconfig.local, which ~/.gitconfig includes.
    export GIT_CONFIG_GLOBAL="$HOME/.gitconfig.local"
    touch "$GIT_CONFIG_GLOBAL"
    if gh auth status --hostname github.com >/dev/null 2>&1; then
        info "Already logged in to GitHub"
    else
        has_tty || die "GitHub login needs a terminal. Run this in one, or set GH_TOKEN"
        info "Logging in to GitHub. You can enter the code in a browser on any device"
        gh auth login --hostname github.com --git-protocol https --web </dev/tty
    fi
    gh auth setup-git --hostname github.com
}

deploy_ssh() {
    printf 'ssh -i "%s" -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="%s"' \
        "$DEPLOY_KEY" "$KNOWN_HOSTS"
}

can_read_dotfiles() {
    GIT_SSH_COMMAND="$(deploy_ssh) -o BatchMode=yes" \
        git ls-remote "git@github.com:$DOTFILES_REPO.git" HEAD >/dev/null 2>&1
}

setup_deploy_key() {
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    # GitHub publishes its SSH host key over HTTPS, so there is no need to
    # trust whatever answers first.
    if [ ! -s "$KNOWN_HOSTS" ]; then
        local host_key
        host_key="$(curl -fsSL https://api.github.com/meta | grep -o 'ssh-ed25519 [A-Za-z0-9+/=]*' | head -n 1)" ||
            die "could not get GitHub's SSH host key from https://api.github.com/meta"
        printf 'github.com %s\n' "$host_key" >"$KNOWN_HOSTS"
    fi
    if [ ! -f "$DEPLOY_KEY" ]; then
        info "Creating an SSH key for the dotfiles repo"
        ssh-keygen -q -t ed25519 -N "" -C "dotfiles@$(uname -n)" -f "$DEPLOY_KEY"
    fi
    if can_read_dotfiles; then return; fi

    printf '\nAdd this key at https://github.com/%s/settings/keys/new\n' "$DOTFILES_REPO"
    printf 'Leave "Allow write access" unticked.\n\n%s\n\n' "$(cat "$DEPLOY_KEY.pub")"
    has_tty || die "add the key, then run this again"
    while ! can_read_dotfiles; do
        printf 'Press Enter when you have added it (Ctrl-C to stop): '
        read -r _ </dev/tty
        can_read_dotfiles || warn "GitHub does not accept the key yet"
    done
}

# --- Dotfiles --------------------------------------------------------------

clone_dotfiles() {
    local url
    if [ "$MODE" = "read-only" ]; then
        url="git@github.com:$DOTFILES_REPO.git"
        GIT_SSH_COMMAND="$(deploy_ssh)"
        export GIT_SSH_COMMAND
    else
        url="https://github.com/$DOTFILES_REPO.git"
    fi

    if [ -e "$DOTFILES_DIR" ]; then
        local current
        current="$(dot config remote.origin.url)" || die "$DOTFILES_DIR exists but is not a dotfiles clone"
        [ "$current" = "$url" ] || die "$DOTFILES_DIR uses $current, expected $url"
        return
    fi

    info "Cloning $DOTFILES_REPO"
    # Clone next to the target, so an interrupted clone never looks finished.
    local partial="$DOTFILES_DIR.partial"
    rm -rf "$partial"
    git clone -q --bare "$url" "$partial"
    git --git-dir="$partial" config status.showUntrackedFiles no
    git --git-dir="$partial" config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
    if [ "$MODE" = "read-only" ]; then
        git --git-dir="$partial" config core.sshCommand "$(deploy_ssh)"
    fi
    git --git-dir="$partial" fetch -q origin
    local branch
    branch="$(git --git-dir="$partial" symbolic-ref --short HEAD)"
    git --git-dir="$partial" branch -q --set-upstream-to="origin/$branch" "$branch"
    mv "$partial" "$DOTFILES_DIR"
}

# Move files that differ from the repo's version out of the way.
back_up_conflicts() {
    local backup="$1" file parent
    dot ls-tree -r -z --name-only HEAD >"$TMP/files"
    # First pass changes nothing: writing through a linked folder could replace it.
    while IFS= read -r -d '' file; do
        parent="$(dirname "$file")"
        while [ "$parent" != "." ]; do
            [ ! -L "$HOME/$parent" ] || die "$HOME/$parent is a symlink. Move it away, then run this again"
            parent="$(dirname "$parent")"
        done
    done <"$TMP/files"
    while IFS= read -r -d '' file; do
        if [ ! -e "$HOME/$file" ] && [ ! -L "$HOME/$file" ]; then continue; fi
        if [ -f "$HOME/$file" ] && [ ! -L "$HOME/$file" ] &&
            [ "$(git hash-object --no-filters -- "$HOME/$file")" = "$(dot rev-parse "HEAD:$file")" ]; then continue; fi
        mkdir -p "$backup/$(dirname "$file")"
        mv "$HOME/$file" "$backup/$file"
        info "Moved ~/$file to $backup"
    done <"$TMP/files"
}

check_out_dotfiles() {
    # A bare clone has no index until the first checkout.
    if [ -f "$DOTFILES_DIR/index" ]; then
        info "Dotfiles are already set up, updating"
        dot pull -q --ff-only || warn "could not update. Look at it with 'dotfiles status'"
        return
    fi
    back_up_conflicts "$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
    dot checkout -q -f
    info "Dotfiles checked out"
}

load_from_shell() {
    local shell installer
    shell="$(basename "${SHELL:-bash}")"
    installer="$HOME/.config/install_$shell.sh"
    if [ ! -f "$installer" ]; then
        warn "no $installer in the dotfiles, so $shell will not load them"
        return
    fi
    bash "$installer"
}

# ---------------------------------------------------------------------------

main() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --read-only|--tools-only)
                [ "$MODE" = "full" ] || die "choose only one of --read-only and --tools-only"
                MODE="${1#--}" ;;
            -h|--help) usage; return ;;
            *) usage >&2; die "unknown option: $1" ;;
        esac
        shift
    done
    if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
        die "do not run this with sudo. It asks for sudo when it needs it"
    fi

    TMP="$(mktemp -d)"
    trap cleanup EXIT
    detect_os
    have curl || die "curl is missing"
    ensure_git

    if [ "$MODE" = "read-only" ]; then
        ensure_ssh
        setup_deploy_key
    else
        ensure_gh
        if [ "$MODE" = "tools-only" ]; then info "Done"; return; fi
        login_github
    fi

    clone_dotfiles
    check_out_dotfiles
    load_from_shell
    info "Done. Open a new terminal to use your dotfiles"
}

# On one line, so that bash has read all of it before anything runs.
main "$@"; exit

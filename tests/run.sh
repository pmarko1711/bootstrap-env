#!/usr/bin/env bash
#
# Runs bootstrap.sh against a local fake of GitHub, in throwaway home folders.
# Needs git, ssh-keygen and nothing else. Touches nothing outside a temp folder.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
failures=0

check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then printf 'ok    %s\n' "$name"
    else printf 'FAIL  %s\n' "$name"; failures=$((failures + 1)); fi
}
not() { ! "$@"; }
has() { grep -qF -- "$2" "$1"; }

# --- Fake GitHub: local repo, git redirect, stub gh and curl ----------------

export GIT_CONFIG_NOSYSTEM=0 GIT_CONFIG_SYSTEM="$WORK/system.gitconfig"
git config -f "$GIT_CONFIG_SYSTEM" user.name test
git config -f "$GIT_CONFIG_SYSTEM" user.email test@example.com
git config -f "$GIT_CONFIG_SYSTEM" init.defaultBranch main
git config -f "$GIT_CONFIG_SYSTEM" --add "url.$WORK/remote/.insteadOf" "https://github.com/"
git config -f "$GIT_CONFIG_SYSTEM" --add "url.$WORK/remote/.insteadOf" "git@github.com:"

src="$WORK/src"
git init -q "$src"
mkdir -p "$src/.config/zsh"
printf '[include]\n\tpath = ~/.gitconfig.local\n' >"$src/.gitconfig"
printf '*\n' >"$src/.gitignore"
printf 'new\n' >"$src/.config/zsh/aliases"
printf 'spaces\n' >"$src/.config/zsh/with space"
# shellcheck disable=SC2016  # $HOME must be expanded later, by the installer
printf 'echo run >>"$HOME/installer-ran"\n' >"$src/.config/install_bash.sh"
git -C "$src" add -f .gitconfig .gitignore .config
git -C "$src" commit -qm one
mkdir -p "$WORK/remote/pmarko1711"
git clone -q --bare "$src" "$WORK/remote/pmarko1711/dotfiles.git"

mkdir "$WORK/bin"
cat >"$WORK/bin/gh" <<'STUB'
#!/usr/bin/env bash
if [ "$1 $2" = "auth setup-git" ]; then git config --global credential.test gh; fi
STUB
cat >"$WORK/bin/curl" <<'STUB'
#!/usr/bin/env bash
echo '{ "ssh_keys": [ "ssh-ed25519 AAAAfake", "ssh-rsa AAAAother" ] }'
STUB
chmod +x "$WORK/bin/gh" "$WORK/bin/curl"

new_home() { HOME="$WORK/home-$1"; export HOME; mkdir -p "$HOME"; }
run() { env -u SUDO_USER -u GIT_CONFIG_GLOBAL SHELL=/bin/bash PATH="$WORK/bin:$PATH" "$BASH" "$ROOT/bootstrap.sh" "$@" >"$HOME/log" 2>&1; }
dot() { git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }
backup_of() { cat "$HOME"/.dotfiles-backup/*/"$1"; }

# --- Tests ------------------------------------------------------------------

new_home clean
check "clean home: succeeds" run
check "clean home: files are there" has "$HOME/.config/zsh/aliases" new
check "clean home: file names with spaces work" has "$HOME/.config/zsh/with space" spaces
check "clean home: nothing to back up" not test -e "$HOME/.dotfiles-backup"
check "clean home: shell installer ran" has "$HOME/installer-ran" run
check "gh settings go to .gitconfig.local" has "$HOME/.gitconfig.local" "test = gh"
check "tracked .gitconfig is unchanged" not has "$HOME/.gitconfig" "test = gh"
check "work tree is clean" test -z "$(dot status --porcelain)"

printf 'local edit\n' >"$HOME/.config/zsh/aliases"
check "second run: succeeds" run
check "second run: keeps local edits" has "$HOME/.config/zsh/aliases" "local edit"
dot checkout -q -- .config/zsh/aliases
printf 'newer\n' >"$src/.config/zsh/aliases"
git -C "$src" commit -qam two
git -C "$src" push -q "$WORK/remote/pmarko1711/dotfiles.git" main
check "third run: succeeds" run
check "third run: pulls updates" has "$HOME/.config/zsh/aliases" newer

new_home conflicts
mkdir -p "$HOME/.config/zsh"
printf 'old\n' >"$HOME/.config/zsh/aliases"
printf 'old\n' >"$HOME/.gitconfig"
printf '*\n' >"$HOME/.gitignore"
printf 'mine\n' >"$HOME/.config/zsh/unrelated"
check "conflicts: succeeds" run
check "conflicts: repo version is in place" has "$HOME/.config/zsh/aliases" newer
check "conflicts: nested file is backed up" test "$(backup_of .config/zsh/aliases)" = old
check "conflicts: top-level file is backed up" test "$(backup_of .gitconfig)" = old
check "conflicts: identical file is not backed up" not backup_of .gitignore
check "conflicts: other files are left alone" has "$HOME/.config/zsh/unrelated" mine

new_home interrupted
mkdir -p "$HOME/.dotfiles.partial"
check "interrupted clone: recovers" run
check "interrupted clone: files are there" has "$HOME/.config/zsh/aliases" newer
rm "$HOME/.dotfiles/index" "$HOME/.config/zsh/aliases"
check "interrupted checkout: recovers" run
check "interrupted checkout: files are there" has "$HOME/.config/zsh/aliases" newer

new_home symlink
mkdir "$HOME/elsewhere"
ln -s elsewhere "$HOME/.config"
printf 'old\n' >"$HOME/.gitconfig"
check "linked folder: refuses" not run
check "linked folder: link is kept" test -L "$HOME/.config"
check "linked folder: nothing was moved" has "$HOME/.gitconfig" old

new_home foreign
mkdir "$HOME/.dotfiles"
check "foreign ~/.dotfiles: refuses" not run

new_home readonly
check "read-only: succeeds" run --read-only
check "read-only: files are there" has "$HOME/.config/zsh/aliases" newer
check "read-only: pins GitHub's host key" has "$HOME/.ssh/dotfiles_known_hosts" "github.com ssh-ed25519 AAAAfake"
check "read-only: later pulls use the key" has "$HOME/.dotfiles/config" dotfiles_deploy
check "read-only: gh is not used" not test -e "$HOME/.gitconfig.local"
check "read-only: second run succeeds" run --read-only
check "changing mode: refuses" not run

new_home options
check "--help works" run --help
check "unknown option: refuses" not run --nope
check "two modes: refuses" not run --read-only --tools-only
check "nothing was created" not test -e "$HOME/.dotfiles"

if [ "$failures" -gt 0 ]; then printf '\n%s failed\n' "$failures"; exit 1; fi
printf '\nAll passed\n'

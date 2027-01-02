# Support Debian, Ubuntu, Amazon Linux 2023 and macOS

Each supported system needs its own way to install packages and its own testing,
and new machines are nearly always Ubuntu, macOS or Amazon Linux. So scripts here
support Debian and Ubuntu (`apt`), Amazon Linux 2023 and later (`dnf`) and macOS
(Apple's command line tools for `git`, Homebrew for `gh`). On Linux, `gh` comes
from GitHub's repository. CI tests each system. On anything else, a script stops
before changing anything and says so.

A later script may support fewer, if it only makes sense on some. It must say so in
the README.

## Considered Options

- **Amazon Linux 2 too**: it uses `yum`, and no new machines are set up with it.

## Consequences

- Debian comes at almost no cost, because it installs the same way as Ubuntu.
- Scripts that support macOS must work in bash 3.2, the version that macOS includes.
- On macOS `setup-github-dotfiles.sh` can stop and ask for a manual step, because
  Apple's tools install through a dialog and it does not install Homebrew itself.
- Other systems based on these, such as Linux Mint or Fedora, are refused even
  though they might work. Adding one means adding it to CI too.

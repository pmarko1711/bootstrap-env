# 2. Support Debian, Ubuntu, Amazon Linux 2023 and macOS

- Status: accepted
- Date: 2026-12-30

## Context

Each supported system needs its own way to install packages, and its own testing.
New machines are nearly always Ubuntu, macOS or Amazon Linux.

## Decision

Support these, and test each of them in CI:

| System | Packages from |
|---|---|
| Debian and Ubuntu | `apt`, with GitHub's repository for `gh` |
| Amazon Linux 2023 and later | `dnf`, with GitHub's repository for `gh` |
| macOS | Apple's command line tools for `git`, Homebrew for `gh` |

On anything else, the script stops before changing anything and says so.

Amazon Linux 2 is left out. It uses `yum`, and no new machines are set up with it.

## Consequences

- Debian comes at almost no cost, because it installs the same way as Ubuntu.
- The script must work in bash 3.2, the version that macOS includes.
- On macOS it can stop and ask for a manual step, because Apple's tools install
  through a dialog and it does not install Homebrew itself.
- Other systems based on these, such as Linux Mint or Fedora, are refused even
  though they might work. Adding one means adding it to CI too.

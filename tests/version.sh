#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

SCRIPT="$MODULES/tmux/.tmux/scripts/dotfiles-version"
export DOTFILES_REPO="$SANDBOX/repo"

git init -q -b main "$DOTFILES_REPO"
git -C "$DOTFILES_REPO" commit -q --allow-empty -m one
block() { printf '#[fg=#a9b1d6 bg=#2a2f41 nobold] %s #[default]' "$1"; }

assert_eq "untagged: no output" "" "$("$SCRIPT")"
assert_status "untagged: exit 0" 0 "$SCRIPT"

git -C "$DOTFILES_REPO" tag -a v1.2.3 -m v1.2.3
assert_eq "on tag" "$(block v1.2.3)" "$("$SCRIPT")"

git -C "$DOTFILES_REPO" commit -q --allow-empty -m two
assert_eq "past tag" "$(block "v1.2.3-1-g$(git -C "$DOTFILES_REPO" rev-parse --short HEAD)")" "$("$SCRIPT")"

DOTFILES_REPO="$SANDBOX/nope" assert_status "not a repo: exit 0" 0 "$SCRIPT"

#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

SCRIPT="$MODULES/tmux/.tmux/scripts/dotfiles-version"
export DOTFILES_REPO="$SANDBOX/repo"

git init -q -b main "$DOTFILES_REPO"
git -C "$DOTFILES_REPO" commit -q --allow-empty -m one
assert_eq "untagged: no output" "" "$("$SCRIPT")"
assert_status "untagged: exit 0" 0 "$SCRIPT"

git -C "$DOTFILES_REPO" tag -a v1.2.3 -m v1.2.3
assert_eq "on tag" "v1.2.3 " "$("$SCRIPT")"

git -C "$DOTFILES_REPO" commit -q --allow-empty -m two
out=$("$SCRIPT")
assert_eq "past tag" "v1.2.3-1-g$(git -C "$DOTFILES_REPO" rev-parse --short HEAD) " "$out"
assert_not_contains "no style, inherits clock style" "#[" "$out"

export DOTFILES_REPO="$SANDBOX/promoted"
g() { git -C "$DOTFILES_REPO" "$@"; }
promote() {
	g checkout -q main
	g merge -q --no-ff -m "release $1" develop
	g tag -a "$1" -m "$1"
	g checkout -q develop
}
git init -q -b main "$DOTFILES_REPO"
g commit -q --allow-empty -m one
g checkout -q -b develop
g commit -q --allow-empty -m two
promote v1.9.0
assert_eq "develop at release" "v1.9.0 " "$("$SCRIPT")"
g commit -q --allow-empty -m three
assert_eq "develop past release" "v1.9.0-1-g$(g rev-parse --short HEAD) " "$("$SCRIPT")"
promote v1.10.0
assert_eq "develop at newer release" "v1.10.0 " "$("$SCRIPT")"
g checkout -q -b old HEAD~1
assert_eq "checkout behind newest release" "v1.9.0 " "$("$SCRIPT")"

DOTFILES_REPO="$SANDBOX/nope" assert_status "not a repo: exit 0" 0 "$SCRIPT"

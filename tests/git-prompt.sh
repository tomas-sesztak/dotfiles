#!/usr/bin/env bash
# zsh snippets are single-quoted on purpose
# shellcheck disable=SC2016
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

PROMPT_FILE="$MODULES/zsh/.config/zsh/functions/prompt.zsh"
export LC_ALL=C.UTF-8 TERM=xterm-256color
cd "$SANDBOX" || exit 1

git_status() {
	limited zsh -f -c 'source "$1"; _prompt_git_update; print -r -- "$_PROMPT_GIT_STATUS"' _ "$PROMPT_FILE" 2>&1
}

git init -q lib
git -C lib commit -q --allow-empty -m one
git init -q super
cd super || exit 1
git -c protocol.file.allow=always submodule --quiet add ../lib sub
git commit -qm init
assert_eq "clean submodule" "" "$(git_status)"

touch sub/new
assert_contains "fixture: submodule is dirty" "sub" "$(git status --porcelain)"
assert_eq "changes inside a submodule not shown" "" "$(git_status)"
GIT_TRACE="$SANDBOX/trace" git_status >/dev/null
assert_contains "trace recorded" "status" "$(cat "$SANDBOX/trace")"
assert_not_contains "no process per submodule" "run_command" "$(cat "$SANDBOX/trace")"

git -C sub commit -q --allow-empty -m two
assert_contains "moved submodule commit shown" "★" "$(git_status)"
git config submodule.sub.ignore all
assert_eq "submodule ignore setting respected" "" "$(git_status)"

touch new
assert_contains "untracked file in the parent shown" "●" "$(git_status)"

#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

export GIT_CONFIG_GLOBAL="$MODULES/git/.config/git/config"
REPO="$SANDBOX/repo"
# split so the scanner does not match this file
fake="ghp""_x7Kq2Vb9Lm4Rt8Wz1Yc6Nd3Hf5Jg0Ps2Qa7U"

commits() { git -C "$1" rev-list --count HEAD; }

git init -q -b main "$REPO"
echo clean >"$REPO/file"
git -C "$REPO" add file
assert_status "clean commit passes" 0 git -C "$REPO" commit -m clean
git -C "$REPO" worktree add -q -b wt "$SANDBOX/wt"

for dir in "$REPO" "$SANDBOX/wt"; do
	name="$(basename "$dir")"
	echo "$fake" >"$dir/leak"
	git -C "$dir" add leak
	status=0
	output=$(git -C "$dir" commit -m leak 2>&1) || status=$?
	assert_eq "$name: secret blocked" 1 "$status"
	assert_contains "$name: finding names the rule" "github-pat" "$output"
	assert_contains "$name: finding names the file" "leak" "$output"
	assert_not_contains "$name: secret not printed" "$fake" "$output"
	assert_eq "$name: nothing committed" 1 "$(commits "$dir")"
	git -C "$dir" rm -qf leak
done

path_dir="$SANDBOX/nogitleaks"
mkdir "$path_dir"
for tool in git sh; do
	ln -s "$(command -v "$tool")" "$path_dir/$tool"
done
echo more >>"$REPO/file"
git -C "$REPO" add file
status=0
output=$(PATH="$path_dir" git -C "$REPO" commit -m unscanned 2>&1) || status=$?
assert_true "missing gitleaks blocks the commit" test "$status" -ne 0
assert_contains "missing gitleaks is named" "gitleaks" "$output"
assert_eq "missing gitleaks: nothing committed" 1 "$(commits "$REPO")"

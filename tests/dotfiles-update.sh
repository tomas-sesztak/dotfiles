#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

FUNC="$MODULES/zsh/.config/zsh/functions/dotfiles-update.zsh"
LOG="$SANDBOX/calls.log"
export DOTFILES_REPO="$SANDBOX/local" CALL_LOG="$LOG" USER=tester
mkdir -p "$SANDBOX/bin"

cat >"$SANDBOX/bin/less" <<'EOF'
#!/usr/bin/env bash
{ echo "less:"; cat; } >>"$CALL_LOG"
EOF
cat >"$SANDBOX/bin/tmux" <<'EOF'
#!/usr/bin/env bash
printf 'tmux %s\n' "$*" >>"$CALL_LOG"
[[ "$1" == has-session ]] && exit "${HAS_SESSION_RC:-1}"
exit 0
EOF
chmod +x "$SANDBOX/bin/less" "$SANDBOX/bin/tmux"
export PATH="$SANDBOX/bin:$PATH"

up() { git -C "$SANDBOX/upstream" "$@"; }
loc() { git -C "$DOTFILES_REPO" "$@"; }

git init -q --bare -b main "$SANDBOX/remote.git"
git clone -q "$SANDBOX/remote.git" "$SANDBOX/upstream" 2>/dev/null
# shellcheck disable=SC2016
printf '#!/usr/bin/env bash\necho "deploy $*" >>"$CALL_LOG"\n' >"$SANDBOX/upstream/setup.sh"
chmod +x "$SANDBOX/upstream/setup.sh"
up add setup.sh
up commit -q -m base
up tag v1.0.0
up push -q --tags origin main
git clone -q "$SANDBOX/remote.git" "$DOTFILES_REPO"

run() {
	: >"$LOG"
	# shellcheck disable=SC2016
	env "$@" zsh -f -c 'source "$1"; dotfiles-update' _ "$FUNC" >/dev/null 2>&1
}

run
assert_eq "up to date: status" 0 $?
assert_not_contains "up to date: no pager" "less:" "$(cat "$LOG")"

up commit -q --allow-empty -m "feat: shiny thing"
up push -q origin main
run
assert_eq "ff: status" 0 $?
out=$(cat "$LOG")
assert_contains "ff: new commit listed" "feat: shiny thing" "$out"
assert_contains "ff: version header" "dotfiles v1.0.0 →" "$out"
assert_contains "ff: deploy ran" "deploy deploy" "$out"
assert_not_contains "ff: no warning" "REWRITTEN" "$out"
assert_eq "ff: at origin/main" "$(loc rev-parse origin/main)" "$(loc rev-parse HEAD)"

loc commit -q --allow-empty -m "local only"
up commit -q --amend --allow-empty -m "feat: rewritten thing"
up push -q -f origin main
loc checkout -q -b side
run
assert_eq "rewrite: status" 0 $?
out=$(cat "$LOG")
assert_contains "rewrite: warning" "HISTORY REWRITTEN" "$out"
assert_contains "rewrite: dropped commit listed" "local only" "$out"
assert_contains "rewrite: new commit listed" "feat: rewritten thing" "$out"
assert_eq "rewrite: on main" main "$(loc symbolic-ref --short HEAD)"
assert_eq "rewrite: at origin/main" "$(loc rev-parse origin/main)" "$(loc rev-parse HEAD)"

up commit -q --allow-empty -m "fix: popup thing"
up push -q origin main
run TMUX=/sock,0,0 HAS_SESSION_RC=0
out=$(cat "$LOG")
assert_contains "tmux: session checked" "tmux has-session -t =tester" "$out"
assert_contains "tmux: config reloaded" "tmux source-file $HOME/.tmux.conf" "$out"
assert_contains "tmux: popup" "tmux display-popup -E" "$out"
assert_contains "tmux: summary passed via env" "DOTFILES_SUMMARY=dotfiles" "$out"
assert_contains "tmux: summary has commit" "fix: popup thing" "$out"
assert_not_contains "tmux: no plain less" "less:" "$out"

up commit -q --allow-empty -m "chore: other"
up push -q origin main
run HAS_SESSION_RC=1
out=$(cat "$LOG")
assert_not_contains "no session: no reload" "source-file" "$out"
assert_contains "no tmux: plain less" "less:" "$out"

up commit -q --allow-empty -m "feat: tagged later"
up push -q origin main
loc fetch -q origin main:refs/remotes/origin/main
up tag -a v1.1.0 -m v1.1.0
up push -q origin v1.1.0
run
assert_contains "late tag: header shows new tag" "→ v1.1.0" "$(cat "$LOG")"
assert_eq "late tag: fetched" v1.1.0 "$(loc describe --tags HEAD)"

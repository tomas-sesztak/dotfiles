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
release() { up tag -a "$1" -m "$1" && up push -q origin main "$1"; }
loc() { git -C "$DOTFILES_REPO" "$@"; }

git init -q --bare -b main "$SANDBOX/remote.git"
git clone -q "$SANDBOX/remote.git" "$SANDBOX/upstream" 2>/dev/null
# shellcheck disable=SC2016
printf '#!/usr/bin/env bash\necho "deploy $*" >>"$CALL_LOG"\n' >"$SANDBOX/upstream/setup.sh"
chmod +x "$SANDBOX/upstream/setup.sh"
up add setup.sh
up commit -q -m base
up push -q origin main
git clone -q "$SANDBOX/remote.git" "$DOTFILES_REPO"

run() {
	: >"$LOG"
	# shellcheck disable=SC2016
	env "$@" zsh -f -c 'source "$1"; dotfiles-update' _ "$FUNC" >/dev/null 2>&1
}

run
assert_eq "no tag: status" 1 $?
assert_not_contains "no tag: no deploy" "deploy" "$(cat "$LOG")"

release v1.0.0
run
assert_eq "up to date: status" 0 $?
assert_not_contains "up to date: no pager" "less:" "$(cat "$LOG")"

base=$(loc rev-parse main)
up commit -q --allow-empty -m "feat: shiny thing"
up push -q origin main
run
assert_eq "unreleased: status" 0 $?
assert_eq "unreleased: main not moved" "$base" "$(loc rev-parse main)"
assert_not_contains "unreleased: no pager" "less:" "$(cat "$LOG")"

release v1.9.0
run
assert_eq "ff: status" 0 $?
out=$(cat "$LOG")
assert_contains "ff: new commit listed" "feat: shiny thing" "$out"
assert_contains "ff: version header" "dotfiles v1.0.0 → v1.9.0" "$out"
assert_contains "ff: deploy ran" "deploy deploy" "$out"
assert_not_contains "ff: no warning" "DIVERGED" "$out"
assert_eq "ff: at tag" "$(loc rev-parse "v1.9.0^{commit}")" "$(loc rev-parse HEAD)"

up commit -q --allow-empty -m "feat: merged, not released"
up push -q origin main
loc pull -q --ff-only
ahead=$(loc rev-parse main)
run
assert_eq "ahead of tag: status" 0 $?
assert_eq "ahead of tag: not moved back" "$ahead" "$(loc rev-parse main)"
assert_not_contains "ahead of tag: no pager" "less:" "$(cat "$LOG")"

loc commit -q --allow-empty -m "local only"
up commit -q --allow-empty -m "feat: released thing"
release v1.10.0
loc checkout -q -b side
run
assert_eq "diverged: status" 0 $?
out=$(cat "$LOG")
assert_contains "diverged: warning" "LOCAL MAIN DIVERGED from v1.10.0" "$out"
assert_contains "diverged: dropped commit listed" "local only" "$out"
assert_contains "diverged: new commit listed" "feat: released thing" "$out"
assert_eq "diverged: on main" main "$(loc symbolic-ref --short HEAD)"
assert_eq "diverged: at highest version" "$(loc rev-parse "v1.10.0^{commit}")" "$(loc rev-parse HEAD)"

up commit -q --allow-empty -m "fix: popup thing"
release v1.11.0
run TMUX=/sock,0,0 HAS_SESSION_RC=0
out=$(cat "$LOG")
assert_contains "tmux: session checked" "tmux has-session -t =tester" "$out"
assert_contains "tmux: config reloaded" "tmux source-file $HOME/.tmux.conf" "$out"
assert_contains "tmux: popup" "tmux display-popup -E" "$out"
assert_contains "tmux: summary passed via env" "DOTFILES_SUMMARY=dotfiles" "$out"
assert_contains "tmux: summary has commit" "fix: popup thing" "$out"
assert_not_contains "tmux: no plain less" "less:" "$out"

up commit -q --allow-empty -m "chore: other"
release v1.12.0
run HAS_SESSION_RC=1
out=$(cat "$LOG")
assert_not_contains "no session: no reload" "source-file" "$out"
assert_contains "no tmux: plain less" "less:" "$out"

up commit -q --allow-empty -m "feat: tagged later"
up push -q origin main
loc fetch -q origin main:refs/remotes/origin/main
release v1.13.0
run
assert_contains "late tag: header shows new tag" "→ v1.13.0" "$(cat "$LOG")"
assert_eq "late tag: fetched" v1.13.0 "$(loc describe --tags HEAD)"

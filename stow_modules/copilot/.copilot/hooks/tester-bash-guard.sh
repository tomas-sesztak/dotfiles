#!/bin/sh
# Copilot preToolUse guard for the tester agent: bash may only run test/lint commands.
# Port of claude/.claude/hooks/tester-bash-guard.sh; keep the allowlists in sync.

deny() {
	reason="tester-bash-guard: $1; only test/lint runners are allowed (make [-k] [-C dir] [test|check|lint|unit|integration|smoke|all-tests|syntax|shellcheck|hadolint[-*]], bash [dir/]tests/*.sh, sh|bash|zsh -n <one file>, shellcheck, hadolint, npm/pnpm/yarn test|run lint, pytest, cargo test|clippy|check, go test|vet)"
	if command -v jq >/dev/null 2>&1; then
		jq -nc --arg r "$reason" '{permissionDecision: "deny", permissionDecisionReason: $r}'
	else
		printf '{"permissionDecision":"deny","permissionDecisionReason":"tester-bash-guard: jq missing"}\n'
	fi
	exit 0
}

command -v jq >/dev/null 2>&1 || deny "jq missing"
# toolArgs may arrive as an object or a JSON-encoded string
cmd=$(jq -er '.toolArgs | (if type == "string" then fromjson else . end) | .command? // ""' 2>/dev/null) ||
	deny "cannot parse hook input"

[ -n "$cmd" ] || deny "empty command"
case $cmd in
*[!A-Za-z0-9_./:=@,+\ -]*) deny "shell metacharacters not allowed" ;;
esac

arg='[A-Za-z0-9_./:=@,+-]+'
safe='[A-Za-z0-9_./:@,+-]+'
target='(test|check|lint|unit|integration|smoke|all-tests|syntax|shellcheck|hadolint)(-[A-Za-z0-9_-]+)?'
# no leading - or +: `bash -n +n x.sh` would execute x.sh
path='[A-Za-z0-9_./][A-Za-z0-9_./:=@,+-]*'
printf '%s\n' "$cmd" | grep -Eqx \
	-e "make( (-k|-j[0-9]*|-C $safe|$target))*" \
	-e "bash ($path/)?tests/[A-Za-z0-9_-]+\.sh" \
	-e "(sh|bash|zsh) -n $path" \
	-e "(shellcheck|hadolint)( $arg)+" \
	-e "(npm|pnpm|yarn) (test|run (test|lint)[A-Za-z0-9:_-]*)( $arg)*" \
	-e "(python3 -m )?pytest( $arg)*" \
	-e "cargo (test|clippy|check)( $arg)*" \
	-e "go (test|vet)( $arg)*" ||
	deny "command not allowed"

# flags that write, delete, upload or run arbitrary binaries
case " $cmd" in
*" -exec"* | *" -toolexec"* | *" -vettool"* | *" -o"* | *" -c" | *" -c "* | *" -coverprofile"* | \
	*" --config"* | *" --fix"* | *" --basetemp"* | *" --pastebin"* | *" --junitxml"* | *" --junit-xml"* | \
	*" --target-dir"* | *" --script-shell"* | *" --node-options"*) deny "flag not allowed" ;;
esac
case $cmd in
pytest* | "python3 -m pytest"*) case " $cmd" in *" -p"* | *" -c"*) deny "flag not allowed" ;; esac ;;
esac
exit 0

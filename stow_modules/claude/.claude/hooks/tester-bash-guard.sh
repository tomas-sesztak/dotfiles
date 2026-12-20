#!/bin/sh
# PreToolUse guard for the tester agent: Bash may only run test/lint commands.
cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null)

deny() {
	echo "tester-bash-guard: $1; only test/lint runners are allowed (make [-k] [-C dir] [test|check|lint|unit|integration|smoke|all-tests|syntax|shellcheck|hadolint[-*]], bash [dir/]tests/*.sh, sh|bash|zsh -n <one file>, shellcheck, hadolint, npm/pnpm/yarn test|run lint, pytest, cargo test|clippy|check, go test|vet)" >&2
	exit 2
}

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

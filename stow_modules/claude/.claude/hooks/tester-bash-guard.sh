#!/bin/sh
# PreToolUse guard for the tester agent: Bash may only run test/lint commands.
cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null)

deny() {
	echo "tester-bash-guard: $1; only test/lint runners are allowed (make [-k] [-C dir] [target], bash tests/*.sh, npm/pnpm/yarn test|run lint, pytest, cargo test|clippy|check, go test|vet)" >&2
	exit 2
}

[ -n "$cmd" ] || deny "empty command"
case $cmd in
*[!A-Za-z0-9_./:=@,+\ -]*) deny "shell metacharacters not allowed" ;;
esac

arg='[A-Za-z0-9_./:=@,+-]+'
safe='[A-Za-z0-9_./:@,+-]+'
printf '%s\n' "$cmd" | grep -Eqx \
	-e "make( (-k|-j[0-9]*|-C $safe|[A-Za-z0-9_.-]+))*" \
	-e "bash tests/[A-Za-z0-9_-]+\.sh" \
	-e "(npm|pnpm|yarn) (test|run (test|lint)[A-Za-z0-9:_-]*)( $arg)*" \
	-e "(python3 -m )?pytest( $arg)*" \
	-e "cargo (test|clippy|check)( $arg)*" \
	-e "go (test|vet)( $arg)*" ||
	deny "command not allowed"

case " $cmd" in
*" -exec"* | *" -toolexec"* | *" -o"* | *" --config"*) deny "flag not allowed" ;;
esac
exit 0

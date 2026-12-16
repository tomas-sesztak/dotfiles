#!/bin/sh
# Copilot preToolUse guard for the builder agent: bash may only run build commands.
# Port of claude/.claude/hooks/builder-bash-guard.sh; keep the allowlists in sync.

deny() {
	reason="builder-bash-guard: $1; only build commands are allowed (make [-k] [-C dir] [all|build|compile|dist|image|package[-*]], cargo build, go build, npm/pnpm/yarn run build, tsc, cmake --build, mvn compile|package, gradle build|assemble, dotnet build, podman build|images|inspect, echo, date [-u] [-I*|+FORMAT])"
	if command -v jq >/dev/null 2>&1; then
		jq -nc --arg r "$reason" '{permissionDecision: "deny", permissionDecisionReason: $r}'
	else
		printf '{"permissionDecision":"deny","permissionDecisionReason":"builder-bash-guard: jq missing"}\n'
	fi
	exit 0
}

command -v jq >/dev/null 2>&1 || deny "jq missing"
# toolArgs may arrive as an object or a JSON-encoded string
cmd=$(jq -er '.toolArgs | (if type == "string" then fromjson else . end) | .command? // ""' 2>/dev/null) ||
	deny "cannot parse hook input"

[ -n "$cmd" ] || deny "empty command"
case $cmd in
*[!A-Za-z0-9_./:=@,+%\ -]*) deny "shell metacharacters not allowed" ;;
esac

arg='[A-Za-z0-9_./:=@,+-]+'
safe='[A-Za-z0-9_./:@,+-]+'
target='(all|build|compile|dist|image|package)(-[A-Za-z0-9_.-]+)?'
printf '%s\n' "$cmd" | grep -Eqx \
	-e "make( (-k|-j[0-9]*|-C $safe|$target))*" \
	-e "cargo build( $arg)*" \
	-e "go build( $arg)*" \
	-e "(npm|pnpm|yarn) run build[A-Za-z0-9:_-]*( $arg)*" \
	-e "(npx )?tsc( $arg)*" \
	-e "cmake --build( $arg)*" \
	-e "mvn( $arg)* (compile|package)( $arg)*" \
	-e "(\./gradlew|gradle) (build|assemble)( $arg)*" \
	-e "dotnet build( $arg)*" \
	-e "podman (build|buildx build|compose build|images|image ls|inspect|image inspect)( $arg)*" \
	-e "echo( $arg)*" \
	-e "date( -u)?( -I(date|hours|minutes|seconds|ns)?| \+[%A-Za-z0-9:_.-]+)?" ||
	deny "command not allowed"

case " $cmd" in
*" -exec"* | *" -toolexec"* | *" --config"*) deny "flag not allowed" ;;
esac
case $cmd in
podman*" -v"* | podman*" --volume"* | podman*" --mount"*) deny "podman mounts not allowed" ;;
esac
exit 0

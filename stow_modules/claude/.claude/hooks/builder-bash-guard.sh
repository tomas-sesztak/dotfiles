#!/bin/sh
# PreToolUse guard for the builder agent: denies what is never part of a build.
# Safety net, not a sandbox: scripts and Makefiles are not inspected.
cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null)

deny() {
	echo "builder-bash-guard: $1 is not part of building; report this to the caller, do not work around it" >&2
	exit 2
}

[ -n "$cmd" ] || deny "empty command"

# word boundaries; leading - excluded so flags like --rm pass
b='(^|[^A-Za-z0-9_.-])'
e='([^A-Za-z0-9_.=/-]|$)'
sub='[[:space:]]([^;&|]*[[:space:]])?'
has() { printf '%s\n' "$cmd" | grep -Eq -e "$b$1$e"; }

has '(sudo|doas|pkexec|run0|su)' && deny "privilege escalation"
has 'rm' && deny "file deletion"
has "(podman|docker|buildah)$sub(rm|rmi|prune|push|reset)" && deny "container deletion or upload"
has "git$sub(push|commit|reset|clean|checkout|switch|restore|stash|merge|rebase)" && deny "git change"
has "make$sub((un)?(install|deploy)|publish|push)" && deny "install or publish"
has "(npm|pnpm|yarn|cargo)${sub}publish" && deny "install or publish"
exit 0

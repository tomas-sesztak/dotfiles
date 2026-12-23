#!/bin/sh
# Copilot preToolUse guard for the builder agent: denies what is never part of a build.
# Port of claude/.claude/hooks/builder-bash-guard.sh; keep the denylists in sync.

deny() {
	reason="builder-bash-guard: $1 is not part of building; report this to the caller, do not work around it"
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

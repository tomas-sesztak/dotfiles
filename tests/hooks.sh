#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

CLAUDE_HOOK="$MODULES/claude/.claude/hooks/tmux-agent-state.sh"
COPILOT_HOOK="$MODULES/copilot/.copilot/hooks/tmux-agent-state.sh"
LOG="$SANDBOX/report.log"

mkdir -p "$HOME/.tmux/scripts"
# shellcheck disable=SC2016
printf '#!/bin/sh\nprintf "%%s|" "$@" >>"%s"\n' "$LOG" >"$HOME/.tmux/scripts/agent-report"
chmod +x "$HOME/.tmux/scripts/agent-report"

# run_hook <hook> <json>: prints what the hook reported
run_hook() {
	: >"$LOG"
	TMUX_PANE=%1 sh "$1" <<<"$2"
	cat "$LOG"
}

event() {
	jq -nc --arg e "$1" '{hook_event_name: $e}'
}

check_state() {
	local hook=$1 agent=$2 event_name=$3 state=$4
	assert_eq "$agent $event_name" "$agent|$state||" "$(run_hook "$hook" "$(event "$event_name")")"
}

for hook_agent in "$CLAUDE_HOOK:claude" "$COPILOT_HOOK:copilot"; do
	hook=${hook_agent%:*} agent=${hook_agent##*:}
	check_state "$hook" "$agent" SessionStart idle
	check_state "$hook" "$agent" UserPromptSubmit working
	check_state "$hook" "$agent" PostToolUse working
	check_state "$hook" "$agent" PostToolUseFailure working
	check_state "$hook" "$agent" PreToolUse blocked
	check_state "$hook" "$agent" Notification blocked
	check_state "$hook" "$agent" Stop "done"
	assert_eq "$agent SessionEnd" "$agent|clear|" "$(run_hook "$hook" "$(event SessionEnd)")"
	assert_eq "$agent unknown event" "" "$(run_hook "$hook" "$(event Whatever)")"
	assert_eq "$agent invalid JSON" "" "$(run_hook "$hook" 'not json')"

	: >"$LOG"
	sh "$hook" <<<"$(event Stop)"
	assert_eq "$agent outside tmux" "" "$(cat "$LOG")"

	marker="$SANDBOX/injected"
	run_hook "$hook" "$(event "\$(touch $marker)")" >/dev/null
	assert_true "$agent event is not evaluated" test ! -e "$marker"
done

check_state "$CLAUDE_HOOK" claude PermissionRequest blocked
assert_eq "copilot ignores PermissionRequest" "" "$(run_hook "$COPILOT_HOOK" "$(event PermissionRequest)")"

transcript="$SANDBOX/transcript.jsonl"
printf '{"agentName":"first"}\n{"x":1}\n{"agentName":"last"}\n' >"$transcript"
with_transcript() {
	jq -nc --arg e "$1" --arg t "$transcript" '{hook_event_name: $e, transcript_path: $t}'
}
assert_eq "claude name from transcript" "claude|idle|last|" "$(run_hook "$CLAUDE_HOOK" "$(with_transcript SessionStart)")"
assert_eq "claude name only on some events" "claude|working||" "$(run_hook "$CLAUDE_HOOK" "$(with_transcript PostToolUse)")"

mkdir -p "$HOME/.copilot/session-state/s1" "$SANDBOX/alt/session-state/s1"
printf 'id: s1\nname: "my-agent"\n' >"$HOME/.copilot/session-state/s1/workspace.yaml"
printf "name: 'alt-agent'\n" >"$SANDBOX/alt/session-state/s1/workspace.yaml"
assert_eq "copilot name from session_id" "copilot|idle|my-agent|" \
	"$(run_hook "$COPILOT_HOOK" '{"hook_event_name":"SessionStart","session_id":"s1"}')"
assert_eq "copilot name from sessionId" "copilot|done|my-agent|" \
	"$(run_hook "$COPILOT_HOOK" '{"hook_event_name":"Stop","sessionId":"s1"}')"
assert_eq "copilot honours COPILOT_HOME" "copilot|idle|alt-agent|" \
	"$(COPILOT_HOME="$SANDBOX/alt" run_hook "$COPILOT_HOOK" '{"hook_event_name":"SessionStart","session_id":"s1"}')"

CLAUDE_HOOKS="$MODULES/claude/.claude/hooks"
COPILOT_DIR="$MODULES/copilot/.copilot"

# claude guard: exit status (0 allow, 2 deny)
guard() {
	jq -nc --arg c "$2" '{tool_input: {command: $c}}' | sh "$CLAUDE_HOOKS/$1-bash-guard.sh" 2>/dev/null
}

# copilot guard: prints allow/deny; fails if exit status is non-zero
cguard() {
	local out
	out=$(sh "$COPILOT_DIR/hooks/$1-bash-guard.sh") || { echo "exit $?"; return; }
	jq -r '.permissionDecision // "allow"' <<<"${out:-{\}}"
}
cguard_cmd() {
	jq -nc --arg c "$2" '{toolArgs: {command: $c}}' | cguard "$1"
}

# check_guard <agent> <allow|deny> <cmd>: claude and copilot guards must agree
check_guard() {
	local status=0
	[[ $2 == deny ]] && status=2
	assert_status "$1 guard $2s: $3" "$status" guard "$1" "$3"
	assert_eq "copilot $1 guard $2s: $3" "$2" "$(cguard_cmd "$1" "$3")"
}

TESTER_ALLOW=('make' 'make -k' 'make -k test' 'make -k -C /x lint' 'bash tests/hooks.sh' 'npm test' 'pnpm run lint:fix' 'pytest -q' 'cargo test' 'go test ./...'
	'make unit integration' 'make test-fast' 'cargo test -p mycrate' 'pytest --cov=x'
	'make smoke' 'make -C /x all-tests' 'make smoke-fast' 'make syntax'
	'shellcheck /x/trust.sh' 'shellcheck -x a.sh b.sh' 'hadolint x/Containerfile'
	'bash -n /x/a.sh' 'zsh -n /x/a.zsh' 'bash /x/tests/hooks.sh')
# shellcheck disable=SC2016
TESTER_DENY=('' 'make SHELL=sh' 'make; rm x' 'make && touch x' 'echo a > f' 'sed -i s/a/b/ f' 'git commit'
	"make \$(touch $SANDBOX/x)" 'make `id`' 'go test -exec=touch' 'cargo test --config=x' 'cd /x'
	'make deploy' 'make smoke IMAGE=x' 'make -C /x install' 'make clean test' 'cargo clippy --fix' 'go vet -vettool=/x' 'go test -c'
	'go test -coverprofile=/x' 'cargo test --target-dir=/x' 'pytest --basetemp=/x' 'pytest --pastebin=all'
	'pytest --junitxml=/x' 'pytest -p evil' 'pytest -c /x' 'npm test --script-shell=/x'
	'bash x.sh' 'bash /x/a.sh' 'zsh x.zsh' 'bash -n +n x.sh' 'bash -n a.sh b.sh' 'bash -n -c x' 'bash -x/tests/a.sh' 'shellcheck x; rm x')
BUILDER_ALLOW=('make -C x build' 'cargo build --release' 'go build -o bin/x ./...' 'npm run build:prod' 'npx tsc --noEmit'
	'mvn -q package' './gradlew build' 'podman build -t foo:1 -f Containerfile .' 'podman images' 'podman inspect foo:1' 'echo waiting'
	'date' 'date -u +%s' 'date +%FT%T' 'date -Iseconds' 'make' 'make build-image')
# shellcheck disable=SC2016
BUILDER_DENY=('' 'podman run foo' 'podman push foo' 'podman rm x' 'podman image prune' 'podman build -v /:/h .'
	'podman build --volume=/:/h .' 'cargo build; rm x' 'cargo test' 'curl x' 'go build -toolexec=touch' 'make SHELL=sh' 'echo a > f' 'echo $(id)' 'echo a; rm x'
	'date -s 2020-01-01' 'date --set=x' 'date -f /etc/passwd' 'date +%s; rm x' 'echo %s' $'date\nrm x' 'make deploy' 'make clean' 'make install' 'make -C x undeploy')

for c in "${TESTER_ALLOW[@]}"; do check_guard tester allow "$c"; done
for c in "${TESTER_DENY[@]}"; do check_guard tester deny "$c"; done
for c in "${BUILDER_ALLOW[@]}"; do check_guard builder allow "$c"; done
for c in "${BUILDER_DENY[@]}"; do check_guard builder deny "$c"; done
assert_true "guards do not evaluate command" test ! -e "$SANDBOX/x"

mkdir -p "$SANDBOX/nojq"
for agent in tester builder; do
	assert_eq "copilot $agent guard: toolArgs as JSON string" allow \
		"$(jq -nc '{toolArgs: ({command: "make"} | tojson)}' | cguard "$agent")"
	assert_eq "copilot $agent guard: unparsable input" deny "$(cguard "$agent" <<<'not json')"
	assert_eq "copilot $agent guard: missing toolArgs" deny "$(cguard "$agent" <<<'{}')"
	assert_eq "copilot $agent guard: jq missing" \
		'{"permissionDecision":"deny","permissionDecisionReason":"'"$agent"'-bash-guard: jq missing"}' \
		"$(PATH="$SANDBOX/nojq" "$(command -v sh)" "$COPILOT_DIR/hooks/$agent-bash-guard.sh" <<<'{}')"

	file="$COPILOT_DIR/agents/$agent.agent.md"
	front=$(awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } NR > 1' "$file")
	assert_contains "copilot $agent agent: name" "name: $agent" "$front"
	tools=$(sed -n 's/^tools: //p' <<<"$front")
	assert_not_contains "copilot $agent agent: no edit tool" '"edit"' "$tools"
	assert_not_contains "copilot $agent agent: no write tool" '"write"' "$tools"
	assert_contains "copilot $agent agent: guard matches bash" "matcher: bash" "$front"
	hook=$(sed -n "s/^ *bash: '\"\\\$HOME\/\.copilot\/\(.*\)\"'\$/\1/p" <<<"$front")
	assert_eq "copilot $agent agent: guard path" "hooks/$agent-bash-guard.sh" "$hook"
	assert_true "copilot $agent agent: guard executable" test -x "$COPILOT_DIR/$hook"

	# shellcheck disable=SC2016
	case $agent in
	tester) phrases=('`make -k test`' '`shellcheck <files>`' '`sh|bash|zsh -n <file>`' 'NOT RUN') ;;
	builder) phrases=('all/build/compile/dist/image/package[-*]' '`date`') ;;
	esac
	for body_file in "$file" "$MODULES/claude/.claude/agents/$agent.md"; do
		body=$(awk 'n >= 2; /^---$/ { n++ }' "$body_file")
		for p in "${phrases[@]}"; do
			assert_contains "${body_file#"$MODULES/"} body: $p" "$p" "$body"
		done
	done
	for instr in "$COPILOT_DIR/copilot-instructions.md" "$MODULES/claude/.claude/CLAUDE.md"; do
		assert_contains "$(basename "$instr") delegates to $agent" "\`$agent\` agent" "$(cat "$instr")"
	done
done

release_agent=$(cat "$MODULES/claude/.claude/agents/release.md")
assert_contains "release agent: name" "name: release" "$release_agent"
assert_contains "release agent: CHOICES block" "END CHOICES" "$release_agent"
for word in setup.sh stow develop; do
	assert_not_contains "release agent: repo-agnostic, no $word" "$word" "$release_agent"
done
assert_not_contains "release agent: no closing keyword in notes" "Closes #" "$release_agent"

vibe_release_agent=$(cat "$MODULES/vibe/.vibe/agents/release.toml")
assert_contains "vibe release agent: subagent" 'agent_type = "subagent"' "$vibe_release_agent"
assert_contains "vibe release agent: CHOICES block" "END CHOICES" "$vibe_release_agent"
for word in setup.sh stow develop; do
	assert_not_contains "vibe release agent: repo-agnostic, no $word" "$word" "$vibe_release_agent"
done
assert_not_contains "vibe release agent: no closing keyword in notes" "Closes #" "$vibe_release_agent"

vibe_planner_agent=$(cat "$MODULES/vibe/.vibe/agents/planner.toml")
assert_contains "vibe planner agent: primary" 'agent_type = "agent"' "$vibe_planner_agent"
assert_contains "vibe planner agent: display name" 'display_name = "Planner"' "$vibe_planner_agent"
assert_contains "vibe planner agent: writes disabled" 'disabled_tools = ["edit", "write_file"]' "$vibe_planner_agent"
assert_contains "vibe planner agent: Bash asks" 'permission = "ask"' "$vibe_planner_agent"
assert_contains "vibe planner agent: requires ask policy" "session approval policy is \`ask\`" "$vibe_planner_agent"
assert_contains "vibe planner agent: no execution" 'Plan approval is not approval to execute' "$vibe_planner_agent"
assert_contains "vibe planner agent: explicit handoff" '/agent default' "$vibe_planner_agent"
assert_not_contains "vibe planner agent: no skill dependency" '/plan' "$vibe_planner_agent"
for word in setup.sh stow develop; do
	assert_not_contains "vibe planner agent: repo-agnostic, no $word" "$word" "$vibe_planner_agent"
done

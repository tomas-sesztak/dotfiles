# copilot package
Deploys `.copilot/` → `~/.copilot`; `~/.copilot` stays a real dir (runtime state), each tracked entry is linked individually.

## Files
- `settings.json` — Copilot CLI settings (vim editor mode, footer fields).
- `copilot-instructions.md` — Copilot CLI global instructions; delegates tests/builds to the `tester`/`builder` agents.
- `hooks/guard-destructive.{json,sh,rules}` — `preToolUse` hook on `bash` returning `permissionDecision: "ask"` for destructive commands.
- `hooks/tmux-agent-state.{json,sh}` — Copilot counterpart of Claude's tmux agent-state hook.
- `agents/tester.agent.md` — Haiku custom agent that runs tests and reports failures; no edit tool, shell gated by `tester-bash-guard.sh` via agent-scoped `preToolUse` hook.
- `hooks/tester-bash-guard.sh` — port of Claude's tester Bash guard; denies via `permissionDecision: "deny"`.
- `agents/builder.agent.md` — Haiku custom agent that runs builds and reports raw errors; no edit tool, shell gated by `builder-bash-guard.sh` via agent-scoped `preToolUse` hook.
- `hooks/builder-bash-guard.sh` — port of Claude's builder Bash guard; denies via `permissionDecision: "deny"`.

## Decisions
- `copilot-instructions.md` is a regular file, maintained separately from `claude/.claude/CLAUDE.md`.
- Hooks are user-level, loaded at CLI start.
- guard: rules are human-editable, one `flags :: label :: ERE [:: unless-ERE]` per line; needs `jq`.
- guard: missing rules file, malformed line or unparsable input → ask; errors fail closed, timeouts fail open.
- guard: "ask" is enforced even under `--allow-all-tools`/autopilot; non-interactive (`-p`) sessions turn it into deny.
- guard covers `find -delete`, `git push --force`, any `kubectl`/`oc` op that changes cluster state or the active kubeconfig/context, and ops printing secret values; standalone `--dry-run=client|server` is exempt for create/apply-style ops.
- tmux hook uses PascalCase events; agent name is read from `session-state/<id>/workspace.yaml`.
- tester guard is a copy of `claude/.claude/hooks/tester-bash-guard.sh` so packages stay independent (`--no-claude`); keep allowlists in sync. Guard and agent frontmatter tested; agent runtime untested (no `copilot` binary locally).
- builder guard is a copy of `claude/.claude/hooks/builder-bash-guard.sh` so packages stay independent (`--no-claude`); keep denylists in sync. Guard and agent frontmatter tested; agent runtime untested (no `copilot` binary locally).
- tester/builder agent bodies mirror claude's (except tool wording and async builds); tests check key allowlist phrases in both.
- `settings.json.lock` is Copilot runtime state; gitignored.

## Tests
- `tests/guard.sh`, `tests/hooks.sh` (tmux hook; tester/builder guards: copilot I/O contract, parity with claude guards, agent frontmatter, delegation rules in global instructions).

# claude package
Deploys `.claude/` → `~/.claude`; `~/.claude` stays a real dir (runtime state), each tracked entry is linked individually.

## Files
- `CLAUDE.md` — global Claude Code instructions.
- `settings.json` — Claude Code settings; wires hooks and the status line.
- `statusline-command.sh` — two-line status line (model/repo/branch, rate-limit bars).
- `hooks/tmux-agent-state.sh` — maps Claude hook events to tmux agent states via `~/.tmux/scripts/agent-report`; no-op outside tmux.
- `hooks/tester-bash-guard.sh` — PreToolUse guard wired in `agents/tester.md` frontmatter; Bash allowlist of test/lint runners and linters (make targets limited to test/check/lint/unit/integration/smoke/all-tests/syntax/shellcheck/hadolint[-*]; `sh|bash|zsh -n` takes one file, since `+n` would execute it; write/delete/upload flags denied), exit 2 otherwise.
- `hooks/builder-bash-guard.sh` — PreToolUse guard wired in `agents/builder.md`; Bash denylist (privilege escalation, `rm`, container rm/prune/push, git changes, install/publish), exit 2 on a match; everything else is allowed.
- `agents/tester.md` — Haiku subagent that runs tests and reports failures; no edit tools, Bash gated by `tester-bash-guard.sh`.
- `agents/builder.md` — Haiku subagent that runs builds in the background and reports raw errors; no edit tools, Bash gated by `builder-bash-guard.sh`.
- `agents/release.md` — Sonnet subagent that releases any repo (promotion or trunk); proposes versions in a `CHOICES` block the main session shows via AskUserQuestion, then merges and tags on the pick.

## Decisions
- `~/.claude` holds real runtime/secret state; root `.gitignore` ignores `stow_modules/claude/.claude/**` and `!`-negates tracked files (nested files need their dir negated too).
- Google claude.ai connectors (Gmail, Calendar, Drive) are off in Claude Code via `deniedMcpServers` + `permissions.deny`; still enabled on claude.ai/mobile.
- Artifacts (built-in `claude-artifacts` MCP server) are off in Claude Code via the same two settings; still available on claude.ai.
- No skills are tracked; a local `skills/synced/` (Claude Code skill sync) is covered by the `.claude/**` ignore.
- `tester-bash-guard.sh` allowlist is mirrored in `copilot/.copilot/hooks/tester-bash-guard.sh`; keep in sync.
- tester's no-edit rule is enforced by an agent-scoped hook, not `permissions`, so it doesn't affect the main session.
- `builder-bash-guard.sh` denylist is mirrored in `copilot/.copilot/hooks/builder-bash-guard.sh`; keep in sync.
- builder uses a denylist so it stays general: new build tools or scripts need no edit. It is a safety net, not a sandbox (scripts and Makefiles are not inspected); keep the agent free of repo-specific names.
- builder has no Monitor tool: it runs shell commands outside the Bash guard; `run_in_background` completion notifications suffice.
- release agent holds only the procedure; shape, branches and bump rules come from each repo's `AGENTS.md`, and it stops if they are missing. It reads `origin/*` refs only, since checkouts may be live.
- release notes list issues without closing keywords, so merging the release PR can't close one the user wants open; leftovers are closed after tagging.
- release agent has no Copilot port: its approval flow needs AskUserQuestion/SendMessage.
- `~/.claude.json` is Claude Code's own state and not tracked. On a new machine `setup.sh deploy` creates it with only `hasCompletedOnboarding`, which skips the first-run setup (theme, login; use `/login`). The flag is undocumented: if it stops working, the setup just shows up again.
- `setup.sh --no-claude` exists so testing other packages doesn't unlink `~/.claude` mid-session.

## Tests
- `tests/hooks.sh` (tmux state hook, tester and builder Bash guards, release agent stays repo-agnostic), `tests/setup-script.sh` (stow link).

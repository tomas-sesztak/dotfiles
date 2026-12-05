# claude package
Deploys `.claude/` → `~/.claude`; `~/.claude` stays a real dir (runtime state), each tracked entry is linked individually.

## Files
- `CLAUDE.md` — global Claude Code instructions.
- `settings.json` — Claude Code settings; wires hooks and the status line.
- `statusline-command.sh` — two-line status line (model/repo/branch, rate-limit bars).
- `hooks/herdr-agent-state.sh` — herdr session-identity hook (pane labels/notifications), wired into `hooks.SessionStart`.
- `hooks/tmux-agent-state.sh` — maps Claude hook events to tmux agent states via `~/.tmux/scripts/agent-report`; no-op outside tmux.
- `hooks/tester-bash-guard.sh` — PreToolUse guard wired in `agents/tester.md` frontmatter; Bash allowlist of test/lint runners, exit 2 otherwise.
- `hooks/builder-bash-guard.sh` — PreToolUse guard wired in `agents/builder.md`; Bash allowlist of build commands + `podman images|inspect` + plain `echo` (no podman run/push/rm/mounts), exit 2 otherwise.
- `skills/*/SKILL.md` — user skills (`fork-agent`, `init-agents`, `cleanup-agents`, `fix-issues`).
- `agents/tester.md` — Haiku subagent that runs tests and reports failures; no edit tools, Bash gated by `tester-bash-guard.sh`.
- `agents/builder.md` — Haiku subagent that runs builds in the background and reports raw errors; no edit tools, Bash gated by `builder-bash-guard.sh`.

## Decisions
- `~/.claude` holds real runtime/secret state; root `.gitignore` ignores `stow_modules/claude/.claude/**` and `!`-negates tracked files (nested files need their dir negated too).
- `hooks/herdr-agent-state.sh` comes from `herdr integration install claude`; reinstalling overwrites it, tracked for reproducibility.
- `skills/synced/` is created at runtime by Claude Code skill sync (lands in the repo via the `skills` link); ignored, not tracked.
- tester's no-edit rule is enforced by an agent-scoped hook, not `permissions`, so it doesn't affect the main session.
- builder has no Monitor tool: it runs shell commands outside the Bash guard; `run_in_background` completion notifications suffice.
- `setup.sh --no-claude` exists so testing other packages doesn't unlink `~/.claude` mid-session.

## Tests
- `tests/hooks.sh` (tmux state hook, tester and builder Bash guards), `tests/setup-script.sh` (stow link).

## TODO
- none

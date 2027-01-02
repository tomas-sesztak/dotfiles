# claude package
Deploys `.claude/` → `~/.claude`; `~/.claude` stays a real dir (runtime state), each tracked entry is linked individually.

## Files
- `CLAUDE.md` — global Claude Code instructions.
- `settings.json` — Claude Code settings; wires hooks and the status line.
- `statusline-command.sh` — two-line status line (model/repo/branch, rate-limit bars).
- `hooks/tmux-agent-state.sh` — maps Claude hook events to tmux agent states via `~/.tmux/scripts/agent-report`; no-op outside tmux.
- `agents/runner.md` — Haiku subagent that runs tests, lint, builds and other long commands and reports failures.
- `agents/implementer.md` — Sonnet subagent that makes a specified change in a given worktree, checks it and leaves it uncommitted.
- `agents/release.md` — Sonnet subagent that releases any repo by tagging its release branch; proposes versions in a `CHOICES` block the main session shows via AskUserQuestion, then tags on the pick.

## Decisions
- `~/.claude` holds real runtime/secret state; root `.gitignore` ignores `stow_modules/claude/.claude/**` and `!`-negates tracked files (nested files need their dir negated too).
- Google claude.ai connectors (Gmail, Calendar, Drive) are off in Claude Code via `deniedMcpServers` + `permissions.deny`; still enabled on claude.ai/mobile.
- Artifacts (built-in `claude-artifacts` MCP server) are off in Claude Code via the same two settings; still available on claude.ai.
- No skills are tracked; a local `skills/synced/` (Claude Code skill sync) is covered by the `.claude/**` ignore.
- Agents are single Markdown files: no hooks, scripts or `tools:` list, limits are prose only. Keep them free of repo-specific names and portable to Vibe and Copilot.
- Subagents also load the global `CLAUDE.md`, so each agent's text says to do the work itself; otherwise it could delegate again or create worktrees.
- Descriptions are loaded in every session, so they stay short; details go in the body. The steps for showing the release choices are in the release agent's reply for the same reason.
- release agent holds only the procedure; the release branch and bump rules come from each repo's `AGENTS.md`, and it stops if they are missing. It reads `origin/*` refs only, since checkouts may be live.
- release agent only tags: no PRs and no issue closing (GitHub closes linked issues when a PR merges to the default branch).
- release agent has no Copilot port: its approval flow needs AskUserQuestion/SendMessage.
- `~/.claude.json` is Claude Code's own state and not tracked. On a new machine `setup.sh deploy` creates it with only `hasCompletedOnboarding`, which skips the first-run setup (theme, login; use `/login`). The flag is undocumented: if it stops working, the setup just shows up again.
- `setup.sh --no-claude` exists so testing other packages doesn't unlink `~/.claude` mid-session.

## Tests
- `tests/hooks.sh` (tmux state hook, agents have no hooks or tool lists, `runner`/`implementer` delegation, release agent stays repo-agnostic), `tests/setup-script.sh` (stow link).

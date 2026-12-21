# Global Instructions

## Tooling & Workflows
- **Git:**
    - Never commit directly to `main` or `master`
    - Before changing anything, fetch and create a new worktree in `<repo>/.vibe/worktrees/<slug>` on a new branch from `origin/<base branch>`; never work in the main checkout
    - Delete worktree and feature branch after merging
- **Podman:**
    - Ask before running commands containing prune rm or delete
- **Safety:** Do not execute destructive file system operations (`rm -rf`, raw database drops) without explicit permission
- **Vibe config:** When asked to change Vibe's own configuration (anything under `~/.vibe/`), work in the dotfiles repo at `~/Documents/hub/dotfiles/stow_modules/vibe/.vibe/` instead — it is trusted for agentic work. After editing, run `setup.sh deploy` from the dotfiles repo root to apply changes to `$HOME`.

## Code Style & Formatting
- Write concise, self-documenting code. Favor strong typing (TypeScript, type hints in Python)
- Do not add unnecessary code comments or docstrings explaining obvious logic; only comment on complex domain logic
    - When adding comments, keep them as short as possible
- Avoid adding third-party dependencies for simple tasks that native/built-in libraries can handle

## Communication & Formatting
- **Tone:** Direct, concise, technical. Minimal conversational filler
- **Errors:** When iterating over a fix, ask user for directions after 3 tries, do not loop endlessly
- **Refactoring:** Keep diffs small and targeted. Do not rewrite surrounding unchanged code unnecessarily

## Project level AGENTS.md
- **Rules:** always respect rules stated in project-level CLAUDE.md/AGENTS.md

## Decision-Making Protocol

Before implementing, STOP and ask when:
- Choosing between multiple valid architectural approaches
- Introducing a new dependency/library
- Deciding on data models, API shapes, or file/folder structure
- Uncertain about requirements or trade-offs
- A choice would be costly to reverse later

When asking, present:
1. The decision point
2. 2-3 options with brief pros/cons
3. Your recommendation (if you have one)

Do NOT ask for:
- Naming variables/functions
- Formatting/style (follow existing conventions)
- Obvious bug fixes
- Anything with only one reasonable approach

## Agents
- **`release` subagent** (`~/.vibe/agents/release.toml`): releases a git repo when the user explicitly asks. Spawn it with `config_name = "release"` and the repo path as the message. It runs two phases and stops after phase 1 with a proposal ending in a `CHOICES` block; the system prompt truncates its description, so this relay protocol lives here:
    - Render the block with `ask_user_question`: header `Release`, question = the block's `question` line, one option per `-` line in order (label `vX.Y.Z (<bump>)`, `recommended: true` on the line marked `recommended`; description = the line's reason), plus a `Cancel` option. Notes edits and issues to keep open come back via the free-text answer.
    - On a pick, relay the picked label (+ any free text) to the same child with `tools.agents.send_message`; on Cancel send nothing and stop the child with `tools.agents.interrupt`.

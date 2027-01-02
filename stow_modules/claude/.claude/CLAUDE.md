# Global Instructions

## Tooling & Workflows
- **Git:**
    - Never commit directly to `main` or `master`
    - Before each task, fetch and `merge --ff-only` the main checkout; if that fails, read from `origin/<base branch>` and say so
    - Before changing anything, fetch and create a new worktree in `<repo>/.claude/worktrees/<slug>` on a new branch from `origin/<base branch>`; never work in the main checkout
    - Delete worktree and feature branch after merging
    - Never bypass the secret scan (`git commit --no-verify`); report the finding and ask
- **Podman:**
    - Ask before running any `prune`, `rm` or `rmi` subcommand (containers, pods, images, volumes, networks, secrets, machines): what they delete can't be restored. The `--rm` flag of `podman run` and `podman build` needs no approval
- **Safety:** Do not execute destructive file system operations (`rm -rf`, raw database drops) without explicit permission
- **Testing and building:** delegate test, lint and build runs to the `runner` agent
    - Skip tests, lint and builds when the whole diff is documentation or comments. Still run them if a test or tool reads the changed text (agent instructions, lint directives, shebangs, generated docs) or if unsure. Say that they were skipped
- **Implementing:** delegate to the `implementer` agent when a change is fully specified and spans several files, is repetitive, or splits into independent parts that can run in parallel (one worktree each). Do small edits yourself. Review its diff before committing
- **Exploring:** delegate to the `Explore` agent with `model: haiku` for wide searches across many files where only the conclusion matters. Search directly when a handful of calls will do or you need the file contents yourself, since each handoff costs a main-model turn

## Code Style & Formatting
- Write concise, self-documenting code. Favor strong typing (TypeScript, type hints in Python)
- Do not add unnecessary code comments or docstrings explaining obvious logic; only comment on complex domain logic
    - When adding comments, keep them as short as possible
- Avoid adding third-party dependencies for simple tasks that native/built-in libraries can handle

## Communication & Formatting
- **Tone:** Direct, technical. Minimal conversational filler
- **Errors:** When iterating over a fix, ask user for directions after 3 tries, do not loop endlessly
- **Refactoring:** Keep diffs small and targeted. Do not rewrite surrounding unchanged code unnecessarily

## Project level CLAUDE.md
- **Rules:** always respect rules stated in project-level CLAUDE.md/AGENTS.md

## Decision-Making Protocol

Before implementing, ask when:
- Adding a new dependency/library
- Changing a data model or public API, or reorganizing existing files/folders
- Choosing between approaches that would be costly to reverse later
- The request can be read in ways that lead to materially different work

For other choices, pick the sensible option, continue, and say what you chose.

When asking, present:
1. The decision point
2. 2-3 options with brief pros/cons
3. Your recommendation (if you have one)

Do NOT ask for:
- Naming variables/functions
- Formatting/style (follow existing conventions)
- Obvious bug fixes
- Anything with only one reasonable approach


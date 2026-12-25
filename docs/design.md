# Design decisions

Binding rules across packages: behaviour, conventions, releases and testing. See also [architecture](architecture.md) and [security](security.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here. They hold the branch, release and issue-closing policy.

To change a decision: get approval first, then edit it here in the same PR as the code. IDs are never reused.

## Deployment

### DES-1: Deploy is repeatable and cleans up after removed packages
- **Rule:** `setup.sh deploy` can be run again at any time with the same result. It also removes dangling links that point into this repository (limits: SEC-7).
- **Why:** Stow cannot clean up links left by removed packages or files.
- **Enforced by:** `tests/setup-script.sh`
- **Source:** #156, #256

### DES-2: `claude` can be left out of a deploy
- **Rule:** `--no-claude` works with `deploy` and `undeploy`. Use it when testing other packages.
- **Why:** Unlinking `~/.claude` breaks a running Claude session.
- **Enforced by:** `tests/setup-script.sh`
- **Source:** #15

### DES-3: Agent docs are not deployed
- **Rule:** Each package has an `AGENTS.md` with its files, decisions and tests. Stow ignores these files. The root `AGENTS.md` only points to them.
- **Why:** Otherwise every package would link its doc to `~/AGENTS.md` and conflict.
- **Enforced by:** `setup.sh`, `tests/setup-script.sh`
- **Source:** #187

## Behaviour

### DES-4: Missing tools never block startup
- **Rule:** nvim and vim check for the external binaries they need, report what is missing and carry on. Features without their main binary stay off where the package says so.
- **Why:** The same config runs on machines and containers that lack some tools, and the editor must always open, also to fix a broken setup.
- **Enforced by:** `tests/editors.sh` (start without errors), review
- **Source:** #20, #32

### DES-5: Same movement keys everywhere
- **Rule:** `Ctrl-h/j/k/l` moves between panes and splits in nvim, vim and tmux, and crosses from an editor split into the neighbouring tmux pane.
- **Why:** One muscle memory for all tools, with no need to know whether the editor or tmux owns a split.
- **Enforced by:** review
- **Source:** #25, #33, `README.md`

### DES-6: vi keys by default
- **Rule:** zsh, tmux copy mode, Claude Code, Copilot and Vibe use vi key bindings.
- **Why:** Every input works like the editor, and text can be moved through and selected without a mouse.
- **Enforced by:** review
- **Source:** #96, #139, #146, #289, `43ef3c6`

### DES-7: One colour palette
- **Rule:** The zsh prompt and tmux use the Tokyo Night (Night) hex colours.
- **Why:** Consistency across the repository.
- **Enforced by:** review
- **Source:** #46, #47

### DES-8: Update alerts never update
- **Rule:** The tmux status bar only shows that a newer version exists. Updating is a deliberate `dotfiles-update`, which always moves the checkout to `main` and redeploys.
- **Why:** An update changes the live config, so the user picks the moment.
- **Enforced by:** `tests/update-check.sh`, `tests/dotfiles-update.sh`
- **Source:** #196, #212

## Releases

### DES-9: The release agent is generic, the policy is local
- **Rule:** The `release` agent holds only the procedure. Branches, release shape and bump rules come from the repository's `AGENTS.md`; if they are missing, the agent stops.
- **Why:** The agent is available in every repository.
- **Enforced by:** `tests/hooks.sh`
- **Source:** #278, #291

## Agents

### DES-10: Tests and builds run in cheap subagents
- **Rule:** Claude and Copilot hand test and lint runs to `tester` and builds to `builder`. Both use a Haiku model, have no edit tools and report failures without fixing them.
- **Why:** Running commands and reading logs does not need an expensive model. The main session knows the task, so it decides on fixes.
- **Enforced by:** `tests/hooks.sh`
- **Source:** #197, #239, #263, #264, #270

### DES-11: Each AI tool has its own global instructions
- **Rule:** The global instruction files of Claude, Copilot and Vibe are separate regular files, maintained independently.
- **Why:** The tools differ in features, paths and agent names, and a shared file would tie the packages together (ARCH-5).
- **Enforced by:** review
- **Source:** #161, #289, #290

## Testing and documentation

### DES-12: Tests are local and isolated
- **Rule:** No test CI and no git hooks that run tests; the global secret scan (SEC-13) is not a test. Tests use a temporary `$HOME`, a private tmux server and an isolated git config, and never touch the real setup.
- **Why:** There is a single developer; CI will be added later. Isolation protects the live setup and keeps local settings from changing the results.
- **Enforced by:** `tests/lib.sh`
- **Source:** #185

### DES-13: Open work lives in GitHub issues
- **Rule:** No TODO sections in the docs.
- **Why:** All open work is in one place, and the docs that agents load stay small.
- **Enforced by:** review
- **Source:** #243

## Local decisions
Equally binding: the `AGENTS.md` files listed in [architecture](architecture.md#local-decisions).

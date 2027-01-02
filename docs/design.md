# Design decisions

Binding rules across packages: behaviour, conventions, releases and testing. See also [architecture](architecture.md) and [security](security.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here. They hold the branch and release policy.

To change a decision: get approval first, then edit it here in the same PR as the code.

## Deployment
- **Repeatable deploy that cleans up:** `setup.sh deploy` can be run again at any time with the same result. It also removes dangling links that point into this repository, because Stow cannot clean up links left by removed packages or files (limits: "What `setup.sh` may delete" in [security](security.md)).
- **`claude` can be left out:** `--no-claude` works with `deploy` and `undeploy`. Use it when testing other packages, because unlinking `~/.claude` breaks a running Claude session.
- **Agent docs are not deployed:** each package has an `AGENTS.md` with its files, decisions and tests. Stow ignores these files; otherwise every package would link its doc to `~/AGENTS.md` and conflict. The root `AGENTS.md` only points to them.

## Behaviour
- **Missing tools never block startup:** nvim and vim check for the external binaries they need, report what is missing and carry on. Features without their main binary stay off where the package says so. The same config runs on machines and containers that lack some tools, and the editor must always open, also to fix a broken setup.
- **Same movement keys everywhere:** `Ctrl-h/j/k/l` moves between panes and splits in nvim, vim and tmux, and crosses from an editor split into the neighbouring tmux pane, with no need to know which of them owns a split.
- **vi keys by default:** zsh, tmux copy mode, Claude Code, Copilot and Vibe use vi key bindings, so every input works like the editor and text can be selected without a mouse.
- **One colour palette:** the zsh prompt and tmux use the Tokyo Night (Night) hex colours, for consistency.
- **Update alerts never update:** the tmux status bar only shows that a newer release tag exists; unreleased commits on `main` do not count. Updating changes the live config, so the user picks the moment with a deliberate `dotfiles-update`, which switches the checkout to `main`, moves it to the newest release tag and redeploys. A `main` that is already past that tag stays where it is. Exception: sessions started in the hub fast-forward the checkout to `origin/main` automatically and run `setup.sh deploy`.

## Releases
- **One branch, releases are tags:** `main` is the only permanent branch and takes every pull request. A release is only a new tag on its head, so there is no release branch or release pull request, and other machines update only to tagged versions.
- **Generic release agent, local policy:** the `release` agent is available in every repository, so it holds only the procedure: propose a version, then tag. The release branch and bump rules come from the repository's `AGENTS.md`; if they are missing, the agent stops.

## Agents
- **Tests and builds run in cheap subagents:** Claude hands test, lint and build runs to `runner`; Copilot uses `tester` and `builder`. All use a Haiku model, because running commands and reading logs does not need an expensive one. They report failures without fixing them: the main session knows the task, so it decides on fixes.
- **Specified changes can go to `implementer`:** Claude hands it larger, fully specified changes, which keeps the main session's context small. It uses Sonnet, checks its own work and leaves the diff uncommitted, because the main session reviews it before committing.
- **Separate global instructions per AI tool:** the global instruction files of Claude, Copilot and Vibe are separate regular files, maintained independently. The tools differ in features, paths and agent names, and a shared file would tie the packages together (see "Packages work independently" in [architecture](architecture.md)).

## Testing and documentation
- **Local, isolated tests:** no test CI and no git hooks that run tests; the global secret scan (see [security](security.md)) is not a test. There is a single developer; CI will be added later. Tests use a temporary `$HOME`, a private tmux server and an isolated git config, and never touch the real setup. This protects the live setup and keeps local settings from changing the results.
- **Open work lives in GitHub issues:** no TODO sections in the docs, so all open work is in one place and the docs that agents load stay small.

## Local decisions
Equally binding: the `AGENTS.md` files listed in [architecture](architecture.md#local-decisions).

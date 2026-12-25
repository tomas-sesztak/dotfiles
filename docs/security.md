# Security decisions

Binding rules across packages: secrets, agent permissions, shell safety and destructive actions. See also [architecture](architecture.md) and [design](design.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here.

To change a decision: get approval first, then edit it here in the same PR as the code. IDs are never reused.

## Secrets and private data

### SEC-1: Directories with secrets are tracked by allowlist
- **Rule:** For `claude` and `vibe`, `.gitignore` ignores everything and re-includes each tracked file by name. A new file stays untracked until it gets its own `!` line. Credentials, tokens, sessions, history and caches are never tracked.
- **Why:** These directories hold runtime state and secrets next to the config.
- **Enforced by:** `.gitignore`
- **Source:** #7, #289

### SEC-2: The global gitignore is not a safeguard for secrets
- **Rule:** The global ignore file covers only what the machine or its tools create in any repository. Secrets and build output are ignored in each repository's own `.gitignore`.
- **Why:** CI and other clones see that file too.
- **Enforced by:** review
- **Source:** #285

## Shell safety

### SEC-3: Names and paths are never pasted into shell or editor commands
- **Rule:** Directory names, buffer names, tmux formats and similar values are passed as arguments, options, environment variables or files. They are never interpolated into a nested shell string or an Ex command.
- **Why:** A directory or buffer named like `$(cmd)` would execute `cmd`.
- **Enforced by:** `tests/tmux.sh`, `tests/editors.sh`
- **Source:** #201, #202

### SEC-4: Background work never prompts
- **Rule:** The background fetch for the update alert runs without credential prompts and at most once an hour, also after a failure.
- **Why:** The check is automated and has to work for every user of this repository, not only its owner, so it cannot rely on someone answering a prompt. Without the limit, every status bar refresh would retry while offline.
- **Enforced by:** `dotfiles-update-check`, `tests/update-check.sh` (throttling)
- **Source:** #196

## Agent permissions

### SEC-5: Subagent shells are guarded, tightly for `tester`, loosely for `builder`
- **Rule:** `tester` may run only allowlisted test and lint commands, without shell metacharacters or flags that write, delete, upload or run other binaries. `builder` may run anything except denylisted actions: privilege escalation, `rm`, container removal or push, git changes, install and publish. The guards apply only to these agents, not to the main session.
- **Accepted limit:** The `builder` guard is a safety net, not a sandbox: it does not look inside scripts or Makefiles.
- **Why:** `builder` must stay general, so that new build tools need no guard change. For `tester`, an open shell would bypass its no-edit rule.
- **Enforced by:** `tester-bash-guard.sh` and `builder-bash-guard.sh` in both packages, `tests/hooks.sh`
- **Source:** #227, #261, #282, #303

### SEC-6: Copilot asks before destructive commands
- **Rule:** Copilot needs confirmation for `find -delete`, forced git pushes, any `kubectl` or `oc` command that changes a cluster or the active context, and commands that print secret values. If the guard cannot read its input or rules, it asks.
- **Accepted limit:** If the hook times out, the command is not stopped.
- **Why:** Deletions, forced pushes and cluster changes are hard to undo, and printed secrets end up in the model's context and logs. The hook also asks when all tools are allowed.
- **Enforced by:** `guard-destructive.sh`, `tests/guard.sh`
- **Source:** #162, #186

### SEC-7: `setup.sh` deletes only what is provably its own or redundant
- **Rule:** Deploy may remove dangling links whose target lies in this repository, leftover links at `~/.zshrc` and `~/.tmux.conf`, and a local `~/.config/git/ignore` whose lines are all in the package. Any other conflict stops the deploy. It does not search `$HOME` recursively.
- **Why:** A conflicting file may hold content that exists nowhere else. No recursive search: `$HOME` can be huge.
- **Enforced by:** `tests/setup-script.sh`
- **Source:** #156, #173, #256, #284

### SEC-8: Google connectors and Artifacts are off in Claude Code
- **Rule:** Gmail, Google Calendar, Google Drive and Artifacts are blocked with both `deniedMcpServers` and `permissions.deny`.
- **Scope:** Claude Code only; claude.ai and mobile are not affected.
- **Why:** Their tools take up context in every session.
- **Enforced by:** `stow_modules/claude/.claude/settings.json`
- **Source:** #301, #302

### SEC-9: Vibe asks before remote and privileged commands
- **Rule:** `sudo`, `ansible`, `ssh`, `scp`, `rsync`, `curl`, `bootc switch|upgrade|rollback` and `./trust.sh --fix` are listed as sensitive in Vibe's config.
- **Why:** They can change other machines or the whole system, or send local data elsewhere.
- **Enforced by:** `stow_modules/vibe/.vibe/config.toml`
- **Source:** #289

## Releases and repository access

### SEC-10: Releases need the user's choice and cannot rewrite history
- **Rule:** The `release` agent merges and tags only after the user picked a version, and only the exact commit it proposed. It stops on any unexpected result. It never force-pushes, never deletes a branch, never moves, reuses or deletes a tag, and never merges a PR it did not create.
- **Why:** A step that fails unnoticed can tag the wrong commit.
- **Enforced by:** agent instructions; SEC-11
- **Source:** #258, #272, #278

### SEC-11: GitHub protects branches and version tags
- **Rule:** `main` and `develop` accept changes only through pull requests and reject force-pushes; `develop` cannot be deleted. Tags matching `v*` cannot be moved or deleted.
- **Why:** `develop` is permanent, and a version must always mean the same commit. GitHub enforces this even if an agent ignores its instructions.
- **Enforced by:** GitHub rulesets "Protected main", "Protected develop", "Immutable version tags"
- **Source:** #206, repository settings

### SEC-12: Only the owner can trigger the GitHub Claude workflow
- **Rule:** `@claude` mentions from anyone else skip the job. The workflow has read access to contents, pull requests, issues and actions; its only write permission is `id-token`.
- **Why:** The action's own check would also admit future collaborators.
- **Enforced by:** `.github/workflows/claude.yml`
- **Source:** #171

### SEC-13: Every commit is scanned for secrets
- **Rule:** The tracked global git config runs `gitleaks` as a pre-commit hook in every repository. A finding blocks the commit, and so does a missing `gitleaks`. Findings are redacted. Agents never bypass the scan.
- **Accepted limits:** `--no-verify` skips it, and git runs no pre-commit hook for cherry-picks and clean merges. Git older than 2.54 ignores the hook without a warning.
- **Why:** A pushed secret has to be rotated. A global hook needs no setup per clone and also covers new repositories.
- **Enforced by:** `stow_modules/git/.config/git/config`, `tests/git-hook.sh`; agents: global instructions
- **Source:** #PRNUM

## Local decisions
Equally binding: the `AGENTS.md` files listed in [architecture](architecture.md#local-decisions).

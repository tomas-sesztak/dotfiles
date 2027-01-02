# Security decisions

Binding rules across packages: secrets, agent permissions, shell safety and destructive actions. See also [architecture](architecture.md) and [design](design.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here.

To change a decision: get approval first, then edit it here in the same PR as the code.

## Secrets and private data
- **Directories with secrets are tracked by allowlist:** `claude` and `vibe` hold runtime state and secrets next to the config, so their `.gitignore` ignores everything and re-includes each tracked file by name. A new file stays untracked until it gets its own `!` line. Credentials, tokens, sessions, history and caches are never tracked.
- **The global gitignore is not a safeguard for secrets:** it covers only what the machine or its tools create in any repository. Secrets and build output are ignored in each repository's own `.gitignore`, which CI and other clones see too.
- **Every commit is scanned for secrets:** the tracked global git config runs `gitleaks` as a pre-commit hook in every repository, with no setup per clone, because a pushed secret has to be rotated. A finding blocks the commit, and so does a missing `gitleaks`. Findings are redacted. Agents never bypass the scan.
  - Accepted limits: `--no-verify` skips it, and git runs no pre-commit hook for cherry-picks and clean merges. Git older than 2.54 ignores the hook without a warning.

## Shell safety
- **Names and paths are never pasted into shell or editor commands:** directory names, buffer names, tmux formats and similar values are passed as arguments, options, environment variables or files. They are never interpolated into a nested shell string or an Ex command, where a name like `$(cmd)` would execute `cmd`.
- **Background work never prompts:** the background fetch for the update alert runs without credential prompts, because it has to work for every user of this repository and cannot rely on someone answering. It runs at most once an hour, also after a failure; otherwise every status bar refresh would retry while offline.

## Agent permissions
- **Claude's subagents are limited by instructions only:** `runner`, `implementer` and `release` are plain definitions without guard scripts or tool lists, so they stay short, general and portable. Auto mode's checks are the only enforcement.
  - Accepted limit: an agent can ignore its text. In trial runs `runner` ran an unapproved deploy in 1 of 4 cases, so the main session must not hand it such commands without the user's approval.
- **Copilot's subagent shells are guarded, tight for `tester`, loose for `builder`:** the guards apply only to these agents, not to the main session.
  - `tester` may run only allowlisted test and lint commands, without shell metacharacters or flags that write, delete, upload or run other binaries. An open shell would bypass its no-edit rule.
  - `builder` may run anything except denylisted actions: privilege escalation, `rm`, container removal or push, git changes, install and publish. It must stay general, so that new build tools need no guard change.
  - Accepted limit: the `builder` guard is a safety net, not a sandbox: it does not look inside scripts or Makefiles.
- **Copilot asks before destructive commands:** it needs confirmation for `find -delete`, forced git pushes, any `kubectl` or `oc` command that changes a cluster or the active context, and commands that print secret values, which would end up in the model's context and logs. The hook also asks when all tools are allowed, and if the guard cannot read its input or rules.
  - Accepted limit: if the hook times out, the command is not stopped.
- **Google connectors and Artifacts are off in Claude Code:** Gmail, Google Calendar, Google Drive and Artifacts are blocked with both `deniedMcpServers` and `permissions.deny`, because their tools take up context in every session. claude.ai and mobile are not affected.
- **Vibe asks before remote and privileged commands:** `sudo`, `ansible`, `ssh`, `scp`, `rsync`, `curl` and `bootc switch|upgrade|rollback` are listed as sensitive in Vibe's config. They can change other machines or the whole system, or send local data elsewhere.

## Destructive actions
- **What `setup.sh` may delete:** only what is provably its own or redundant: dangling links whose target lies in this repository, links that replace a whole `~/.claude`, `~/.copilot` or `~/.vibe` with the package directory (untracked files in it are moved to the new real directory), leftover links at `~/.zshrc` and `~/.tmux.conf`, and a local `~/.config/git/ignore` whose lines are all in the package. Any other conflict stops the deploy, because the file may hold content that exists nowhere else. It does not search `$HOME` recursively, which can be huge.

## Releases and repository access
- **Releases need the user's choice and cannot rewrite history:** the `release` agent tags only after the user picked a version, and only the exact commit it proposed. It stops on any unexpected result, because a step that fails unnoticed can tag the wrong commit. It never creates or merges a PR, never pushes to or deletes a branch, and never moves, reuses or deletes a tag.
- **GitHub protects branches and version tags:** `main` accepts changes only through pull requests and rejects force-pushes. Tags matching `v*` cannot be moved or deleted, because a version must always mean the same commit. GitHub enforces this even if an agent ignores its instructions.

## Local decisions
Equally binding: the `AGENTS.md` files listed in [architecture](architecture.md#local-decisions).

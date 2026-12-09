---
name: fork-agent
description: Fork repo, start agent in new worktree. Use for new agent, new session, worktree, or GitHub issue.
model: haiku
---

# Fork Agent

Figure out a session name and optional initial command from the user's request, then call:

```sh
zsh -ic 'fork-agent -a claude -w "$1" ${2:+-c "$2"}' _ "<name>" "<command-or-empty>"
```

Worktree creation and the tmux window live in the script. Report its output
(worktree path / tmux window) to the user.

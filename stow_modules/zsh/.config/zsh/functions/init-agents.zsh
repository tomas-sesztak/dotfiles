function init-agents {
	local -a opt_agent opt_path opt_help
	zparseopts -D -E -- a:=opt_agent p:=opt_path h=opt_help -help=opt_help
	if (( $? )) || (( $#opt_help )) || (( ! $#opt_agent )) || (( ! $#opt_path )); then
		init-agents-help
		return 1
	fi

	local agent="${opt_agent[-1]}" repo_path="${opt_path[-1]}"
	if [ ! -d "$repo_path" ]; then
		echo "init-agents: not a directory: $repo_path" >&2
		return 1
	fi

	if [ -n "$TMUX" ]; then
		_init-agents-tmux "$agent" "$repo_path"
	else
		echo "init-agents: must be run from inside tmux" >&2
		return 1
	fi
}

function init-agents-help {
	cat <<-EOF
	Usage: init-agents -a <agent> -p <path>

	  For each top-level git repository directory under <path>, ensure a
	  window named after that directory exists in the current
	  tmux session. If missing, create it with a horizontal split:
	  <agent> running in the top pane (cwd set to the repo), and a blank
	  interactive shell (same cwd) in the bottom pane for manual commands.
	  Entries that already exist are left untouched.

	  Must be run from inside tmux (\$TMUX set); errors otherwise. <agent>
	  is run directly as a shell command (e.g. claude, copilot, aider).

	  When <agent> is "claude" or "copilot" it is also given a
	  matching session/display name (-n / --name).

	  -a <agent>   Command/agent to launch.
	  -p <path>    Directory whose top-level git repos should get windows.
	  -h, --help   Show this help.
	EOF
}

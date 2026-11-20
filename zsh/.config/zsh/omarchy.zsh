# Omarchy Zsh integration — native Zsh port of /usr/share/omarchy/default/bash/*
# Sourced by ~/.config/zsh/.zshrc after oh-my-zsh and `bindkey -v`.

: "${OMARCHY_PATH:=/usr/share/omarchy}"

# --- Environment (mirrors default/bash/envs) ---
export EDITOR="${EDITOR:-nvim}"
export SUDO_EDITOR="$EDITOR"
export BROWSER="${BROWSER:-omarchy-launch-browser}"
export BAT_THEME=ansi

export MANROFFOPT="-c"
export MANPAGER="sh -c 'col -bx | bat -l man -p'"

if [[ -z "${LANG:-}" ]]; then
	[[ -r /etc/locale.conf ]] && emulate sh -c 'source /etc/locale.conf'
	LANG="${LANG:-C.UTF-8}"
	export LANG LANGUAGE LC_CTYPE LC_NUMERIC LC_TIME LC_COLLATE LC_MONETARY \
		LC_MESSAGES LC_PAPER LC_NAME LC_ADDRESS LC_TELEPHONE LC_MEASUREMENT \
		LC_IDENTIFICATION
fi

# Ensure command hashing is off for mise (mirrors bash `set +h`)
setopt NO_HASH_CMDS NO_HASH_DIRS

# --- Tool initialization (mirrors default/bash/init) ---
if (( $+commands[mise] )); then
	eval "$(mise activate zsh)"
fi

if (( $+commands[zoxide] )); then
	eval "$(zoxide init zsh)"
fi

if (( $+commands[try] )); then
	try() {
		unfunction try
		eval "$(SHELL=/usr/bin/zsh command try init ~/Work/tries)"
		try "$@"
	}
fi

if (( $+commands[fzf] )) && [[ -r /usr/share/fzf/key-bindings.zsh ]]; then
	source /usr/share/fzf/key-bindings.zsh
fi

# --- Aliases (mirrors default/bash/aliases) ---
if (( $+commands[eza] )); then
	alias ls='eza -lh --group-directories-first --icons=auto'
	alias lsa='ls -a'
	alias lt='eza --tree --level=2 --long --icons --git'
	alias lta='lt -a'
fi

if [[ "${TERM:-}" == "xterm-kitty" ]]; then
	alias ff="fzf --preview 'case \$(file --mime-type -b {}) in image/*) kitty icat --clear --transfer-mode=memory --stdin=no --place=\${FZF_PREVIEW_COLUMNS}x\${FZF_PREVIEW_LINES}@0x0 {} ;; *) bat --style=numbers --color=always {} ;; esac'"
else
	alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
fi
alias eff='$EDITOR "$(ff)"'
sff() {
	if (( $# == 0 )); then
		echo "Usage: sff <destination> (e.g. sff host:/tmp/)"
		return 1
	fi
	local file
	file=$(find . -type f -printf '%T@\t%p\n' | sort -rn | cut -f2- | ff) && [[ -n "$file" ]] && scp "$file" "$1"
}

if (( $+commands[zoxide] )); then
	unalias cd 2>/dev/null
	zd() {
		if (( $# == 0 )); then
			builtin cd ~ || return
		elif [[ -d $1 ]]; then
			builtin cd "$1" || return
		else
			if ! z "$@"; then
				echo "Error: Directory not found"
				return 1
			fi
			printf "\U000F17A9 "
			pwd
		fi
	}
	alias cd="zd"
fi

unalias open 2>/dev/null
open() (
	xdg-open "$@" >/dev/null 2>&1 &
)

# Directories
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Tools
alias a='omarchy-agent --inline'
alias c='opencode --auto'
alias cx='printf "\033[2J\033[3J\033[H" && claude --permission-mode auto'
alias cy='codex --approve-for-me'
alias d='docker'
alias r='rails'
alias t='tmux attach || tmux new -s Work'
alias h='herdr'
alias ic='tdl c'
alias ix='tdl cx'
alias icx='tdl c cx'
alias mup='MISE_MINIMUM_RELEASE_AGE=0 mise up'
n() { if (( $# == 0 )); then command nvim .; else command nvim "$@"; fi; }

# Git
alias g='git'
alias gcm='git commit -m'
alias gcam='git commit -a -m'
alias gcad='git commit -a --amend'

# --- Helper Functions (Zsh-safe port of default/bash/fns/*) ---

# Compression
compress() { tar -czf "${1%/}.tar.gz" "${1%/}"; }
alias decompress="tar -xzf"

# Drives
iso2sd() {
	if (( $# < 1 )); then
		echo "Usage: iso2sd <input_file> [output_device]"
		echo "Example: iso2sd ~/Downloads/ubuntu-25.04-desktop-amd64.iso /dev/sda"
		return 1
	fi

	local iso="$1"
	local drive="${2:-}"

	if [[ -z $drive ]]; then
		local available_sds
		available_sds=$(lsblk -dpno NAME | grep -E '/dev/sd')

		if [[ -z $available_sds ]]; then
			echo "No SD drives found and no drive specified"
			return 1
		fi

		drive=$(omarchy-drive-select "$available_sds")

		if [[ -z $drive ]]; then
			echo "No drive selected"
			return 1
		fi
	fi

	sudo dd bs=4M status=progress oflag=sync if="$iso" of="$drive"
	sudo eject "$drive"
}

format-drive() {
	if (( $# != 2 )); then
		echo "Usage: format-drive <device> <name>"
		echo "Example: format-drive /dev/sda 'My Stuff'"
		echo -e "\nAvailable drives:"
		lsblk -d -o NAME -n | awk '{print "/dev/"$1}'
	else
		echo "WARNING: This will completely erase all data on $1 and label it '$2'."
		local confirm=""
		read -r "confirm?Are you sure you want to continue? (y/N): "

		if [[ $confirm =~ ^[Yy]$ ]]; then
			sudo wipefs -a "$1"
			sudo dd if=/dev/zero of="$1" bs=1M count=100 status=progress
			sudo parted -s "$1" mklabel gpt
			sudo parted -s "$1" mkpart primary 1MiB 100%
			sudo parted -s "$1" set 1 msftdata on

			local partition
			partition="$([[ $1 == *"nvme"* ]] && echo "${1}p1" || echo "${1}1")"
			sudo partprobe "$1" || true
			sudo udevadm settle || true

			sudo mkfs.exfat -n "$2" "$partition"

			echo "Drive $1 formatted as exFAT and labeled '$2'."
		fi
	fi
}

# Herdr dev layouts
_herdr_ratio() {
	awk -v a="$1" -v b="$2" 'BEGIN { printf "%.4f", a / b }'
}

_herdr_split() {
	herdr pane split "$1" --direction "$2" --ratio "$3" --cwd "$4" --no-focus |
		jq -r '.result.pane.pane_id'
}

hdl() {
	[[ -z ${1:-} ]] && { echo "Usage: hdl <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
	[[ -z ${HERDR_PANE_ID:-} ]] && { echo "You must start herdr to use hdl."; return 1; }

	local current_dir="${PWD}"
	local editor_pane="$HERDR_PANE_ID" ai_pane ai2_pane
	local ai="$1" ai2="${2:-}"

	herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null
	_herdr_split "$editor_pane" down 0.85 "$current_dir" >/dev/null
	ai_pane=$(_herdr_split "$editor_pane" right 0.7 "$current_dir")

	if [[ -n $ai2 ]]; then
		ai2_pane=$(_herdr_split "$ai_pane" down 0.5 "$current_dir")
		herdr pane run "$ai2_pane" "$ai2" >/dev/null
	fi

	herdr pane run "$ai_pane" "$ai" >/dev/null
	herdr pane run "$editor_pane" "$EDITOR ." >/dev/null
}

hds() {
	[[ -n ${1:-} ]] && { echo "Usage: hds"; return 1; }
	[[ -z ${HERDR_PANE_ID:-} ]] && { echo "You must start herdr to use hds."; return 1; }

	local current_dir="${PWD}"
	local editor_pane="$HERDR_PANE_ID" diff_pane terminal_pane opencode_pane

	herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null
	terminal_pane=$(_herdr_split "$editor_pane" down 0.5 "$current_dir")
	diff_pane=$(_herdr_split "$editor_pane" right 0.5 "$current_dir")
	opencode_pane=$(_herdr_split "$terminal_pane" right 0.5 "$current_dir")

	herdr pane run "$editor_pane" "nvim ." >/dev/null
	herdr pane run "$diff_pane" "hunk diff --watch" >/dev/null
	herdr pane run "$opencode_pane" "opencode" >/dev/null
}

hdlm() {
	[[ -z ${1:-} ]] && { echo "Usage: hdlm <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
	[[ -z ${HERDR_PANE_ID:-} ]] && { echo "You must start herdr to use hdlm."; return 1; }

	local ai="$1" ai2="${2:-}" base_dir="$PWD" first=true hdl_command dir dirpath pane_id

	herdr workspace rename "$HERDR_WORKSPACE_ID" "$(basename "$base_dir")" >/dev/null

	for dir in "$base_dir"/*/(N); do
		[[ -d $dir ]] || continue
		dirpath="${dir%/}"

		hdl_command="hdl ${(q)ai}"
		[[ -n $ai2 ]] && hdl_command="$hdl_command ${(q)ai2}"

		if $first; then
			herdr pane run "$HERDR_PANE_ID" "cd ${(q)dirpath} && $hdl_command" >/dev/null
			first=false
		else
			pane_id=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$dirpath" --no-focus |
				jq -r '.result.root_pane.pane_id')
			herdr pane run "$pane_id" "$hdl_command" >/dev/null
		fi
	done
}

hsl() {
	[[ -z ${1:-} || -z ${2:-} ]] && { echo "Usage: hsl <pane_count> <command>"; return 1; }
	[[ -z ${HERDR_PANE_ID:-} ]] && { echo "You must start herdr to use hsl."; return 1; }

	local count="$1" cmd="$2" current_dir="${PWD}"
	local -a columns panes

	herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null

	local cols=1
	while (( cols * cols < count )); do ((cols++)); done

	columns=("$HERDR_PANE_ID")
	local k
	for (( k = 1; k < cols; k++ )); do
		columns+=("$(_herdr_split "${columns[-1]}" right "$(_herdr_ratio 1 $((cols - k + 1)))" "$current_dir")")
	done

	local col index rows j last
	for (( index = 1; index <= cols; index++ )); do
		col="${columns[index]}"
		rows=$(( count / cols ))
		(( index - 1 < count % cols )) && (( rows++ ))
		panes+=("$col")
		last="$col"
		for (( j = 1; j < rows; j++ )); do
			last=$(_herdr_split "$last" down "$(_herdr_ratio 1 $((rows - j + 1)))" "$current_dir")
			panes+=("$last")
		done
	done

	local pane
	for pane in "${panes[@]}"; do
		herdr pane run "$pane" "$cmd" >/dev/null
	done
}

# Tmux dev layouts
tdl() {
	[[ -z ${1:-} ]] && { echo "Usage: tdl <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
	[[ -z ${TMUX:-} ]] && { echo "You must start tmux to use tdl."; return 1; }

	local current_dir="${PWD}"
	local editor_pane="$TMUX_PANE" ai_pane ai2_pane
	local ai="$1" ai2="${2:-}"

	tmux rename-window -t "$editor_pane" "$(basename "$current_dir")"
	tmux split-window -v -p 15 -t "$editor_pane" -c "$current_dir"
	ai_pane=$(tmux split-window -h -p 30 -t "$editor_pane" -c "$current_dir" -P -F '#{pane_id}')

	if [[ -n $ai2 ]]; then
		ai2_pane=$(tmux split-window -v -t "$ai_pane" -c "$current_dir" -P -F '#{pane_id}')
		tmux send-keys -t "$ai2_pane" "$ai2" C-m
	fi

	tmux send-keys -t "$ai_pane" "$ai" C-m
	tmux send-keys -t "$editor_pane" "$EDITOR ." C-m
	tmux select-pane -t "$editor_pane"
}

tds() {
	[[ -n ${1:-} ]] && { echo "Usage: tds"; return 1; }
	[[ -z ${TMUX:-} ]] && { echo "You must start tmux to use tds."; return 1; }

	local current_dir="${PWD}"
	local editor_pane="$TMUX_PANE" diff_pane terminal_pane opencode_pane

	tmux rename-window -t "$editor_pane" "$(basename "$current_dir")"
	terminal_pane=$(tmux split-window -v -p 50 -t "$editor_pane" -c "$current_dir" -P -F '#{pane_id}')
	diff_pane=$(tmux split-window -h -p 50 -t "$editor_pane" -c "$current_dir" -P -F '#{pane_id}')
	opencode_pane=$(tmux split-window -h -p 50 -t "$terminal_pane" -c "$current_dir" -P -F '#{pane_id}')

	tmux send-keys -t "$editor_pane" -l "nvim ."
	tmux send-keys -t "$editor_pane" C-m
	tmux send-keys -t "$diff_pane" -l "hunk diff --watch"
	tmux send-keys -t "$diff_pane" C-m
	tmux send-keys -t "$opencode_pane" -l "opencode"
	tmux send-keys -t "$opencode_pane" C-m
	tmux select-pane -t "$editor_pane"
}

tdlm() {
	[[ -z ${1:-} ]] && { echo "Usage: tdlm <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
	[[ -z ${TMUX:-} ]] && { echo "You must start tmux to use tdlm."; return 1; }

	local ai="$1" ai2="${2:-}" base_dir="$PWD" first=true dir dirpath pane_id

	tmux rename-session "$(basename "$base_dir" | tr '.:' '--')"

	for dir in "$base_dir"/*/(N); do
		[[ -d $dir ]] || continue
		dirpath="${dir%/}"

		if $first; then
			tmux send-keys -t "$TMUX_PANE" "cd '$dirpath' && tdl $ai $ai2" C-m
			first=false
		else
			pane_id=$(tmux new-window -c "$dirpath" -P -F '#{pane_id}')
			tmux send-keys -t "$pane_id" "tdl $ai $ai2" C-m
		fi
	done
}

tsl() {
	[[ -z ${1:-} || -z ${2:-} ]] && { echo "Usage: tsl <pane_count> <command>"; return 1; }
	[[ -z ${TMUX:-} ]] && { echo "You must start tmux to use tsl."; return 1; }

	local count="$1" cmd="$2" current_dir="${PWD}"
	local -a panes

	tmux rename-window -t "$TMUX_PANE" "$(basename "$current_dir")"
	panes+=("$TMUX_PANE")

	while (( ${#panes[@]} < count )); do
		local new_pane split_target="${panes[-1]}"
		new_pane=$(tmux split-window -h -t "$split_target" -c "$current_dir" -P -F '#{pane_id}')
		panes+=("$new_pane")
		tmux select-layout -t "${panes[1]}" tiled
	done

	local pane
	for pane in "${panes[@]}"; do
		tmux send-keys -t "$pane" "$cmd" C-m
	done

	tmux select-pane -t "${panes[1]}"
}

# Rsync watchers
rsw() {
	(( $# != 2 )) && echo "Usage: rsw <source> <destination>" && return 1
	local src="${1%/}" dest="$2"
	local sockets="${XDG_RUNTIME_DIR:-$HOME/.ssh/sockets}"
	mkdir -p "$sockets"
	local rsh="ssh -o ControlMaster=auto -o ControlPath=$sockets/rsw-%r@%h:%p -o ControlPersist=yes"
	setsid --fork env RSYNC_RSH="$rsh" bash -c 'rsync -a "$1/" "$2"; while inotifywait -r -q -e modify,create,delete,move "$1"; do rsync -a "$1/" "$2"; done' rsw-watch "$src" "$dest" >/dev/null 2>&1
	echo "Watching $src -> $dest"
}

lsw() {
	local pid cmd rest found=0
	while read -r pid cmd; do
		rest="${cmd##*rsw-watch }"
		echo "$pid: ${rest% *} -> ${rest##* }"
		found=1
	done < <(pgrep -af 'rsw-watch ')
	(( found )) || echo "No active watches"
}

dsw() {
	local pid found=0
	for pid in ${(f)"$(pgrep -f 'rsw-watch ')"}; do
		[[ -n $pid ]] || continue
		kill -- -"$pid" 2>/dev/null && echo "Stopped watch (pid $pid)" && found=1
	done
	(( found )) || echo "No active watches"
}

# SSH port forwarding
fip() {
	(( $# < 2 )) && echo "Usage: fip <host> <port1> [port2] ..." && return 1
	local host="$1"
	shift
	local port
	for port in "$@"; do
		ssh -f -N -L "${port}:localhost:${port}" "$host" && echo "Forwarding localhost:$port -> $host:$port"
	done
}

dip() {
	(( $# == 0 )) && echo "Usage: dip <port1> [port2] ..." && return 1
	local port
	for port in "$@"; do
		pkill -f "ssh.*-L ${port}:localhost:${port}" && echo "Stopped forwarding port $port" || echo "No forwarding on port $port"
	done
}

# SSH terminal cleanup & reconnect
_ssh_disarm() {
	printf '\e[?1000l\e[?1002l\e[?1003l\e[?1006l\e[?1004l\e[?1049l\e[?25h'
}

_ssh_interactive() {
	local value_opts="BbcDEeFIiJLlmOoPpQRSWw"
	local -a argv=("$@")
	local arg letters i dest="" opts_done=""

	while (( $# )); do
		arg="$1"
		shift

		if [[ -z $opts_done && $arg == "--" ]]; then
			opts_done=1
		elif [[ -z $opts_done && $arg == -?* ]]; then
			letters="${arg#-}"
			for (( i = 0; i < ${#letters}; i++ )); do
				if [[ $value_opts == *"${letters:$i:1}"* ]]; then
					(( i == ${#letters} - 1 )) && shift
					break
				fi
			done
		elif [[ -z $dest ]]; then
			dest="$arg"
		else
			return 1
		fi
	done

	[[ -n $dest ]] || return 1

	local resolved
	resolved=$(command ssh -G "${argv[@]}" 2>/dev/null) || return 1
	! grep -i '^remotecommand ' <<<"$resolved" | grep -qvi '^remotecommand none$'
}

ssh() {
	local rc started
	started=$SECONDS
	command ssh "$@"
	rc=$?

	[[ -t 1 ]] || return $rc
	_ssh_disarm

	if (( rc != 255 )) || [[ ! -t 0 ]] || ! _ssh_interactive "$@" || (( SECONDS - started < 30 )); then
		return $rc
	fi

	(
		while true; do
			echo "Connection lost. Reconnecting (Ctrl-C to stop)..."
			sleep 2
			command ssh "$@"
			rc=$?
			_ssh_disarm
			(( rc != 255 )) && exit $rc
		done
	)
}

# Git worktree helpers (replaces oh-my-zsh `ga`/`gd` aliases)
unalias ga gd 2>/dev/null

ga() {
	if [[ -z "${1:-}" ]]; then
		echo "Usage: ga [branch name]"
		return 1
	fi

	local branch="$1"
	local base
	base="$(basename "$PWD")"
	local wt_path="../${base}--${branch}"

	git worktree add -b "$branch" "$wt_path"
	mise trust "$wt_path"
	cd "$wt_path"
}

gd() {
	if gum confirm "Remove worktree and branch?"; then
		local cwd worktree root branch
		cwd="$(pwd)"
		worktree="$(basename "$cwd")"
		root="${worktree%%--*}"
		branch="${worktree#*--}"

		if [[ "$root" != "$worktree" ]]; then
			cd "../$root"
			git worktree remove "$cwd" --force || return 1
			git branch -D "$branch"
		fi
	fi
}

# --- Native Zsh completion for `omarchy` CLI ---
_omarchy() {
	local omarchy_path bin_dir prefix="omarchy"
	omarchy_path=$(whence -p omarchy 2>/dev/null) || return 0
	bin_dir=$(dirname -- "$(readlink -f -- "$omarchy_path" 2>/dev/null || printf '%s' "$omarchy_path")")
	[[ -d $bin_dir ]] || return 0

	local i part
	for (( i = 2; i < CURRENT; i++ )); do
		part="${words[i]}"
		[[ -z $part || $part == -* ]] && continue
		prefix+="-$part"
	done

	local -a candidates=()
	local -A seen=()
	local file base rest next
	for file in "$bin_dir/$prefix"-*(N); do
		[[ -f $file && -x $file ]] || continue
		base="${file:t}"
		rest="${base#"$prefix"-}"
		next="${rest%%-*}"
		if [[ -n $next && -z ${seen[$next]:-} ]]; then
			seen[$next]=1
			candidates+=("$next")
		fi
	done

	(( CURRENT == 2 )) && candidates+=("commands")
	[[ ${words[2]:-} == "commands" ]] && (( CURRENT >= 3 )) && candidates+=("--all" "--json" "--markdown" "--check")

	if (( ${#candidates[@]} > 0 )); then
		compadd -a candidates
	else
		_files
	fi
}
(( $+functions[compdef] )) && compdef _omarchy omarchy

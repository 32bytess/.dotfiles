# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.config/zsh/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$ZDOTDIR/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"

ZSH_CUSTOM=${ZSH_CUSTOM:-$ZSH/custom}

plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

source $ZSH/oh-my-zsh.sh

# Idle shells title the tmux window with the folder name (see tmux.conf);
# set after oh-my-zsh, whose termsupport overwrites it.
ZSH_THEME_TERM_TAB_TITLE_IDLE="%1~"

# PATH (deduplicated; Omarchy mise wrappers stay ahead via omarchy.zsh)
typeset -U path
path+=(
	"$HOME/.local/bin"
	"$HOME/.cargo/bin"
	"$HOME/sdks/flutter/bin"
	"$HOME/.pub-cache/bin"
	"$HOME/.dotnet/tools"
	"$HOME/.npm-global/bin"
	"$HOME/.opencode/bin"
)

# Go
export GOPATH="$HOME/go"
[[ -d "$GOPATH/bin" ]] && path+=("$GOPATH/bin")
if [[ -d "$HOME/.local/opt/go-v1.27.3/bin" ]]; then
	export GOROOT="$HOME/.local/opt/go-v1.27.3"
	path=("$GOROOT/bin" $path)
fi

# Bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Android SDK
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
path+=(
	"$ANDROID_HOME/cmdline-tools/latest/bin"
	"$ANDROID_HOME/platform-tools"
)

# aliases
alias vim='nvim'
alias open='xdg-open'
alias vi='/usr/bin/vim'
# dvim for nvim-0.13.0 dev
alias dvim='~/nvim-install/squashfs-root/usr/bin/nvim'
alias light='light -S'

# vim mode in zsh
bindkey -v
# Ctrl+F: open a project. herdr by default; tmux only when already inside it.
# Outside herdr, pick the project in the running server, then attach to it.
sessionizer() {
	if [[ -n "${TMUX:-}" ]]; then
		tmux-sessionizer "$@"
	elif [[ -n "${HERDR_ENV:-}" ]]; then
		herdr-sessionizer "$@"
	elif herdr status server --json 2>/dev/null | jq -e .running &>/dev/null; then
		herdr-sessionizer "$@" && herdr
	else
		herdr
	fi
}
bindkey -s ^f "sessionizer\n"
export EDITOR="nvim"

# Omarchy environment, tools (mise/zoxide/fzf/try), aliases, and helper functions
if [[ -d "${OMARCHY_PATH:-/usr/share/omarchy}" && -r "$ZDOTDIR/omarchy.zsh" ]]; then
	source "$ZDOTDIR/omarchy.zsh"
fi

# herdr: label the tab with its position and running command (herdr-tab-status).
if [[ -n "${HERDR_PANE_ID:-}" ]]; then
	autoload -Uz add-zsh-hook
	_herdr_tab_status_precmd() { herdr-tab-status "$HERDR_PANE_ID" &>/dev/null &! }
	_herdr_tab_status_preexec() {
		local -a words=(${(z)${2:-$1}})
		local i=1 j w cmd=""
		while (( i <= ${#words} )); do
			w=${words[i]}
			case "$w" in
			*=*) ((i++)); continue ;;
			sudo | doas | env | command | builtin | exec | noglob | nocorrect | time)
				((i++))
				while (( i <= ${#words} )) && [[ ${words[i]} == -* || ${words[i]} == *=* ]]; do
					((i++))
				done
				continue
				;;
			printf | clear)
				j=$((i + 1))
				while (( j <= ${#words} )); do
					if [[ ${words[j]} == '&&' || ${words[j]} == ';' ]]; then
						i=$((j + 1))
						continue 2
					fi
					((j++))
				done
				cmd=$w
				break
				;;
			*)
				cmd=$w
				break
				;;
			esac
		done
		herdr-tab-status "$HERDR_PANE_ID" "${(Q)cmd}" &>/dev/null &!
	}
	add-zsh-hook precmd _herdr_tab_status_precmd
	add-zsh-hook preexec _herdr_tab_status_preexec
fi

# To customize prompt, run `p10k configure` or edit ~/.config/zsh/.p10k.zsh.
[[ ! -f ~/.config/zsh/.p10k.zsh ]] || source ~/.config/zsh/.p10k.zsh

. "$HOME/.local/share/../bin/env"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

. "$HOME/.config/laravel-cli/env.sh"

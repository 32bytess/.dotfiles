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

# PATH
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="$HOME/sdks/flutter/bin:$PATH"
export PATH="$PATH":"$HOME/.pub-cache/bin"

# Go
export GOPATH=$HOME/go
export PATH="$GOPATH/bin:$PATH"
export GOROOT=$HOME/.local/opt/go-v1.27.3
export PATH=$GOROOT/bin:$PATH

# .NET global tools (dotnet tool install -g ...)
export PATH="$PATH:$HOME/.dotnet/tools"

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

# herdr: label the tab with this pane's command and path (herdr-tab-status).
if [[ -n "${HERDR_PANE_ID:-}" ]]; then
	autoload -Uz add-zsh-hook
	_herdr_tab_status_precmd() { herdr-tab-status "$HERDR_PANE_ID" &>/dev/null &! }
	_herdr_tab_status_preexec() {
		herdr-tab-status "$HERDR_PANE_ID" "${${(z)1}[1]}" &>/dev/null &!
	}
	add-zsh-hook precmd _herdr_tab_status_precmd
	add-zsh-hook preexec _herdr_tab_status_preexec
fi

# To customize prompt, run `p10k configure` or edit ~/.config/zsh/.p10k.zsh.
[[ ! -f ~/.config/zsh/.p10k.zsh ]] || source ~/.config/zsh/.p10k.zsh

export PATH="$HOME/.npm-global/bin:$PATH"

# opencode
export PATH=$HOME/.opencode/bin:$PATH

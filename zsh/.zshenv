export ZDOTDIR=$HOME/.config/zsh

# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
if [[ -r /usr/share/omarchy/default/bash/env-bootstrap ]]; then
	emulate sh -c 'source /usr/share/omarchy/default/bash/env-bootstrap'
fi

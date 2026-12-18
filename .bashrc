################################################################################
# @name: .bashrc
# @author: Eli Gundry
################################################################################

################################################################################
# => Common Profile
################################################################################

source $HOME/.commonprofile

################################################################################
# => Default Variables
################################################################################

export HISTIGNORE="&:[bf]g:exit"
export HISTCONTROL=ignoredups
export HISTFILESIZE=10000
export HISTSIZE=10000

################################################################################
# => Aliases
################################################################################

# Dir Traversal
alias ...='../..'
alias ....='../../..'
alias .....='../../../..'

################################################################################
# => Behavior
################################################################################

# Sensible bash settings
set completion-ignore-case on

# Allow tab cycling
[[ $- = *i* ]] && bind TAB:menu-complete

# Generated for envman. Do not edit.
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"

# Added by flyctl installer
export FLYCTL_INSTALL="/Users/eligundry/.fly"
export PATH="$FLYCTL_INSTALL/bin:$PATH"

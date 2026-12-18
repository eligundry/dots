# macOS /etc/zprofile runs path_helper after ~/.zshenv, which pushes
# ~/.local/bin behind the system and Homebrew dirs. Put it back in front.
typeset -U path
path=($HOME/.local/bin $HOME/go/bin $path)

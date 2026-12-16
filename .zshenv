# Fix History Substring Search on Debian
# https://github.com/robbyrussell/oh-my-zsh/issues/1433#issuecomment-11040656
DEBIAN_PREVENT_KEYBOARD_CHANGES=yes

# Personal scripts and `go install` binaries (e.g. tflint)
path=($HOME/.local/bin $HOME/go/bin $path)

# Personal man pages (e.g. `man dots`). macOS man only finds ~/.local/share/man
# when ~/.local/bin is on PATH, so add it explicitly. A trailing/empty entry
# keeps the system defaults.
case ":$MANPATH:" in
  *":$HOME/.local/share/man:"*) ;;
  *) export MANPATH="$HOME/.local/share/man:$MANPATH" ;;
esac

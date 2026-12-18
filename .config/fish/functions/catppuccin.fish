function catppuccin --description "Set Catppuccin flavor for shell, ghostty and neovim"
  # Validate argument
  if test (count $argv) -ne 1; or not contains -- $argv[1] latte frappe macchiato mocha
      echo "Usage: catppuccin <latte|frappe|macchiato|mocha>"
      return 1
  end

  set -l flavor $argv[1]

  # Write theme to ghostty config. Same include file as `base16`, so whichever
  # command ran last wins. These themes add palette 16-21 for tmux's status bar.
  mkdir -p ~/.config/ghostty
  echo "theme = catppuccin-$flavor" > ~/.config/ghostty/base16

  # Neovim reads this on startup and FocusGained (catppuccin/nvim colorscheme)
  echo "return { neovim = \"catppuccin-$flavor\" }" > "$HOME/.local/share/base16-theme.lua"

  # Reload Ghostty config (SIGUSR2). Cmd-Shift-, is rebound for nvim, and
  # this works from inside tmux too.
  pkill -USR2 -x ghostty 2>/dev/null

  # Update Aider environment variables to match the new theme
  set_aider_theme_vars

  # Claude Code uses "theme": "auto" in ~/.claude/settings.json, so it
  # follows the terminal background on its own.
  return 0
end

# Complete flavors, hinting light/dark and the current flavor
complete -c catppuccin -f -a "(__ghostty_theme_hints catppuccin-)"

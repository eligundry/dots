function __theme_apply --description "Shared by the theme commands: apply a theme to Ghostty, Neovim, Aider and the macOS accent"
  # Usage: __theme_apply <ghostty-theme> <nvim-colorscheme> <accent> [lua-fields]
  #   ghostty-theme     a file in ~/.config/ghostty/themes (should define
  #                     palette 16-21; tmux's status bar and Aider read them)
  #   nvim-colorscheme  name for :colorscheme
  #   accent            graphite|red|orange|yellow|green|blue|purple|pink
  #   lua-fields        optional: extra fields for Neovim's theme table, e.g.
  #                     'background = "light", solarized = { variant = "autumn" }'
  #                     (see set_colorscheme in ~/.config/nvim/init.lua)
  set -l ghostty_theme $argv[1]
  set -l nvim_colorscheme $argv[2]
  set -l accent $argv[3]
  set -l nvim_fields $argv[4]

  if not test -f ~/.config/ghostty/themes/$ghostty_theme
      echo "Theme '$ghostty_theme' not found in ~/.config/ghostty/themes" >&2
      return 1
  end

  # Ghostty includes this file; whichever theme command ran last wins.
  echo "theme = $ghostty_theme" > ~/.config/ghostty/base16

  # Neovim reads this on startup and FocusGained
  if test -n "$nvim_fields"
      echo "return { neovim = \"$nvim_colorscheme\", $nvim_fields }" > "$HOME/.local/share/base16-theme.lua"
  else
      echo "return { neovim = \"$nvim_colorscheme\" }" > "$HOME/.local/share/base16-theme.lua"
  end

  # Reload Ghostty config (SIGUSR2). Cmd-Shift-, is rebound for nvim, and
  # this works from inside tmux too.
  pkill -USR2 -x ghostty 2>/dev/null

  # Re-pick tmux status bar text colours for the new palette
  ~/.tmux/scripts/statusline-colours

  set_aider_theme_vars

  # Set Ghostty's macOS accent colour (progress bar). macOS only reads it at
  # launch, so when it changes restart Ghostty and reattach tmux.
  ghostty-accent $accent; and ghostty-restart

  # Claude Code uses "theme": "auto" in ~/.claude/settings.json, so it
  # follows the terminal background on its own.
  return 0
end

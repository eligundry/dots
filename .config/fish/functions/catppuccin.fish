function catppuccin --description "Set Catppuccin flavor for shell, ghostty and neovim"
  if test (count $argv) -ne 1; or not contains -- $argv[1] latte frappe macchiato mocha
      echo "Usage: catppuccin <latte|frappe|macchiato|mocha>"
      return 1
  end
  # These Ghostty themes add palette 16-21 for tmux's status bar.
  __theme_apply catppuccin-$argv[1] catppuccin-$argv[1] purple
end

# Complete flavors, hinting light/dark and the current flavor
complete -c catppuccin -f -a "(__ghostty_theme_hints catppuccin-)"

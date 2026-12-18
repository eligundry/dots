function nord --description "Set Nord flavor for shell, ghostty and neovim"
  if test (count $argv) -ne 1; or not contains -- $argv[1] light dark
      echo "Usage: nord <light|dark>"
      return 1
  end
  # dark: Ghostty's official Nord palette and gbprod/nord.nvim.
  # light: Ghostty's Nord Light palette and nvim-base16's base16-nord-light
  # (Nord has no official light theme). Both add palette 16-21 from base16.
  switch $argv[1]
      case dark
          __theme_apply nord-dark nord blue
      case light
          __theme_apply nord-light base16-nord-light blue
  end
end

# Complete flavors, hinting light/dark and the current flavor
complete -c nord -f -a "(__ghostty_theme_hints nord-)"

function base16 --description "Set base16 theme for shell and ghostty"
  if test (count $argv) -ne 1
      echo "Usage: base16 <theme-name>"
      return 1
  end
  __theme_apply base16-$argv[1] base16-$argv[1] blue
end

# Complete theme names, hinting light/dark and the current theme
complete -c base16 -f -a "(__ghostty_theme_hints base16-)"

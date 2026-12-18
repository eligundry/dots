function solarized --description "Set Solarized/Selenized flavor for shell, ghostty and neovim"
  set -l flavors dark light dark-high-contrast dark-patched darcula \
      selenized-black selenized-dark selenized-light selenized-white
  set -l variants spring summer autumn winter
  if not contains -- (count $argv) 1 2; or not contains -- $argv[1] $flavors
      or begin; test (count $argv) -eq 2; and not contains -- $argv[2] $variants; end
      echo "Usage: solarized <flavor> [variant]"
      echo "  flavor:  "(string join ", " $flavors)
      echo "  variant: "(string join ", " $variants)" (syntax colours in Neovim; default winter)"
      return 1
  end
  set -l flavor $argv[1]
  set -l variant winter
  test (count $argv) -eq 2; and set variant $argv[2]

  # Ghostty: the built-in Solarized/Selenized palettes (from iTerm2-Color-Schemes)
  # plus palette 16-21 from base16. Neovim: maxmx03/solarized.nvim, which takes
  # its palette (solarized|selenized) and variant from setup() and light/dark
  # from 'background'. It has no Selenized black/white, so those use nvim-base16.
  switch $flavor
      case selenized-black selenized-white
          __theme_apply solarized-$flavor base16-$flavor orange
      case '*'
          set -l palette solarized
          string match -q 'selenized-*' $flavor; and set palette selenized
          set -l background dark
          string match -q '*light' $flavor; and set background light
          __theme_apply solarized-$flavor solarized orange \
              "background = \"$background\", solarized = { palette = \"$palette\", variant = \"$variant\" }"
  end
end

# Complete flavors (hinting light/dark and the current one), then variants
complete -c solarized -f -n "__fish_is_nth_token 1" -a "(__ghostty_theme_hints solarized-)"
complete -c solarized -f -n "__fish_is_nth_token 2" -a "spring summer autumn winter"

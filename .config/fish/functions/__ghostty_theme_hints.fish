function __ghostty_theme_hints --description "Completion helper: list Ghostty themes with a prefix as 'name<TAB>light|dark'"
  # Usage: __ghostty_theme_hints base16-
  # Prints each theme name without the prefix, tab, then "light" or "dark"
  # (from the background colour's brightness), plus ", current" for the
  # theme in ~/.config/ghostty/base16.
  set -l prefix $argv[1]
  set -l dir ~/.config/ghostty/themes
  set -l files $dir/$prefix*
  test (count $files) -gt 0; or return

  set -l current
  if test -f ~/.config/ghostty/base16
    set current (string replace "theme = " "" < ~/.config/ghostty/base16)
  end

  awk -v prefix="$prefix" -v current="$current" '
    function hex(s,   i, n) {
      n = 0
      s = tolower(s)
      for (i = 1; i <= length(s); i++) n = n * 16 + index("0123456789abcdef", substr(s, i, 1)) - 1
      return n
    }
    /^background *=/ {
      name = FILENAME; sub(/.*\//, "", name)
      c = $0; sub(/.*#/, "", c)
      lum = 0.299 * hex(substr(c, 1, 2)) + 0.587 * hex(substr(c, 3, 2)) + 0.114 * hex(substr(c, 5, 2))
      hint = lum > 128 ? "light" : "dark"
      if (name == current) hint = hint ", current"
      print substr(name, length(prefix) + 1) "\t" hint
    }
  ' $files | sort
end

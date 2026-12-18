# Personal scripts and app CLIs. Use -g (not universal fish_user_paths) so this
# is declared in tracked config; fish_add_path skips dirs that don't exist.
fish_add_path -g ~/.local/bin ~/go/bin ~/.fabro/bin /Applications/Ghostty.app/Contents/MacOS

# Personal man pages (e.g. `man dots`). macOS man only finds ~/.local/share/man
# when ~/.local/bin is on PATH, so add it explicitly. An empty MANPATH entry
# keeps the system defaults.
set -q MANPATH; or set -gx MANPATH ''
contains -- ~/.local/share/man $MANPATH; or set -gx MANPATH ~/.local/share/man $MANPATH

if status is-interactive
  # Starship for prompt. ~/.local/bin/starship is a shim that shows the yadm
  # repo in $HOME; see the comment at its top.
  starship init fish | source

  # Gotta have vi mode
  fish_vi_key_bindings
  
  # Set Aider environment variables based on current theme
  set_aider_theme_vars

  # Add Homebrew vendor completions directory to the completions path
  if test -d /opt/homebrew/share/fish/vendor_completions.d
    set -p fish_complete_path /opt/homebrew/share/fish/vendor_completions.d
  end

  # Fun lil greeting when starting up the shell
  function fish_greeting
    # Get terminal height
    set -l term_height $LINES

    if test -z "$term_height"
      # Fallback if $LINES is not set
      set term_height (tput lines)
    end

    # Calculate max fortune length based on terminal height
    # Cowsay adds about 4 lines of overhead (cow drawing)
    # Leave 4 lines for prompt and command space
    set -l max_lines (math "$term_height - 8")

    if test $max_lines -lt 5
      # Terminal too small, skip greeting
      return
    else if test $max_lines -lt 10
      # Small terminal, use short fortunes
      fortune -s | cowsay
    else
      # Normal terminal, use regular fortune
      fortune | cowsay
    end
  end

  # Set terminal title
  function fish_title
    set -l cmd (status current-command 2>/dev/null; or echo "fish")
    set -l dir (prompt_pwd)

    if test "$cmd" = "fish"
      echo $dir
    else
      echo "$dir: $cmd"
    end
  end
end


# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :

# pnpm
set -gx PNPM_HOME "/Users/eligundry/Library/pnpm"
if not string match -q -- $PNPM_HOME $PATH
  set -gx PATH "$PNPM_HOME" $PATH
end
# pnpm end

# Claude Code only emits OSC 9;4 progress sequences (Ghostty's tab/titlebar
# loading bar) when TERM_PROGRAM=ghostty. Inside tmux that's "tmux", so it stays
# silent. tmux 3.6+ understands OSC 9;4 per pane and forwards it to the client
# when the outer terminal has the `progressbar` feature, so when the attached
# client is Ghostty, tell Claude Code it's talking to Ghostty.
function claude --wraps claude --description 'Claude Code, with Ghostty progress bars through tmux'
    if set -q TMUX; and string match -q 'xterm-ghostty' -- (tmux display -p '#{client_termname}' 2>/dev/null)
        set -l ver (string replace 'TERM_PROGRAM_VERSION=' '' -- (tmux show-environment -g TERM_PROGRAM_VERSION 2>/dev/null))
        test -n "$ver"; or set ver 1.2.0
        TERM_PROGRAM=ghostty TERM_PROGRAM_VERSION=$ver command claude $argv
    else
        command claude $argv
    end
end

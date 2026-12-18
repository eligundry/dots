# Completions for Claude Code (`claude`).
#
# Claude Code has no built-in completion generator, so this parses
# `claude [subcommand...] --help` on the fly (~25ms). That keeps flags,
# subcommands and `(choices: ...)` values in sync with whatever version is
# installed instead of going stale with every release.

# Emits one line per completable item:
#   opt<TAB>name<TAB>argname<TAB>choice1 choice2...<TAB>description
#   cmd<TAB>name<TAB><TAB><TAB>description
function __claude_help_items
    claude $argv --help 2>/dev/null | awk '
        function flush(   n, i, names, parts, argname, choices, c, d, rest) {
            if (head == "") return
            d = desc
            choices = ""
            if (match(d, /\(choices: [^)]*\)/)) {
                c = substr(d, RSTART + 10, RLENGTH - 11)
                sub(/,? *(default|preset):.*/, "", c)
                while (match(c, /"[^"]*"/)) {
                    choices = choices (choices == "" ? "" : " ") substr(c, RSTART + 1, RLENGTH - 2)
                    c = substr(c, RSTART + RLENGTH)
                }
                sub(/ *\(choices: [^)]*\)/, "", d)
            }
            sub(/^ +/, "", d)
            if (length(d) > 90) d = substr(d, 1, 87) "..."
            if (section == "opt") {
                argname = ""
                if (match(head, /[<\[][^>\]]*[>\]]/)) argname = substr(head, RSTART + 1, RLENGTH - 2)
                n = split(head, parts, /[ ,]+/)
                for (i = 1; i <= n; i++)
                    if (parts[i] ~ /^-/) printf "opt\t%s\t%s\t%s\t%s\n", parts[i], argname, choices, d
            } else if (section == "cmd") {
                split(head, parts, " ")
                n = split(parts[1], names, "|")
                for (i = 1; i <= n; i++)
                    if (names[i] != "help") printf "cmd\t%s\t\t\t%s\n", names[i], d
            }
            head = ""; desc = ""
        }
        /^Options:/  { flush(); section = "opt"; next }
        /^Commands:/ { flush(); section = "cmd"; next }
        /^[^ ]/      { flush(); section = ""; next }
        section == "" { next }
        /^  [^ ]/ {
            flush()
            line = substr($0, 3)
            if (match(line, /  +/)) {
                head = substr(line, 1, RSTART - 1)
                desc = substr(line, RSTART + RLENGTH)
            } else {
                head = line; desc = ""
            }
            next
        }
        /^   / { l = $0; sub(/^ +/, "", l); desc = desc " " l; next }
        END { flush() }
    '
end

function __claude_complete
    set -l tokens (commandline -opc)
    set -e tokens[1]
    set -l current (commandline -ct)

    # Walk the line to find which subcommand we are in.
    set -l path
    set -l items (__claude_help_items)
    for tok in $tokens
        string match -q -- '-*' $tok; and continue
        if string match -q -- "cmd	$tok	*" $items
            set -a path $tok
            set items (__claude_help_items $path)
        else
            break
        end
    end

    # Value for the previous flag?
    set -l prev $tokens[-1]
    if string match -q -- '-*' $prev
        for item in $items
            set -l f (string split \t -- $item)
            test "x$f[1]" = xopt; and test "x$f[2]" = "x$prev"; or continue
            if test -n "$f[4]"
                printf '%s\n' (string split ' ' -- $f[4])
                return
            end
            switch $prev
                case --model --fallback-model
                    printf '%s\n' default fable opus sonnet haiku
                    return
                case --effort
                    printf '%s\n' low medium high xhigh max
                    return
            end
            switch "$f[3]"
                case '*path*' '*file*' '*dir*' '*config*' '*settings*'
                    __fish_complete_path $current
                    return
            end
            # Flag takes free-form text: nothing sensible to suggest.
            test -n "$f[3]"; and return
            break
        end
    end

    if string match -q -- '-*' $current
        for item in $items
            set -l f (string split \t -- $item)
            test "$f[1]" = opt; and printf '%s\t%s\n' $f[2] $f[5]
        end
    else
        for item in $items
            set -l f (string split \t -- $item)
            test "$f[1]" = cmd; and printf '%s\t%s\n' $f[2] $f[5]
        end
    end
end

complete -c claude -e
complete -c claude -f -k -a '(__claude_complete)'

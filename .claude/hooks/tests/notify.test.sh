#!/bin/bash
#
# Tests for the notification click path: ~/.claude/hooks/notify.sh and
# ~/.local/bin/claude-focus-pane.
#
#   ~/.claude/hooks/tests/notify.test.sh
#
# Runs against a throwaway tmux server (-L) with real clients attached through
# `script` ptys, so your own tmux is never touched. osascript is stubbed to log
# what it was asked to do. Every script runs under `env -i` because that is the
# environment terminal-notifier gives a click's -execute command: no LANG, which
# makes tmux print tabs in -F output as "_".

FOCUS=$HOME/.local/bin/claude-focus-pane
NOTIFY=$HOME/.claude/hooks/notify.sh
REAL_TMUX=/opt/homebrew/bin/tmux

tmp=$(mktemp -d "${TMPDIR:-/tmp}/notify-test.XXXXXX")
sock="notify-test-$$"
mkdir -p "$tmp/bin"
cat >"$tmp/bin/tmux" <<EOF
#!/bin/bash
exec $REAL_TMUX -L $sock -f /dev/null "\$@"
EOF
cat >"$tmp/bin/osascript" <<EOF
#!/bin/bash
{ printf 'osascript'; printf ' %q' "\$@"; echo; } >>"$tmp/osascript.log"
EOF
chmod +x "$tmp/bin/"*
T="$tmp/bin/tmux"

cleanup() {
    "$T" kill-server 2>/dev/null
    jobs -p | xargs kill 2>/dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT

pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok    $1"; }
nok() { fail=$((fail + 1)); echo "  FAIL  $1"; [[ -n "$2" ]] && sed 's/^/          /' <<<"$2"; }
check() { # check <name> <expected> <actual>
    if [[ "$2" == "$3" ]]; then ok "$1"; else nok "$1" "expected: $2"$'\n'"actual:   $3"; fi
}

# Bare environment, like a terminal-notifier click.
clean() { env -i HOME="$HOME" PATH="$tmp/bin:/usr/bin:/bin" CLAUDE_TMUX_BIN="$T" "$@" </dev/null; }

fresh_server() {
    "$T" kill-server 2>/dev/null
    jobs -p | xargs kill 2>/dev/null
    : >"$tmp/osascript.log"
    "$T" new-session -d -s factory -x 120 -y 40
    "$T" new-session -d -s handspring -n one -x 120 -y 40
    "$T" new-window -t handspring: -n two
    "$T" split-window -t handspring:one
}

attach() { # attach <session>; prints the new client's tty
    local before after
    before=$("$T" list-clients -F '#{client_tty}' | sort)
    script -q /dev/null "$T" attach -t "=$1" </dev/null >/dev/null 2>&1 &
    for _ in {1..50}; do
        after=$("$T" list-clients -F '#{client_tty}' | sort)
        [[ "$after" != "$before" ]] && break
        sleep 0.1
    done
    comm -13 <(echo "$before") <(echo "$after") | head -n1
}

client_view() { # what client <tty> is looking at: session:window.pane
    "$T" list-clients -F '#{client_tty} #{client_session}:#{window_name}.#{pane_id}' | awk -v c="$1" '$1 == c { print $2 }'
}
pane_at() { "$T" list-panes -t "$1" -F '#{pane_id}' | head -n1; }

# --------------------------------------------------------------------- focus

echo "claude-focus-pane"

fresh_server
c=$(attach factory)
target=$(pane_at handspring:one)
clean "$FOCUS" "$target"
check "switches a client in another session to the pane" "handspring:one.$target" "$(client_view "$c")"
grep -q "$c" "$tmp/osascript.log" && ok "raises the Ghostty terminal for that client" ||
    nok "raises the Ghostty terminal for that client" "$(cat "$tmp/osascript.log")"

fresh_server
c=$(attach factory)
target=$(pane_at handspring:two)
clean "$FOCUS" "$target"
check "selects the right window, not just the session" "handspring:two.$target" "$(client_view "$c")"

fresh_server
c_factory=$(attach factory)
c_hs=$(attach handspring)
target=$(pane_at handspring:two)
clean "$FOCUS" "$target"
check "prefers a client already on that session" "handspring:two.$target" "$(client_view "$c_hs")"
check "leaves the other client alone" "factory" "$(client_view "$c_factory" | cut -d: -f1)"

fresh_server
c=$(attach factory)
clean "$FOCUS" %999
check "gone pane: doesn't switch" "factory" "$(client_view "$c" | cut -d: -f1)"
grep -q 'activate' "$tmp/osascript.log" && ok "gone pane: just activates Ghostty" ||
    nok "gone pane: just activates Ghostty" "$(cat "$tmp/osascript.log")"

fresh_server
target=$(pane_at handspring:two)
clean "$FOCUS" "$target"
check "no clients: selects the window" "two.$target" \
    "$("$T" display-message -p -t handspring: '#{window_name}.#{pane_id}')"
grep -q 'handspring' "$tmp/osascript.log" && ok "no clients: opens Ghostty attached to the session" ||
    nok "no clients: opens Ghostty attached to the session" "$(cat "$tmp/osascript.log")"

# -------------------------------------------------------------------- notify

echo "notify.sh"

fresh_server
target=$(pane_at handspring:one)
out=$(echo '{"hook_event_name":"Stop","session_id":"test","last_assistant_message":"hi"}' |
    env -i HOME="$HOME" PATH="$tmp/bin:/usr/bin:/bin:/opt/homebrew/bin" CLAUDE_TMUX_BIN="$T" \
        TMUX_PANE="$target" CLAUDE_NOTIFY_DRY_RUN=1 XDG_STATE_HOME="$tmp/state" bash "$NOTIFY")
grep -q "^subtitle: handspring:0 · " <<<"$out" && ok "subtitle names the pane's session:window" ||
    nok "subtitle names the pane's session:window" "$out"
grep -q "^click:    $FOCUS $target\$" <<<"$out" && ok "click focuses the pane" ||
    nok "click focuses the pane" "$out"

echo
echo "$pass passed, $fail failed"
((fail == 0))

#!/bin/bash
#
# Marks this Claude Code session's tmux pane as working or not, so the status
# bar can pulse its ✳ (see ~/.tmux/statusline.conf and
# ~/.tmux/scripts/claude-pulse). Sets the pane option @claude_working:
#
#   UserPromptSubmit, PostToolUse             -> 1 (working; PostToolUse turns it
#                                                back on after a permission
#                                                prompt or question)
#   Stop, StopFailure, Notification,          -> unset (done, or waiting on you)
#   PermissionRequest, SessionEnd,
#   PreToolUse (AskUserQuestion)
#
# Claude Code's own OSC 9;4 progress goes to Ghostty through tmux passthrough,
# so tmux's #{pane_pb_state} never sees it; hence this hook.

[[ -n "$TMUX_PANE" ]] || exit 0
TMUX_BIN=${CLAUDE_TMUX_BIN:-/opt/homebrew/bin/tmux}

case "$(jq -r '.hook_event_name // empty')" in
    UserPromptSubmit | PostToolUse)
        "$TMUX_BIN" set -p -t "$TMUX_PANE" @claude_working 1 ;;
    *)
        "$TMUX_BIN" set -pu -t "$TMUX_PANE" @claude_working ;;
esac 2>/dev/null
exit 0

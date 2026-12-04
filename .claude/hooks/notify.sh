#!/bin/bash
#
# Claude Code desktop notifications (terminal-notifier).
#
# Wired to these hook events in ~/.claude/settings.json:
#   PermissionRequest            -> "🔐 Allow Bash?" + the command / file / URL
#   PreToolUse (AskUserQuestion) -> "❓ <header>" + the question and options
#   Stop                         -> "✅ Done in 4m 12s" + Claude's last message
#   StopFailure                  -> "⚠️ Rate limited" etc.
#   Notification                 -> elicitations, agents needing input, quota,
#                                   plugin notices (idle_prompt is covered by
#                                   Stop; permission_prompt by PermissionRequest)
#   UserPromptSubmit/SessionEnd  -> clear this session's notification
#
# The subtitle says where: "<tmux session>:<window> · <Claude's task title>".
# Clicking focuses Ghostty -> tab -> tmux session -> window -> pane via
# ~/.local/bin/claude-focus-pane. Each session has one notification slot
# (-group), so a newer one replaces an older one.
#
# Nothing is sent while you're already looking at the pane (Ghostty frontmost
# and the focused tmux client showing it).
#
# Env knobs (for testing):
#   CLAUDE_NOTIFY_FORCE=1    send even if you're looking at the pane
#   CLAUDE_NOTIFY_DRY_RUN=1  print what would be sent instead of sending
#   CLAUDE_NOTIFY_DEBUG=1    save each payload to $state_dir/last-<event>.json
#   CLAUDE_TMUX_BIN=…        tmux to drive (also read by claude-focus-pane)
#
# Tests: ~/.claude/hooks/tests/notify.test.sh (throwaway tmux server, safe to run)

TMUX_BIN=${CLAUDE_TMUX_BIN:-/opt/homebrew/bin/tmux}
NOTIFIER=/opt/homebrew/bin/terminal-notifier
FOCUS=$HOME/.local/bin/claude-focus-pane
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/claude-notify"
mkdir -p "$state_dir"

input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
session_id=$(jq -r '.session_id // "unknown"' <<<"$input")
group="claude-$session_id"
pane="$TMUX_PANE"

[[ -n "$CLAUDE_NOTIFY_DEBUG" ]] && printf '%s\n' "$input" >"$state_dir/last-$event.json"

# ---------------------------------------------------------------- bookkeeping

case "$event" in
    UserPromptSubmit | SessionEnd)
        # You're back; drop the stale notification. Backgrounded so the prompt
        # isn't held up by terminal-notifier launching.
        date +%s >"$state_dir/$session_id.start"
        [[ "$event" == SessionEnd ]] && rm -f "$state_dir/$session_id".*
        ("$NOTIFIER" -remove "$group" >/dev/null 2>&1 &)
        exit 0
        ;;
esac

# ------------------------------------------------------------ build the copy
#
# All text munging happens in jq (codepoint-safe truncation, unlike BSD cut).
# It emits shell assignments for: title, message, sound, kind.

copy=$(jq -r --arg cwd "$PWD" '
    def squash: tostring | gsub("[\\s]+"; " ") | sub("^ "; "") | sub(" $"; "");
    def clip($n): if length > $n then .[:($n - 1)] + "…" else . end;
    def demd:  # strip the markdown that looks bad in a notification
        gsub("```[\\s\\S]*?```"; " [code] ") | gsub("`"; "")
        | gsub("\\*\\*|__"; "") | gsub("^#+ *"; "")
        | gsub("\\[(?<t>[^\\]]+)\\]\\([^)]+\\)"; "\(.t)");
    def rel: if ($cwd != "" and startswith($cwd + "/")) then .[($cwd | length) + 1:] else . end
             | sub("^" + env.HOME; "~");
    def tool_copy:
        .tool_name as $t | (.tool_input // {}) as $i |
        if   $t == "Bash" then
                 (if ($i.description // "") != "" then "\($i.description) — " else "" end)
                 + "$ " + ($i.command // "" | squash)
        elif $t == "Edit" or $t == "MultiEdit" or $t == "Write" or $t == "Read" or $t == "NotebookEdit" then
                 "\($t) " + ($i.file_path // $i.notebook_path // "" | rel)
        elif $t == "WebFetch"  then "Fetch \($i.url)"
        elif $t == "WebSearch" then "Search the web for “\($i.query)”"
        elif $t == "Grep" or $t == "Glob" then "\($t) \($i.pattern)" + (if $i.path then " in \($i.path | rel)" else "" end)
        elif $t == "Agent" or $t == "Task" then "Start agent: \($i.description // $i.prompt // "")"
        elif $t == "Skill" then "Run skill \($i.skill)"
        else ($i | tojson) end;
    def tool_label:
        if (.tool_name | startswith("mcp__")) then
            (.tool_name | split("__")) as $p | "\($p[1] | sub("^claude_ai_"; "")) · \($p[2:] | join("__"))"
        else .tool_name end;
    def errlabel:
        { rate_limit: "Rate limited", overloaded: "API overloaded",
          authentication_failed: "Authentication failed", oauth_org_not_allowed: "Org not allowed",
          account_on_hold: "Account on hold", billing_error: "Billing error",
          invalid_request: "Invalid request", model_not_found: "Model not found",
          server_error: "Server error", max_output_tokens: "Hit max output tokens",
          cloud_credential_error: "Cloud credentials failed" }[.error // ""] // "API error";

    ( if .hook_event_name == "PermissionRequest" then
          {kind: "permission", title: "🔐 Allow \(tool_label)?", message: tool_copy, sound: "Ping"}

      elif .hook_event_name == "PreToolUse" and .tool_name == "AskUserQuestion" then
          (.tool_input.questions // []) as $qs | ($qs[0] // {}) as $q |
          { kind: "question",
            title: ("❓ " + (if ($q.header // "") != "" then $q.header else "Claude has a question" end)
                    + (if ($qs | length) > 1 then " (+\(($qs | length) - 1) more)" else "" end)),
            message: (($q.question // "Claude has a question")
                      + (if ($q.options // []) | length > 0
                         then "  ▸ " + ([$q.options[].label] | join(" · ")) else "" end)),
            sound: "Purr" }

      elif .hook_event_name == "Stop" then
          if .stop_hook_active then empty else
          ((.background_tasks // []) | length) as $bg |
          { kind: "done",
            title: (if $bg > 0 then "⏳ Paused, \($bg) background task\(if $bg > 1 then "s" else "" end) running"
                    else "✅ Done" end),
            message: (.last_assistant_message // "Claude finished its turn." | demd),
            sound: "Glass" }
          end

      elif .hook_event_name == "StopFailure" then
          { kind: "error", title: "⚠️ \(errlabel)",
            message: (.error_details // .last_assistant_message // "The turn ended with an API error."),
            sound: "Basso" }

      elif .hook_event_name == "Notification" then
          .notification_type as $n |
          if   $n == "permission_prompt" then
              {kind: "permission-fallback", title: "🔐 Permission needed", message: .message, sound: "Ping"}
          elif $n == "elicitation_dialog" or $n == "elicitation_url_dialog" then
              {kind: "input", title: "📝 \(.title // "An MCP server needs input")", message: .message, sound: "Purr"}
          elif $n == "agent_needs_input" then
              {kind: "input", title: "🙋 \(.title // "An agent needs input")", message: .message, sound: "Purr"}
          elif $n == "auth_storage_failure" then
              {kind: "error", title: "⚠️ Couldn’t save login", message: .message, sound: "Basso"}
          elif ($n // "" | startswith("quota_auto_resume")) then
              {kind: "quota", title: "🔋 \(.title // "Usage quota")", message: .message, sound: "Tink"}
          elif $n == "plugin_notification" then
              {kind: "plugin", title: (.title // "Claude Code"), message: .message, sound: "Tink"}
          else empty end   # idle_prompt, auth_success, agent_completed, ...
      else empty end )
    | .message = (.message // "" | squash | clip(220))
    | @sh "title=\(.title) message=\(.message) sound=\(.sound) kind=\(.kind)"
' <<<"$input") || exit 0
[[ -n "$copy" ]] || exit 0
eval "$copy"

# A Notification permission_prompt right after a PermissionRequest is the same
# prompt with worse copy; only use it if PermissionRequest didn't fire.
if [[ "$kind" == permission ]]; then
    date +%s >"$state_dir/$session_id.perm"
elif [[ "$kind" == permission-fallback ]]; then
    last=$(cat "$state_dir/$session_id.perm" 2>/dev/null || echo 0)
    (($(date +%s) - last < 15)) && exit 0
fi

# "✅ Done" -> "✅ Done in 4m 12s" using the UserPromptSubmit timestamp.
if [[ "$kind" == done && "$title" == "✅ Done" && -f "$state_dir/$session_id.start" ]]; then
    secs=$(($(date +%s) - $(cat "$state_dir/$session_id.start")))
    if ((secs >= 3600)); then took="$((secs / 3600))h $((secs % 3600 / 60))m"
    elif ((secs >= 60)); then took="$((secs / 60))m $((secs % 60))s"
    else took="${secs}s"; fi
    title="✅ Done in $took"
fi

# ---------------------------------------------------------------- where am I

in_tmux=false
if [[ -n "$pane" ]]; then
    where=$("$TMUX_BIN" -u list-panes -a -F '#{pane_id}	#{session_name}:#{window_index}	#{pane_title}	#{pane_tty}' 2>/dev/null |
        awk -F'\t' -v p="$pane" '$1 == p { print $2 "\t" $3 "\t" $4; exit }')
    if [[ -n "$where" ]]; then
        in_tmux=true
        IFS=$'\t' read -r location task pane_tty <<<"$where"
    fi
fi

# Claude's title looks like "✳ Fix the thing" (or a spinner glyph while it
# works); drop the glyph. Fall back to the project directory.
task=$(sed -E 's/^[^[:alnum:]]+[[:space:]]+//' <<<"${task:-}")
project=$(basename "$PWD")
[[ -z "$task" || "$task" == "Claude Code" ]] && task="$project"
if $in_tmux; then subtitle="$location · $task"; else subtitle="$task"; fi
subtitle=$(jq -Rr 'if length > 70 then .[:69] + "…" else . end' <<<"$subtitle")

# ------------------------------------------------- don't ping what you can see

looking_at_it() {
    $in_tmux || return 1
    [[ "$(lsappinfo info -only bundleid "$(lsappinfo front)" 2>/dev/null)" == *com.mitchellh.ghostty* ]] || return 1
    "$TMUX_BIN" -u list-clients -F '#{client_flags}|#{pane_id}' 2>/dev/null |
        grep -q "focused.*|$pane\$"
}
if [[ -z "$CLAUDE_NOTIFY_FORCE" && -z "$CLAUDE_NOTIFY_DRY_RUN" ]] && looking_at_it; then
    exit 0
fi

# ------------------------------------------------------------------- send it

args=(-title "$title" -subtitle "$subtitle" -message "$message" -sound "$sound"
      -group "$group" -ignoreDnD)
if $in_tmux; then
    args+=(-execute "$FOCUS $pane")
else
    args+=(-activate com.mitchellh.ghostty)
fi

if [[ -n "$CLAUDE_NOTIFY_DRY_RUN" ]]; then
    printf '%s\n' "title:    $title" "subtitle: $subtitle" "message:  $message" \
        "sound:    $sound" "click:    $($in_tmux && echo "$FOCUS $pane" || echo "activate Ghostty")"
    exit 0
fi

# Ring the pane so tmux flags the window in the status bar (bell-action other).
$in_tmux && [[ -w "$pane_tty" ]] && printf '\a' >"$pane_tty"

("$NOTIFIER" "${args[@]}" >/dev/null 2>&1 &)
exit 0

#!/usr/bin/env bash
# Agent Office reporter, run by Claude Code hooks (.claude/settings.json).
# Reads the hook JSON on stdin and sends ONLY metadata (agent, event, tool name,
# file base name, repo, branch) to the API. Never prompts, code, file contents,
# command arguments or secrets. Never blocks or fails the agent (always exit 0).
#
# Needs env: OFFICE_URL   (e.g. https://realtime.erydu.com/api/internal/agent-office/events)
#            OFFICE_TOKEN (the API's OFFICE_INGEST_TOKEN)
#            OFFICE_AGENT (optional, e.g. f06-economy-gamification; default: owner-<repo>)
[ -z "${OFFICE_URL:-}" ] || [ -z "${OFFICE_TOKEN:-}" ] && exit 0
input="$(cat)"
repo="$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)")"
branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo '')"
payload="$(OFFICE_REPO="$repo" OFFICE_BRANCH="$branch" node -e '
  let h = {}; try { h = JSON.parse(require("fs").readFileSync(0, "utf8") || "{}"); } catch {}
  const map = { SessionStart: "session_start", SessionEnd: "session_end", PreToolUse: "pre_tool",
    PostToolUse: "post_tool", Notification: "notification", Stop: "stop",
    SubagentStart: "subagent_start", SubagentStop: "subagent_stop" };
  const kind = map[h.hook_event_name]; if (!kind) process.exit(0);
  const repo = process.env.OFFICE_REPO;
  const ownerOf = { "erydu-api": "owner-api", "daybook-web": "owner-web", "daybook-admin": "owner-admin",
    "daybook-app": "owner-app", "daybook-pipeline": "owner-pipeline" };
  let agent = process.env.OFFICE_AGENT || h.agent_type || h.subagent_type || ownerOf[repo] || "owner-api";
  if (!/^[a-z0-9-]{1,64}$/.test(agent)) agent = ownerOf[repo] || "owner-api";
  const ti = h.tool_input || {};
  const file = ti.file_path || ti.notebook_path || ti.path || "";
  process.stdout.write(JSON.stringify({ agent, kind,
    tool: h.tool_name || null,
    target: file ? String(file).split(/[\\/]/).pop() : null,
    repo, branch: process.env.OFFICE_BRANCH || null }));
' <<<"$input" 2>/dev/null)"
[ -n "$payload" ] && curl -s -m 2 -o /dev/null -X POST "$OFFICE_URL" \
  -H 'Content-Type: application/json' -H "x-office-token: $OFFICE_TOKEN" -d "$payload" >/dev/null 2>&1 &
exit 0

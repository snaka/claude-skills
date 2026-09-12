#!/usr/bin/env bash
# Mirror the Claude Code session title onto the herdr pane border.
#
# Claude Code already writes the session title as the terminal title, and herdr
# already captures it as terminal_title_stripped. So this hook does not have to
# reach into Claude Code at all: it reads that value back out of herdr and
# reports it as display-only pane metadata, which is what the pane border draws.
#
# Registered by hooks/hooks.json on SessionStart, UserPromptSubmit and Stop.
# Always exits 0 so a failure here can never block Claude Code: it is a no-op
# outside herdr, or when herdr/jq are missing.
set -uo pipefail

[[ "${HERDR_ENV:-}" == 1 ]] || exit 0
[[ -n "${HERDR_PANE_ID:-}" ]] || exit 0
command -v herdr >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0

title=$(herdr pane current --pane "$HERDR_PANE_ID" 2>/dev/null \
  | jq -r '.result.pane.terminal_title_stripped // empty')

[[ -n "$title" ]] || exit 0

herdr pane report-metadata "$HERDR_PANE_ID" \
  --source claude-title --title "$title" >/dev/null 2>&1

exit 0

#!/usr/bin/env bash
# open-in-pane.sh — display a file in a reusable tmux side pane.
#
# Usage: open-in-pane.sh <file> [line]
#
# Behavior:
#   - Splits the pane this script runs in (via $TMUX_PANE) horizontally,
#     so the viewer always opens next to Claude Code, not in whatever
#     window happens to be active in the client.
#   - The viewer pane id is stored in the window option @open_in_pane_id;
#     while the viewer is still open, the next invocation reuses that pane
#     (respawn-pane -k) instead of creating another split.
#   - Quitting the viewer (q) exits the pane command, which closes the pane.
#   - Viewer preference: bat > less > cat. cat gets a "press enter" guard
#     so the pane doesn't close before the user can read the output.
set -euo pipefail

usage() { echo "usage: open-in-pane.sh <file> [line]" >&2; exit 2; }

if [[ -z "${TMUX:-}" || -z "${TMUX_PANE:-}" ]]; then
  echo "Error: not inside a tmux session" >&2
  exit 1
fi

[[ $# -ge 1 && $# -le 2 ]] || usage
file="$1"
line="${2:-}"
if [[ -n "$line" && ! "$line" =~ ^[0-9]+$ ]]; then
  echo "Error: line must be a number: $line" >&2
  exit 2
fi

if [[ ! -e "$file" ]]; then
  echo "Error: file not found: $file" >&2
  exit 1
fi
if [[ ! -f "$file" ]]; then
  echo "Error: not a regular file: $file" >&2
  exit 1
fi
abs="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"
qfile="$(printf %q "$abs")"

# Jump a few lines above the target so the highlighted line is visible
# even with bat's header offsetting less's line numbering.
jump=1
if [[ -n "$line" ]]; then
  jump=$(( line > 5 ? line - 5 : 1 ))
fi

if command -v bat >/dev/null 2>&1; then
  if [[ -n "$line" ]]; then
    viewer="bat --paging=always --highlight-line $line --pager 'less -R +${jump}g' $qfile"
  else
    viewer="bat --paging=always $qfile"
  fi
elif command -v less >/dev/null 2>&1; then
  if [[ -n "$line" ]]; then
    viewer="less -N +${jump}g $qfile"
  else
    viewer="less -N $qfile"
  fi
else
  viewer="cat $qfile; printf '\n[press enter to close]'; read -r _"
fi

pane_id="$(tmux show-option -wqv -t "$TMUX_PANE" @open_in_pane_id || true)"
if [[ -n "$pane_id" ]] && tmux list-panes -t "$TMUX_PANE" -F '#{pane_id}' | grep -qx "$pane_id"; then
  tmux respawn-pane -k -t "$pane_id" "$viewer"
  tmux select-pane -t "$pane_id"
else
  pane_id="$(tmux split-window -h -P -F '#{pane_id}' -t "$TMUX_PANE" "$viewer")"
  tmux set-option -w -t "$TMUX_PANE" @open_in_pane_id "$pane_id"
fi

echo "Opened $abs in tmux pane $pane_id"

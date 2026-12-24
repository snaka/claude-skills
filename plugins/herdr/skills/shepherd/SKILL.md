---
name: shepherd
description: Use when running inside herdr (HERDR_ENV=1) and the user asks for work that takes more than a few tool calls — an investigation, an implementation, a multi-part request, "look into", "take care of", "調べて", "対応して", "進めて" — or types /herdr:shepherd. Not for quick questions, single lookups, or when already running as a sheep- thread.
---

# shepherd

Split a request into mutually independent pieces of work, start a Claude session in a herdr tab for each, and run them in parallel.
This session is the coordinator: it does not do the work itself. It dispatches, waits, and reports.
Each session it starts is called a "thread".

Talk to the user, and write briefs, in the user's language.

## Preconditions

```bash
test "${HERDR_ENV:-}" = 1
```

If this fails: when invoked explicitly as a slash command, say "not running inside herdr" and stop; when loaded automatically, say nothing and work normally.

If you are yourself a thread whose name starts with `sheep-`, do not use this skill; work normally. Threads must not start further threads.

```bash
herdr agent get "$HERDR_PANE_ID" | jq -r '.result.agent.name // ""'
```

The source of truth for herdr command syntax is `herdr --skill` and `herdr agent` / `herdr tab`. Never run bare `herdr`: it launches the TUI.

## 1. Decompose

Split the request into pieces that can proceed without waiting for each other's results.

- A request that finishes in a few tool calls (answering a question, checking one file, a short fix) is done by the coordinator on the spot. No thread.
- Anything larger goes to a thread, even if it cannot be split and there is only one. This keeps the coordinator free to continue the conversation with the user.
- Work that is decided through back-and-forth with the user (design discussion, polishing prose) stays with the coordinator.
- If several pieces edit files in the same repository, merge them into one thread.
- At most 4 threads run at once. Start the 5th and later only after one finishes.

Before starting threads, show the user the list (name and a one-line summary each). Do not wait for approval.

## 2. Start threads

Name each thread `sheep-<short English word for the work>` (`[a-z][a-z0-9_-]`, at most 32 characters).
The `sheep-` prefix marks a thread as created by this skill.

```bash
out=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$PWD" --label sheep-readme --no-focus)
pane=$(echo "$out" | jq -r .result.root_pane.pane_id)
herdr agent start sheep-readme --kind claude --pane "$pane" -- --model sonnet
```

Choose the model per thread, by the kind of work.

| Work | `--model` |
|---|---|
| Simple, high-volume work: read known places and summarize, build a list, mechanical replacement | `haiku` |
| Everyday work: well-scoped code generation or fixes, data aggregation and analysis, document drafts, step-by-step checks with tools | `sonnet` |
| Complex work: bugs with unknown cause, large refactoring, changes across repositories, design or security judgment, anything where accuracy matters more than cost | `opus` |
| Autonomous work that runs for hours, deep multi-stage research, analysis carried through to a finished document | `fable` |

The criteria follow Anthropic's "Choosing the right model" (https://platform.claude.com/docs/about-claude/models/choosing-a-model).
When in doubt between `sonnet` and `opus`, ask whether the brief fully determines what to do; if not, use `opus`.
Do not pick `fable` up front. Use it when the last row applies, or when an `opus` thread's report was shallow and the work is being redone.
If a model alias is not available in this environment, use the next one down the table that is.
If the user names a model, use it.
Include each thread's model when showing the list to the user.

- Use the coordinator's cwd, so the thread reads the same CLAUDE.md and memory.
- Pass only `--model` after `--`. Never pass flags that skip permission checks. A thread stopping at an approval dialog is the intended behavior.

## 3. Hand over the brief and wait

A thread knows nothing of the coordinator's conversation. Write the brief in these four sections and put it in a file in the scratchpad.

```markdown
## Goal
What, and what for. The state that counts as done.

## What is known
Facts the coordinator has already established, hypotheses ruled out, files and URLs to read.

## Scope
What to do, what not to do. Whether state-changing operations are allowed.

## Report format
Start your final message with "[REPORT]", then conclusion, evidence, and unverified points, in that order.
```

Send and wait in a single command, run with Bash `run_in_background: true`. One per thread.

```bash
herdr agent prompt sheep-readme "$(cat <scratchpad>/brief-readme.md)" --wait --timeout 3600000
```

Do not run a bare `herdr agent wait` right after `agent start`. The agent is still idle, so it returns immediately.
When the background command finishes, the coordinator is re-invoked. Do not poll before that.

## 4. Report

When re-invoked, read the thread's status and output.

```bash
herdr agent get sheep-readme | jq -r .result.agent.agent_status
herdr agent read sheep-readme --source recent-unwrapped --lines 200
```

| Status | What to do |
|---|---|
| `idle` / `done` | Read from "[REPORT]" on and tell the user the key points. Then close the thread as in section 6. |
| `blocked` | Read what is being asked with `herdr agent read sheep-readme --source visible`, and tell the user it is waiting on them, with the tab name. The coordinator does not answer for them. Then run the re-wait below. |
| Command ended with `timeout` / `agent_prompt_stalled` | Read the output and tell the user the situation. Do not resend the brief. If the status is `working`, re-wait in the background with `herdr agent wait sheep-readme --timeout 3600000`. |

While `blocked`, reads with `--lines` fail with `agent_not_idle`. Only `--source visible` works.

A `blocked` thread is watched by nobody once the user answers and it starts moving. After reporting, re-wait (in the background).

```bash
herdr agent wait sheep-readme --until working --timeout 3600000 && herdr agent wait sheep-readme --timeout 3600000
```

The first half waits for the user to answer and the thread to resume; the second half catches the next completion or the next `blocked`.
Do not use a wait without `--until` alone: the thread is still blocked, so it returns immediately.
Do not use `--until idle --until done` either: the status can briefly look idle while blocked, and it would also miss a second `blocked`.

Only if "[REPORT]" cannot be read even with a larger `--lines`, ask the thread to "write the report as Markdown in a temp directory and return only the path", and read that file.

When the user asks for status, answer from this list.

```bash
herdr agent list | jq -r '.result.agents[] | select((.name // "") | startswith("sheep-")) | "\(.name)\t\(.agent_status)\t\(.tab_id)"'
```

Group them as "finished / running / waiting on you".
Closed threads are in the ledger (section 6); if asked, add them as "closed (can be resumed)".

## 5. Follow-up requests

- About an existing thread's work:
  - If its tab is open and it is `idle` / `done`, send `herdr agent prompt <name> ... --wait` as in section 3. If it is `working`, wait for it to finish first.
  - If the thread is closed, resume it as in section 7, then send.
- About something else: start a new thread.

## 6. Close threads that are done

Once its report has been relayed to the user, an `idle` / `done` thread gets its session ID recorded in the ledger and its tab closed.
Do not close `working` / `blocked` threads, or threads the user asked to keep.

The ledger is `~/.claude/shepherd/threads.tsv`: one line per thread, tab-separated — closed-at, name, model, session ID, cwd, one-line summary — appended.
It is not in the scratchpad so that threads can be resumed after the coordinator's session ends.

```bash
info=$(herdr agent get sheep-readme | jq -r '.result.agent | [.agent_session.value, .cwd, .tab_id] | @tsv')
IFS=$'\t' read -r sid cwd tab <<<"$info"
test -n "$sid" && test "$sid" != null || { echo "no session id"; exit 1; }
mkdir -p ~/.claude/shepherd
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%F %T')" sheep-readme sonnet "$sid" "$cwd" "Update the steps in README" >> ~/.claude/shepherd/threads.tsv
herdr tab close "$tab"
```

If the session ID cannot be obtained, leave the thread open and tell the user.

## 7. Resume a closed thread

Look up the newest ledger line for the name, create a new tab in that cwd, and start with `--resume`.
Claude sessions are stored per cwd, so a different cwd will not find the session.
A resumed thread continues the same conversation and session ID.

```bash
IFS=$'\t' read -r _ name model sid cwd _ < <(awk -F'\t' '$2=="sheep-readme"' ~/.claude/shepherd/threads.tsv | tail -1)
out=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$cwd" --label "$name" --no-focus)
pane=$(echo "$out" | jq -r .result.root_pane.pane_id)
herdr agent start "$name" --kind claude --pane "$pane" -- --model "$model" --resume "$sid"
```

Once started, send the brief and wait as in section 3. When it finishes, close it again as in section 6 (the ledger gains a new line).

## Rules

- Touch only threads whose names start with `sheep-`. Never send input to, or read from, any other agent or tab.
- Close only `sheep-` tabs created by this skill.
- Never move focus (`--no-focus`).

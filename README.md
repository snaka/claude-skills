# claude-skills

snaka's personal [Claude Code](https://code.claude.com/) skills, distributed as a plugin marketplace.

## Installation

Add this repository as a plugin marketplace, then install the plugins you want:

```
/plugin marketplace add snaka/claude-skills
/plugin install open-in-pane@snaka-skills
/plugin install herdr@snaka-skills
```

To update later:

```
/plugin marketplace update snaka-skills
/plugin update open-in-pane@snaka-skills
/plugin update herdr@snaka-skills
```

## Plugins

### open-in-pane

Shows a file in a reusable tmux side pane next to Claude Code instead of dumping its contents into the conversation. Requires tmux; uses `bat` > `less` > `cat` as the viewer.

Claude invokes it automatically when you ask to "show" or "open" a file inside a tmux session, or you can run it directly:

```
/open-in-pane:open-in-pane path/to/file [line]
```

### herdr

Companions for [herdr](https://herdr.dev): a pane title hook and the `shepherd` skill. Requires herdr
and `jq`. Everything here is a no-op outside herdr.

If you installed the earlier `herdr-pane-title` plugin, uninstall it
(`/plugin uninstall herdr-pane-title@snaka-skills`) and install `herdr` instead.

#### Pane title hook

Shows the Claude Code session title on the [herdr](https://herdr.dev) pane border, so you can
tell at a glance what each agent pane is working on. Requires herdr and `jq`.

Claude Code already writes its session title as the terminal title, and herdr already captures
it as `terminal_title_stripped`. The pane border, however, draws pane metadata rather than the
terminal title, so this plugin's hook reads that value back out of herdr and reports it as
display-only metadata. It runs on `SessionStart`, `UserPromptSubmit` and `Stop`, and is a no-op
outside herdr.

To also show the title in the agent panel rows, add this to `~/.config/herdr/config.toml`
(that part is herdr configuration, not something a plugin can install):

```toml
[ui]
show_agent_labels_on_pane_borders = true

[ui.sidebar.agents.rows_by_agent]
claude = [["state_icon", "workspace", "tab"], [{ token = "terminal_title_stripped", dim = false }], ["agent"]]
```

#### shepherd

A coordinator/worker split for Claude Code inside [herdr](https://herdr.dev). The session you
talk to becomes the coordinator: it breaks a request into independent pieces, starts a Claude
session in its own herdr tab for each (a "thread", named `sheep-*`), waits in the background,
and relays each thread's report. The main conversation stays free while the work runs in
parallel.

Requires herdr, `jq`, and herdr's Claude integration (`herdr integration install claude`), which
reports the session ID that shepherd uses to resume closed threads. Closed threads are recorded
in `~/.claude/shepherd/threads.tsv`.

Claude loads it automatically for larger requests inside herdr, or you can run it directly:

```
/herdr:shepherd
```

Threads are started with `--model haiku|sonnet|opus|fable` depending on the work, and never
with flags that skip permission checks, so a thread may stop at an approval dialog in its tab.

To make the routing more reliable, add something like this to your `~/.claude/CLAUDE.md`:

```markdown
When running inside herdr (`HERDR_ENV=1`) and asked for work that takes more than a few tool
calls, load the `herdr:shepherd` skill before starting and dispatch the work to herdr tabs.
Do quick questions, single-file checks, short fixes and back-and-forth design work in place.
Do not dispatch when running as a thread whose name starts with `sheep-`.
```

## Repository layout

```
.claude-plugin/marketplace.json   # marketplace manifest
plugins/
  open-in-pane/
    .claude-plugin/plugin.json    # plugin manifest
    skills/
      open-in-pane/
        SKILL.md
        scripts/open-in-pane.sh
  herdr/
    .claude-plugin/plugin.json
    hooks/
      hooks.json                  # hook registration
      herdr-pane-title.sh
    skills/
      shepherd/
        SKILL.md
```

## License

MIT

# claude-skills

snaka's personal [Claude Code](https://code.claude.com/) skills, distributed as a plugin marketplace.

## Installation

Add this repository as a plugin marketplace, then install the plugins you want:

```
/plugin marketplace add snaka/claude-skills
/plugin install open-in-pane@snaka-skills
/plugin install herdr-pane-title@snaka-skills
```

To update later:

```
/plugin marketplace update snaka-skills
/plugin update open-in-pane@snaka-skills
/plugin update herdr-pane-title@snaka-skills
```

## Plugins

### open-in-pane

Shows a file in a reusable tmux side pane next to Claude Code instead of dumping its contents into the conversation. Requires tmux; uses `bat` > `less` > `cat` as the viewer.

Claude invokes it automatically when you ask to "show" or "open" a file inside a tmux session, or you can run it directly:

```
/open-in-pane:open-in-pane path/to/file [line]
```

### herdr-pane-title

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
  herdr-pane-title/
    .claude-plugin/plugin.json
    hooks/
      hooks.json                  # hook registration
      herdr-pane-title.sh
```

## License

MIT

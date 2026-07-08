# claude-skills

snaka's personal [Claude Code](https://code.claude.com/) skills, distributed as a plugin marketplace.

## Installation

Add this repository as a plugin marketplace, then install the plugins you want:

```
/plugin marketplace add snaka/claude-skills
/plugin install open-in-pane@snaka-skills
```

To update later:

```
/plugin marketplace update snaka-skills
/plugin update open-in-pane@snaka-skills
```

## Plugins

### open-in-pane

Shows a file in a reusable tmux side pane next to Claude Code instead of dumping its contents into the conversation. Requires tmux; uses `bat` > `less` > `cat` as the viewer.

Claude invokes it automatically when you ask to "show" or "open" a file inside a tmux session, or you can run it directly:

```
/open-in-pane:open-in-pane path/to/file [line]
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
```

## License

MIT

# zsh-bookmarks ![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)

A lightweight bookmark system for Zsh that lets you jump to frequently used directories instantly — from the terminal, with full tab-completion, and automatically reflected in GUI file managers.

---

## Features

- Jump to any bookmarked directory with a short name (`bm projects`)
- Tab-complete bookmark names and navigate into subdirectories (`bm projects/<Tab>`)
- Access bookmarks via `~name` tilde expansion anywhere in the shell
- Bookmarks are automatically surfaced in GTK file managers (Thunar, Nautilus, Nemo…)

---

## Requirements

- **Zsh** — this is written for Zsh and its completion system (`compinit`, `compdef`, `zstyle`). It will not work in Bash without rewriting.
- A GTK 3 desktop environment if you want GUI file manager integration (optional)

---

## Setup

1. Create the bookmarks directory:

```zsh
mkdir -p ~/.bookmarks
```

2. Download `zsh-bookmarks.zsh` — a good place to keep it is `~/.local/bin/` or alongside other local Zsh scripts — then add the following line to your `~/.zshrc`, anywhere after `compinit` is called:

```zsh
source ~/.local/bin/zsh-bookmarks.zsh
```

This tells Zsh to load the bookmark system every time a new shell session starts.

3. Reload your shell:

```zsh
source ~/.zshrc
```

---

## Usage

### `bm` — bookmark manager

| Command | Description |
|---|---|
| `bm` | List all bookmark names |
| `bm <name>` | `cd` to the bookmarked directory |
| `bm -n <name> <path>` | Create a new bookmark |
| `bm -r <name>` | Remove a bookmark |
| `bm -a` | List all bookmarks with their resolved paths |
| `bm -h` | Show help |

**Examples:**

```zsh
bm -n projects ~/dev/projects    # create bookmark
bm projects                      # jump to ~/dev/projects
bm -a                            # show: projects -> /home/lucien/dev/projects
bm -r projects                   # remove bookmark
```

**Tab completion:**

```zsh
bm pro<Tab>          # completes to: bm projects/
bm projects/<Tab>    # lists subdirectories inside the bookmarked path
bm projects/un<Tab>  # narrows to matching entries (e.g. projects/Unburden/)
```

Completion is recursive — you can navigate arbitrarily deep into a bookmark's directory tree without ever knowing the full path.

---

### `~name` — tilde expansion

Every bookmark is also registered as a **named directory**, which means you can use it anywhere a path is accepted — not just with `bm`:

```zsh
cd ~projects                     # jump directly
ls ~projects/Unburden            # list contents
code ~projects/Unburden          # open in editor
cp report.pdf ~vault/            # copy a file into a bookmarked dir
```

`~<Tab>` shows only your named directories (not system users), keeping the completion menu clean and relevant.

---

### How `bm` and `~` complement each other

`bm` and `~name` are two interfaces to the same underlying set of bookmarks:

- Use `bm <name>` when you want to **change directory** interactively, with tab-completion through the bookmark tree.
- Use `~name` when you want to **refer to a path** inline — in commands, scripts, copy operations, or arguments to other programs.

Creating a bookmark with `bm -n` registers it in both systems simultaneously. No separate configuration needed.

---

## GUI file manager integration

When you create a bookmark with `bm -n`, the path is also appended to:

```
~/.config/gtk-3.0/bookmarks
```

This is the standard GTK 3 bookmarks file, which is read by:

- **Thunar** (XFCE)
- **Nautilus** (GNOME)
- **Nemo** (Cinnamon)
- Most other GTK-based file managers

The bookmark will appear in the left sidebar of these applications immediately or after a restart. Removing a bookmark with `bm -r` also removes it from this file.

> **Note:** The GTK bookmarks file uses the format `file:///absolute/path bookmark-name`. If you edit it manually, make sure to follow that format.

---

## Limitations

- **Zsh only.** The completion system (`compdef`, `zstyle`, `hash -d`, glob qualifiers like `*(N@)`) is Zsh-specific. Porting to Bash would require rewriting the completion and named-directory parts.
- **Symlink-based.** Bookmarks are stored as symlinks in `~/.bookmarks/`. Deleting the target directory does not remove the bookmark — you will get a dangling symlink. Use `bm -r` to clean up explicitly.
- **Static on shell start.** Named directory hashes (`hash -d`) are populated once at shell startup from whatever is in `~/.bookmarks/` at that moment. If you add a bookmark in one terminal, other open terminals won't see it as a `~name` until they are restarted or you `source ~/.zshrc` again. The `bm` command itself always reflects the current state.

---

## License

MIT © 2026 HyperbolicSpaceApps OÜ — see [LICENSE](LICENSE) for details.

# Pi copy mode

[`pi-copy-mode`](https://www.npmjs.com/package/@luan.sh/pi-copy-mode) adds
Vim-style selection, copying, comments, and reactions to Pi's transcript.
[`@luan.sh/pi-xsettings`](https://www.npmjs.com/package/@luan.sh/pi-xsettings)
is its optional companion. It binds the global `alt+z` entry key and adds the
`/xsettings` settings editor.

Copy mode only works in Pi's interactive fullscreen TUI.

## Where it is configured

| Content | Source | Deployed to |
|---|---|---|
| Package list | `.chezmoidata/pi-packages.toml` | `packages` in `~/.pi/agent/settings.json`, installed by `run_onchange_after_13-install-pi-packages.sh.tmpl` |
| Key bindings | `dot_pi/agent/keybindings.json` | `~/.pi/agent/keybindings.json` |
| Extension settings | Not managed. Edit with `/xsettings` | `~/.pi/agent/xsettings.toml` |
| `alt+z` kept free | `dot_config/aerospace/aerospace.toml` (row 4 workspace keys) | `~/.config/aerospace/aerospace.toml` |

Neither package has default keys. Every action works only if
`keybindings.json` binds it. Pi reads that file when a session starts, so run
`/reload` in Pi after `chezmoi apply`.

AeroSpace used to bind `alt-z` to `workspace Z`. That binding is removed so
the key reaches Pi. `alt-shift-z` still moves the focused window to workspace Z.
If you change the copy-mode entry key, check that AeroSpace does not use it.

## Enter copy mode

- **Keyboard:** press `alt+z`. The cursor starts on the bottom visible
  transcript row. This key works only while `pi-xsettings` is installed,
  because that package registers the global shortcuts.
- **Mouse:** drag to select transcript text. By default the text is copied
  right away (`copyOnSelect`). An action bar with comment, react, and copy
  appears next to the selection. Click one of those, or press any copy-mode
  motion or selection key, and the mouse selection carries over into copy mode.

While copy mode is active, the status line shows `COPY MODE`. Keys that copy
mode does not bind do nothing.

## Keys

The bindings follow Vim.

| Do | Keys |
|---|---|
| Move | `h` `j` `k` `l`, arrow keys |
| Move by word | `w` `e` `b`, and `W` `E` `B` for whitespace-separated words |
| Jump within a line | `0` (start), `^` (first non-blank), `$` (end) |
| Jump to top or bottom | `g`, `G` |
| Jump by paragraph | `{`, `}` |
| Scroll | `ctrl+u` / `ctrl+d` (half page), `ctrl+b` / `ctrl+f` (full page) |
| Find a character | `f` `F` `t` `T`, then `;` or `,` to repeat |
| Repeat a motion | Type a count before it, such as `3w` |
| Select | `v` or `space` (characters), `V` (lines), `ctrl+v` (a block) |
| Jump to the other end of the selection | `o` |
| Copy and exit | `y` |
| Comment / react | `c` / `r` |
| Clear the selection, stay in copy mode | `escape` |
| Exit copy mode | `q` |
| Folds | `z` then `o` (open), `c` (close), `R` (open all), `M` (close all) |

`o` and `c` act as fold keys only right after `z`.

A copy goes to Pi's clipboard. If Pi has none, it goes to the system clipboard
through a terminal escape code (OSC 52). A "Copied!" label appears at the
cursor.

## Comments and reactions

You can attach comments to parts of a response and send them with your next
message:

1. Select text in a response with the keyboard or the mouse.
2. Press `c` to write a comment, or `r` to choose a reaction such as
   `👍 Looks good`, `❓ Clarify`, or `🔍 Verify`.
3. Press Enter to save the comment as a draft. Press Escape to cancel.
4. Send your prompt as usual. The drafts go with it.

Each draft appears as a numbered pill in the editor. Click a pill to edit or
delete it. Drafts are cleared once the message is sent.

## `/xsettings`

Run `/xsettings` to open the settings editor. Copy mode's settings are under
**Interaction → Copy mode**:

| Setting | Default | Meaning |
|---|---|---|
| `copyOnSelect` | `true` | Copy text as soon as a mouse selection is complete |
| `reactions` | Seven presets | The choices shown in the reaction picker |

In the editor, `/` searches, Tab switches between the sidebar and the settings,
Enter edits a setting, and Backspace restores its default.

Your changes are saved to `~/.pi/agent/xsettings.toml`, which chezmoi does not
manage. pi-xsettings keeps Pi's own settings (`pi.*`) in sync with
`settings.json`. The chezmoi template still enforces `theme` there, so change
the theme in this repo, not in `/xsettings`.

pi-xsettings also provides these actions. None of them has a key yet. To add
keys, edit `dot_pi/agent/keybindings.json`:

```json
{
  "xsettings.toggle": "ctrl+,",
  "xsettings.effort.decrease": "alt+,",
  "xsettings.effort.increase": "alt+."
}
```

`xsettings.toggle` opens the editor. The effort actions step the current
model's thinking level down or up.

## Troubleshooting

- **`alt+z` does nothing:** check that `@luan.sh/pi-xsettings` is in
  `.chezmoidata/pi-packages.toml` and that no window manager or terminal
  binding uses the key. Then run `/reload`.
- **Another key does nothing:** check the action ID and key ID in
  `keybindings.json`. Key IDs are lowercase: write `shift+v`, not `V`.
- **"Copy mode requires Pi's fullscreen TUI":** the plugin relies on internal
  Pi code that is not a public API. It was written for Pi 0.84.2, so a newer
  Pi release can break it.

Upstream documentation: `~/.pi/agent/npm/node_modules/pi-copy-mode/README.md`
and `~/.pi/agent/npm/node_modules/@luan.sh/pi-xsettings/README.md`.

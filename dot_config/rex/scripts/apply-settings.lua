-- Rex app settings, carried over from the Ghostty config. Rex keeps these in
-- the app, not init.lua; apply them (Remote Control on) with:
--   rex -C <client> do ~/.config/rex/scripts/apply-settings.lua

-- Ghostty: theme = Catppuccin Mocha. Rex has no Catppuccin built in; this is
-- Ghostty's bundled theme file. Select it if already imported, so reruns
-- don't add duplicates; otherwise import it, which also selects it.
if not pcall(rex.client.queue, "client.theme.change", { name = "Catppuccin Mocha" }) then
  rex.client.queue("client.theme.import", {
    path = os.getenv("HOME") .. "/.config/rex/themes/Catppuccin Mocha",
  })
end

local settings = {
  -- font-family = CommitMono, font-size = 16
  ["terminal.typography.font"] = "CommitMono",
  ["terminal.typography.size"] = 16,
  -- cursor-style = block, cursor-style-blink = true
  ["terminal.cursor.style"] = "block",
  ["terminal.cursor.blink"] = "normal",
  -- window-padding-x = 30, window-padding-y = 20,10
  ["interface.pane_padding.horizontal"] = 30,
  ["interface.pane_padding.vertical"] = 20,
  -- No which-key style popup after a prefix key (ctrl+a, and y/z in copy mode).
  -- Set to true to get it back.
  ["terminal.keyboard.sequence_hints"] = false,
  -- Name tabs and pane headers from the shell's title (fish_title: "fish"),
  -- not Rex's program + full path.
  ["terminal.titles.prefer_generated"] = false,
  -- No header strip (shell title + split/close buttons) above each pane.
  ["interface.panes.headers"] = "hidden",
  -- Vertical tabs in a left sidebar; toolbar on hover.
  ["interface.toolbar.layout"] = "left",
  ["interface.toolbar.auto_hide_toolbar"] = "on_hover",
  -- Transparency/blur is GUI-only: Settings > Developer > Experimental >
  -- Advanced appearance, then Interface > Appearance > Advanced customization.
  -- (interface.appearance.style = "glass" needs macOS 26+; it errors on 15.)
}

for key, value in pairs(settings) do
  rex.client.queue("client.setting." .. key, { value = value })
end

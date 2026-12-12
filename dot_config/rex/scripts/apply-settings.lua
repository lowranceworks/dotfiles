-- Rex app settings, carried over from the Ghostty config. Rex keeps these in
-- the app, not init.lua; apply them (Remote Control on) with:
--   rex -C <client> do ~/.config/rex/scripts/apply-settings.lua
local settings = {
  -- Ghostty: theme = Catppuccin Mocha
  ["themes.dark.palette"] = "Catppuccin Mocha",
  ["themes.light.palette"] = "Catppuccin Mocha",
  -- font-family = CommitMono, font-size = 16
  ["terminal.typography.font"] = "CommitMono",
  ["terminal.typography.size"] = 16,
  -- cursor-style = block, cursor-style-blink = true
  ["terminal.cursor.style"] = "block",
  ["terminal.cursor.blink"] = "normal",
  -- window-padding-x = 30, window-padding-y = 20,10
  ["interface.pane_padding.horizontal"] = 30,
  ["interface.pane_padding.vertical"] = 20,
  -- which-key style hints after ctrl+a
  ["terminal.keyboard.sequence_hints"] = true,
}

for key, value in pairs(settings) do
  rex.client.queue("client.setting." .. key, { value = value })
end

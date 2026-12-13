-- ctrl+h/j/k/l move between Rex panes; vim-tmux-navigator's job under tmux.
-- Neovim gets the keys and calls `rex focus` at its window edge
-- (nvim/lua/plugins/rex-navigator.lua). fzf keeps ctrl+j/k for its list.
local util = require("util")

local passthrough = { nvim = true, vim = true, fzf = true }

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function(ctx)
    if util.runs(ctx, passthrough) then
      return false
    end
    util.perform(ctx, "pane.focus", { direction = direction })
    return true
  end)
end

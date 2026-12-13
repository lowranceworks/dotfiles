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
    -- Move focus on the server, like `rex focus` from nvim. Key presses often
    -- arrive without ctx.client_id, so asking the app (client.perform) fails.
    -- The server's focused block can lag behind the app's, so start from the
    -- pane the key was pressed in.
    if ctx.block_id then
      rex.call("session.focus_block", { session_id = ctx.session_id, block_id = ctx.block_id })
    end
    local r, err = rex.call("session.focus_direction", {
      session_id = ctx.session_id,
      direction = direction,
    })
    if r == nil then
      error(err, 0)
    end
    return true
  end)
end

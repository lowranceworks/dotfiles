-- Vim copy mode: Rex's native copy mode replaces the tmux copy-mode setup.
-- Inside it: h/j/k/l, w/b/e, 0/^/$, gg/G, ctrl+u/d, v/V/ctrl+v, o, y, D,
-- / ? n N, f/t ; , and counts; q or escape leaves.
local util = require("util")

local shells = { fish = true, zsh = true, bash = true, sh = true }

local function page(motion)
  rex.client.queue("pane.copy_mode.enter")
  rex.client.queue("pane.copy_mode.move", { to = motion })
end

rex.action({
  name = "copy_mode_half_page_up",
  title = "Copy Mode: Half Page Up",
  category = "Pane",
  run = function()
    page("half_page_up")
  end,
})

rex.bind("ctrl+a>[", "pane.copy_mode.enter")                 -- tmux prefix+[
rex.bind("ctrl+a>ctrl+u", "copy_mode_half_page_up")          -- tmux.conf: bind C-u copy-mode -u

-- tmux.conf bare ctrl+u/d: at a shell prompt, page the scrollback in copy
-- mode; full-screen programs (nvim, pi, less) get the key.
for key, motion in pairs({ ["ctrl+u"] = "half_page_up", ["ctrl+d"] = "half_page_down" }) do
  rex.bind(key, function(ctx)
    if not util.runs(ctx, shells) then
      return false
    end
    page(motion)
    return true
  end)
end

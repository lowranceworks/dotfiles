-- sesh on Rex (sesh 2.36+): the tmux.sesh.conf bindings, with Rex popups.
-- Switching sessions needs Rex's Remote Control (Settings > General).
local util = require("util")

rex.action({
  name = "sesh_pick",
  title = "Sesh Picker",
  category = "Sessions",
  run = function(ctx)
    util.popup(ctx, { util.home .. "/.config/rex/scripts/sesh-picker.sh" }, { 0.025, 0.075, 0.95, 0.85 }, "sesh")
  end,
})

rex.action({
  name = "sesh_last",
  title = "Sesh Last Session",
  category = "Sessions",
  run = function(ctx)
    util.exec(ctx, { "sesh", "last" })
  end,
})

rex.action({
  name = "sesh_root",
  title = "Sesh Root Session",
  category = "Sessions",
  run = function(ctx)
    local cwd = util.cwd(ctx)
    if cwd == nil then
      error("No working directory for this pane", 0)
    end
    util.exec(ctx, { "sesh", "connect", "--root", cwd })
  end,
})

rex.action({
  name = "sesh_url",
  title = "Sesh Open URLs",
  category = "Sessions",
  run = function(ctx)
    if util.exec(ctx, { "sesh", "url", "--list" }):match("^%s*$") then
      error("No URLs in this pane", 0)
    end
    util.popup(ctx, { "sesh", "url" }, { 0.2, 0.1, 0.6, 0.8 }, "urls")
  end,
})

rex.bind("ctrl+a>/", "sesh_pick")
rex.bind("ctrl+a>l", "sesh_last")
rex.bind("ctrl+a>9", "sesh_root")
rex.bind("ctrl+a>u", "sesh_url")      -- tmux-fzf-url's prefix+u

-- workmux on Rex (workmux 0.1.283+): the tmux.workmux.conf bindings and menu.
-- Jumping to another session needs Rex's Remote Control (Settings > General).
local util = require("util")

-- Run workmux in a popup; hold it open on failure so the error stays readable.
local function workmux(ctx, args, bounds)
  local script = 'workmux "$@" || { printf "\\nPress enter to close"; read -r _; }'
  util.popup(ctx, { "/bin/sh", "-c", script, "workmux", unpack(args) }, bounds or { 0.2, 0.25, 0.6, 0.5 }, "workmux")
end

local function dashboard(ctx)
  workmux(ctx, { "dashboard" }, { 0.05, 0.05, 0.9, 0.9 })
end

local function sidebar(ctx)
  util.exec(ctx, { "workmux", "sidebar" })
end

-- Entries without `run` ask for a name, then run workmux with `args` and it.
local entries = {
  { id = "dashboard", title = "Dashboard", run = dashboard },
  { id = "sidebar", title = "Toggle sidebar", run = sidebar },
  { id = "list", title = "List worktrees", run = function(ctx)
    util.popup(ctx, { "/bin/sh", "-c", 'workmux list; printf "\\nPress enter to close"; read -r _' }, { 0.15, 0.25, 0.7, 0.5 }, "workmux")
  end },
  { id = "add", title = "Add worktree", prompt = "Branch", args = { "add" } },
  { id = "add_window", title = "Add worktree (window mode)", prompt = "Branch", args = { "add", "--mode", "window" } },
  { id = "open", title = "Open worktree", prompt = "Worktree", args = { "open" } },
  { id = "merge", title = "Merge worktree", prompt = "Worktree", args = { "merge" } },
  { id = "remove", title = "Remove worktree", prompt = "Worktree", args = { "remove" } },
}

rex.action({
  name = "workmux_menu",
  title = "Workmux Menu",
  category = "Workmux",
  run = function(ctx)
    local items = {}
    for _, e in ipairs(entries) do
      items[#items + 1] = { id = e.id, title = e.title }
    end
    local choice = rex.ui.pick({ title = "workmux", items = items })
    for _, e in ipairs(entries) do
      if e.id == choice then
        if e.run then
          return e.run(ctx)
        end
        local name = rex.ui.input({ title = e.title, placeholder = e.prompt })
        if name == nil or name:match("^%s*$") then
          return
        end
        local args = { unpack(e.args) }
        args[#args + 1] = name
        return workmux(ctx, args)
      end
    end
  end,
})

rex.action({ name = "workmux_dashboard", title = "Workmux Dashboard", category = "Workmux", run = dashboard })
rex.action({ name = "workmux_sidebar", title = "Toggle Workmux Sidebar", category = "Workmux", run = sidebar })

rex.bind("ctrl+a>w", "workmux_menu")
rex.bind("ctrl+a>g", "workmux_dashboard")
rex.bind("ctrl+a>shift+w", "workmux_sidebar")

-- Vim on the scrollback: tmux copy-mode-vi's job, done by Neovim.
-- Rex's own copy mode handles its keys before the config sees them, so it
-- can't take yiw, yt<char>, zz and the rest. Instead the pane's scrollback
-- opens in nvim in a floating window, cursor on the last line:
--   ctrl+a ]        open it
--   ctrl+a ctrl+u   open it half a page up (tmux.conf: bind C-u copy-mode -u)
--   ctrl+u          at a prompt, the same; full-screen programs get the key
-- Inside: all of vim; ctrl+u/d recentre (zz); a yank copies to the clipboard
-- and closes; q, i or a closes. Settings: scripts/scrollback-nvim.lua.
-- Rex's copy mode: ctrl+[, ctrl+a [, ctrl+a ctrl+[ or shift+cmd+c (bound below).
local util = require("util")

local shells = { fish = true, zsh = true, bash = true, sh = true }
local nvim_setup = util.home .. "/.config/rex/scripts/scrollback-nvim.lua"
local chunk = 900000

local function nvim_path()
  local f = io.open("/opt/homebrew/bin/nvim", "r")
  if f then
    f:close()
    return "/opt/homebrew/bin/nvim"
  end
  return "nvim"
end

-- The block's screen and scrollback as plain text, every part of it.
local function read_scrollback(block_id)
  local r, err = rex.block.call(util.terminal, "format", {
    block_id = block_id, format = "text", trim = true, max_bytes = chunk,
  })
  if r == nil then
    error(err, 0)
  end
  local parts = { r.content }
  local offset, id, eof = #r.content, r.id, r.eof or r.id == nil
  while not eof do
    local b, e = rex.block.call(util.terminal, "blob_read", {
      block_id = block_id, id = id, offset = offset, max_bytes = chunk,
    })
    if b == nil then
      error(e, 0)
    end
    parts[#parts + 1] = b.data
    offset = offset + #b.data
    eof = b.eof or #b.data == 0
  end
  return (table.concat(parts):gsub("%s+$", "")) .. "\n"
end

-- start: "bottom" or "half_page_up".
local function open_scrollback(ctx, start)
  if ctx.block_id == nil then
    error("No pane to read", 0)
  end
  local dir = (os.getenv("TMPDIR") or "/tmp"):gsub("/$", "")
  local path = dir .. "/rex-scrollback-" .. ctx.block_id:gsub("[^%w-]", "_") .. ".txt"
  local f, err = io.open(path, "w")
  if f == nil then
    error(err, 0)
  end
  f:write(read_scrollback(ctx.block_id))
  f:close()
  util.popup(ctx, {
    nvim_path(), "-n", "-R",
    "--cmd", "let g:rex_scrollback_start = '" .. (start or "bottom") .. "'",
    "-c", "luafile " .. nvim_setup,
    path,
  }, { 0, 0, 1, 1 }, "scrollback")
end

rex.action({
  name = "scrollback",
  title = "Scrollback in Neovim",
  category = "Pane",
  args = { start = "string?" },
  run = function(ctx, args)
    open_scrollback(ctx, args.start)
  end,
})

rex.bind("ctrl+a>]", "scrollback")
rex.bind("ctrl+a>ctrl+u", "scrollback", { start = "half_page_up" })

-- Whether the block's program is on the alternate screen (nvim, pi, less,
-- htop): tmux's #{alternate_on}. nil if Rex can't tell.
local function alternate_on(block_id)
  if block_id == nil then
    return nil
  end
  local ok, m = pcall(rex.block.call, util.terminal, "modes", { block_id = block_id })
  if not ok or type(m) ~= "table" then
    return nil
  end
  for _, mode in ipairs(m.modes or m) do
    if mode.name == "alt_screen_save_cursor_clear_enter" or mode.name == "alt_screen"
      or mode.name == "alt_screen_legacy" then
      if mode.set then
        return true
      end
    end
  end
  return false
end

local function full_screen(ctx)
  local alt = alternate_on(ctx.block_id)
  if alt == nil then
    alt = not util.runs(ctx, shells) -- fall back to the program name
  end
  return alt
end

-- tmux.conf:38-39: a full-screen program gets ctrl+u. Otherwise ctrl+u
-- opens the scrollback half a page up. ctrl+d is unbound: it always reaches
-- the terminal (fish deletes a character, or exits on an empty line).
rex.bind("ctrl+u", function(ctx)
  if full_screen(ctx) then
    return false
  end
  open_scrollback(ctx, "half_page_up")
  return true
end)

-- ctrl+[ enters Rex's native copy mode, bound straight to the action as in
-- omerxx's config: key handlers here get no client, so a Lua function can't
-- start client actions. "[" opens a physical-key name, so name the key.
-- ctrl+a [ is tmux's prefix+[; ctrl+a ctrl+[ is the same with ctrl held on.
rex.bind("ctrl+[BracketLeft]", "pane.copy_mode.enter")
rex.bind("ctrl+a>[", "pane.copy_mode.enter")
rex.bind("ctrl+a>ctrl+[BracketLeft]", "pane.copy_mode.enter")

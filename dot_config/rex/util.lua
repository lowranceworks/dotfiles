-- Shared helpers for the Rex config modules.
local M = {}

M.terminal = "com.superlogical.terminal"
M.shell = "com.superlogical.terminal.shell"
M.home = os.getenv("HOME")
-- rex.exec doesn't run a login shell, so name the tool directories explicitly.
M.path = table.concat({
  "/opt/homebrew/bin",
  "/run/current-system/sw/bin",
  M.home .. "/.local/bin",
  "/usr/local/bin",
  "/usr/bin",
  "/bin",
}, ":")
M.server = "unix://" .. M.home .. "/Library/Application%20Support/rex/server.sock"

-- Foreground program of a block: its argv0 (pi runs as node but sets argv0
-- to "pi"; login shells prefix "-"), and its working directory.
function M.foreground(block_id)
  if block_id == nil then
    return nil
  end
  local p = rex.block.call(M.terminal, "process", { block_id = block_id })
  local fg = p and p.foreground
  if fg == nil then
    return nil
  end
  local program = (fg.argv0 or fg.name or ""):gsub("^%-", ""):match("[^/]+$")
  return program, fg.cwd
end

function M.cwd(ctx)
  local _, cwd = M.foreground(ctx.block_id)
  return cwd
end

function M.runs(ctx, programs)
  local program = M.foreground(ctx.block_id)
  return program ~= nil and programs[program] == true
end

-- Environment for CLIs that detect Rex from inside a terminal (sesh, workmux).
function M.env(ctx)
  return {
    HOME = M.home,
    PATH = M.path,
    REX_SERVER = M.server,
    REX_BLOCK = ctx.block_id or "rex",
    SESH_REX_CLIENT = ctx.client_id or "",
  }
end

function M.exec(ctx, argv)
  local r, err = rex.exec(argv, { env = M.env(ctx), timeout = 30 })
  if r == nil then
    error(err, 0)
  end
  if not r.ok then
    error(r.stderr ~= "" and r.stderr or (argv[1] .. " failed"), 0)
  end
  return r.stdout
end

-- Run a command in a floating terminal over the current tab, closed when it exits.
function M.popup(ctx, command, bounds, label)
  local ok, err = rex.session.new_layer({
    bounds = bounds or { 0.1, 0.1, 0.8, 0.8 },
    focus = true,
    layout = rex.layout.block({
      flavor = M.shell,
      label = label,
      options = {
        command = { "env", "SESH_REX_CLIENT=" .. (ctx.client_id or ""), unpack(command) },
        cwd = M.cwd(ctx),
        exit = { on_completion = true },
      },
    }),
  })
  if ok == nil then
    error(err, 0)
  end
end

-- Have the client that pressed the key perform one of its actions on this
-- block. Works in key functions, where rex.client.queue doesn't. (The docs'
-- rex.client.perform shorthand is nil in this build, so call the method.)
function M.perform(ctx, action, args)
  local r, err = rex.call("client.perform", {
    client_id = ctx.client_id,
    action = action,
    args = args,
    block_id = ctx.block_id,
  })
  if r == nil then
    error(err, 0)
  end
  return r
end

-- Type text into the focused terminal.
function M.write(ctx, data)
  rex.block.call(M.terminal, "write", { block_id = ctx.block_id, data = data })
end

return M

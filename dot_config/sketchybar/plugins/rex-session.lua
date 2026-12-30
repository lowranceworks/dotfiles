-- The shown Rex session, for SketchyBar's rex.session and rex.branch items.
-- Run by rex.sh as `rex do -s <session> rex-session.lua`. Prints the session's
-- ID and its active window's working directory, tab-separated. The directory
-- is that of the window's focused terminal, unless it floats over the layout
-- (the sesh picker): then the first tiled terminal's, so a popup doesn't
-- change the branch shown.
local T = "com.superlogical.terminal"

local view, err = rex.session.view({})
if view == nil then
  error(err, 0)
end

-- The window's terminal block: the focused tiled one, else the first tiled,
-- else the first floating.
local function terminal(w)
  local tiled, floating
  for _, layer in ipairs(w.layers or {}) do
    for _, b in ipairs(layer.blocks or {}) do
      if b.creator_name == T then
        if layer.kind == "tiled" then
          if b.block_id == w.focused_block_id or tiled == nil then
            tiled = b.block_id
          end
        else
          floating = floating or b.block_id
        end
      end
    end
  end
  return tiled or floating
end

local function cwd(block_id)
  local process = rex.block.call(T, "process", { block_id = block_id })
  local dir = process and process.foreground and process.foreground.cwd
  if not dir then
    local pwd = rex.block.call(T, "pwd", { block_id = block_id })
    dir = pwd and pwd.pwd and pwd.pwd:match("^file://[^/]*(/.*)$")
  end
  return dir
end

local dir = ""
for _, w in ipairs(view.windows) do
  if w.window_id == view.active_window_id then
    local block = terminal(w)
    dir = block and cwd(block) or ""
  end
end
print(view.session_id .. "\t" .. dir)

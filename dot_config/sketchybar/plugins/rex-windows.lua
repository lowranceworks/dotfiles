-- The windows (tabs) of a Rex session, for SketchyBar's rex.window.* items.
-- Run by rex.sh as `rex do -s <session> rex-windows.lua`. Prints the session's
-- ID and the active window's working directory, tab-separated, then one line
-- per window, in tab order, tab-separated:
--   "*" for the active window or "-"
--   the title: the window's label if it was given one, else "agent" when
--     the terminal runs pi, else its terminal's title, else the terminal's
--     program (never Rex's default "Window <id>")
--   that terminal's program, as Rex picks its tab icon: the app that reports
--     status (e.g. pi, claude), else the foreground process (argv0, then
--     name), space-separated, best first
-- A window's terminal is its focused block unless that floats over the
-- layout (the sesh picker), so opening a popup doesn't rename the tab.
local T = "com.superlogical.terminal"

local view, err = rex.session.view({})
if view == nil then
  error(err, 0)
end

local function basename(path)
  return path and path:match("([^/]+)$")
end

-- The window's terminal blocks, best first: tiled before floating, the
-- focused one first within each.
local function terminals(w)
  local tiled, floating = {}, {}
  for _, layer in ipairs(w.layers or {}) do
    local list = layer.kind == "tiled" and tiled or floating
    for _, b in ipairs(layer.blocks or {}) do
      if b.creator_name == T then
        if b.block_id == w.focused_block_id then
          table.insert(list, 1, b.block_id)
        else
          list[#list + 1] = b.block_id
        end
      end
    end
  end
  for _, id in ipairs(floating) do
    tiled[#tiled + 1] = id
  end
  return tiled
end

-- The block's programs (see above) and its working directory.
local function programs(block_id)
  local names = {}
  local function add(name)
    name = basename(name)
    if name and name ~= "" and not name:find("%s") then
      names[#names + 1] = name:gsub("^%-", "") -- login shells: "-fish"
    end
  end
  local status = rex.block.call(T, "program_status", { block_id = block_id })
  for _, record in ipairs(status and status.records or {}) do
    add(record.effective_app or record.app)
  end
  local process = rex.block.call(T, "process", { block_id = block_id })
  local fg = process and process.foreground
  local cwd = fg and fg.cwd
  if fg then
    add(fg.argv0)
    add(fg.name)
  end
  if not cwd then
    local pwd = rex.block.call(T, "pwd", { block_id = block_id })
    cwd = pwd and pwd.pwd and pwd.pwd:match("^file://[^/]*(/.*)$")
  end
  return names, cwd
end

local lines, cwd = {}, ""
for _, w in ipairs(view.windows) do
  local blocks = terminals(w)
  local block = blocks[1]
  local title = w.label
  if title == "" or (title and title:match("^Window %x+$")) then
    title = nil
  end
  if title == nil then
    for _, id in ipairs(blocks) do
      local r = rex.block.call(T, "title", { block_id = id })
      if r and r.title and r.title ~= "" then
        title, block = r.title, id
        break
      end
    end
  end
  local names, dir = {}, nil
  if block then
    names, dir = programs(block)
  end
  if names[1] == "pi" and (w.label == nil or w.label == "" or w.label:match("^Window %x+$")) then
    title = "agent"
  end
  local active = w.window_id == view.active_window_id
  if active and dir then
    cwd = dir
  end
  title = title or names[#names] or "terminal"
  lines[#lines + 1] = table.concat({ active and "*" or "-", title, table.concat(names, " ") }, "\t")
end
print(view.session_id .. "\t" .. cwd)
print(table.concat(lines, "\n"))

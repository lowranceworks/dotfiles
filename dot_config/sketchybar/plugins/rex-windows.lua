-- The windows (tabs) of a Rex session, for SketchyBar's rex.window.* items.
-- Run by rex.sh as `rex do -s <session> rex-windows.lua`. Prints one line per
-- window, in tab order, tab-separated:
--   "*" for the active window or "-"
--   the title: the window's label, or, for an unlabeled window ("Window
--     <id>"), the title of its focused terminal, which is what Rex's tab shows
--   the focused terminal's program, as Rex picks its tab icon: the app that
--     reports status (e.g. pi, claude), else the foreground process (argv0,
--     then name), space-separated, best first
local T = "com.superlogical.terminal"

local view, err = rex.session.view({})
if view == nil then
  error(err, 0)
end

local function basename(path)
  return path and path:match("([^/]+)$")
end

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
  if fg then
    add(fg.argv0)
    add(fg.name)
  end
  return table.concat(names, " ")
end

local lines = {}
for _, w in ipairs(view.windows) do
  local title, apps = w.label, ""
  local block = w.focused_block_id
  if block then
    if title == nil or title:match("^Window %x+$") then
      local r = rex.block.call(T, "title", { block_id = block })
      if r and r.title and r.title ~= "" then
        title = r.title
      end
    end
    apps = programs(block)
  end
  local active = w.window_id == view.active_window_id and "*" or "-"
  lines[#lines + 1] = table.concat({ active, title or "?", apps }, "\t")
end
print(table.concat(lines, "\n"))

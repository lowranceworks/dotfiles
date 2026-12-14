-- Vim-style yank operators on top of Rex's native copy mode.
--
-- Rex's copy mode needs a visual selection before `y`. Here `y` becomes an
-- operator prefix, so these work from the cursor without selecting first:
--   yy        the line            y$  to end of line     y0  to start of line
--   ye yE     to word / WORD end  yb yB  back a word / WORD
--   yw yW     to the next word / WORD (stopping short of it, as vim does)
--   yiw yiW   the word / WORD under the cursor
--   z (zz)    the cursor to the middle screen row (M; vim's zz recentres the view)
-- Not here: yf<char> / yt<char>. Rex's find waits for the next key typed, so
-- the yank would run before the character; use v, t<char>, enter instead.
--
-- With a selection (v, V, ctrl+v), `y` and enter yank it, as usual. Rex can't
-- bind a key as both an action and a prefix, so v/V/ctrl+v also enter the key
-- mode "copy_visual", where `y` is a plain yank and the operators are off.
-- Pressing v/V/ctrl+v again there ends or changes the selection but stays in
-- the mode, so a `y` after cancelling a selection yanks nothing and leaves
-- copy mode. q, esc and ctrl+[ leave copy mode. i and a leave it too, back to
-- typing: when copy mode was entered from fish's vi normal mode (esc esc, which
-- runs copy_mode_enter_normal), they also send i or a, putting fish in insert
-- mode. From any other entry they only leave, since a sent key would be typed.
--
-- How it works: copy mode lives in the app and has no key table the config can
-- add to, so entering copy mode here also enters the key mode "copy". Only
-- the keys below belong to it; every other key still reaches copy mode. The
-- mode must end with copy mode, so every key that ends copy mode is bound
-- here and queues client.mode.exit_all. If a mode is ever left behind (`y`
-- stops typing in the shell), run `rex do client.mode.exit_all`.
--
-- Approximations: Rex has no text objects, so yiw steps right, back to the
-- word start, then selects to the word end; a one-letter word at the end of a
-- line can pick the wrong word.

local MODE = "copy"
local VISUAL = "copy_visual"

local function queue(action, args)
  rex.client.queue(action, args)
end

-- Whether copy mode was entered from fish's vi normal mode (see i and a below).
local from_normal = false

local function enter(normal)
  from_normal = normal
  queue("pane.copy_mode.enter")
  queue("client.mode.enter", { name = MODE })
end

rex.action({
  name = "copy_mode_enter",
  title = "Enter Copy Mode (with yank operators)",
  category = "Pane",
  run = function()
    enter(false)
  end,
})

rex.action({
  name = "copy_mode_enter_normal",
  title = "Enter Copy Mode from Shell Normal Mode",
  category = "Pane",
  run = function()
    enter(true)
  end,
})

-- Enter copy mode from fish's normal mode and move at once: K and ctrl+u there
-- call this (fish_user_key_bindings.fish) with to = up or half_page_up.
rex.action({
  name = "copy_mode_enter_move",
  title = "Enter Copy Mode and Move",
  category = "Pane",
  args = { to = "string" },
  run = function(_, args)
    enter(true)
    queue("pane.copy_mode.move", { to = args.to })
  end,
})

rex.action({
  name = "copy_mode_leave",
  title = "Leave Copy Mode",
  category = "Pane",
  run = function()
    queue("pane.copy_mode.exit")
    queue("client.mode.exit_all")
  end,
})

-- i and a: leave copy mode for the prompt. Sent only when fish was in normal
-- mode before, where the key switches it to insert.
local function insert(name, key)
  rex.action({
    name = name,
    title = "Leave Copy Mode (" .. key .. ")",
    category = "Copy Mode",
    run = function()
      queue("pane.copy_mode.exit")
      queue("client.mode.exit_all")
      if from_normal then
        queue("pane.send_key", { key = key })
      end
    end,
  })
end

insert("copy_insert", "i")
insert("copy_append", "a")

-- v, V and ctrl+v: start (or end) the selection, and use the visual mode.
local function visual(name, title, select_mode)
  rex.action({
    name = name,
    title = title,
    category = "Copy Mode",
    run = function()
      queue("pane.copy_mode.select", { mode = select_mode })
      queue("client.mode.enter", { name = VISUAL })
    end,
  })
end

visual("copy_visual_char", "Select Characters", "char")
visual("copy_visual_line", "Select Lines", "line")
visual("copy_visual_block", "Select Block", "block")

-- An action that runs `steps` (client action, args pairs), yanks the
-- selection they build, and leaves the mode (the yank leaves copy mode).
local function operator(name, title, steps)
  rex.action({
    name = name,
    title = title,
    category = "Copy Mode",
    run = function()
      for _, step in ipairs(steps) do
        queue(step[1], step[2])
      end
      queue("pane.copy_mode.yank")
      queue("client.mode.exit_all")
    end,
  })
end

local function move(to, select)
  return { "pane.copy_mode.move", { to = to, select = select or nil } }
end

local char = { "pane.copy_mode.select", { mode = "char" } }

operator("copy_yank_selection", "Yank Selection", {})
operator("copy_yank_line", "Yank Line", { { "pane.copy_mode.select", { mode = "line" } } })
operator("copy_yank_to_eol", "Yank to End of Line", { move("line_end", true) })
operator("copy_yank_to_bol", "Yank to Start of Line", { move("line_start", true) })
operator("copy_yank_word_end", "Yank to Word End", { move("word_end", true) })
operator("copy_yank_big_word_end", "Yank to WORD End", { move("big_word_end", true) })
operator("copy_yank_word_back", "Yank Back a Word", { move("word_backward", true) })
operator("copy_yank_big_word_back", "Yank Back a WORD", { move("big_word_backward", true) })
-- Vim's yw stops before the next word; a selection includes the character
-- the cursor lands on, so step back one.
operator("copy_yank_word_fwd", "Yank to Next Word", { move("word_forward", true), move("left") })
operator("copy_yank_big_word_fwd", "Yank to Next WORD", { move("big_word_forward", true), move("left") })
operator("copy_yank_inner_word", "Yank Word", {
  move("right"), move("word_backward"), char, move("word_end"),
})
operator("copy_yank_inner_big_word", "Yank WORD", {
  move("right"), move("big_word_backward"), char, move("big_word_end"),
})

local function bind(key, action, args)
  rex.bind(MODE .. "/" .. key, action, args)
end

bind("y>y", "copy_yank_line")
bind("y>shift+4", "copy_yank_to_eol")
bind("y>0", "copy_yank_to_bol")
bind("y>e", "copy_yank_word_end")
bind("y>shift+e", "copy_yank_big_word_end")
bind("y>b", "copy_yank_word_back")
bind("y>shift+b", "copy_yank_big_word_back")
bind("y>w", "copy_yank_word_fwd")
bind("y>shift+w", "copy_yank_big_word_fwd")
bind("y>i>w", "copy_yank_inner_word")
bind("y>i>shift+w", "copy_yank_inner_big_word")

-- zz: vim centres the view on the cursor, which Rex can't do (nothing scrolls
-- relative to the cursor). This is M: the cursor goes to the middle screen row.
-- A single z, not a z>z sequence: a pending sequence in this mode opened Rex's
-- key panel, which the sequence-hints setting doesn't stop. zz still works,
-- since the second z moves to the same row.
bind("z", "pane.copy_mode.move", { to = "screen_middle" })
bind("v", "copy_visual_char")
bind("shift+v", "copy_visual_line")
bind("ctrl+v", "copy_visual_block")
bind("enter", "copy_yank_selection")
-- Rex's own D yanks to the end of the line and leaves copy mode.
bind("shift+d", "copy_yank_to_eol")
bind("q", "copy_mode_leave")
bind("i", "copy_insert")
bind("a", "copy_append")
bind("esc", "copy_mode_leave")
-- The single keys that enter copy mode also leave it. No ctrl+a sequences here:
-- a key that doesn't continue a sequence in this mode opens Rex's full key
-- panel, so ctrl+a falls through to the normal prefix bindings. ctrl+a [ in
-- copy mode then does nothing (copy mode is already on, so nothing stacks).
bind("ctrl+[BracketLeft]", "copy_mode_leave")
bind("shift+cmd+c", "copy_mode_leave")

-- The visual mode sits on top of "copy": its keys win, the rest fall through.
local function visual_bind(key, action, args)
  rex.bind(VISUAL .. "/" .. key, action, args)
end

visual_bind("y", "copy_yank_selection")
visual_bind("enter", "copy_yank_selection")
visual_bind("z", "pane.copy_mode.move", { to = "screen_middle" })
visual_bind("v", "copy_visual_char")
visual_bind("shift+v", "copy_visual_line")
visual_bind("ctrl+v", "copy_visual_block")
visual_bind("q", "copy_mode_leave")
visual_bind("i", "copy_insert")
visual_bind("a", "copy_append")
visual_bind("esc", "copy_mode_leave")
visual_bind("ctrl+[BracketLeft]", "copy_mode_leave")
visual_bind("shift+cmd+c", "copy_mode_leave")
visual_bind("shift+d", "copy_yank_to_eol")

-- Key handlers get no client, so the keys that enter copy mode are bound to
-- the action above, which can queue client actions. "[" opens a physical-key
-- name, so name the key. ctrl+a [ is tmux's prefix+[.
rex.bind("ctrl+[BracketLeft]", "copy_mode_enter")
rex.bind("ctrl+a>[", "copy_mode_enter")
rex.bind("ctrl+a>ctrl+[BracketLeft]", "copy_mode_enter")
rex.bind("shift+cmd+c", "copy_mode_enter")

-- ctrl+a in copy mode. Rex's copy mode opens its full key panel as soon as any
-- key sequence starts, ctrl+a included, and the sequence-hints setting doesn't
-- stop it. So ctrl+a is a single key here: it leaves copy mode and enters the
-- one-shot key mode "prefix", which holds a copy of every ctrl+a binding (made
-- by mirror_prefix, from init.lua once all modules have bound theirs). The next
-- key then does what it does after ctrl+a. "prefix" is exclusive, so a key it
-- doesn't bind does nothing rather than reaching the terminal; esc cancels it.
local PREFIX = "prefix"

rex.action({
  name = "copy_prefix",
  title = "Leave Copy Mode for the ctrl+a Prefix",
  category = "Copy Mode",
  run = function()
    queue("pane.copy_mode.exit")
    queue("client.mode.exit_all")
    queue("client.mode.enter", { name = PREFIX, once = true })
  end,
})

bind("ctrl+a", "copy_prefix")
visual_bind("ctrl+a", "copy_prefix")

local M = {}

-- Copy each ctrl+a><keys> binding outside a mode into the "prefix" mode.
function M.mirror_prefix()
  rex.mode(PREFIX, { exclusive = true })
  for _, b in ipairs(rex.bindings()) do
    local rest = b.mode == nil and b.action ~= nil and b.key:match("^ctrl%+a>(.+)$")
    if rest then
      rex.bind(PREFIX .. "/" .. rest, b.action, b.args)
    end
  end
end

return M

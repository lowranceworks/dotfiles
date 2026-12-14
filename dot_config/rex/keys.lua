-- Rex keybindings migrated from tmux (~/.config/tmux) and Ghostty (~/.config/ghostty/config).
local util = require("util")

-- tmux prefix ctrl+a. ctrl+a>ctrl+a is last tab (tmux.reset.conf:13 bind ^A
-- last-window), so, as under tmux, programs don't receive ctrl+a.

-- tmux: ~/.config/tmux/tmux.reset.conf
rex.bind("ctrl+a>shift+h", "client.tab.previous")                           -- :8  bind H previous-window
rex.bind("ctrl+a>shift+l", "client.tab.next")                               -- :9  bind L next-window
rex.bind("ctrl+a>r", "client.tab.rename")                                   -- :11 bind r rename-window
rex.bind("ctrl+a>z", "pane.zoom")                                           -- :16 bind z resize-pane -Z
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "down" })           -- :19 bind | split-window
rex.bind("ctrl+a>s", "pane.split", { direction = "up" })                    -- :20 bind s split-window -vb
rex.bind("ctrl+a>v", "pane.split", { direction = "right" })                 -- :21 bind v split-window -h
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })                  -- :23 bind h select-pane -L
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })                  -- :24 bind j select-pane -D
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })                    -- :25 bind k select-pane -U
rex.bind("ctrl+a>,", "pane.resize", { amount = 20, direction = "left" })    -- :27 bind -r , resize-pane -L 20
rex.bind("ctrl+a>.", "pane.resize", { amount = 20, direction = "right" })   -- :28 bind -r . resize-pane -R 20
rex.bind("ctrl+a>-", "pane.resize", { amount = 7, direction = "down" })     -- :29 bind -r - resize-pane -D 7
rex.bind("ctrl+a>=", "pane.resize", { amount = 7, direction = "up" })       -- :30 bind -r = resize-pane -U 7
rex.bind("ctrl+a>shift+;", "client.palette.toggle")                         -- :31 bind : command-prompt
rex.bind("ctrl+a>x", "pane.close")                                          -- :35 bind-key x kill-pane
rex.bind("ctrl+a>ctrl+s", "session.switch")                                 -- :36 bind C-s choose-session
rex.bind("ctrl+a>shift+r", "client.config.reload")                          -- :37 bind R source-file
rex.bind("ctrl+a>shift+k", "com.superlogical.terminal.clear")               -- :38 bind K send-keys clear
rex.bind("ctrl+a>ctrl+c", "client.tab.new")                                 -- :54 bind-key ^C new-window
-- :57 bind-key c kill-pane: close the pane, or the tab when it's the tab's
-- only pane (the app's pane.close leaves a last pane open).
rex.action({
  name = "pane_or_tab_close",
  title = "Close Pane or Tab",
  category = "Pane",
  run = function(ctx)
    local view, err = rex.session.view({})
    if view == nil then
      error(err, 0)
    end
    for _, w in ipairs(view.windows or {}) do
      local panes, here = 0, false
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          panes = panes + 1
          here = here or b.block_id == ctx.block_id
        end
      end
      if here then
        rex.client.queue(panes > 1 and "pane.close" or "client.tab.close")
        return
      end
    end
    rex.client.queue("pane.close")
  end,
})
rex.bind("ctrl+a>c", "pane_or_tab_close")
rex.bind("ctrl+a>shift+'", "pane.split", { direction = "down" })            -- :60 bind-key '"' split-window
rex.bind("ctrl+a>shift+5", "pane.split", { direction = "right" })           -- :61 bind-key % split-window -h

-- tmux defaults the config kept (9 is sesh's root session, see sesh.lua)
for index = 1, 8 do
  rex.bind("ctrl+a>" .. index, "client.tab.goto", { index = index })
end
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+a>p", "client.tab.previous")
rex.bind("ctrl+a>o", "pane.focus_next")
-- prefix+a: back to the last tab in this session (tmux last-window).
-- Steps back through focus history to a pane in another tab.
rex.action({
  name = "tab_last",
  title = "Last Tab",
  category = "Tab",
  run = function(ctx)
    local view, err = rex.session.view({})
    if view == nil then
      error(err, 0)
    end
    local r, err2 = rex.call("focus_history.reverse", {
      session_id = ctx.session_id,
      not_window_id = view.active_window_id,
    })
    if r == nil then
      error(err2, 0)
    end
    -- The server moved focus; tell the app to show that tab too. Name the
    -- session and window: client.tab.goto's index can land in another session.
    if r.reversed and r.window_id then
      rex.client.queue("session.select", {
        session_id = r.session_id or view.session_id,
        window_id = r.window_id,
      })
    end
  end,
})
rex.bind("ctrl+a>a", "tab_last")
rex.bind("ctrl+a>ctrl+a", "tab_last")
rex.bind("ctrl+a>shift+1", "pane.move_to_new_tab")                          -- ! break-pane
rex.bind("ctrl+a>shift+4", "session.rename")                                -- $ rename-session
rex.bind("ctrl+a>shift+9", "session.previous")                              -- ( switch-client -p
rex.bind("ctrl+a>shift+0", "session.next")                                  -- ) switch-client -n

-- tmux bind -r: repeat mode (^a then ctrl+r; enter or escape leaves)
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/,", "pane.resize", { amount = 20, direction = "left" })
rex.bind("repeat/.", "pane.resize", { amount = 20, direction = "right" })
rex.bind("repeat/-", "pane.resize", { amount = 7, direction = "down" })
rex.bind("repeat/=", "pane.resize", { amount = 7, direction = "up" })

-- Ghostty: ~/.config/ghostty/config
rex.bind("alt+left", "pane.send_key", { key = "alt+b" })                -- :33 opt+left=esc:b
rex.bind("alt+right", "pane.send_key", { key = "alt+f" })               -- :34 opt+right=esc:f
rex.bind("cmd+right", "pane.send_key", { key = "ctrl+e" })              -- :36 cmd+right=text:\x05
rex.bind("cmd+backspace", "pane.send_key", { key = "ctrl+alt+u" })      -- :40 cmd+backspace=text:\x1b\x15
rex.bind("shift+end", "client.scroll.bottom")                           -- :44 shift+end=scroll_to_bottom
rex.bind("cmd+u", "client.scroll.pages", { count = -0.5 })              -- :48 cmd+u=scroll_page_fractional:-0.5
rex.bind("cmd+d", "client.scroll.pages", { count = 0.5 })               -- :49 cmd+d=scroll_page_fractional:0.5

-- :57 cmd+q quits the foreground TUI, not Rex. Rex can see the program, so
-- each gets its own quit keys and anything else ignores the shortcut.
rex.action({
  name = "quit_foreground",
  title = "Quit Foreground TUI",
  category = "Pane",
  run = function(ctx)
    local program = util.foreground(ctx.block_id)
    if program == "nvim" or program == "vim" then
      util.write(ctx, "\27:qa!\r")
    elseif program == "lazygit" then
      rex.client.queue("pane.send_key", { key = "escape" })
      rex.client.queue("pane.send_key", { key = "q" })
    end
  end,
})
rex.bind("cmd+q", "quit_foreground")

-- Show or hide the sidebar (same as cmd+/).
rex.bind("ctrl+a>b", "client.sidebar.toggle")

-- Under Rex (and not tmux), ctrl+h/j/k/l leave Neovim at a window edge by
-- focusing the neighbouring Rex pane; Rex passes these keys to nvim (rex/nav.lua).
if vim.env.REX_BLOCK == nil or vim.env.TMUX ~= nil then
  return {}
end

local directions = { h = "left", j = "down", k = "up", l = "right" }
local commands = { h = "Left", j = "Down", k = "Up", l = "Right" }

local function navigate(key, direction)
  local win = vim.api.nvim_get_current_win()
  -- Snacks' explorer list is a float pinned to a sidebar split; wincmd from a
  -- float jumps to the editor, so look for neighbours from the split instead.
  local from = win
  local cfg = vim.api.nvim_win_get_config(win)
  if cfg.relative == "win" and cfg.win and vim.api.nvim_win_is_valid(cfg.win) then
    from = cfg.win
  end
  local target = vim.api.nvim_win_call(from, function()
    return vim.fn.win_getid(vim.fn.winnr(key))
  end)
  if target ~= from and target ~= win then
    vim.api.nvim_set_current_win(target)
  else
    -- rex focus moves from the block the server thinks is focused, which can
    -- lag behind the app (e.g. after prefix+k or a click). Focus this pane
    -- first so the move starts here.
    vim.system({ "sh", "-c", 'rex focus "$REX_BLOCK" >/dev/null && rex focus "$1"', "sh", direction })
  end
end

-- vim-tmux-navigator outside tmux only runs wincmd. Replace its keys and its
-- TmuxNavigate* commands (the explorer list binds those), so loading it can't
-- clobber the Rex-aware versions.
local function apply()
  for key, dir in pairs(directions) do
    local fn = function()
      navigate(key, dir)
    end
    vim.keymap.set("n", "<c-" .. key .. ">", fn, { desc = "Window/Rex pane " .. dir })
    vim.api.nvim_create_user_command("TmuxNavigate" .. commands[key], fn, { force = true })
  end
end

return {
  "christoomey/vim-tmux-navigator",
  init = function()
    vim.g.tmux_navigator_no_mappings = 1
    -- After startup, so these replace lazy's key/command stubs whatever the spec order.
    vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = apply })
  end,
  -- If the plugin loads anyway (e.g. via <c-\>), its commands win; restore ours.
  config = apply,
}

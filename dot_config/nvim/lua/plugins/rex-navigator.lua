-- Under Rex (and not tmux), ctrl+h/j/k/l leave Neovim at a window edge by
-- focusing the neighbouring Rex pane; Rex passes these keys to nvim (rex/nav.lua).
if vim.env.REX_BLOCK == nil or vim.env.TMUX ~= nil then
  return {}
end

local function navigate(wincmd, direction)
  return function()
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(wincmd)
    if vim.api.nvim_get_current_win() == win then
      -- rex focus moves from the block the server thinks is focused, which can
      -- lag behind the app (e.g. after prefix+k or a click). Focus this pane
      -- first so the move starts here.
      vim.system({ "sh", "-c", 'rex focus "$REX_BLOCK" >/dev/null && rex focus "$1"', "sh", direction })
    end
  end
end

return {
  "christoomey/vim-tmux-navigator",
  init = function()
    -- After startup, so these replace the tmux key stubs whatever the spec order.
    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      once = true,
      callback = function()
        for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
          vim.keymap.set("n", "<c-" .. key .. ">", navigate(key, dir), { desc = "Window/Rex pane " .. dir })
        end
      end,
    })
  end,
}

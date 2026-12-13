-- Neovim settings for Rex's scrollback viewer (see ../scrollback.lua).
-- Loaded after your nvim config, for this one buffer.
local quit_after_yank = true -- like tmux's copy-pipe-and-cancel

local file = vim.fn.expand("%:p")

-- No explorer sidebar here: drop snacks.lua's open-on-startup hook. This
-- runs from -c, before VimEnter fires.
pcall(vim.api.nvim_del_augroup_by_name, "snacks_explorer_autostart")
vim.bo.modifiable = false
vim.bo.bufhidden = "wipe"
vim.wo.number = true
vim.wo.relativenumber = true -- tmux.conf: copy-mode-line-numbers hybrid
vim.wo.cursorline = true
vim.wo.wrap = false
vim.opt.clipboard = "unnamedplus"

local function quit()
  vim.cmd("qa!")
end

local map = function(lhs, rhs)
  vim.keymap.set("n", lhs, rhs, { buffer = true, nowait = true, silent = true })
end
map("q", quit)
map("i", quit) -- tmux.conf:47-48: i and a leave copy mode
map("a", quit)
map("<C-u>", "<C-u>zz")
map("<C-d>", "<C-d>zz")

vim.api.nvim_create_autocmd("TextYankPost", {
  buffer = 0,
  callback = function()
    pcall(vim.highlight.on_yank, { timeout = 120 })
    if quit_after_yank and vim.v.event.operator == "y" then
      vim.defer_fn(quit, 130)
    end
  end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    os.remove(file)
  end,
})

vim.cmd("normal! G")
if vim.g.rex_scrollback_start == "half_page_up" then
  vim.cmd([[execute "normal! \<C-u>zz"]])
end

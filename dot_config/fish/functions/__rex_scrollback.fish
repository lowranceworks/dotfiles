# ctrl+u in fish's vi insert mode, under Rex: the Neovim scrollback half a page
# up (rex/scrollback.lua), as ctrl+u did before fish was handed the key.
function __rex_scrollback
    command rex do scrollback start=half_page_up >/dev/null 2>&1
    commandline -f repaint
end

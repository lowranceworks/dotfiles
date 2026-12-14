# K / ctrl+u in fish's vi normal mode, under Rex: enter copy mode and move
# ($argv[1]: up, half_page_up). i or a there returns to insert mode.
function __rex_copy_move
    command rex do copy_mode_enter_move to=$argv[1] >/dev/null 2>&1
    commandline -f repaint
end

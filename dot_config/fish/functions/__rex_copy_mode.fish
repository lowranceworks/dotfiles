# Esc in fish's vi normal mode: enter Rex's copy mode (rex/copymode.lua). The
# first Esc leaves insert mode as usual; this is the second. Bound in
# fish_user_key_bindings, only under Rex.
function __rex_copy_mode
    command rex do copy_mode_enter >/dev/null 2>&1
    commandline -f repaint
end

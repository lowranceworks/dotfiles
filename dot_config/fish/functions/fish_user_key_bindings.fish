function fish_user_key_bindings
    # Prevent ctrl+d from exiting the shell (EOF).
    # Instead, make it delete the character under the cursor.
    # This avoids accidentally closing tmux panes.
    bind \cd delete-char
    bind -M insert \cd delete-char

    # Ghostty's cmd+backspace sends ctrl-alt-u (tmux turns it into ctrl-u,
    # which fish already binds); this covers fish running outside tmux.
    bind ctrl-alt-u backward-kill-line
    bind -M insert ctrl-alt-u backward-kill-line

    # Keep command history off j/k; k opens scrollback from the first line.
    bind -M default j down-line
    bind -M default k __tmux_vi_up

    # Under Rex, a second Esc (normal mode) enters Rex's copy mode. A fish in
    # nvim's :terminal inherits Rex's env, but Esc there belongs to nvim.
    if set -q REX_BLOCK; and not set -q TMUX; and not set -q NVIM
        bind -M default escape __rex_copy_mode
        # K and ctrl+u in normal mode enter copy mode and go up a line or half a
        # page (k does too, on the first line: __tmux_vi_up). In insert mode ctrl+u keeps opening the Neovim scrollback; Rex
        # passes ctrl+u to fish (rex/scrollback.lua) so fish can tell the modes apart.
        bind -M default K '__rex_copy_move up'
        bind -M default ctrl-u '__rex_copy_move half_page_up'
        bind -M insert ctrl-u __rex_scrollback
    end

    # Paste from the same clipboard used by tmux and Neovim.
    bind P fish_clipboard_paste
    bind p 'set -g fish_cursor_end_mode exclusive' forward-char 'set -g fish_cursor_end_mode inclusive' fish_clipboard_paste
end

function __tmux_vi_up
    if set -q TMUX TMUX_PANE; and test (commandline --line) -eq 1
        command tmux copy-mode -t $TMUX_PANE
        command tmux send-keys -t $TMUX_PANE -X cursor-up
    else if set -q REX_BLOCK; and not set -q TMUX; and not set -q NVIM; and test (commandline --line) -eq 1
        # Under Rex the same: k on the first line goes up through Rex's copy mode.
        __rex_copy_move up
    else
        commandline -f up-line
    end
end

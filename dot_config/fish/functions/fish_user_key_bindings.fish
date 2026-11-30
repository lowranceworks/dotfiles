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

    # Keep j/k on the command line; never search shell history.
    bind -M default j down-line
    bind -M default k up-line

    # Paste from the same clipboard used by tmux and Neovim.
    bind P fish_clipboard_paste
    bind p 'set -g fish_cursor_end_mode exclusive' forward-char 'set -g fish_cursor_end_mode inclusive' fish_clipboard_paste
end

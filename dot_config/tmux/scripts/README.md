# scripts

## sesh-list.sh

- Feeds the sesh picker (`sesh-picker.sh`)
- Prints `<target>\t<display>`: fzf shows and matches the display (`~/Projects/` trimmed) and passes the real target to `sesh connect`
- `--find` lists directories via `fd` instead of sesh
- `--worktrees` lists only git worktree rows, running or not (picker `ctrl-w`)
- `--repos` lists only repo checkouts (not worktrees), each with its branch, one row per checkout (picker `ctrl-r`)

## sesh-picker.sh

- The fzf sesh picker, shared by tmux (`prefix + /`, a `display-popup` in `tmux.sesh.conf`) and Rex (`ctrl+a /`, via `rex/scripts/sesh-picker.sh`)
- Opens on the full list; `ctrl-s` open sessions (Rex's under Rex, tmux's under tmux), `ctrl-w` worktrees, `ctrl-r` repos, `ctrl-x` zoxide, `ctrl-f` find. Pressing a view's key again goes back to the full list
- `ctrl-d` kills the highlighted session (`tmux kill-session` under tmux, `sesh kill` under Rex)

## workmux-menu.sh

- Bound to `prefix + w` via `tmux.workmux.conf`
- Opens a tmux menu with workmux actions: dashboard, sidebar, list, add, open, merge, remove

## ide.sh

- Determines if you're already in tmux
- Gets the current session name if none is provided
- Finds the highest window index already in use
- Creates new windows with index numbers that don't conflict with existing ones
- Optionally switches to the first new window it created

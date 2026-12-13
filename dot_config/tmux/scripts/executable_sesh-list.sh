#!/usr/bin/env bash
# Rows for the prefix+/ sesh picker (tmux.sesh.conf, and Rex's ctrl+a / via
# ~/.config/rex/scripts/sesh-picker.sh), one per line:
#
#   <target>\t<display>
#
# fzf shows and matches only <display> (--with-nth 2) and returns <target>
# (--accept-nth 1), so a shortened label never reaches `sesh connect`.
# <display> drops the ~/projects/ prefix: the part after it is what you
# type and need to see. <target> is the bare session name (no icon), which
# `sesh connect`, `sesh preview`, and `tmux kill-session` all accept.
#
#   sesh-list.sh [sesh list flags]   sesh sessions (icons, duplicates hidden)
#   sesh-list.sh --find              directories two levels under ~ (fd)
#
# With no flags, git worktrees (<repo>__worktrees/<name> under ~/Projects)
# are listed after the running sessions, as "<parent>/<repo> <glyph> <name>",
# unless a running session already sits in one. Their target is the path,
# so `sesh connect` opens a session there named like the rows above. Under
# tmux, resurrect kept such sessions running; Rex starts without them.
set -euo pipefail

# Worktree sessions are named "<repo> <glyph> <branch>" (git_namer_use_worktree_root
# in sesh.toml). The display prefixes the repo's parent directory, taken from
# the session path (<parent>/<repo>__worktrees/<wt>), so it reads
# "<parent>/<repo> <glyph> <branch>" like plain repo rows; the target keeps the
# real session name. The branch glyph + branch are painted Catppuccin Mocha
# Mauve so they stand out from plain repo sessions. Glyphs as UTF-8 bytes so
# the script stays ASCII: nf-md-source_branch (U+F062C) and, for worktree rows
# that aren't sessions yet, nf-dev-git_branch (U+E725).
branch_glyph=$(printf '\363\260\230\254')
worktree_icon=$(printf '\033[33m\356\234\245\033[39m')
mauve=$'\e[38;2;203;166;247m'
reset=$'\e[39m'
worktree_root="$HOME/Projects"

# "<path>\t<parent>/<repo>\t<name>" for every worktree checkout.
worktrees() {
  [[ -d "$worktree_root" ]] || return 0
  fd -H -t d -d 4 '__worktrees$' "$worktree_root" 2>/dev/null |
    while IFS= read -r dir; do
      dir=${dir%/}
      repo=${dir##*/}; repo=${repo%__worktrees}
      parent=${dir%/*}; parent=${parent##*/}
      for wt in "$dir"/*/; do
        [[ -e "$wt/.git" ]] || continue
        wt=${wt%/}
        printf '%s\t%s/%s\t%s\n' "$wt" "$parent" "$repo" "${wt##*/}"
      done
    done | sort -t $'\t' -k2,2 -k3,3
}

wt_file=$(mktemp)
trap 'rm -f "$wt_file"' EXIT
# Before the pipeline below: awk reads the file as it starts.
if [[ $# -eq 0 ]]; then
  worktrees > "$wt_file"
fi

if [[ "${1:-}" == "--find" ]]; then
  fd -H -d 2 -t d -E .Trash . "$HOME" |
    awk -v home="$HOME" -v OFS='\t' '{ d = $0; sub("^" home, "~", d); print "find", $0, d, "" }'
else
  sesh list --icons --hide-duplicates --format $'{source}\t{session}\t{name}\t{path}' "$@"
fi | awk -F'\t' -v OFS='\t' -v glyph="$branch_glyph" -v on="$mauve" -v off="$reset" \
  -v icon="$worktree_icon" -v wtfile="$wt_file" '
  BEGIN {
    while ((getline line < wtfile) > 0) {
      split(line, f, "\t"); n++
      wpath[n] = f[1]; wdisp[n] = icon " " f[2] " " on glyph " " f[3] off
    }
  }
  # Worktree rows go right after the running sessions.
  function worktree_rows(   k) {
    if (done) return
    done = 1
    for (k = 1; k <= n; k++) if (!(wpath[k] in running)) print wpath[k], wdisp[k]
  }
  {
    src = $1; target = $2; disp = $3; path = $4
    if (src == "tmux") { p = path; sub(/\/+$/, "", p); running[p] = 1 }
    else worktree_rows()
    sub(/~\/projects\//, "", disp)
    i = index(disp, " " glyph " ")
    if (i && path != "") {
      d = path; sub(/\/+$/, "", d); sub(/\/[^\/]*$/, "", d)  # dir holding the worktree
      if (d ~ /__worktrees$/) sub(/__worktrees$/, "", d)     # <repo>__worktrees -> <repo>
      else if (d ~ /\/\.[^\/]*$/) sub(/\/[^\/]*$/, "", d)    # <repo>/.worktrees -> <repo>
      sub(/\/[^\/]*$/, "", d)                              # <repo> -> its parent
      m = split(d, a, "/"); s = index(disp, target)
      if (m && a[m] != "" && s) disp = substr(disp, 1, s - 1) a[m] "/" substr(disp, s)
      i = index(disp, " " glyph " ")
    }
    if (i) disp = substr(disp, 1, i) on substr(disp, i + 1) off
    print target, disp
  }
  END { worktree_rows() }'

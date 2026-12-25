#!/usr/bin/env bash
# Rows for the prefix+/ sesh picker (tmux.sesh.conf, and Rex's ctrl+a / via
# ~/.config/rex/scripts/sesh-picker.sh), one per line:
#
#   <target>\t<display>
#
# fzf shows and matches only <display> (--with-nth 2) and returns <target>
# (--accept-nth 1), so a shortened label never reaches `sesh connect`.
# <display> drops the ~/Projects/ prefix (either case): the part after it is what you
# type and need to see. <target> is the bare session name (no icon), which
# `sesh connect`, `sesh preview`, and `tmux kill-session` all accept.
#
#   sesh-list.sh [sesh list flags]   sesh sessions (icons, duplicates hidden)
#   sesh-list.sh --find              directories two levels under ~ (fd)
#   sesh-list.sh --worktrees         worktree rows only (running or not)
#   sesh-list.sh --repos             repo checkouts (not worktrees), each
#                                    with its branch, one row per checkout
#
# With no flags (or --worktrees), git worktrees (<repo>__worktrees/<name> under ~/Projects)
# are listed after the running sessions, as "<parent>/<repo> <glyph> <name>",
# unless a running session already sits in one. Their target is the path,
# so `sesh connect` opens a session there named like the rows above. Under
# tmux, resurrect kept such sessions running; Rex starts without them.
set -euo pipefail

# Worktree sessions are named "<repo> <glyph> <branch>" (git_namer_use_worktree_root
# in sesh.toml). The display prefixes the repo's parent directory, taken from
# the session path (<parent>/<repo>__worktrees/<wt>), so it reads
# "<parent>/<repo> <glyph> <branch>" like plain repo rows; the target keeps the
# real session name. The glyph + worktree name are painted Catppuccin Mocha
# Mauve (the starship worktree icon's purple); a plain checkout's branch icon +
# name are Green, so the two kinds of row never share a color. sesh's glyph,
# nf-md-source_branch (U+F062C), is shown as nf-md-pine_tree (U+F0405), the
# worktree icon in the starship prompt (custom.git_kind). Worktree rows that
# aren't sessions yet lead with nf-fa-folder_o (U+F114). Glyphs as UTF-8
# bytes so the script stays ASCII.
branch_glyph=$(printf '\363\260\230\254')
tree_glyph=$(printf '\363\260\220\205')
worktree_icon=$(printf '\033[33m\357\204\224\033[39m')  # nf-fa-folder_o (U+F114), sesh's own folder icon
branch_icon=$(printf '\356\234\245')  # nf-dev-git_branch (U+E725), starship's branch icon
mauve=$'\e[38;2;203;166;247m'  # Catppuccin Mocha Mauve #cba6f7: worktrees
green=$'\e[38;2;166;227;161m'  # Catppuccin Mocha Green #a6e3a1: branches
reset=$'\e[39m'
worktree_root="$HOME/Projects"
# The row for this directory, running or not, leads every list it appears in.
# fzf runs with --no-sort, so it also stays first among matches as you type.
pinned_dir="$HOME/workmux"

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

# --worktrees is the default list filtered to worktree rows: those carrying
# the branch glyph, plus running sessions sitting in a worktree checkout
# (Rex names those by path, e.g. dotfiles__worktrees/<name>, with no glyph).
only_worktrees=0
if [[ "${1:-}" == "--worktrees" ]]; then
  only_worktrees=1
  shift
fi

# --repos keeps only rows that get a branch label: plain checkouts (not
# linked worktrees, whose .git is a file), each checkout once, running session
# first since sesh lists those before zoxide.
only_repos=0
if [[ "${1:-}" == "--repos" ]]; then
  only_repos=1
  shift
fi

wt_file=$(mktemp)
trap 'rm -f "$wt_file"' EXIT
# Before the pipeline below: awk reads the file as it starts.
if [[ $# -eq 0 && $only_repos -eq 0 ]]; then
  worktrees > "$wt_file"
fi

if [[ "${1:-}" == "--find" ]]; then
  fd -H -d 2 -t d -E .Trash . "$HOME" |
    awk -v home="$HOME" -v OFS='\t' '{ d = $0; sub("^" home, "~", d); print "find", $0, d, "" }'
else
  sesh list --icons --hide-duplicates --format $'{source}\t{session}\t{name}\t{path}' "$@"
fi | awk -F'\t' -v OFS='\t' -v glyph="$branch_glyph" -v tree="$tree_glyph" -v on="$mauve" -v bon="$green" -v off="$reset" \
  -v bicon="$branch_icon" -v home="$HOME" -v icon="$worktree_icon" -v wtfile="$wt_file" -v only_wt="$only_worktrees" -v only_repo="$only_repos" -v pin="$pinned_dir" '
  BEGIN {
    while ((getline line < wtfile) > 0) {
      split(line, f, "\t"); n++
      wpath[n] = f[1]; is_wt[f[1]] = 1; wdisp[n] = icon " " f[2] " " on tree " " f[3] off
    }
    pin = tolower(pin)
  }
  # Rows are held until the end so the pinned directory can go first.
  function emit(row, key) {
    if (key == pin && pinned == "") pinned = row
    else out[++nout] = row
  }
  # The branch a plain checkout is on, read from .git/HEAD (no git per row:
  # the list has hundreds). In a linked worktree .git is a file, so it has none.
  function branch_of(p,   f, l) {
    if (p ~ /^~\//) p = home substr(p, 2)
    f = p "/.git/HEAD"
    if ((getline l < f) > 0) {
      close(f)
      if (sub(/^ref: refs\/heads\//, "", l)) return l
      return substr(l, 1, 7)  # detached HEAD: short hash
    }
    close(f)
    return ""
  }
  # Worktree rows go right after the running sessions.
  function worktree_rows(   k) {
    if (done) return
    done = 1
    for (k = 1; k <= n; k++) if (!(wpath[k] in running)) emit(wpath[k] OFS wdisp[k], tolower(wpath[k]))
  }
  {
    src = $1; target = $2; disp = $3; path = $4; key = ""
    p = path; sub(/\/+$/, "", p)
    if (src == "tmux") running[p] = 1
    else worktree_rows()
    sub(/~\/[Pp]rojects\//, "", disp)  # zoxide has both ~/projects and ~/Projects
    i = index(disp, " " glyph " ")
    if (i && path != "") {
      d = path; sub(/\/+$/, "", d); sub(/\/[^\/]*$/, "", d)  # dir holding the worktree
      if (d ~ /__worktrees$/) sub(/__worktrees$/, "", d)     # <repo>__worktrees -> <repo>
      else if (d ~ /\/\.[^\/]*$/) sub(/\/[^\/]*$/, "", d)    # <repo>/.worktrees -> <repo>
      sub(/\/[^\/]*$/, "", d)                              # <repo> -> its parent
      m = split(d, a, "/"); s = index(disp, target)
      # Names that already carry the parent (<parent>/<repo> <glyph> ...) keep it once.
      if (m && a[m] != "" && s && substr(disp, s, i - s) !~ /\//) disp = substr(disp, 1, s - 1) a[m] "/" substr(disp, s)
      i = index(disp, " " glyph " ")
    } else if (src == "tmux" && p ~ /^\// && target !~ /\//) {
      # A running session named after its directory alone ("dotfiles")
      # shows the parent too, like every other row.
      n2 = split(p, a, "/"); s = index(disp, target)
      if (n2 > 2 && a[n2] == target && a[n2 - 1] != "" && s) disp = substr(disp, 1, s - 1) a[n2 - 1] "/" substr(disp, s)
    }
    # Glyph-less zoxide rows for a checkout would repeat its worktree row.
    if (only_wt && !i && !(src == "tmux" && p in is_wt)) next
    b = (!i && path != "") ? branch_of(path) : ""
    if (only_repo && b == "") next
    # One row per directory. macOS paths are case-insensitive, and zoxide keeps
    # ~/projects and ~/Projects apart, which sesh --hide-duplicates compares
    # exactly. The first row wins: running sessions come before zoxide.
    if (p != "") {
      key = p; if (key ~ /^~\//) key = home substr(key, 2); key = tolower(key)
      if (key in seen) next
      seen[key] = 1
    }
    if (i) disp = substr(disp, 1, i) on tree substr(disp, i + 1 + length(glyph)) off
    else if (b != "") disp = disp " " bon bicon " " b off
    emit(target OFS disp, key)
  }
  END {
    worktree_rows()
    if (pinned != "") print pinned
    for (r = 1; r <= nout; r++) print out[r]
  }'

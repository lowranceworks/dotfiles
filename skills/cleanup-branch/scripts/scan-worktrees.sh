#!/usr/bin/env bash
# List every linked git worktree under a root (default ~/Projects) with a
# verdict on whether it is safe to clean up. One TSV row per worktree:
#
#   repo  main  default  path  branch  head  pr  verdict  dirty
#
# repo     main checkout relative to the root (e.g. lowranceworks/dotfiles)
# main     absolute path of the main checkout (first `git worktree list` entry)
# default  the repo's default branch
# branch   checked-out branch, or "(detached)"
# head     full commit the worktree is on
# pr       "#N" of the PR the verdict is based on, or "-"
# verdict  merged       PR merged and the worktree has nothing newer than its head
#          after-merge  PR merged, but the worktree has commits past its head
#          open         PR open
#          closed       PR closed without merging
#          in-default   no PR; HEAD is already in origin/<default>. A branch that
#                       was never committed to looks the same, so check by hand
#          no-pr        no PR, and HEAD isn't in origin/<default>
#          prunable     the worktree directory is gone
#          current      the worktree this scan runs in
#          default      the worktree has the default branch checked out; never
#                       remove it, since cleanup would delete that branch
# dirty    yes if `git status --porcelain` shows anything
#
# Only `merged` rows that aren't dirty are safe to sweep without asking.
# Usage: scan-worktrees.sh [root]
set -euo pipefail

root=${1:-$HOME/Projects}
root=${root%/}
here=$(git rev-parse --show-toplevel 2>/dev/null || true)

scan_repo() {
  local main=$1 root=$2 here=$3
  # Main checkout first, then linked ones; skip repos with no linked worktrees.
  [[ $(git -C "$main" worktree list --porcelain | grep -c '^worktree ') -gt 1 ]] || return 0

  git -C "$main" fetch --prune --quiet origin 2>/dev/null || true
  local default
  default=$(git -C "$main" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || true)
  default=${default#origin/}
  if [[ -z $default ]]; then
    default=$(cd "$main" && gh repo view --json defaultBranchRef --jq .defaultBranchRef.name 2>/dev/null || echo main)
  fi
  # Every PR once per repo; newest first so a reused branch name (dev) matches its latest PR.
  local prs
  prs=$(cd "$main" && gh pr list --state all --limit 1000 \
    --json number,state,headRefName,headRefOid 2>/dev/null || echo '[]')

  git -C "$main" worktree list --porcelain | awk -v RS= -v OFS='\t' 'NR > 1 {
    path = ""; head = ""; branch = "(detached)"; prunable = 0
    n = split($0, l, "\n")
    for (i = 1; i <= n; i++) {
      if (l[i] ~ /^worktree /) path = substr(l[i], 10)
      else if (l[i] ~ /^HEAD /) head = substr(l[i], 6)
      else if (l[i] ~ /^branch /) { branch = substr(l[i], 8); sub(/^refs\/heads\//, "", branch) }
      else if (l[i] ~ /^prunable/) prunable = 1
    }
    print path, head, branch, prunable
  }' | while IFS=$'\t' read -r path head branch prunable; do
    local name=${path##*/} pr=- verdict dirty=no match
    if [[ $prunable == 1 || ! -d $path ]]; then
      verdict=prunable
    elif [[ $path == "$here" ]]; then
      verdict=current
    elif [[ $branch == "$default" ]]; then
      verdict=default
    else
      [[ -n $(git -C "$path" status --porcelain 2>/dev/null) ]] && dirty=yes
      # A branch matches its PR by name; a detached worktree by its directory
      # name (the workmux handle) or by HEAD being the PR head.
      local want=$branch
      [[ $branch == "(detached)" ]] && want=$name
      match=$(jq -r --arg b "$want" --arg h "$head" \
        '[.[] | select(.headRefName == $b or .headRefOid == $h)] | sort_by(-.number) | .[0] // empty
         | "\(.number)\t\(.state)\t\(.headRefOid)"' <<<"$prs")
      if [[ -n $match ]]; then
        local num state oid
        IFS=$'\t' read -r num state oid <<<"$match"
        pr="#$num"
        case $state in
          MERGED)
            if [[ $head == "$oid" ]] || git -C "$main" merge-base --is-ancestor "$head" "$oid" 2>/dev/null; then
              verdict=merged
            else
              verdict=after-merge
            fi ;;
          OPEN) verdict=open ;;
          *) verdict=closed ;;
        esac
      elif git -C "$main" merge-base --is-ancestor "$head" "origin/$default" 2>/dev/null; then
        verdict=in-default
      else
        verdict=no-pr
      fi
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
      "${main#"$root"/}" "$main" "$default" "$path" "$branch" "$head" "$pr" "$verdict" "$dirty"
  done
}
export -f scan_repo

printf 'repo\tmain\tdefault\tpath\tbranch\thead\tpr\tverdict\tdirty\n'
# Main checkouts hold a .git directory; linked worktrees only a .git file.
fd -H -t d -d 4 --prune '^\.git$' "$root" 2>/dev/null |
  sed 's#/\.git/*$##' |
  xargs -P 8 -I{} bash -c 'scan_repo "$1" "$2" "$3"' _ {} "$root" "$here" |
  sort

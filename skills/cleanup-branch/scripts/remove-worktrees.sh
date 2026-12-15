#!/usr/bin/env bash
# Remove the worktrees in scan-worktrees.sh rows read on stdin (its header line
# is skipped), with their agents, local branches and remote branches, then
# tidy each repo touched. Prints one TSV row per input row:
#
#   repo  branch  path  result  detail
#
# result is cleaned or skipped. Then, after a "== tidy" line, one line per
# repo touched, and the empty __worktrees directories removed.
#
# Without --force, a row is skipped if it has uncommitted changes, and an
# unmerged branch (any verdict but merged or prunable) is only deleted if
# `git branch -d` agrees. --force is for rows whose loss the user confirmed:
# it discards uncommitted changes and deletes branches with -D.
#
# Usage: remove-worktrees.sh [--force] < rows
# CLEANUP_ROOT (default ~/Projects) bounds the empty-directory sweep.
set -uo pipefail

force=0
[[ ${1:-} == --force ]] && force=1
root=${CLEANUP_ROOT:-$HOME/Projects}
root=${root%/}

# Every Rex block's session, id, foreground program and directory, built once.
blocks=$(mktemp)
trap 'rm -f "$blocks"' EXIT
if command -v rex >/dev/null; then
  rex ls --json 2>/dev/null | jq -r '.sessions[] | [.session_id, .label] | @tsv' |
    while IFS=$'\t' read -r s label; do
      for b in $(rex block ls -s "$s" -q --short=false 2>/dev/null); do
        rex block call -s "$s" -b "$b" process 2>/dev/null |
          jq -r --arg s "$s" --arg b "$b" --arg l "$label" \
            '[$s, $b, $l, .foreground.argv0 // "", .foreground.cwd // ""] | @tsv'
      done
    done > "$blocks"
fi

# Blocks whose foreground directory is $1 or under it, never this one.
blocks_in() {
  awk -F'\t' -v p="$1" -v me="${REX_BLOCK:-}" \
    '$2 != me && ($5 == p || index($5, p "/") == 1)' "$blocks"
}

# Quit pi in each block under $1. Returns 1 if one is still running (mid-turn).
quit_agents() {
  local s b busy=0
  while IFS=$'\t' read -r s b _ prog _; do
    [[ $prog == pi ]] || continue
    rex send-key -s "$s" -b "$b" ctrl+c >/dev/null 2>&1  # clear staged input
    rex send-key -s "$s" -b "$b" ctrl+d >/dev/null 2>&1  # pi exits on an empty input
  done < <(blocks_in "$1")
  sleep 2
  while IFS=$'\t' read -r s b _ prog _; do
    [[ $prog == pi ]] || continue
    [[ $(rex block call -s "$s" -b "$b" process 2>/dev/null | jq -r '.foreground.argv0') == pi ]] && busy=1
  done < <(blocks_in "$1")
  return $busy
}

touched=$(mktemp)
trap 'rm -f "$blocks" "$touched"' EXIT

# read collapses consecutive tabs, so fill empty fields first.
while IFS=$'\t' read -r repo main default path branch head pr verdict dirty; do
  [[ $repo == repo ]] && continue
  say() { printf '%s\t%s\t%s\t%s\t%s\n' "$repo" "$branch" "$path" "$1" "${2:-}"; }
  case $verdict in current | default) say skipped "verdict $verdict is never removed"; continue ;; esac
  printf '%s\t%s\n' "$main" "$default" >> "$touched"

  if [[ -d $path ]]; then
    # Step 3: uncommitted changes, checked again right before removal.
    if [[ $force == 0 && -n $(git -C "$path" status --porcelain 2>/dev/null) ]]; then
      say skipped dirty; continue
    fi
    # Step 4: agents working in the worktree.
    if ! quit_agents "$path"; then
      say skipped "agent busy"; continue
    fi
    left=$(blocks_in "$path" | awk -F'\t' '$4 != "pi" { print $3 }' | sort -u | paste -sd, -)

    # Step 5: the worktree. workmux names a worktree by its directory, and
    # closes its Rex session too; anything it doesn't manage goes to git, which
    # refuses a dirty worktree without --force. --keep-branch: workmux would
    # delete the branch whether or not it is merged; the rules below decide.
    removed=0
    if [[ $path == "$main"__worktrees/* ]] &&
      (cd "$main" && workmux rm -f --keep-branch "${path##*/}" >/dev/null 2>&1 </dev/null); then
      removed=1
    fi
    if [[ $removed == 0 && -d $path ]]; then
      args=(worktree remove)
      [[ $force == 1 ]] && args+=(--force)
      if ! out=$(git -C "$main" "${args[@]}" "$path" 2>&1); then
        say skipped "worktree remove failed: ${out//$'\n'/ }"; continue
      fi
    fi
  else
    left=""
  fi
  git -C "$main" worktree prune
  if git -C "$main" worktree list --porcelain | grep -qxF "worktree $path"; then
    say skipped "worktree still registered"; continue
  fi

  # The local branch. A merged row's PR is merged and its worktree held nothing
  # newer, so -D is safe when -d refuses (squash merges).
  if [[ $branch == "(detached)" ]]; then
    lnote="detached, no branch"
  elif ! git -C "$main" show-ref --verify --quiet "refs/heads/$branch"; then
    lnote="local branch deleted"
  elif git -C "$main" branch -d "$branch" >/dev/null 2>&1; then
    lnote="local branch deleted"
  elif [[ $force == 1 || $verdict == merged || $verdict == prunable ]] &&
    git -C "$main" branch -D "$branch" >/dev/null 2>&1; then
    lnote="local branch deleted (-D)"
  else
    lnote="local branch KEPT: not merged"
  fi

  # Step 6: the remote branch, only while it points at what was removed.
  rnote=""
  if [[ $branch != "(detached)" && $lnote == "local branch deleted"* ]]; then
    remote=$(git -C "$main" ls-remote --heads origin "refs/heads/$branch" 2>/dev/null | cut -f1)
    if [[ -z $remote ]]; then
      rnote="remote already gone"
    elif [[ $remote == "$head" ]] || git -C "$main" merge-base --is-ancestor "$remote" "$head" 2>/dev/null; then
      if git -C "$main" push --quiet origin --delete "$branch" 2>/dev/null; then
        rnote="remote deleted"
      else
        rnote="remote delete FAILED"
      fi
    else
      rnote="remote has newer commits, kept"
    fi
  fi
  detail="$lnote${rnote:+; $rnote}"
  [[ -n $left ]] && detail+="; Rex blocks left in removed dir: $left"
  say cleaned "$detail"
done < <(awk -F'\t' -v OFS='\t' '{ for (i = 1; i <= NF; i++) if ($i == "") $i = "-"; print }')

# Step 7: tidy each repo touched.
echo "== tidy"
sort -u "$touched" | while IFS=$'\t' read -r main default; do
  git -C "$main" worktree prune
  name=${main#"$root"/}
  cur=$(git -C "$main" rev-parse --abbrev-ref HEAD 2>/dev/null)
  if [[ $cur != "$default" ]]; then
    echo "$name: on $cur, not $default; not pulled"
  elif [[ -n $(git -C "$main" status --porcelain) ]]; then
    echo "$name: uncommitted changes; not pulled"
  else
    from=()
    git -C "$main" remote | grep -qx upstream && from=(upstream "$default")
    if out=$(git -C "$main" pull --ff-only --quiet "${from[@]}" 2>&1); then
      echo "$name: pulled $default"
    else
      echo "$name: pull FAILED: ${out//$'\n'/ }"
    fi
  fi
  # Directories under __worktrees that git doesn't know: report, never delete.
  if [[ -d "$main"__worktrees ]]; then
    for d in "$main"__worktrees/*/; do
      [[ -d $d ]] || continue
      d=${d%/}
      git -C "$main" worktree list --porcelain | grep -qxF "worktree $d" ||
        echo "$name: stray directory, not a worktree: $d"
    done
  fi
done
find "$root" -mindepth 2 -maxdepth 3 -type d -name '*__worktrees' -empty -print -exec rmdir {} + |
  sed 's/^/removed empty: /'

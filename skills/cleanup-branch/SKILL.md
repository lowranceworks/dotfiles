---
name: cleanup-branch
description: Clean up merged git worktrees across every repo under ~/Projects — each worktree, its Rex session, its local branch, and its remote ref. Use when the user wants to clean up after a PR is merged, mentions "delete worktree" or "delete branch", or wants to prune, purge, or clean up merged worktrees or branches, in one repo or all of them.
---

# Cleanup Branch

Find every linked git worktree under `~/Projects`, then remove the ones whose PRs are merged, along with each one's Rex session, local branch, and remote ref.

The scope is all of `~/Projects` unless the user names a repo or branch. In that case, filter the scan to it. Selecting several rows, or `all`, is a **sweep**. A sweep never forces anything: a row that hits a problem is skipped and reported, and the sweep moves on.

## Workflow

### 1. Scan

Run the bundled scan from the current directory. It needs to know which worktree it runs in, so it can exclude that one:

```sh
<skill-dir>/scripts/scan-worktrees.sh            # all of ~/Projects
<skill-dir>/scripts/scan-worktrees.sh <root>     # another root
```

It fetches each repo with linked worktrees and checks every worktree against that repo's PRs. It prints one TSV row per worktree: `repo main default path branch head pr verdict dirty`. The header comment in the script defines each verdict. In short:

| Verdict | Meaning | Selectable |
| --- | --- | --- |
| `merged` | PR merged, and the worktree has nothing newer than the PR head | yes; `all` picks these unless dirty |
| `prunable` | the worktree directory is already gone | yes; `all` picks these |
| `in-default` | no PR, and HEAD is already in the default branch (also true of a branch never committed to) | only by name |
| `after-merge`, `open`, `closed`, `no-pr` | holds work that isn't merged | only by name, after the user confirms that work will be lost |
| `current`, `default` | the worktree running this skill, or one with the default branch checked out | never |

Show a table grouped by repo, with `merged` rows first. Number every selectable row, list `current` and `default` rows unnumbered, shorten `head` to 7 characters, and show paths relative to `~/Projects`:

| #   | Repo                 | Branch     | PR  | Verdict | Dirty | Worktree                        |
| --- | -------------------- | ---------- | --- | ------- | ----- | ------------------------------- |
| 1   | campaignhelm/gcp-tf  | add-x      | #10 | merged  |       | campaignhelm/gcp-tf__worktrees/add-x |

Ask: "Which should be cleaned up? (row numbers, or `all` for every merged row that isn't dirty)"

A branch with no worktree isn't in the scan. If the user names one, check its PR with `gh pr list --head <branch> --state all` in that repo, then run steps 5–6 for the branch alone.

### 2. Confirm once

Show the rows to be removed (repo, branch, PR, worktree path), then the rows already left out and why. Ask once: "Remove these N worktrees and their branches? (y/N)". Abort if the user declines.

Every command from here on runs against the row's **main checkout** (the `main` column: the first `git worktree list` entry, which holds the `.git` directory). It may be on any branch. Use `git -C <main>`, or `cd <main>` for `workmux` and `gh`.

### 3. Re-check for uncommitted changes

Time has passed since the scan, so run `git -C <path> status --porcelain` again just before removing each worktree. If anything shows up, skip the row and report it as dirty. For a single branch the user named, warn:

> "Uncommitted changes detected in this worktree. Stash or commit them, or use `workmux rm -f` to discard."

Then continue only if the user explicitly chooses `--force`.

### 4. Quit agents in the worktrees

Build a map of every Rex block's foreground program and directory, once per sweep:

```sh
rex ls --json | jq -r '.sessions[].session_id' | while read -r s; do
  for b in $(rex block ls -s "$s" -q --short=false); do
    rex block call -s "$s" -b "$b" process |
      jq -r --arg s "$s" --arg b "$b" '[$s, $b, .foreground.argv0, .foreground.cwd] | @tsv'
  done
done
```

Match blocks to worktrees by directory (the cwd equals the worktree path or sits under it), not by session label: handles like `dev` repeat across repos. Never touch `$REX_BLOCK`. For each `pi` block in a selected worktree:

```sh
rex send-key -s "$session" -b "$block" ctrl+c   # clear any staged input first
rex send-key -s "$session" -b "$block" ctrl+d   # pi exits on Ctrl-D when the input is empty
```

Quitting first avoids killing a live process during the session teardown. pi exits on Ctrl-D when its input is empty and hands the pane back to its shell. If the input held text, Ctrl-D edits instead, which is why Ctrl-C comes first. A mid-turn agent won't exit promptly: re-check the block's foreground after a moment. If it is still `pi`, skip that row and report it as busy.

### 5. Remove the worktree and local branch

- **Under `<repo>__worktrees/`** (made by workmux): run `workmux rm <handle>` from the main checkout. That closes the Rex session, removes the worktree, and deletes the local branch. Find the handle by matching the row's path in `workmux list`. Don't derive it from the branch name: they can differ.
- **Anywhere else** (`.claude/worktrees/`, `.worktrees/`), or **detached**: `git -C <main> worktree remove <path>`. workmux doesn't manage these, so report any Rex session still rooted there.
- **`prunable`**: `git -C <main> worktree prune`.

Then delete the local branch if it still exists (skip detached rows):

```sh
git -C <main> show-ref --verify --quiet refs/heads/<branch> && git -C <main> branch -d <branch>
```

If `-d` refuses (squash merges do this), a `merged` row may use `git branch -D`: its PR is merged and the worktree held nothing newer. For any other verdict, ask first.

### 6. Delete the remote branch

Delete it only if it still points at what was merged. A reused name like `dev` may have moved on remotely:

```sh
remote=$(git -C <main> ls-remote --heads origin "refs/heads/<branch>" | cut -f1)
```

- Empty: GitHub already deleted it. Nothing to do.
- Equal to the row's `head`, or an ancestor of it (`git -C <main> merge-base --is-ancestor "$remote" <head>`): `git -C <main> push origin --delete <branch>`.
- Anything else: leave it, and report "remote has newer commits".

### 7. Tidy up

For each repo touched:

- Run `git -C <main> worktree prune`.
- If the main checkout is on the default branch and clean, update it: `git -C <main> pull --ff-only`. Pull from `upstream <default>` if that remote exists.

Then remove `__worktrees` directories left empty (rmdir only removes empty ones):

```sh
find ~/Projects -mindepth 2 -maxdepth 3 -type d -name '*__worktrees' -empty -exec rmdir {} +
```

### 8. Report

Group by repo, then give two lists: the rows cleaned, and the rows skipped with the reason for each (dirty, busy agent, remote has newer commits, or a failed command). Mention any Rex sessions left rooted in a removed directory.

## Completion criterion

Every cleaned row's worktree is gone from `git worktree list`, its local branch is gone, and its remote branch is gone unless it had moved on. No `pi` process was killed by the teardown. Every selected row that wasn't cleaned is listed as skipped, with its reason.

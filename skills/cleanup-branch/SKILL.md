---
name: cleanup-branch
description: Clean up a branch and everything around it — its worktree, its Rex session, its remote ref, and its local branch — for one branch or every merged one at once. Use when the user wants to clean up after a PR is merged, mentions "delete worktree" or "delete branch", or wants to prune, purge, or clean up all merged worktrees or branches.
---

# Cleanup Branch

Remove a branch once its PR is merged: its worktree, its Rex session, the local branch, and the remote ref.

Selecting several rows, or `all`, is a **sweep**: steps 2–3 and 7–9 run once per branch, with a single confirmation in step 6. A sweep never forces anything. A branch that hits a problem is skipped and reported, and the sweep moves on to the next one.

## Workflow

### 1. Find the branch and its PR

Run `git rev-parse --show-toplevel` to get the current worktree path.
Run `git worktree list` to find all worktrees.

Find the default branch:

```sh
gh repo view --json defaultBranchRef --jq '.defaultBranchRef.name'
```

Identify the **main worktree** as the one whose branch matches the default branch.

If the current worktree IS the main worktree, enumerate all non-main worktrees and look up their associated PRs. For each non-main worktree, prefer running from within that worktree's directory when possible:

```sh
gh pr view --json number,state,mergedAt,title,headRefName
```

If the worktree path is outside the project root (not usable as a `cd` target), fall back to querying by branch name from the main worktree — include `--state all` to catch merged PRs:

```sh
gh pr list --head <branch> --state all --json number,state,mergedAt,title,headRefName
```

Present a table of results to the user:

| #   | PR  | Title         | State  | Worktree path     |
| --- | --- | ------------- | ------ | ----------------- |
| 1   | #42 | Fix login bug | MERGED | /path/to/worktree |
| 2   | #39 | Old branch    | MERGED | —                 |

Include all PRs found — merged, open, and those with no associated PR (show "—" for PR and title). Show "—" for worktree path when no worktree exists for that branch. Then ask: "Which branches should be cleaned up? (row or PR numbers, or `all` for every MERGED row)" Resolve each selection to a `headRefName` and a worktree path (or none), then continue from step 2.

`all` means MERGED rows only. Never select the main worktree. Never select the worktree this agent is running in (`git rev-parse --show-toplevel`): removing it kills the session doing the sweep. List it as skipped instead.

### 2. Check for uncommitted changes

For each selected worktree, run `git -C <path> status --porcelain`. If output is non-empty, warn:

> "Uncommitted changes detected in this worktree. Stash or commit them, or use `workmux rm -f` to discard."

For a single branch, abort unless the user explicitly chooses `--force`. In a sweep, skip that branch and report it as dirty.

### 3. Verify the merge

Run:

```sh
gh pr view --json number,state,mergedAt,title,headRefName
```

In a sweep, check each branch by name from the main worktree: `gh pr list --head <branch> --state all --json number,state,headRefName`.

- If `state` is not `"MERGED"`, abort: "PR #N is not merged (state: STATE). Aborting." In a sweep, skip that branch and report it instead.
- Record `headRefName` (branch) and `number` for later steps.

### 4. Switch to the main worktree

All remaining steps must run from the main worktree. Use the main worktree path as the `cd` parameter for every subsequent terminal call.

Verify you are in the right place:

```sh
git rev-parse --abbrev-ref HEAD
```

This should print the default branch name (e.g. `main`).

### 5. Pull the main worktree

From the main worktree path, check whether an `upstream` remote exists:

```sh
git remote | grep -q upstream && echo yes || echo no
```

If `upstream` exists, pull from it explicitly:

```sh
git pull upstream <default-branch>
```

Otherwise:

```sh
git pull
```

### 6. Confirm before deleting

Show the user exactly what will be removed:

- Branch: `<headRefName>`
- Worktree path: `<path>` (or "none")
- workmux session: the session for handle `<handle>` (or "none")

Ask: "Delete branch `<branch>`[and remove worktree at `<path>`]? (y/N)"

For a sweep, show one table with a row per branch (branch, PR, worktree path, session), followed by the branches already skipped and why. Ask once: "Remove these N branches and their worktrees? (y/N)"

Abort if the user declines.

### 7. Quit its agent gracefully

Quit the agent in the worktree's Rex session before the session and directory go away (the `workmux` skill has the CLI mechanics). Resolve the handle from `workmux list`, find the agent block, and send the quit keys:

```sh
session=$(rex ls --json | jq -r --arg h "<handle>" \
  '.sessions[] | select(.label | endswith(" " + $h) or . == $h) | .session_id')
block=$(for b in $(rex block ls -s "$session" -q --short=false); do
  rex block call -s "$session" -b "$b" process |
    jq -e '.foreground.argv0 == "pi"' >/dev/null && echo "$b" && break
done)
rex send-key -s "$session" -b "$block" ctrl+c   # clear any staged input first
rex send-key -s "$session" -b "$block" ctrl+d   # pi exits on Ctrl-D when the input is empty
```

Quitting first avoids killing a live process with the session teardown: pi exits on Ctrl-D (its `app.exit`, when the input is empty), which hands the pane back to its shell. If the input held text, Ctrl-D edits instead — hence the Ctrl-C first. If the agent is mid-turn it won't exit promptly; surface that to the user rather than tearing down around it, which kills the process. In a sweep, re-check the block's foreground after a moment. If it is still `pi`, skip that branch and report it as busy.

### 8. Remove the worktree and/or branch

**If a worktree exists** — use workmux, which closes the Rex session, removes the worktree, and deletes the local branch in one step:

```sh
workmux rm <handle>
```

The handle is the slugified branch name — confirm it in `workmux list` rather than deriving it by hand.

Fallbacks:

- **Dirty worktree:** `workmux rm -f <handle>` (force, skips confirmation)
- **Squash-merged / unmerged branch:** if workmux declines to delete the branch, offer `git branch -D <branch>` after the worktree is gone

**If no worktree exists** — just delete the local branch:

```sh
git branch -d <branch>
```

If `-d` fails (squash-merge), offer: `git branch -D <branch>`. In a sweep, step 3 already confirmed the PR is MERGED, so `git branch -D` is safe without asking again.

### 9. Delete remote branch

Runs for both paths — no-op if GitHub already deleted it:

```sh
git ls-remote --heads origin <branch> | grep -q . && git push origin --delete <branch> || true
```

### 10. Report what was done

Note the branch deleted, and the worktree and session removed (if applicable).

For a sweep, report two lists: the branches cleaned, and the branches skipped with the reason for each (dirty, not merged, agent busy, current worktree, or a failed command).

## Completion criterion

Every cleaned branch is gone locally and from `origin`, its worktree no longer appears in `git worktree list`, and no Rex session is rooted at its path. Every selected branch that wasn't cleaned is listed as skipped, with its reason.

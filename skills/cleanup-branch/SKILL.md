---
name: cleanup-branch
description: Clean up merged git worktrees across every repo under ~/Projects — each worktree, its Rex session and agent, its local branch, and its remote ref. Use when the user wants to clean up after a PR is merged, mentions "delete worktree" or "delete branch", or wants to prune, purge, or clean up merged worktrees or branches, in one repo or all of them.
---

# Cleanup Branch

Find every linked git worktree under `~/Projects`, then remove the ones whose PRs are merged, along with each one's agent, Rex session, local branch, and remote ref. Two bundled scripts do the work: `scripts/scan-worktrees.sh` decides what is safe, and `scripts/remove-worktrees.sh` removes it. Run both; don't redo their steps by hand.

The scope is all of `~/Projects` unless the user names a repo or branch. In that case, filter the scan rows to it.

## Workflow

### 1. Scan

Run the scan from the current directory. It needs to know which worktree it runs in, so it can exclude that one. Save its output to a file: the removal reads the same rows.

```sh
<skill-dir>/scripts/scan-worktrees.sh > "$TMPDIR/cleanup-scan.tsv"          # all of ~/Projects
<skill-dir>/scripts/scan-worktrees.sh <root> > "$TMPDIR/cleanup-scan.tsv"   # another root
```

It fetches each repo with linked worktrees and checks every worktree against that repo's PRs, in about 20 seconds for ~150 repos. It prints one TSV row per worktree: `repo main default path branch head pr verdict dirty`. The header comment in the script defines each verdict. In short:

| Verdict | Meaning | Selectable |
| --- | --- | --- |
| `merged` | PR merged, and the worktree has nothing newer than the PR head | yes; `all` picks these unless dirty |
| `prunable` | the worktree directory is already gone | yes; `all` picks these |
| `in-default` | no PR, and HEAD is already in the default branch (also true of a branch never committed to) | only by number |
| `after-merge`, `open`, `closed`, `no-pr` | holds work that isn't merged | only by number, after the user confirms that work will be lost |
| `current`, `default` | the worktree running this skill, or one with the default branch checked out (removing it would delete that branch) | never |

Number the selectable rows in this order: `merged`, `prunable`, `in-default`, `after-merge`, `closed`, `no-pr`, `open`, sorted by repo within each group. Save the numbering to a file, so the user's numbers map back to exact rows. Show the `merged` rows in full, one row per worktree; with many worktrees in one repo, a row may list several branches. Summarize the other groups by repo with their row numbers. List `current` and `default` rows unnumbered. Mark dirty rows, and note any reused branch name such as `dev`: the remote is only deleted if it hasn't moved.

Then ask: "Which should be cleaned up? (row numbers, or `all` for the N merged rows that aren't dirty) Each one's worktree, agent, Rex session, and local branch go; its remote branch goes too unless it has newer commits."

That question lists everything a removal does, so the user's answer is the confirmation. Ask again only when the selection includes rows that hold unmerged work (`after-merge`, `closed`, `no-pr`, `open`), or dirty rows. Name those rows and say their uncommitted changes or unmerged commits will be lost. A yes there means running those rows with `--force`.

`all` means the rows where `verdict` is `merged` or `prunable` and `dirty` is `no`:

```sh
awk -F'\t' 'NR == 1 || (($8 == "merged" || $8 == "prunable") && $9 == "no")' "$TMPDIR/cleanup-scan.tsv"
```

A branch with no worktree isn't in the scan. If the user names one, check its PR with `gh pr list --head <branch> --state all` in that repo, delete it with `git branch -d` (`-D` only if the PR is merged), and delete its remote branch as in step 2's rule.

### 2. Remove

Pipe the selected scan rows, unchanged, to the removal script. Run the confirmed unmerged or dirty rows in a separate call with `--force`:

```sh
<selected rows> | <skill-dir>/scripts/remove-worktrees.sh
<confirmed rows> | <skill-dir>/scripts/remove-worktrees.sh --force
```

For each row, the script:

1. Skips it if it has uncommitted changes, checking again right before removal (without `--force`).
2. Quits any `pi` agent working in the worktree (Ctrl-C, then Ctrl-D). It never touches `$REX_BLOCK`. Rex blocks are matched by their directory, not their session label, because handles like `dev` repeat across repos. If an agent is mid-turn and doesn't exit, it skips the row as `agent busy` rather than killing it.
3. Removes the worktree. Under `<repo>__worktrees/`, it uses `workmux rm -f --keep-branch <directory name>`, which also closes the Rex session. Everything else, or anything workmux refuses, goes to `git worktree remove`, which won't remove a dirty worktree unless `--force` is given.
4. Deletes the local branch with `git branch -d`. It uses `-D` only for `merged` and `prunable` rows (squash merges make `-d` refuse) or under `--force`. Otherwise it keeps the branch and says so.
5. Deletes the remote branch only if it still points at the row's `head` or an ancestor of it. A remote with newer commits is kept and reported.

Then, for each repo touched, it prunes the worktree list and fast-forwards the main checkout if that checkout is on the default branch and clean. It reports directories under `__worktrees/` that aren't worktrees, and never deletes them. Finally it removes empty `__worktrees` directories under `CLEANUP_ROOT` (default `~/Projects`).

Its output is one TSV row per input row, `repo branch path result detail`, with `result` either `cleaned` or `skipped`, then a `== tidy` section.

### 3. Verify

Run the scan again. No cleaned row's path should appear in it, and every other row should be unchanged. If a skipped row's cause is now fixed, such as an agent that finished its turn, offer to run that row again.

### 4. Report

Group by repo:

- Counts: worktrees removed, local branches deleted, remote branches deleted, and remote branches GitHub had already deleted.
- Rows skipped, each with its reason.
- Remote branches kept because they have newer commits.
- Local branches kept because they aren't merged.
- Repos not fast-forwarded, and why.
- Stray directories, and any Rex blocks left in a removed directory.

## Completion criterion

Every cleaned row's worktree is gone from `git worktree list`, its local branch is gone unless it was reported as kept, and its remote branch is gone unless it had moved on. No `pi` process was killed by the teardown. Every selected row that wasn't cleaned is listed as skipped, with its reason.

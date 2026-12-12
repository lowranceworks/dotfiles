---
name: rex-ops
description: Inspect and drive the user's Rex sessions and orchestrate workmux coding agents via the bash tool
---

# Rex & workmux operations

Cy shares the user's Rex server (same user, same socket; the `rex` CLI finds
it). Rex sessions, windows (tabs), and blocks (panes) are tmux's sessions,
windows, and panes. Use the `bash` tool with these patterns.

## Read-first inspection (default)

- Sessions: `rex ls`
- Windows in a session: `rex window ls -s SESSION`
- Blocks (panes) in a session: `rex block ls -s SESSION`
- Program and directory in a block:
  `rex block call -s SESSION -b BLOCK process | jq -c '.foreground | {argv0, cwd}'`
  (pi shows `argv0` `pi`; its process name is `node`)
- Read what's on screen, with scrollback: `rex capture -s SESSION -b BLOCK --trim | tail -200`

When summarizing what a session is doing, capture the block and report the
last meaningful lines — never dump full capture output back to the user.

## workmux: orchestrating coding agents

workmux creates a git worktree + Rex session per task, each hosting a
coding agent. Cy acts as the manager: the user texts a task, Cy spins up an
agent, monitors it, reports back, and cleans up.

Cy's shell isn't a Rex terminal, so workmux can't detect Rex. Export this
before every workmux command:

```sh
export WORKMUX_BACKEND=rex REX_SERVER="unix://$HOME/Library/Application%20Support/rex/server.sock"
```

### Lifecycle

1. **Create** — from the TARGET repo directory (ask the user which repo if
   unclear): `cd /path/to/repo && workmux add <task-name>`
   This makes a worktree at `<repo>__worktrees/<task-name>` plus a Rex
   session with editor/server/agent windows.
   For a Jira item the name is always the key first, then the feature
   change — `INF-XXXX-<feature-slug>` (e.g. `INF-5014-import-tfe-workspaces`);
   follow `start-dev-session` for the exact command.
2. **Start an agent** in its agent window, e.g.:
   `workmux send <task-name> --window agent 'pi --model bonsai/bonsai2-27b'`
   (pi uses the local model; `opencode` uses Copilot Enterprise — prefer
   opencode for bigger tasks)
3. **Task it** — `workmux send <task-name> "your instruction here"`, or run
   one-shot commands with `workmux run <task-name> -- "cmd"` (the `--` is required).
4. **Monitor** — `workmux list`, `workmux status`, `workmux capture <name>`.
   `workmux wait <name>` blocks until the agent signals done.
5. **Report** — summarize for the user: what the agent did, diff stats
   (`git -C <worktree> diff --stat`), tests run.
6. **Clean up** — only when the user confirms: `workmux merge <name>`
   (merge + delete worktree + close session) or `workmux remove <name> --force`
   (discard).

### Rules

- NEVER run `workmux merge` or `workmux remove --force` without the user
  explicitly confirming — those destroy work.
- `workmux dashboard` is a TUI — don't run it; use the non-interactive commands.
- Agent runs take minutes. Use spawn_subagent with background=true to manage
  the lifecycle so the user conversation stays responsive, and text the user
  when the agent finishes or gets stuck.

## Sending input to plain Rex blocks (only when asked)

- `rex send -s SESSION -b BLOCK "command"` then `rex send-key -s SESSION -b BLOCK enter`

Never send keys, kill sessions, or interrupt running processes unless the
user explicitly asked. Prefer reporting what you see and proposing the
action.

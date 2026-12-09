---
name: fish-shell
description: Write every command meant for the user's interactive shell in fish syntax, not sh/bash/zsh. Use whenever a reply includes a command for the user to run in their terminal — setup steps, install instructions, one-liners, env var exports, shell config edits, or `! <command>` suggestions. Does not apply to scripts with their own shebang or to commands the agent runs itself.
---

# Fish Shell

The user's interactive shell is **fish 4.x**. Any command you hand them to type
or paste must run in fish unchanged. Label code blocks `fish`, not `sh`, `bash`,
or `zsh`.

## Scope

- **Applies to:** commands in replies, `! <command>` suggestions, README/runbook
  snippets written for this user, and edits to their shell config
  (`~/.config/fish/config.fish`, `conf.d/*.fish`, `functions/*.fish`).
- **Does not apply to:** commands the agent runs through its own tool (that
  runs whatever shell the harness uses), files with a `#!/usr/bin/env bash`
  shebang, Makefiles, CI YAML, Dockerfiles, or a project's documented POSIX
  scripts. Keep those in their own language.
- If a snippet only works in bash (e.g., a vendor install script), wrap it:
  `bash -c '…'`, or pipe it to `bash`. Don't rewrite a vendor's script.

## Translation table

| bash/zsh | fish |
|---|---|
| `export FOO=bar` | `set -gx FOO bar` |
| `export PATH="$HOME/bin:$PATH"` | `fish_add_path ~/bin` |
| `unset FOO` | `set -e FOO` |
| `FOO=bar cmd` | `FOO=bar cmd` (works) or `env FOO=bar cmd` |
| `local x=1` (in function) | `set -l x 1` |
| `$?` | `$status` |
| `$@`, `$1` | `$argv`, `$argv[1]` |
| `` `cmd` `` | `(cmd)` or `$(cmd)` |
| `<(cmd)` | `(cmd \| psub)` |
| `eval "$(tool init zsh)"` | `tool init fish \| source` |
| `source ~/.bashrc` | `source ~/.config/fish/config.fish` |
| `alias ll='ls -l'` | `alias ll 'ls -l'`; persist with `funcsave ll` or a file in `functions/` |
| `if [[ -f x ]]; then …; fi` | `if test -f x; …; end` |
| `for f in *.txt; do …; done` | `for f in *.txt; …; end` |
| `while …; do …; done` | `while …; …; end` |
| `case "$x" in a) …;; esac` | `switch $x; case a; …; end` |
| `f() { …; }` | `function f; …; end` |
| `$((a + b))` | `math $a + $b` |
| `read -p "Name: " n` | `read -P "Name: " n` |
| `cmd <<EOF … EOF` | `printf '%s\n' … \| cmd`, or write a temp file |
| `!!`, `!$` | none — repeat the command explicitly |
| `${var:-default}` | `set -q var; or set var default` |
| `echo "${arr[@]}"` | `echo $arr` (lists split on elements, not words) |

`&&`, `||`, `!`, `2>&1`, `&>`, `>|`, and `$(…)` all work in fish.

## Gotchas

- **No word splitting.** `$var` never splits on spaces, so quoting
  is rarely needed for that. A command substitution splits on newlines only.
- **Globs that match nothing are an error**, not a literal. Quote them when the
  pattern is meant for another program: `find . -name '*.log'`.
- **Single quotes** allow only `\'` and `\\` escapes. Double quotes expand
  variables but not `(cmd)`; use `"$(cmd)"` inside double quotes.
- **No heredocs.** Use `printf`, `echo`, or a file.
- **`set` scope matters:** `-l` local, `-g` global for the session, `-U`
  universal (persists across sessions), `-x` exports. Prefer putting persistent
  config in `config.fish` or `conf.d/` over `set -U`, since these dotfiles are
  managed by chezmoi.
- **Shell config lives in chezmoi.** When the user should persist a change, point
  at the chezmoi source (`chezmoi edit ~/.config/fish/config.fish` or the file
  under `dot_config/fish/`), not the deployed file.

## Before replying

Scan every command block you're about to send for `export`, `$?`, `[[`,
`then`/`fi`/`do`/`done`, `<<`, `<(`, `${`, and backticks. Rewrite each one in
fish or wrap the snippet in `bash -c`.

# Joshua Lowrance's Dotfiles

macOS dotfiles managed with [chezmoi](https://www.chezmoi.io/): XDG-compliant layout under `dot_config/`, role-based templating (`mlb` / `personal`), and provisioning via `.chezmoiscripts/`.

## Stack

- **Terminal**: [Rex](https://www.superlogical.com/rex) (terminal + multiplexer; `dot_config/rex/`, app settings in `.chezmoiscripts/run_onchange_after_17-rex-settings.sh.tmpl`)
- **Font**: [Monaspace](https://monaspace.githubnext.com/)
- **Color scheme**: [Catppuccin Mocha](https://github.com/catppuccin/catppuccin)
- **Shell**: [Fish](https://fishshell.com)
- **Prompt**: [Starship](https://starship.rs)
- **Multiplexer**: Rex, with the `ctrl+a` prefix from the [tmux](https://github.com/tmux/tmux/wiki) config (still kept)
  - Session manager: [sesh](https://github.com/joshmedeski/sesh) (Rex: `ctrl+a /`)
  - Worktree agents: [workmux](https://workmux.dev) (Rex backend; needs Rex's Remote Control to switch sessions)
- **Editor**: [Neovim](https://neovim.io)
  - Configuration: [LazyVim](https://www.lazyvim.org/)
- **Git TUI**: [lazygit](https://github.com/jesseduffield/lazygit)
- **System Info**: [Neofetch](https://github.com/dylanaraps/neofetch)
- **Window Manager**: [Aerospace](https://github.com/nikitabobko/AeroSpace)
- **Menu Bar**: [SketchyBar](https://github.com/FelixKratz/SketchyBar)
- **Hotkeys**: [skhd](https://github.com/koekeishiya/skhd)
- **Automation**: [Hammerspoon](https://www.hammerspoon.org/)
- **Launcher**: [Vicinae](https://vicinae.com)
- **Browser Extensions**: [Vimium](https://vimium.github.io/)
- **Package Managers**:
  - macOS: [Homebrew](https://brew.sh)
  - Nix: [Nix](https://nixos.org/) / [nix-darwin](https://github.com/nix-darwin/nix-darwin) (macOS settings, `~/.config/nix`)
- **Dotfile Manager**: [chezmoi](https://www.chezmoi.io/)

## Installation

If you already have `chezmoi`:

```bash
chezmoi init --apply lowranceworks
```

Otherwise:

```bash
sh -c "$(curl -fsLS get.chezmoi.io/lb)" -- init --apply lowranceworks
```

`chezmoi init` prompts for two independent **roles** — `mlb` and `personal` — which select machine-specific defaults, tools, and provisioning. A machine can carry both.

Git repositories under `~/Projects/lowranceworks/` use `lowranceworks@gmail.com` for commits and the `lowranceworks` account for GitHub HTTPS credentials, regardless of roles or repository owner. The scoped credential helper reads that account's token from `gh` without switching its globally active account; other directories and hosts retain their defaults. Sign into `lowranceworks` once with `gh auth login --hostname github.com --git-protocol https --web` (then switch back to your preferred default account with `gh auth switch` if needed).

This configures Git authentication, not the account used by standalone `gh` API commands or SSH remotes. The `gitdir/i` directory rule matches Git's administrative directory: linked worktrees follow their main repository's location, not the checkout path.

After applying, `.chezmoiscripts/` installs Homebrew packages (`brew bundle`), syncs custom and upstream agent skills through the `skills` CLI, and syncs Obsidian community plugins. Pi discovers the shared `~/.agents/skills/` pool. See [skill management](docs/skills.md) for the commit → sync workflow.

## Daily workflow

chezmoi **copies** files rather than symlinking. Edit files in this repo, then:

```bash
chezmoi apply          # deploy changes
chezmoi diff           # preview what would change
chezmoi update         # pull + apply
```

or edit the live file and adopt it back with `chezmoi edit` / `chezmoi re-add`.

## Structure

- `dot_config/` — everything under `~/.config/` (fish, nvim, rex, tmux, git, ...)
- `dot_zshenv`, `dot_bashrc`, `dot_bash_profile` — home-root bootstraps (zsh `ZDOTDIR`, bash sourcing)
- `private_dot_ssh/` — `~/.ssh/` config and public keys (private permissions; no private keys)
- `skills/` — custom skill source collection; committed content installed by the `skills` CLI into `~/.agents/skills/`
- `dot_config/skills/skills.toml.tmpl` — single skill manifest (local collection + upstream sources), rendered by chezmoi; shared pool only, no duplicate Pi target
- `dot_pi/` — pi-coding-agent config (`~/.pi/agent/`): `modify_settings.json` merges into pi's live `settings.json` (role-seeded provider/model, catppuccin theme, packages unioned from `.chezmoidata/pi-packages.toml`, installed by `run_onchange_after_13-install-pi-packages.sh.tmpl`), subagent extension symlinked from the Homebrew formula, review/research subagents, catppuccin themes
- `.chezmoi.toml.tmpl` — config template; prompts for `mlb` / `personal` roles
- `.chezmoiignore` — paths not deployed (docs, scripts-only dirs, runtime state)
- `.chezmoiscripts/` — provisioning scripts (`run_once_`, `run_onchange_`)
- `apps/` — source content not deployed directly (obsidian vault sync, vimium options; used by scripts or applied by other means)

Runtime state (e.g. `fish_variables`, `k9s/aliases.yaml`, `tmux/plugins/`) is intentionally not managed — the tools own those files after first deploy.

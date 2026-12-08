---
name: dev
description: House conventions for any software development work — writing, editing, refactoring, or reviewing code in any language. Use whenever writing or changing code.
---

# Dev

## Comments

Keep code comments short and concise.

- One line where possible; explain *why*, not *what* the code already says.
- Skip comments on self-explanatory code.
- No restating function names, narrating changes ("added X", "now uses Y"), or decorative banners.

## Plans and agent artifacts

Never commit Markdown plans, specs, or agent working files (superpowers plans, specs, ledgers, `.superpowers/`) to a repository.

- Save them outside the repository, or in a path git ignores (`.git/info/exclude`). This overrides the writing-plans default of `docs/superpowers/plans/`.
- Don't link to them from commits, PR descriptions, or committed docs.

# dotfiles

Personal macOS dotfiles managed with [chezmoi](https://www.chezmoi.io/), covering a fast modular Zsh setup, Starship prompt, Rex terminal configuration, Mise global tools, and Atuin history settings.

## What's Managed

| Target | Purpose |
| --- | --- |
| `~/.zshenv` | XDG base directories and `ZDOTDIR=~/.config/zsh` bootstrap |
| `~/.config/zsh/` | Modular interactive Zsh config (`rc.d/`), compiled init cache, Starship prompt, and plugins (`fzf-tab`, `zsh-autosuggestions`, `zsh-syntax-highlighting`) |
| `~/.config/rex/` | Global [Rex](https://www.superlogical.com/rex) Lua config (`init.lua`, `keys.lua`, `actions.lua`, `resume.lua`), OSC 7501/7577 scripts (`bin/rex-status`, `scripts/fleet.lua`, `scripts/notify.lua`), and Zsh/Neovim integrations |
| `~/.config/nvim/plugin/rex-resume.lua` | Relative symlink to `~/.config/rex/integrations/nvim-rex-resume.lua` for OSC 7577 session restore |
| `~/.config/mise/config.toml` | Global [mise](https://mise.jdx.dev/) tool versions (`betterleaks`, `cargo-nextest`, `fzf`, `oh-my-pi`) |
| `~/.config/atuin/config.toml` | [Atuin](https://atuin.sh/) daemon-backed search, workspace filtering, and AI thread settings |

Repository-only files (`.betterleaks.toml`, `.coderabbit.yaml`, `.github/`, `hk.pkl`, `mise.toml`, `README.md`) are listed in `.chezmoiignore` and are never deployed into `$HOME`.

## Fresh Machine Setup

### 1. Install core tools

```sh
# Homebrew baseline tools
brew install chezmoi starship atuin zoxide eza bat ripgrep

# mise (polyglot tool & env manager)
curl https://mise.run | sh
```

Optional: install [completionctl](https://github.com/malh/completionctl) (`brew install malh/tap/completionctl`) for managing local Zsh completions under `~/.config/zsh/completions/`.

### 2. Apply dotfiles with chezmoi

```sh
chezmoi init --apply https://github.com/malh/dotfiles.git
```

### 3. Install mise-managed global tools

```sh
mise install
```

This installs global tools declared in `~/.config/mise/config.toml` (including `fzf` and `betterleaks` v2).

### 4. Reload Rex (if installed)

```sh
rex config check && rex config reload
```

### 5. Enable repo git hooks (optional, for editing dotfiles)

```sh
cd ~/.local/share/chezmoi
mise trust && mise install
mise exec -- hk install
```

## Zsh Architecture & Speed

Interactive startup (`~/.config/zsh/.zshrc`) is optimized for low latency (~45 ms synchronous `zsh -l -i -c exit`, ~85 ms real PTY time-to-first-prompt):

- **Load order (`rc.d/NN-*.zsh`):** `10-path.zsh` → `20-env.zsh` → `30-aliases.zsh` → `40-completions.zsh` → `50-bindings.zsh` → `60-plugins.zsh`.
- **Compiled tool-init cache (`~/.cache/zsh/init/`):** Caches and `zcompile`s output for `completionctl`, `fzf`, `mise`, `atuin`, `zoxide`, and `starship`, automatically invalidating when a binary's resolved path/mtime or watched config file changes.
- **Zero wasted forks:** Generates RFC 9562 UUIDv7 session IDs for `ATUIN_SESSION` in pure Zsh, pre-expands Starship's `PROMPT2` at cache build time, disables unused `RPROMPT` when `right_format` is absent, and keeps `ZSH_AUTOSUGGEST_STRATEGY=(history)` in-memory.
- **Idle-tick deferral (`zle -F`):** In interactive terminal sessions, `compinit -C` (compiled `zcompdump`), `fzf --zsh`, `fzf-tab`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` load on the first ZLE idle tick while queuing any early `compdef` calls. Use `_ZSH_SYNC_INIT=1 zsh` or `reload` to force synchronous initialization and rebuild caches.
- **Helpers:** Run `alias` or `afunc` to list documented commands from `30-aliases.zsh`, `atuin-agent` to search AI-agent command history (`--author '$all-agent'`), and `reload` to clear caches and rebuild completions.

## Machine-Local Overrides (Untracked)

Keep host-specific settings, private LAN aliases, and secrets out of this public repo:

- **Zsh (`~/.config/zsh/99-local.zsh`):** Sourced automatically by `.zshrc` when readable; ignored by Git and chezmoi.
- **Rex (`~/.config/rex/local.lua`):** Loaded via `pcall(require, "local")` in `init.lua`. Set your default `project_session` picker directory there (or via `REX_PROJECTS_DIR`):

  ```lua
  _G.REX_PROJECTS_DIR = "~/projects"
  ```

## Day-to-Day Workflow

```sh
# Pull edits made directly in ~/.config/... back into chezmoi
chezmoi re-add

# Preview changes before applying
chezmoi diff

# Inspect status (should be empty when in sync)
chezmoi status

# Run full secret scan and linters locally
cd ~/.local/share/chezmoi && mise run ci
```

## Guardrails & CI

- **Betterleaks v2 (`.betterleaks.toml`):** Extends all built-in secret rules with custom privacy guards blocking hardcoded macOS home paths, private LAN IPv4 addresses, and explicit SSH key file paths. Runs on `pre-commit`, `pre-push`, and GitHub Actions CI.
- **hk (`hk.pkl`):** Enforces `betterleaks-fs`, `betterleaks-git`, `zsh -n`, `stylua`, `taplo`, `pkl`, trailing-whitespace/EOF-newline checks, and Conventional Commits.
- **CodeRabbit (`.coderabbit.yaml`):** Automated PR reviews (`profile: chill`).
- **GitHub Actions (`.github/workflows/ci.yml`):** Runs Betterleaks v2 and `hk check --all` on every push to `main` and every pull request.

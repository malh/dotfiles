<div align="center">

# dotfiles

**Fast, modular macOS shell, terminal, and toolchain configuration managed with [chezmoi](https://www.chezmoi.io/).**

[![CI](https://github.com/malh/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/malh/dotfiles/actions/workflows/ci.yml)
[![macOS](https://img.shields.io/badge/macOS-Apple%20Silicon-24283b?style=flat&logo=apple&logoColor=c0caf5)](https://github.com/malh/dotfiles)
[![chezmoi](https://img.shields.io/badge/managed%20by-chezmoi-7dcfff?style=flat&labelColor=24283b)](https://www.chezmoi.io/)
[![Zsh](https://img.shields.io/badge/zsh-~45ms%20startup-9ece6a?style=flat&logo=gnubash&logoColor=9ece6a&labelColor=24283b)](#-zsh-architecture--performance)
[![mise](https://img.shields.io/badge/tools-mise-bb9af7?style=flat&labelColor=24283b)](https://mise.jdx.dev/)
[![Betterleaks v2](https://img.shields.io/badge/secrets-betterleaks%20v2-f7768e?style=flat&labelColor=24283b)](https://github.com/betterleaks/betterleaks)
[![CodeRabbit](https://img.shields.io/badge/reviews-CodeRabbit-e0af68?style=flat&labelColor=24283b)](https://coderabbit.ai/)

</div>

---

## Overview

| Component | Target | Highlights |
| :--- | :--- | :--- |
| **Bootstrap** | `~/.zshenv` | XDG base directories + `ZDOTDIR=~/.config/zsh` |
| **Zsh** | `~/.config/zsh/` | Numbered `rc.d/` modules, `zcompile`d init cache, `zle -F` idle-tick deferral, `atuin-agent` helper |
| **Prompt** | `~/.config/zsh/starship/` | Tokyo Night Powerline [Starship](https://starship.rs/) preset, static `PROMPT2`, zero wasted `RPROMPT` forks |
| **Rex Terminal** | `~/.config/rex/` | Global Lua config (`keys`, `actions`, `resume`), OSC 7501/7577 scripts (`rex-status`, `fleet`, `notify`) |
| **Neovim Hook** | `~/.config/nvim/plugin/rex-resume.lua` | Relative symlink for OSC 7577 session save & restore (`:RexSessionSave`) |
| **Toolchain** | `~/.config/mise/config.toml` | Global [mise](https://mise.jdx.dev/) tools (`fzf`, `betterleaks` v2, `cargo-nextest`, `oh-my-pi`) |
| **History** | `~/.config/atuin/config.toml` | [Atuin](https://atuin.sh/) daemon-backed fuzzy search, workspace-first filters, AI threads |

> [!NOTE]
> Repository-only files (`.betterleaks.toml`, `.coderabbit.yaml`, `.github/`, `hk.pkl`, `mise.toml`, `README.md`) are listed in `.chezmoiignore` and are never deployed into `$HOME`.

---

## Fresh Machine Setup

```sh
# 1. Install Homebrew baseline packages & mise
brew install chezmoi starship atuin zoxide eza bat ripgrep
curl https://mise.run | sh

# 2. Apply dotfiles
chezmoi init --apply https://github.com/malh/dotfiles.git

# 3. Install mise-managed global tools (fzf, betterleaks v2, etc.)
mise install

# 4. Validate and reload Rex (if installed)
rex config check && rex config reload
```

Optional extras:
- **Local completions:** `brew install malh/tap/completionctl` to manage custom completions under `~/.config/zsh/completions/`.
- **Repo Git hooks** (for editing dotfiles):

  ```sh
  cd ~/.local/share/chezmoi
  mise trust && mise install
  mise exec -- hk install
  ```

---

## Zsh Architecture & Performance

Clean login startup runs in **~45 ms** synchronously (`zsh -l -i -c exit`) and renders the first interactive PTY prompt in **~85 ms**.

```mermaid
flowchart LR
    A["~/.zshenv<br/>XDG + ZDOTDIR"] --> B[".zprofile<br/>10-path.zsh"]
    B --> C[".zshrc"]
    C --> D["rc.d/10..50<br/>path, env, aliases,<br/>completions, bindings"]
    D --> E["Compiled Init Cache<br/>~/.cache/zsh/init/*.zwc<br/>mise · atuin · zoxide · starship"]
    E --> F["First Prompt Ready"]
    F -. "zle -F idle tick" .-> G["Deferred ZLE Setup<br/>compinit -C · fzf · fzf-tab<br/>autosuggestions · syntax-hl"]
```

<details>
<summary><strong>Startup optimizations & shell helpers</strong></summary>

- **Self-invalidating `zcompile` init cache (`~/.cache/zsh/init/`):** Caches `completionctl`, `fzf`, `mise`, `atuin`, `zoxide`, and `starship` init scripts keyed on each binary's resolved `:A` path, mtime, args, and watched config files (`starship.toml`, `atuin/config.toml`).
- **Zero wasted forks:** Pure-Zsh RFC 9562 UUIDv7 for `ATUIN_SESSION`, pre-expanded Starship `PROMPT2`, empty `RPROMPT` when `right_format` is absent, and in-memory `ZSH_AUTOSUGGEST_STRATEGY=(history)`.
- **Idle-tick deferral (`zle -F`):** Defers `compinit -C` (compiled `zcompdump`), `fzf --zsh`, `fzf-tab`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` in interactive TTYs while queuing any early `compdef` calls (`mise`, `zoxide`) for replay. Run `_ZSH_SYNC_INIT=1 zsh` or `reload` to force full synchronous initialization.
- **Built-in helpers (`rc.d/30-aliases.zsh`):**
  - `alias` / `afunc` — compact index of documented aliases and functions (`#@desc`).
  - `atuin-agent [query]` — interactive Atuin TUI filtered to AI-agent commands (`--author '$all-agent'`), pushing the selected command onto your prompt buffer (or printing plain output when piped / given `--limit`, `--cmd-only`, `--format`, `--style`).
  - `reload` — clears `zcompdump` and `~/.cache/zsh/init/` and re-sources `.zshrc` synchronously.

</details>

<details>
<summary><strong>Rex terminal keybindings & actions</strong></summary>

- **Resize mode (`alt+cmd+r`):** Exclusive mode with `h/j/k/l` or arrows (`5%`), `Shift` (`15%`), `=` to balance, `Enter`/`q`/`Esc` to exit.
- **Pane & session slots:** `alt+cmd+=` balance, `alt+shift+cmd+n` floating pane, `alt+shift+cmd+r` reload config, `shift+cmd+.` activity, `ctrl+cmd+up/down` prev/next session.
- **Custom palette actions (`actions.lua`):**
  - `alt+cmd+a` `agent_split` — launch a coding agent (`agy`, `claude`, `codex`, `omp`, `pi`, `opencode`) in a split at current cwd
  - `alt+cmd+b` `file_browser_split` — open Rex file browser sidebar
  - `alt+cmd+g` `worktree_session` — create sibling `git worktree` + dedicated Rex session
  - `alt+cmd+k` `mise_task` — pick and run a `mise` task in a kept-open split
  - `alt+cmd+o` `project_session` — open a named session from `REX_PROJECTS_DIR`
  - `alt+cmd+p` `open_port` — inspect listening TCP ports in the focused pane and open in browser
- **Shell helpers (inside Rex panes):** `rex_status`, `rex_run <cmd>`, `rex_fleet`, `rex_watch`, plus `rex-status` on global `PATH`.

</details>

---

## Machine-Local Overrides

> [!TIP]
> Never commit host-specific paths, private LAN aliases, or credentials to this public repo. Put them in untracked local override files instead.

- **Zsh (`~/.config/zsh/99-local.zsh`):** Automatically sourced by `.zshrc` when readable.
- **Rex (`~/.config/rex/local.lua`):** Loaded via `pcall(require, "local")` in `init.lua`. Configure your `project_session` root there (or via `REX_PROJECTS_DIR`):

  ```lua
  _G.REX_PROJECTS_DIR = "~/projects"
  ```

---

## Day-to-Day Workflow

```sh
chezmoi re-add                        # Pull live edits under ~/.config into chezmoi
chezmoi diff                          # Preview pending changes
chezmoi status                        # Should be empty when in sync
cd ~/.local/share/chezmoi && mise run ci   # Run Betterleaks v2 + all hk linters
```

---

## Guardrails & CI

| Layer | Config | What It Checks |
| :--- | :--- | :--- |
| **Secret & Privacy Scan** | `.betterleaks.toml` | Betterleaks v2 (506 built-in secret rules + custom guards blocking hardcoded macOS home paths, private LAN IPs, and explicit SSH key paths) |
| **Git Hooks** | `hk.pkl` | `pre-commit` & `pre-push` (`betterleaks-fs`, `betterleaks-git`, `zsh -n`, `stylua`, `taplo`, `pkl`, EOF newlines, trailing whitespace) + `commit-msg` (`conventional-commit`) |
| **CI Workflow** | `.github/workflows/ci.yml` | Runs Betterleaks v2 config check, full Git/FS scans, and `hk check --all` on every push & PR |
| **PR Reviews** | `.coderabbit.yaml` | Automated CodeRabbit reviews (`profile: chill`) |

<div align="center">

# dotfiles

**Reproducible, fast macOS & Linux shell, terminal, and toolchain configuration managed with chezmoi and mise.**

[![CI](https://github.com/malh/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/malh/dotfiles/actions/workflows/ci.yml)
![Platforms](https://img.shields.io/badge/macOS%20%7C%20Linux-24283b?style=flat&logo=apple&logoColor=c0caf5)
![Zsh](https://img.shields.io/badge/zsh-~45ms%20startup-9ece6a?style=flat&logo=gnubash&logoColor=9ece6a&labelColor=24283b)
![Betterleaks v2](https://img.shields.io/badge/secrets-betterleaks%20v2-f7768e?style=flat&labelColor=24283b)

</div>

---

## Overview

| Component | Target | Highlights |
| :--- | :--- | :--- |
| **Bootstrap** | `~/.zshenv` | XDG base directories + `ZDOTDIR=~/.config/zsh` |
| **Zsh** | `~/.config/zsh/` | Numbered `rc.d/` modules, `zcompile`d init cache, `zle -F` idle-tick deferral, `atuin-agent`, macOS + Linux helpers |
| **Plugins** | `.chezmoiexternal.toml` | Pinned upstream commit archives (`fzf-tab`, `zsh-autosuggestions`, `zsh-vi-mode`, `zsh-syntax-highlighting`) — zero vendored bloat |
| **Prompt** | `~/.config/zsh/starship/` | Reimagined Pure two-line ANSI 16 Starship preset, static `PROMPT2`, zero wasted `RPROMPT` forks |
| **Rex Terminal** | `~/.config/rex/` | Global Lua config (`keys`, `actions`, `resume`), OSC 7501/7577 scripts (`rex-status`, `fleet`, `notify`) |
| **Neovim** | `~/.config/nvim/` | Minimal Neovim 0.13+ config (~26ms boot): native `vim.pack` (`nvim-pack-lock.json`), `oil.nvim`, `fzf-lua`, `gitsigns`, `conform`, native LSP (no Mason), plus Rex OSC 7577 symlink |
| **Git** | `~/.config/git/` | `untrackedCache`, `manyFiles`, `histogram`, `zdiff3`, `rerere`, `git-diff-pager`, untracked `local/user` |
| **Toolchain** | `~/.config/mise/` | Locked cross-platform `mise.lock` (`macos-arm64` + `linux-x64`) + automatic `run_onchange_` install & `mise-sync-completions` |
| **History** | `~/.config/atuin/config.toml` | Atuin daemon-backed fuzzy search, workspace-first filters, AI threads |

> [!NOTE]
> Repository-only files (`.betterleaks.toml`, `.coderabbit.yaml`, `.github/`, `hk.pkl`, `LICENSE`, `mise.lock`, `mise.toml`, `README.md`, `tests/`) are listed in `.chezmoiignore` and are never deployed into `$HOME`.

---

## Fresh Machine Setup

Everything is installed through **mise** — no Homebrew required for CLI tools:

```sh
# 1. Install mise (the only bootstrap prerequisite)
curl https://mise.run | sh

# 2. Apply dotfiles (pulls pinned Zsh plugins and automatically runs `mise install`)
~/.local/bin/mise x chezmoi -- chezmoi init --apply https://github.com/malh/dotfiles.git

# 3. Validate and reload Rex (if installed)
rex config check && rex config reload
```

Optional extras:
- **Atuin daemon:** Start `atuin daemon` (or configure a LaunchAgent/systemd user service) for daemon-backed search & background sync.
- **Repo Git hooks** (for editing dotfiles):

  ```sh
  cd ~/.local/share/chezmoi
  mise trust && mise install
  mise exec -- hk install
  ```
- **GitHub CLI login** (needed once for `mise run pr`): `gh auth login`

---

## Zsh Architecture & Performance

Clean login startup runs in **~45 ms** synchronously (`zsh -l -i -c exit`) and renders the first interactive PTY prompt in **~85 ms**.

```mermaid
flowchart LR
    A["~/.zshenv<br/>XDG + ZDOTDIR"] --> B[".zprofile<br/>10-path.zsh"]
    B --> C[".zshrc"]
    C --> D["rc.d/10..50<br/>path, env, aliases,<br/>completions, bindings"]
    D --> E["Compiled Init Cache<br/>~/.cache/zsh/init/*.zwc<br/>mise · zoxide · starship"]
    E --> F["First Prompt Ready"]
    F -. "zle -F idle tick" .-> G["Deferred ZLE Setup<br/>compinit -C · zsh-vi-mode · atuin<br/>fzf · fzf-tab · autosuggest · syntax-hl"]
```

<details>
<summary><strong>Startup optimizations & shell helpers</strong></summary>

- **Self-invalidating `zcompile` init cache (`~/.cache/zsh/init/`):** Caches `completionctl`, `fzf`, `mise`, `atuin`, `zoxide`, and `starship` init scripts keyed on each binary's resolved `:A` path, mtime, args, and watched config files (`starship.toml`, `atuin/config.toml`).
- **Zero wasted forks:** Pure-Zsh RFC 9562 UUIDv7 for `ATUIN_SESSION`, pre-expanded Starship `PROMPT2`, and empty `RPROMPT` when `right_format` is absent.
- **Idle-tick deferral (`zle -F`):** Defers `compinit -C` (compiled `zcompdump`), `zsh-vi-mode` (with Atuin hooked into `zvm_after_init_commands`, `ZSH_AUTOSUGGEST_STRATEGY=(atuin history completion)`, and `ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20`), `fzf --zsh`, `fzf-tab`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` in interactive TTYs while queuing any early `compdef` calls (`mise`, `zoxide`) for replay. Run `_ZSH_SYNC_INIT=1 zsh` or `reload` to force full synchronous initialization.
- **Built-in helpers (`rc.d/30-aliases.zsh`):**
  - `alias` / `afunc` — compact index of documented aliases and functions (`#@desc`).
  - `atuin-agent [query]` — interactive Atuin TUI filtered to AI-agent commands (`--author '$all-agent'`), pushing the selected command onto your prompt buffer (or printing plain output when piped / given `--limit`, `--cmd-only`, `--format`, `--style`).
  - `c` / `v` / `cfile` / `cppath` / `cdpaste` / `openpaste` / `clastout` — cross-platform clipboard and opener helpers (`pbcopy`/`open` on macOS; `wl-copy`/`xclip`/`xsel`/`xdg-open` on Linux).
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
> Never commit host-specific paths, identity, private LAN aliases, or credentials to this public repo. Put them in untracked local override files instead.

- **Git identity (`~/.config/git/local/user`):** Included automatically by `~/.config/git/config`:

  ```ini
  [user]
    name = Your Name
    email = you@example.com
  ```

- **Zsh (`~/.config/zsh/99-local.zsh`):** Automatically sourced by `.zshrc` when readable.
- **Rex (`~/.config/rex/local.lua`):** Loaded via `pcall(require, "local")` in `init.lua`. Configure your `project_session` root there (or via `REX_PROJECTS_DIR`):

  ```lua
  _G.REX_PROJECTS_DIR = "~/projects"
  ```

- **Neovim (`~/.config/nvim/local.lua`):** Automatically loaded via `pcall(dofile, ...)` at the end of `init.lua`.

---

## Day-to-Day Workflow

```sh
chezmoi re-add                            # Pull live edits under ~/.config into chezmoi
chezmoi diff                              # Preview pending changes
chezmoi status                            # Should be empty when in sync
cd ~/.local/share/chezmoi
mise run ci                               # Betterleaks v2, hk linters, and hermetic tests
mise run pr                               # Push branch, open PR, and wait for a CodeRabbit review
mise run update                           # Upgrade mise tools, Homebrew, and rustup + re-lock
mise run lock                             # Re-lock repo & global cross-platform mise.lock
mise run bump-plugins                     # Bump pinned .chezmoiexternal.toml Zsh plugin SHAs
mise run clean                            # Prune mise, Homebrew, Nix stores, and Zsh caches
mise run bench                            # Measure Zsh startup latency & Starship timings
mise run doctor                           # Check chezmoi drift, mise, Betterleaks, hk, and brew
```

---

## Guardrails & CI

| Layer | Config | What It Checks |
| :--- | :--- | :--- |
| **Secret & Privacy Scan** | `.betterleaks.toml` | Betterleaks v2 (506 built-in secret rules + custom guards blocking hardcoded macOS home paths, private LAN IPs, and explicit SSH key paths) |
| **Git Hooks** | `hk.pkl` | `pre-commit` & `pre-push` (`betterleaks-fs`, `betterleaks-git`, `zsh -n`, `stylua`, `taplo`, `pkl`, EOF newlines, trailing whitespace) + `commit-msg` (`conventional-commit`) |
| **Hermetic Tests** | `tests/verify.zsh` | Isolated `chezmoi apply` into empty `$HOME`, `.chezmoiignore` leak checks, interactive Zsh contracts, `rex-status` OSC 7501 test, startup latency budget |
| **CI Workflow** | `.github/workflows/ci.yml` | SHA-pinned GitHub Actions (`checkout`, `mise-action`) running Betterleaks v2, `hk check --all`, and `tests/verify.zsh` on every push & PR |
| **Dependency Updates** | `.github/dependabot.yml` | Weekly automated GitHub Actions SHA update PRs |
| **PR Reviews** | `.coderabbit.yaml` | CodeRabbit reviews (`profile: chill`), requested by `mise run pr` or by ticking **Trigger review** on the PR (no automatic reviews on public repos under 10 stars, and only about one PR review per hour). For Dependabot PRs: `gh pr checkout <number> && mise run pr` |

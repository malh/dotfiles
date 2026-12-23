# ══════════════════════════════════════════════════════════════════════════════
# rc.d/20-env.zsh — Exported environment variables
# Sourced after 10-path.zsh; values are available to all child processes.
# Tool-specific vars are guarded so the config stays portable.
# ══════════════════════════════════════════════════════════════════════════════

export LESS='-FRX'   # -F: quit if fits on one screen  -R: raw colour  -X: no clear on exit
export PAGER='less'

# ── Editor ────────────────────────────────────────────────────────────────────
if (( $+commands[nvim] )); then
  export EDITOR="${EDITOR:-nvim}"
  export VISUAL="${VISUAL:-nvim}"
fi

# ── eza ───────────────────────────────────────────────────────────────────────
if (( $+commands[eza] )); then
  export EZA_COLORS='uu=0'   # suppress user/group colour (columns still shown)
fi

# ── fzf ───────────────────────────────────────────────────────────────────────
# Use ripgrep as the file source: respects .gitignore, includes hidden files.
if (( $+commands[fzf] )); then
  if [[ -z $FZF_DEFAULT_COMMAND ]] && (( $+commands[rg] )); then
    export FZF_DEFAULT_COMMAND="rg --files --hidden --follow --glob '!.git/*'"
  fi
  if [[ -z $FZF_CTRL_T_COMMAND && -n $FZF_DEFAULT_COMMAND ]]; then
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  fi
  # Ctrl-T preview: file contents via bat (syntax-highlighted, first 300 lines)
  if [[ -z $FZF_CTRL_T_OPTS ]] && (( $+commands[bat] )); then
    export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always --line-range :300 {}' --preview-window right,60%"
  fi
  # Alt-C preview: directory tree via eza (2 levels deep)
  if [[ -z $FZF_ALT_C_OPTS ]] && (( $+commands[eza] )); then
    export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always {} 2>/dev/null | head -200' --preview-window right,60%"
  fi
fi

# ── Starship ──────────────────────────────────────────────────────────────────
# Must be set before `starship init` runs in .zshrc.
export STARSHIP_CONFIG="${STARSHIP_CONFIG:-$ZDOTDIR/starship/starship.toml}"

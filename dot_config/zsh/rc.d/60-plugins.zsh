# ══════════════════════════════════════════════════════════════════════════════
# rc.d/60-plugins.zsh — Plugin loader
# Runs during ZLE setup after compinit, zsh-vi-mode, Atuin, and fzf.
# Plugins live in plugins/ as third-party plugin directories.
# zsh-vi-mode and zsh-syntax-highlighting are loaded directly in .zshrc.
# ══════════════════════════════════════════════════════════════════════════════

# ── Pre-load config ───────────────────────────────────────────────────────────
# Plugin options must be set before the plugin file is sourced.
# Preserve Atuin's strategy when initialized (`atuin history completion`); fall
# back to in-memory history + completion otherwise.

(( ${#ZSH_AUTOSUGGEST_STRATEGY} )) || ZSH_AUTOSUGGEST_STRATEGY=(history completion)
: ${ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE:=20}

# fzf-tab must load before plugins that wrap or replace completion widgets.
[[ -r "$ZDOTDIR/plugins/fzf-tab/fzf-tab.plugin.zsh" ]] &&
  source "$ZDOTDIR/plugins/fzf-tab/fzf-tab.plugin.zsh"

# Load other plugins, except those loaded explicitly in .zshrc.
for _plugin in "$ZDOTDIR"/plugins/*/*.plugin.zsh(N); do
  [[ $_plugin == */fzf-tab/fzf-tab.plugin.zsh ]] && continue
  [[ $_plugin == */zsh-vi-mode/zsh-vi-mode.plugin.zsh ]] && continue
  [[ $_plugin == */zsh-syntax-highlighting/zsh-syntax-highlighting.plugin.zsh ]] && continue
  source "$_plugin"
done
unset _plugin

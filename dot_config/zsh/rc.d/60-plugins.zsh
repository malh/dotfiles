# ══════════════════════════════════════════════════════════════════════════════
# rc.d/60-plugins.zsh — Plugin loader
# Must run after compinit and before tool integrations.
# Plugins live in plugins/ as third-party plugin directories.
# zsh-syntax-highlighting is loaded separately in .zshrc after tool integrations.
# ══════════════════════════════════════════════════════════════════════════════

# ── Pre-load config ───────────────────────────────────────────────────────────
# Plugin options must be set before the plugin file is sourced.

ZSH_AUTOSUGGEST_STRATEGY=(history)   # source suggestions from command history

# fzf-tab must load before plugins that wrap or replace completion widgets.
[[ -r "$ZDOTDIR/plugins/fzf-tab/fzf-tab.plugin.zsh" ]] &&
  source "$ZDOTDIR/plugins/fzf-tab/fzf-tab.plugin.zsh"

# Load other plugins, except zsh-syntax-highlighting which must run last.
for _plugin in "$ZDOTDIR"/plugins/*/*.plugin.zsh(N); do
  [[ $_plugin == */fzf-tab/fzf-tab.plugin.zsh ]] && continue
  [[ $_plugin == */zsh-syntax-highlighting/zsh-syntax-highlighting.plugin.zsh ]] && continue
  source "$_plugin"
done
unset _plugin

# ══════════════════════════════════════════════════════════════════════════════
# rc.d/10-path.zsh — PATH construction
# Sourced first so subsequent modules (env, aliases, completions) see user tools.
# typeset -U deduplicates; entries higher in the array take precedence.
# ══════════════════════════════════════════════════════════════════════════════

typeset -gU path PATH

typeset -a _zsh_path_entries=(
  "$HOME/.local/bin"                                # user-local scripts and binaries (highest priority)
  "$HOME/.atuin/bin"                                # Atuin official installer
  "$HOME/.cargo/bin"                                # Rust and Cargo-installed commands
  "${XDG_CONFIG_HOME:-$HOME/.config}/rex/bin"       # Rex terminal helper scripts (rex-status)
  "${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims" # mise-managed tool shims (replaced by real dirs on mise activate)
)

for _p in \
  /opt/homebrew/opt/python@3.14/libexec/bin \
  /opt/homebrew/bin \
  /home/linuxbrew/.linuxbrew/bin; do
  [[ -d $_p ]] && _zsh_path_entries+=("$_p")
done

path=("${_zsh_path_entries[@]}" $path)
unset _zsh_path_entries _p

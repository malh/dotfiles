# ══════════════════════════════════════════════════════════════════════════════
# rc.d/10-path.zsh — PATH construction
# Sourced first so subsequent modules (env, aliases, completions) see user tools.
# typeset -U deduplicates; entries higher in the array take precedence.
# ══════════════════════════════════════════════════════════════════════════════

typeset -gU path PATH

path=(
  "$HOME/.local/bin"                                # user-local scripts and binaries (highest priority)
  "$HOME/.cargo/bin"                                # Rust and Cargo-installed commands
  "${XDG_CONFIG_HOME:-$HOME/.config}/rex/bin"       # Rex terminal helper scripts (rex-status)
  "${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims" # mise-managed tool shims (replaced by real dirs on mise activate)
  "/opt/homebrew/opt/python@3.14/libexec/bin"       # unversioned Homebrew python and pip
  "/opt/homebrew/bin"                               # Homebrew commands, including python3 and pip3
  $path
)

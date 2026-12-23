# ══════════════════════════════════════════════════════════════════════════════
# rc.d/40-completions.zsh — Completion system configuration
# Sets up fpath and completion styles. Must run before compinit in .zshrc.
# fpath order matters: entries prepended last have highest priority.
# ══════════════════════════════════════════════════════════════════════════════

# ── fpath ─────────────────────────────────────────────────────────────────────

typeset -gU fpath FPATH

# Find Homebrew completion directories on Apple Silicon, Intel, and custom installs.
typeset -ga _zsh_completion_dirs=()
typeset -a _zsh_brew_site_dirs=()
typeset -a _zsh_community_dirs=()
typeset _brew_prefix _completion_dir
if (( $+commands[brew] )); then
  _brew_prefix=${HOMEBREW_PREFIX:-${commands[brew]:h:h}}
fi
for _completion_dir in \
  "${_brew_prefix:+$_brew_prefix/share/zsh/site-functions}" \
  /opt/homebrew/share/zsh/site-functions \
  /usr/local/share/zsh/site-functions; do
  [[ -n $_completion_dir && -d $_completion_dir ]] || continue
  (( ${_zsh_brew_site_dirs[(Ie)$_completion_dir]} )) || _zsh_brew_site_dirs+=("$_completion_dir")
done

# zsh-completions — community-maintained collection (lower priority than formula completions).
# Prefer the plugin submodule; fall back to the brew-installed copy.
if [[ -d "$ZDOTDIR/plugins/zsh-completions/src" ]]; then
  _zsh_community_dirs+=("$ZDOTDIR/plugins/zsh-completions/src")
else
  for _completion_dir in \
    "${_brew_prefix:+$_brew_prefix/share/zsh-completions}" \
    /opt/homebrew/share/zsh-completions \
    /usr/local/share/zsh-completions; do
    [[ -n $_completion_dir && -d $_completion_dir ]] || continue
    _zsh_community_dirs+=("$_completion_dir")
    break
  done
fi

# XDG user site-functions — default target for CLI completion installers (e.g. usage-rs).
_xdg_site_functions="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/site-functions"

# Track external completion dirs for compinit staleness checks and completionctl.
_zsh_completion_dirs=("${_zsh_brew_site_dirs[@]}" "${_zsh_community_dirs[@]}")
if [[ -d $_xdg_site_functions ]]; then
  (( ${_zsh_completion_dirs[(Ie)$_xdg_site_functions]} )) || _zsh_completion_dirs+=("$_xdg_site_functions")
fi

# Local completions directory — highest priority override for _commandname files.
[[ -d "$ZDOTDIR/completions" ]] || mkdir -p -- "$ZDOTDIR/completions"

# Build fpath in highest-to-lowest priority order:
#   1. Local completions ($ZDOTDIR/completions)
#   2. Local autoloaded functions ($ZDOTDIR/functions)
#   3. XDG user site-functions (if present)
#   4. Homebrew formula completions (site-functions)
#   5. Community zsh-completions
#   6. System $fpath
typeset -a _zsh_fpath_prepend=(
  "$ZDOTDIR/completions"
  "$ZDOTDIR/functions"
)
[[ -d $_xdg_site_functions ]] && _zsh_fpath_prepend+=("$_xdg_site_functions")
_zsh_fpath_prepend+=("${_zsh_brew_site_dirs[@]}" "${_zsh_community_dirs[@]}")
fpath=("${_zsh_fpath_prepend[@]}" $fpath)

unset _brew_prefix _completion_dir _xdg_site_functions _zsh_brew_site_dirs _zsh_community_dirs _zsh_fpath_prepend

# ── Styles ────────────────────────────────────────────────────────────────────

typeset -i _zsh_has_fzf_tab=0
[[ -r "$ZDOTDIR/plugins/fzf-tab/fzf-tab.plugin.zsh" ]] && _zsh_has_fzf_tab=1

if (( _zsh_has_fzf_tab )); then
  zstyle ':completion:*' menu no                     # disable zsh menu so fzf-tab owns selection
else
  zstyle ':completion:*' menu select                 # always use the interactive menu
fi

# Three-pass matching: case-insensitive → partial-word (f.b → foo.bar) → substring
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|[._-]=* r:|=*' \
  'l:|=* r:|=*'

zstyle ':completion:*' rehash true                  # pick up newly installed commands without restarting
zstyle ':completion:*' accept-exact '*(N)'          # accept an exact match immediately
zstyle ':completion:*' use-cache on                 # cache results to speed up slow completions
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"

zstyle ':completion:*' list-colors ''               # colour file entries using LS_COLORS
zstyle ':completion:*' group-name ''                # group candidates by tag (files, commands, etc.)
zstyle ':completion:*' verbose yes                  # show descriptions alongside candidates
zstyle ':completion:*' file-sort name               # sort files alphabetically
zstyle ':completion:*' special-dirs true            # include . and .. in directory completions
zstyle ':completion:*' squeeze-slashes true         # collapse // to / in paths

if (( _zsh_has_fzf_tab )); then
  zstyle ':completion:*:descriptions' format '[%d]'  # plain group headings (fzf-tab ignores %B/%F)
else
  zstyle ':completion:*:descriptions' format '%B%d%b' # bold group headings
fi
unset _zsh_has_fzf_tab
zstyle ':completion:*:messages'     format '%d'
zstyle ':completion:*:warnings'     format 'No matches for: %d'

zstyle ':completion:*:cd:*'      ignore-parents parent pwd   # don't offer .. back to current dir
zstyle ':completion:*:manuals'   separate-sections true      # group man pages by section number
zstyle ':completion:*:processes' command 'ps -u $USER -o pid,comm -w -w'

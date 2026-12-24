# ══════════════════════════════════════════════════════════════════════════════
# rc.d/30-aliases.zsh — Aliases and shell functions
# Optional replacement and font-tool aliases are guarded so their absence does
# not affect shell startup. Some helpers intentionally require standard macOS tools.
# ══════════════════════════════════════════════════════════════════════════════

# ── ls / eza ──────────────────────────────────────────────────────────────────
# eza is a modern ls replacement with colour and git-status support.
# The ls() wrapper translates traditional -t (sort by time) and -r (reverse)
# flag bundles into eza's named equivalents, and also maps -S/-X to size and
# extension sorting, so common ls muscle memory still works.
if (( $+commands[eza] )); then
  #@desc List files via eza while preserving common ls sort flags.
  ls() {
    local -a out
    for arg; do
      if [[ $arg == -* && $arg != --* ]]; then
        local stripped="$arg"

        if [[ $arg == *t* ]]; then
          stripped="${stripped//t}"
          out+=(--sort modified)
        elif [[ $arg == *S* ]]; then
          stripped="${stripped//S}"
          out+=(--sort size)
        elif [[ $arg == *X* ]]; then
          stripped="${stripped//X}"
          out+=(--sort extension)
        fi

        if [[ $arg == *r* ]]; then
          stripped="${stripped//r}"
          out+=(--reverse)
        fi

        [[ $stripped != '-' ]] && out+=("$stripped")
      else
        out+=("$arg")
      fi
    done
    command eza "${out[@]}"
  }
  #@desc Long listing, including dotfiles.
  # Long listing, including dotfiles.
  alias ll='eza -la'
  #@desc Tree view for the current directory.
  # Tree view for the current directory.
  alias lt='eza --tree'
fi

# ── cat / bat ─────────────────────────────────────────────────────────────────
# bat is a cat replacement with syntax highlighting.
# -p (plain) disables the line-number gutter and pager for pipe/redirect use.
if (( $+commands[bat] )); then
  #@desc Show files with bat in plain mode with paging disabled.
  bat() { command bat -pp "$@" }
  #@desc Use bat as the default cat replacement.
  alias cat='bat'
fi

# ── grep / ripgrep ────────────────────────────────────────────────────────────
# rg respects .gitignore and is significantly faster than grep on large trees.
if (( $+commands[rg] )); then
  #@desc Use ripgrep as the default grep replacement.
  alias grep='rg'
fi

# ── Editor shortcuts ──────────────────────────────────────────────────────────
if (( $+commands[nvim] )); then
  #@desc Open files in Neovim.
  alias vi='nvim'
  #@desc Open files in Neovim.
  alias vim='nvim'
fi

# Open a path in a GUI editor; defaults to the current directory if no argument given.
if [[ $OSTYPE == darwin* ]]; then
  #@desc Open a path in Cursor, defaulting to the current directory.
  cursor() { open "${@:-.}" -a "Cursor" }
  #@desc Open a path in Visual Studio Code, defaulting to the current directory.
  code()   { open "${@:-.}" -a "Visual Studio Code" }
fi

# Create a directory and cd into it in one step.
#@desc Create a directory and change into it.
mkcd() { mkdir -p -- "$1" && cd -- "$1" || return }

# ── Navigation ────────────────────────────────────────────────────────────────
#@desc Change to the parent directory.
# Step up one directory.
alias ..='cd ..'
#@desc Change up two directory levels.
# Step up two directories.
alias ...='cd ../..'
#@desc Change up three directory levels.
# Step up three directories.
alias ....='cd ../../..'

# ── Git ───────────────────────────────────────────────────────────────────────
#@desc Short git command.
# Short `git`.
alias g='git'
#@desc Show compact git status with branch information.
# Compact status with branch and staged/unstaged markers.
alias gs='git status -sb'
#@desc Show unstaged git changes.
# Show unstaged changes.
alias gd='git diff'
#@desc Show staged git changes.
# Show staged changes.
alias gds='git diff --staged'
#@desc Show the recent git commit graph.
# Recent commit graph with branch decorations.
alias gl='git log --oneline --graph --decorate -20'

# ── Shell helpers ─────────────────────────────────────────────────────────────
#@desc Print PATH entries one per line.
# Print PATH entries one per line for easier inspection.
path() { print -l ${(s/:/)PATH} }

#@desc Reload zsh configuration and rebuild completions.
# Invalidate generated completion state so .zshrc performs a full compinit run.
reload() {
  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
  local dump="$cache_dir/zcompdump-${ZSH_VERSION}"
  local stamp="$cache_dir/compinit-full-run-${ZSH_VERSION}.stamp"

  rm -rf -- "$dump" "$dump.zwc" "$stamp" "$cache_dir/init" || return
  _ZSH_SYNC_INIT=1 source "$ZDOTDIR/.zshrc" || return
  rehash
}

# Parse public aliases and functions defined in this file plus their #@desc text.
_aliases_file_entries() {
  awk '
    /^[[:space:]]*#@desc / {
      line = $0
      sub(/^[[:space:]]*#@desc /, "", line)
      desc = line
      next
    }

    /^[[:space:]]*alias[[:space:]]+[^=]+=/ {
      line = $0
      sub(/^[[:space:]]*alias[[:space:]]+/, "", line)
      sub(/=.*/, "", line)
      name = line
      if (name !~ /^_/) {
        print name "\talias\t" desc
      }
      desc = ""
      next
    }

    /^[[:space:]]*[[:alnum:]_.-]+\(\)[[:space:]]*\{/ {
      line = $0
      sub(/^[[:space:]]*/, "", line)
      sub(/\(\)[[:space:]]*\{.*/, "", line)
      name = line
      if (name !~ /^_/) {
        print name "\tfunction\t" desc
      }
      desc = ""
      next
    }

    /^[[:space:]]*$/ { next }
    /^[[:space:]]*#/ { next }
  ' "$ZDOTDIR/rc.d/30-aliases.zsh"
}

# Print the description recorded for a command in 30-aliases.zsh.
_aliases_file_description() {
  local target=$1
  _aliases_file_entries | while IFS=$'\t' read -r name _ desc; do
    [[ $name == "$target" ]] && print -r -- "$desc"
  done
}

# Print a compact command index from 30-aliases.zsh.
_aliases_print_index() {
  local filter=${1:-}
  local name kind desc

  printf '%-12s %-8s %s\n' 'Name' 'Kind' 'Description'
  printf '%-12s %-8s %s\n' '----' '----' '-----------'

  _aliases_file_entries | while IFS=$'\t' read -r name kind desc; do
    [[ -n $filter && $kind != "$filter" ]] && continue

    if [[ $kind == alias ]]; then
      (( $+aliases[$name] )) || continue
    else
      (( $+functions[$name] )) || continue
    fi

    printf '%-12s %-8s %s\n' "$name" "$kind" "$desc"
  done
}

#@desc Show the public commands defined in 30-aliases.zsh.
# Show the public commands defined in 30-aliases.zsh.
alias() {
  if (( $# > 0 )); then
    builtin alias "$@"
    return
  fi

  _aliases_print_index
}

# Inspect functions defined in 30-aliases.zsh.
#@desc List or print public function definitions from 30-aliases.zsh.
afunc() {
  local fn desc

  if (( $# == 0 )); then
    _aliases_print_index function
    return
  fi

  if [[ $1 == '-a' ]]; then
    while IFS=$'\t' read -r fn _ _; do
      (( $+functions[$fn] )) || continue
      desc=$(_aliases_file_description "$fn")
      [[ -n $desc ]] && print -- "$fn: $desc"
      functions -- "$fn"
      print
    done < <(_aliases_file_entries)
    return
  fi

  for fn in "$@"; do
    if ! _aliases_file_entries | awk -F '\t' -v target="$fn" \
        '$2 == "function" && $1 == target { found = 1 } END { exit !found }'; then
      print -u2 -- "afunc: not defined in 30-aliases.zsh: $fn"
      return 1
    fi
    desc=$(_aliases_file_description "$fn")
    [[ -n $desc ]] && print -- "$fn: $desc"
    functions -- "$fn"
  done
}

# ── Clipboard ─────────────────────────────────────────────────────────────────
_clip_copy() {
  if (( $+commands[pbcopy] )); then
    pbcopy
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] && (( $+commands[wl-copy] )); then
    wl-copy
  elif (( $+commands[xclip] )); then
    xclip -selection clipboard
  elif (( $+commands[xsel] )); then
    xsel --clipboard --input
  else
    print -u2 -- "clipboard: no copy tool found (pbcopy, wl-copy, xclip, xsel)"
    return 1
  fi
}

_clip_paste() {
  if (( $+commands[pbpaste] )); then
    pbpaste
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] && (( $+commands[wl-paste] )); then
    wl-paste --no-newline
  elif (( $+commands[xclip] )); then
    xclip -selection clipboard -o
  elif (( $+commands[xsel] )); then
    xsel --clipboard --output
  else
    print -u2 -- "clipboard: no paste tool found (pbpaste, wl-paste, xclip, xsel)"
    return 1
  fi
}

_sys_open() {
  if (( $+commands[open] )); then
    open "$@"
  elif (( $+commands[xdg-open] )); then
    xdg-open "$@"
  else
    print -u2 -- "openpaste: no opener found (open, xdg-open)"
    return 1
  fi
}

#@desc Copy the given arguments to the clipboard without a trailing newline.
# Copy the given arguments exactly, without adding a trailing newline.
c() { print -rn -- "$*" | _clip_copy; }
#@desc Print the current clipboard contents.
# Print the current clipboard contents to stdout.
v() { _clip_paste; }
#@desc Copy a file's contents to the clipboard.
# Copy a file's contents to the clipboard.
cfile() { _clip_copy < "${1:?file required}"; }
#@desc Copy an absolute path to the clipboard.
# Copy an absolute path for a file or directory to the clipboard.
cppath() { print -rn -- "${1:A}" | _clip_copy; }
#@desc Change directory to the path currently stored in the clipboard.
# Change directory to the path currently stored in the clipboard.
cdpaste() { cd -- "$(_clip_paste)"; }
#@desc Open the clipboard contents as a path or URL.
# Open the clipboard contents as a path or URL with the default OS app.
# Older xdg-open rejects `--`, so make a leading dash a relative path instead.
openpaste() {
  local target
  target=$(_clip_paste) || return
  [[ $target == -* ]] && target="./$target"
  _sys_open "$target"
}
#@desc Re-run the previous command and copy its stdout to the clipboard.
# Re-run the previous command and copy its stdout to the clipboard.
# This copies output, not the command text itself.
clastout() { fc -e - | _clip_copy; }

# ── Fonts ─────────────────────────────────────────────────────────────────────
if (( $+commands[fc-list] )); then
  #@desc List installed font families with styles.
  # List installed font families with styles.
  alias fonts='fc-list : family style | sort -u'
  #@desc List installed font family names only.
  # List installed font family names only.
  alias fontnames='fc-list : family | sort -u'
fi

if (( $+commands[fc-match] )); then
  #@desc Show the font chosen for the generic monospace family.
  # Show which font currently satisfies the generic monospace request.
  alias mono='fc-match monospace'
  #@desc Show the font chosen for the generic sans-serif family.
  # Show which font currently satisfies the generic sans-serif request.
  alias sans='fc-match sans-serif'
  #@desc Show the font chosen for the generic serif family.
  # Show which font currently satisfies the generic serif request.
  alias serif='fc-match serif'
  #@desc Print the font file matched for a given pattern or family.
  # Print the font file chosen for a given pattern or family name.
  fontfile() { fc-match -v "${*:?font pattern required}" | rg '^[[:space:]]*file:'; }
fi

if (( $+commands[fc-list] && $+commands[rg] )); then
  #@desc Search installed fonts by family, style, or file path.
  # Search installed fonts by family, style, or file path.
  fontfind() { fc-list : family style file | rg -i -- "${*:?pattern required}"; }
fi

if (( $+commands[fc-scan] )); then
  #@desc Inspect metadata from a font file on disk.
  # Inspect metadata from a specific font file on disk.
  fontscan() { fc-scan "${1:?font file required}"; }
fi

if (( $+commands[fc-cache] )); then
  #@desc Rebuild the fontconfig cache.
  # Rebuild the fontconfig cache after installing or removing fonts.
  alias fontcache='fc-cache -fv'
fi

#@desc Start a simple HTTP server in the current directory.
# Quick HTTP server in the current directory.
serve() { python3 -m http.server "${1:-8000}"; }

# ── Atuin ─────────────────────────────────────────────────────────────────────
if (( $+commands[atuin] )); then
  #@desc Search Atuin history for commands run by AI agents.
  # Opens Atuin's interactive TUI filtered to agent-authored commands and pushes
  # the chosen command onto the prompt buffer. Falls back to plain output when
  # piped or given non-interactive formatting/limit flags.
  atuin-agent() {
    local arg non_interactive=0
    if [[ ! -t 1 ]]; then
      non_interactive=1
    else
      for arg in "$@"; do
        case "$arg" in
          --limit|--limit=*|--cmd-only|--format|--format=*|-f|--style|--style=*|--print0|--human|--delete|--include-duplicates|--help|-h)
            non_interactive=1
            break
            ;;
        esac
      done
    fi

    if (( non_interactive )); then
      command atuin search --author '$all-agent' "$@"
      return
    fi

    local out rc
    out=$(ATUIN_SHELL=zsh command atuin search -i --author '$all-agent' "$@" 3>&1 1>&2 2>&3 3>&-)
    rc=$?
    (( rc != 0 )) && return $rc
    [[ -n $out ]] || return 0

    if [[ $out == __atuin_accept__:* ]]; then
      out=${out#__atuin_accept__:}
    fi
    print -rz -- "$out"
  }
fi

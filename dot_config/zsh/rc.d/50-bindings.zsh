# ══════════════════════════════════════════════════════════════════════════════
# rc.d/50-bindings.zsh — Key bindings and ZLE widgets
# Must run after compinit so the menuselect keymap is available.
# ══════════════════════════════════════════════════════════════════════════════

bindkey -v   # vi insert mode as the default keymap

# Keep a steady block cursor in every vi keymap. Some terminal integrations
# otherwise switch insert mode to a beam cursor.
_set_block_cursor() {
  print -n -- $'\e[2 q'
}
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-init _set_block_cursor
add-zle-hook-widget keymap-select _set_block_cursor

# ── Autoloads ─────────────────────────────────────────────────────────────────

autoload -Uz run-help
autoload -Uz up-line-or-beginning-search    # history search that respects typed prefix
autoload -Uz down-line-or-beginning-search
autoload -Uz smart-insert-last-word         # smarter Alt-. that skips flags

zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N insert-last-word smart-insert-last-word

# ── Custom widgets ────────────────────────────────────────────────────────────

# Toggle sudo prefix on the current command line.
toggle-sudo() {
  if [[ ${BUFFER[1,5]} == "sudo " ]]; then
    BUFFER="${BUFFER[6,-1]}"
    CURSOR=$(( CURSOR > 5 ? CURSOR - 5 : 0 ))
  else
    BUFFER="sudo $BUFFER"
    CURSOR=$(( CURSOR + 5 ))
  fi
}
zle -N toggle-sudo

# Wrap run-help so it can be bound as a ZLE widget.
run-help-widget() {
  local -a words
  words=(${(z)BUFFER})
  (( $#words )) && run-help "$words[1]"
}
zle -N run-help-widget

# ── Bindings ──────────────────────────────────────────────────────────────────

# History — deterministic prefix search; Ctrl-R handles fuzzy Atuin search.
# Bind both normal and application-mode arrow sequences for terminal compatibility.
for _keymap in emacs viins; do
  bindkey -M "$_keymap" '^[[A' up-line-or-beginning-search
  bindkey -M "$_keymap" '^[[B' down-line-or-beginning-search
  bindkey -M "$_keymap" '^[OA'  up-line-or-beginning-search
  bindkey -M "$_keymap" '^[OB'  down-line-or-beginning-search
  bindkey -M "$_keymap" '^P'    up-line-or-beginning-search
  bindkey -M "$_keymap" '^N'    down-line-or-beginning-search
done
unset _keymap

bindkey '^[.'  insert-last-word   # Alt-. — repeat last argument from previous command
bindkey '^Xh'  run-help-widget    # Ctrl-X h — open man page for command under cursor
bindkey '^Xs'  toggle-sudo        # Ctrl-X s — prepend or remove sudo

# Completion menu — navigate with vi-style keys
bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'l' vi-forward-char
bindkey -M menuselect 'i' accept-and-menu-complete   # accept selection and stay in the menu

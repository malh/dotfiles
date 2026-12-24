#!/usr/bin/env zsh
# Hermetic integration test suite for malh/dotfiles.
# Applies the chezmoi source tree into an isolated ephemeral $HOME and verifies:
#   1. .chezmoiignore keeps repo-only files out of $HOME
#   2. .chezmoiexternal.toml plugins & symlinks materialize cleanly
#   3. Interactive Zsh boots cleanly with zero stderr noise and expected contracts
#   4. Rex OSC 7501 helper (rex-status) & shell integration work as expected
#   5. Interactive startup latency stays within budget

set -euo pipefail
zmodload zsh/datetime

REPO_ROOT=${0:A:h:h}
TMP_HOME=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-test.XXXXXX")
trap 'rm -rf -- "$TMP_HOME"' EXIT

pass() { print -r -- "PASS: $1"; }
fail() { print -u2 -r -- "FAIL: $1"; exit 1; }

# ── 1. Hermetic chezmoi apply into clean $TMP_HOME ────────────────────────────
print -- "=== 1. Hermetic chezmoi apply ==="
: > "$TMP_HOME/.chezmoi-test.toml"
CHEZMOI_SKIP_HOOKS=1 chezmoi apply \
  --config "$TMP_HOME/.chezmoi-test.toml" \
  --source "$REPO_ROOT" \
  --destination "$TMP_HOME" \
  --persistent-state "$TMP_HOME/.chezmoistate.boltdb" \
  --cache "$TMP_HOME/.chezmoicache" \
  --no-tty \
  --force

# Ensure repo-only files did NOT deploy to $TMP_HOME
for forbidden in .betterleaks.toml .coderabbit.yaml .github .gitignore LICENSE README.md hk.pkl mise.lock mise.toml tests; do
  [[ ! -e "$TMP_HOME/$forbidden" ]] || fail "Repo-only file leaked into \$HOME: $forbidden"
done
pass "repo-only files excluded by .chezmoiignore"

# Ensure key managed files & externals exist
for expected in \
  .zshenv \
  .config/zsh/.zshrc \
  .config/zsh/.zprofile \
  .config/zsh/rc.d/10-path.zsh \
  .config/zsh/rc.d/20-env.zsh \
  .config/zsh/rc.d/30-aliases.zsh \
  .config/zsh/rc.d/40-completions.zsh \
  .config/zsh/rc.d/50-bindings.zsh \
  .config/zsh/rc.d/60-plugins.zsh \
  .config/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh \
  .config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh \
  .config/zsh/plugins/zsh-vi-mode/zsh-vi-mode.plugin.zsh \
  .config/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  .config/rex/init.lua \
  .config/rex/bin/rex-status \
  .config/nvim/init.lua \
  .config/nvim/nvim-pack-lock.json \
  .config/git/config \
  .config/git/ignore \
  .config/git/attributes \
  .config/mise/config.toml \
  .config/mise/mise.lock \
  .local/bin/mise-sync-completions \
  .local/bin/git-diff-pager; do
  [[ -e "$TMP_HOME/$expected" ]] || fail "Expected managed file missing: $expected"
done
[[ -L "$TMP_HOME/.config/nvim/plugin/rex-resume.lua" ]] || fail "Neovim rex-resume symlink missing"
[[ -r "$TMP_HOME/.config/nvim/plugin/rex-resume.lua" ]] || fail "Neovim rex-resume symlink target unreadable"
[[ -x "$TMP_HOME/.local/bin/mise-sync-completions" ]] || fail "mise-sync-completions not executable"
[[ -x "$TMP_HOME/.local/bin/git-diff-pager" ]] || fail "git-diff-pager not executable"
[[ -x "$TMP_HOME/.config/rex/bin/rex-status" ]] || fail "rex-status not executable"
[[ ! -e "$TMP_HOME/.config/zsh/plugins/zsh-vi-mode/tests" ]] || fail "Plugin tests/ was not excluded by .chezmoiexternal.toml"
[[ ! -e "$TMP_HOME/.config/zsh/plugins/zsh-syntax-highlighting/images" ]] || fail "Plugin images/ was not excluded by .chezmoiexternal.toml"
pass "all managed files, externals, symlinks, and executables verified"

# ── 2. Clean interactive Zsh boot & behavioral contracts ──────────────────────
print -- "\n=== 2. Interactive Zsh behavioral checks ==="
stderr_file="$TMP_HOME/zsh.stderr"
if ! env -i HOME="$TMP_HOME" USER="${USER:-tester}" LOGNAME="${USER:-tester}" SHELL="$(whence -p zsh)" \
  TERM=xterm-256color PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
  zsh -l -i -c '
    check() {
      if ! eval "$2"; then
        print -u2 -r -- "ASSERT FAILED: $1"
        return 1
      fi
    }
    check "ZDOTDIR" "[[ \$ZDOTDIR == \"\$HOME/.config/zsh\" ]]" || exit 1
    check "PATH local/bin" "[[ \$PATH == *\"\$HOME/.local/bin\"* ]]" || exit 1
    check "PATH rex/bin" "[[ \$PATH == *\"\$HOME/.config/rex/bin\"* ]]" || exit 1
    check "PATH mise/shims" "[[ \$PATH == *\"\$HOME/.local/share/mise/shims\"* ]]" || exit 1
    check "core functions" "(( \$+functions[mkcd] && \$+functions[reload] && \$+functions[afunc] && \$+functions[compdef] ))" || exit 1
    check "alias index" "alias | grep -q mkcd" || exit 1
    check "afunc index" "afunc | grep -q reload" || exit 1
    check "up-arrow prefix search" "[[ \$(bindkey -M viins \"^[[A\") == *up-line-or-beginning-search ]]" || exit 1
    check "ctrl-p prefix search" "[[ \$(bindkey -M viins \"^P\") == *up-line-or-beginning-search ]]" || exit 1
    check "zsh-vi-mode initialized" "[[ \${ZVM_INIT_DONE:-} == true && \${ZVM_CURSOR_STYLE_ENABLED:-} == false ]]" || exit 1
    check "tab -> fzf-tab-complete" "[[ \$(bindkey -M viins \"^I\") == *fzf-tab-complete ]]" || exit 1
    check "menuselect vi nav" "[[ \$(bindkey -M menuselect h) == *vi-backward-char ]]" || exit 1
    check "autosuggest strategy" "[[ \"\${ZSH_AUTOSUGGEST_STRATEGY[*]}\" == \"history completion\" ]]" || exit 1
    check "autosuggest max buffer" "[[ \${ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE:-} == 20 ]]" || exit 1
    check "zsh-syntax-highlighting" "[[ -n \${ZSH_HIGHLIGHT_VERSION:-} ]]" || exit 1
    check "no leaked init helpers" "(( ! \$+functions[_source_cached_init] && ! \$+functions[_zsh_run_deferred] && ! \$+functions[_zsh_init_atuin] ))" || exit 1
  ' 2>"$stderr_file"; then
  cat "$stderr_file" >&2
  fail "Interactive Zsh behavioral assertion failed"
fi
if [[ -s $stderr_file ]]; then
  cat "$stderr_file" >&2
  fail "Interactive Zsh produced unexpected stderr output"
fi
pass "clean interactive Zsh boot (zero stderr, all bindings & plugins active)"

# Verify Rex integration activates when REX_BLOCK is set
env -i HOME="$TMP_HOME" USER="${USER:-tester}" LOGNAME="${USER:-tester}" SHELL="$(whence -p zsh)" \
  TERM=xterm-256color PATH="/usr/bin:/bin:/usr/sbin:/sbin" REX_BLOCK="test-block" \
  zsh -l -i -c '
    set -e
    [[ $BROWSER == "rex open" ]]
    (( $+functions[rex_status] && $+functions[rex_run] && $+functions[rex_fleet] && $+functions[rex_watch] ))
  ' 2>"$stderr_file"
[[ ! -s $stderr_file ]] || { cat "$stderr_file" >&2; fail "Rex Zsh integration emitted stderr"; }
pass "Rex shell integration activates cleanly under REX_BLOCK"

# Verify Atuin + zsh-vi-mode + zsh-autosuggestions integration hermetically
stub_bin="$TMP_HOME/.stub-bin"
mkdir -p -- "$stub_bin"
cat <<'EOF' > "$stub_bin/atuin"
#!/bin/sh
if [ "$1" = "init" ] && [ "$2" = "zsh" ]; then
  cat <<'ZEOF'
_zsh_autosuggest_strategy_atuin() {
  suggestion=""
}
if [ -n "${ZSH_AUTOSUGGEST_STRATEGY:-}" ]; then
  ZSH_AUTOSUGGEST_STRATEGY=("atuin" "${ZSH_AUTOSUGGEST_STRATEGY[@]}")
else
  ZSH_AUTOSUGGEST_STRATEGY=("atuin")
fi
_atuin_search() { :; }
_atuin_search_viins() { :; }
zle -N atuin-search _atuin_search
zle -N atuin-search-viins _atuin_search_viins
bindkey -M emacs '^r' atuin-search
bindkey -M viins '^r' atuin-search-viins
bindkey -M vicmd '/' atuin-search
ZEOF
fi
EOF
chmod +x "$stub_bin/atuin"

if ! env -i HOME="$TMP_HOME" USER="${USER:-tester}" LOGNAME="${USER:-tester}" SHELL="$(whence -p zsh)" \
  TERM=xterm-256color PATH="$stub_bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  zsh -l -i -c '
    check() {
      if ! eval "$2"; then
        print -u2 -r -- "ASSERT FAILED: $1"
        return 1
      fi
    }
    check "zvm initialized with atuin" "[[ \${ZVM_INIT_DONE:-} == true ]]" || exit 1
    check "atuin hooked into zvm_after_init_commands" "(( \${zvm_after_init_commands[(Ie)_zsh_init_atuin]} ))" || exit 1
    check "atuin autosuggest strategy" "[[ \"\${ZSH_AUTOSUGGEST_STRATEGY[*]}\" == \"atuin history completion\" ]]" || exit 1
    check "viins Ctrl-R -> atuin-search-viins" "[[ \$(bindkey -M viins \"^R\") == *atuin-search-viins ]]" || exit 1
    check "vicmd / -> atuin-search" "[[ \$(bindkey -M vicmd \"/\") == *atuin-search ]]" || exit 1
    check "viins up-arrow preserved" "[[ \$(bindkey -M viins \"^[[A\") == *up-line-or-beginning-search ]]" || exit 1
    check "viins Ctrl-P preserved" "[[ \$(bindkey -M viins \"^P\") == *up-line-or-beginning-search ]]" || exit 1
    reload
    check "reload preserves autosuggest strategy without duplicates" "[[ \"\${ZSH_AUTOSUGGEST_STRATEGY[*]}\" == \"atuin history completion\" ]]" || exit 1
    check "reload preserves viins Ctrl-R" "[[ \$(bindkey -M viins \"^R\") == *atuin-search-viins ]]" || exit 1
  ' 2>"$stderr_file"; then
  cat "$stderr_file" >&2
  fail "Atuin + zsh-vi-mode integration check failed"
fi
if [[ -s $stderr_file ]]; then
  cat "$stderr_file" >&2
  fail "Atuin + zsh-vi-mode check emitted stderr"
fi
rm -rf -- "$stub_bin"
pass "Atuin + zsh-vi-mode + zsh-autosuggestions integration verified"

# Verify reload works cleanly
env -i HOME="$TMP_HOME" USER="${USER:-tester}" LOGNAME="${USER:-tester}" SHELL="$(whence -p zsh)" \
  TERM=xterm-256color PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
  zsh -l -i -c 'reload' 2>"$stderr_file"
[[ ! -s $stderr_file ]] || { cat "$stderr_file" >&2; fail "reload emitted stderr"; }
pass "reload rebuilds caches cleanly"

# ── 3. Rex OSC 7501 emitter check ─────────────────────────────────────────────
print -- "\n=== 3. rex-status OSC 7501 check ==="
osc_out=$("$TMP_HOME/.config/rex/bin/rex-status" working --app "ci test" --msg "hello world")
expected_b64=$(printf '%s' "hello world" | base64 | tr -d '\r\n')
[[ $osc_out == $'\033]7501;state=working:app=ci-test:msg='"$expected_b64"$'\033\\' ]] || \
  fail "Unexpected rex-status OSC 7501 output: ${(q+)osc_out}"
pass "rex-status OSC 7501 payload & base64 encoding verified"

# ── 4. Startup latency check (warmed cache) ───────────────────────────────────
print -- "\n=== 4. Startup latency telemetry ==="
local -a times=()
local i t0 dt
for (( i = 1; i <= 5; i++ )); do
  t0=$EPOCHREALTIME
  env -i HOME="$TMP_HOME" USER="${USER:-tester}" LOGNAME="${USER:-tester}" SHELL="$(whence -p zsh)" \
    TERM=xterm-256color PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
    zsh -l -i -c exit >/dev/null 2>&1
  dt=$(( (EPOCHREALTIME - t0) * 1000 ))
  times+=($dt)
done
sorted=(${(n)times})
median=$sorted[3]
printf "Isolated Zsh startup (5 runs): min=%.1fms  median=%.1fms  max=%.1fms\n" "$sorted[1]" "$median" "$sorted[5]"
(( median < 250 )) || fail "Startup latency regressed above 250ms budget: ${median}ms"
pass "startup latency within budget (<250ms)"

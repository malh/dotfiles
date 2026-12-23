# Rex terminal shell integration (sourced from ~/.config/zsh/.zshrc).
# Only activates when running inside a Rex terminal pane.

if [[ -n "${REX_BLOCK:-}" ]]; then
  export BROWSER='rex open'

  # Emit a spec-compliant OSC 7501 Program Status sequence.
  # Usage: rex_status <idle|working|done|blocked|error> [message] [app]
  rex_status() {
    local state="${1:-idle}"
    local msg="${2:-}"
    local app="${3:-zsh}"
    local safe_app="${app//[^A-Za-z0-9_.,+\/=-]/-}"
    local payload="state=${state}:app=${safe_app}"

    if [[ -n "$msg" ]]; then
      local clean_msg="${msg//$'\n'/ }"
      clean_msg="${clean_msg//$'\r'/ }"
      local b64
      b64=$(printf '%s' "$clean_msg" | base64 | tr -d '\r\n')
      payload="${payload}:msg=${b64}"
    fi

    printf '\033]7501;%s\033\\' "$payload" > /dev/tty 2>/dev/null || printf '\033]7501;%s\033\\' "$payload"
  }

  # Run a command with automatic OSC 7501 working -> done/error reporting.
  # Example: rex_run mise run ci
  rex_run() {
    if (( $# == 0 )); then
      echo "usage: rex_run <command> [args...]" >&2
      return 2
    fi
    local app="$1"
    local cmd_text="$*"
    local start_ts=$SECONDS
    rex_status working "$cmd_text" "$app"
    "$@"
    local rc=$?
    local elapsed=$(( SECONDS - start_ts ))
    if (( rc == 0 )); then
      rex_status done "${cmd_text} (${elapsed}s)" "$app"
    else
      rex_status error "${cmd_text} failed (exit ${rc}, ${elapsed}s)" "$app"
    fi
    return $rc
  }

  # Convenience launchers for global Rex scripts
  rex_fleet() {
    rex do "${XDG_CONFIG_HOME:-$HOME/.config}/rex/scripts/fleet.lua" --all "$@"
  }

  rex_watch() {
    rex do "${XDG_CONFIG_HOME:-$HOME/.config}/rex/scripts/notify.lua" --all "$@"
  }
fi

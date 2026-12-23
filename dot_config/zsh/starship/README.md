# starship/

Starship prompt configuration lives here.

Files:

- `starship.toml` — prompt layout, colors, and module settings

`rc.d/10-env.zsh` points `STARSHIP_CONFIG` at this directory, and `.zshrc` loads Starship only when the `starship` command is installed.

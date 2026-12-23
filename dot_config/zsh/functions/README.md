# functions/

Reusable autoloadable zsh functions live here.

Guidelines:

- Use one public function per file.
- Name the file exactly after the function it defines.
- Prefer this directory for reusable shell helpers that do not need to live inline in `rc.d/30-aliases.zsh`.

Example:

```zsh
# functions/hello
hello() {
  print -- "hello"
}
```

Use it from the shell with:

```zsh
autoload -Uz hello
hello
```

`rc.d/40-completions.zsh` adds this directory to `fpath`, so functions here can be autoloaded on demand.

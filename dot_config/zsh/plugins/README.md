# plugins/

Third-party zsh plugins live here.

Current load order is managed by `rc.d/60-plugins.zsh`:

1. `fzf-tab`
2. other discovered `*.plugin.zsh` files
3. tool integrations from `.zshrc`
4. `zsh-syntax-highlighting` last, after widget integrations

These directories are Git submodules. Initialize them after cloning with:

```zsh
git submodule update --init --recursive
```

Update them deliberately with `git submodule update --remote --merge`, then review
and commit the changed submodule pointers in the parent repository.

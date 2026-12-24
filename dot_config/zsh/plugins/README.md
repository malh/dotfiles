# plugins/

Third-party zsh plugins live here.

Current load order is managed by `rc.d/60-plugins.zsh`:

1. `fzf-tab`
2. other discovered `*.plugin.zsh` files
3. tool integrations from `.zshrc`
4. `zsh-syntax-highlighting` last, after widget integrations

chezmoi downloads these directories from the commits pinned in
`.chezmoiexternal.toml`; `chezmoi apply` installs them.

To update them, run `mise run bump-plugins` in the dotfiles repo, review and commit
the new commit hashes, then run `chezmoi apply --refresh-externals`.

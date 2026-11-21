# dotfiles

personal dotfiles, managed with [dotdrop](https://dotdrop.readthedocs.io)

## layout

- `config.yaml`: every managed path (`dotfiles`) and who gets it (`profiles`). Profiles starting
  with `_` are features; the others are machines, which `include` features.
- `dotfiles/`: the files, under their real names (`~/.config/x` lives in `config/x`).
- `filters.py`: template helpers for configs derived from other configs (needs Python 3.11+).
- `scripts/`: run by dotdrop actions after an install that changed something; must be safe to
  re-run.
- `manual/`, `archive/`: not installed.

## setup

1. Install dotdrop: `uv tool install dotdrop`, or `brew install dotdrop` on macOS.
2. Write `~/.config/dotfiles/local.yaml`, for values that are per machine or must not be
   committed:

   ```yaml
   variables:
     git:
       name: Your Name
       email: you@example.com
       gpgsign: true
       defaultBranch: master
     # only needed by the _services feature
     litellm_master_key: sk-litellm-secret
     fireworks_api_key: fw-...
     # optional
     hunk_radicle: /home/you/dev/hunk-radicle
     notebook:
       moxide: /home/you/notebook/moxide
       root: /home/you/notebook/moxide
   ```

3. Run the first install with the config and profile spelled out:

   ```sh
   dotdrop install -c /path/to/this/repo/config.yaml -p <profile>
   ```

   The installed `~/.zprofile` exports `DOTDROP_CONFIG` and `DOTDROP_PROFILE`, so later commands
   need neither flag. Profiles without the `_cli` feature keep passing them.

## usage

```sh
dotdrop profiles                        # the machines
dotdrop files                           # what this machine gets
dotdrop compare                         # diff the installed files against the repo
dotdrop install                         # apply
dotdrop update ~/.config/niri           # copy local edits back into the repo
dotdrop import -p _niri ~/.config/foo   # start managing foo as part of a feature
dotdrop uninstall -p _plasma            # delete a feature's files from this machine
```

## notes

- Templates use `{{@@ var @@}}` and `{%@@ if x @@%}`; a plain `{{ }}` is left alone.
- `update` skips templated files, and takes a dotfile's `dst` (or `-k key`), not a file inside a
  managed directory.
- `import` rewrites `config.yaml` and drops comments; use `description:` instead.
- A misspelled name under `include:` is only a warning, so check `dotdrop files` after editing
  profiles.
- Dropping a feature from a machine leaves its files behind until `uninstall -p _feature`.

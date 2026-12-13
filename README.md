# dotfiles

Personal dotfiles managed with [dotdrop](https://dotdrop.readthedocs.io).

## Layout

- `config.yaml`:
  - dotfile: A managed path (file or folder).
  - feature: A `profile` prefixed with `_`.
  - machine: A `profile` that is not prefixed.

  Profiles `include` other profiles and/or dotfiles to opt-in to management.
- `dotfiles/`: The files, generally under their real names.
- `dotfiles/_machine`: Machine-specific files, where two machines install different files to the
  same path.
- `dotfiles/_nok`: Plasma coexistence for niri.
- `_noctalia`: independent shell feature for `home`; see `dotfiles/config/noctalia/` and
  `dotfiles/config/niri/noctalia-shell.kdl`. `Mod+Space` opens the Noctalia launcher.
- `_logitech`: Solaar rules for `home`; see [MX Master 4 setup](manual/solaar-mx-master-4.md)
  for the device settings to apply manually.
- `filters.py`: template helpers for configs derived from other configs (needs Python 3.11+).
- `dotfiles/_scripts`, `dotfiles/_nok/scripts`: Idempotent scripts, run by `dotdrop install` when
  new or changed (when opted-in to by profile).
- `manual/`, `archive/`: not installed.

## Setup

1. `uv tool install dotdrop` (or `brew install dotdrop`)
2. Write `~/.config/dotdrop/local.yaml`:
   ```yaml
   variables:
     git:
       name: Your Name
       email: you@example.com
       gpgsign: true
       defaultBranch: master
     # === optional ===
     # everything past this point is optional

     hunk_radicle: /home/you/dev/hunk-radicle
     notebook:
       moxide: /home/you/notebook/moxide
       root: /home/you/notebook/moxide

     # === helix/steel ===

     # Points to helix source tree; iff set, dotdrop will set the env to point to its runtime/ dir.
     # You still need to install helix. If using steel, that's `cargo xtask steel`.
     helix_checkout: /home/you/src/local/helix/helix

     # Points to the local teamtype-helix extension checkout; iff set, dotdrop will configure
     # helix/cog.scm to include it. You still need to install & run `forge install ~/.config/helix`
     helix_steel_teamtype: /home/you/src/local/helix/teamtype-helix

     # With either set, `HELIX_STEEL_CONFIG=~/.config/helix` and `STEEL_JIT=false` are added to
     # ~/.zprofile
   ```

3. First install needs to specify config and profile:

   ```sh
   dotdrop install -c /this/repo/config.yaml -p <profile ('home')>
   ```

   `~/.zprofile` exports `DOTDROP_CONFIG` and `DOTDROP_PROFILE`, so future dotdrop commands don't
   need the flags (unless the `_cli` feature is disabled).

## Helpful Commands

```sh
# list all available profiles
dotdrop profiles

# list all files installed on this machine
dotdrop files

# diff local files against what would be installed
dotdrop compare

# apply updates
dotdrop install

# sync local changes back into the repo
dotdrop update ~/.config/niri/config.kdl

# track a local file as part of a feature
dotdrop import -p _cli ~/.config/foo

# uninstall files belonging to a feature from this machine
dotdrop uninstall -p _nok
```

## Notes

- Templates use `{{@@ var @@}}`/`{%@@ if x @@%}`.
- `update` skips template files; argument is the `dst`, not the path inside the repo.
- `import` rewrites `config.yaml`, dropping comments. `description:` is left alone.
- A typo in `include:` is only a warning.
- Dropping a feature from a machine leaves its files behind until `uninstall -p _feature`.

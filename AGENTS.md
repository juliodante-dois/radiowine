# radiowine agent notes

## Layout
- `VERSION` — `WINE_REF` (pinned Wine tag) and `RADIOWINE_REV` (bump when patches change).
- `patches/` — applied in lexical order with `patch -p1 --forward --fuzz=0`.
  - `0001` owned-window move fix (winex11), authored here.
  - `0002`–`0004` portal file dialogs, verbatim from ExplosBlue/WineDesktopPortal `3fe4f82`.
- `build.sh` — preflight, clone/reset source in `~/.cache/radiowine`, patch, build, install to
  `~/.local/share/radiowine/<ref>-r<rev>`, write `share/radiowine/build-info`, update `current`.

## Rules
- Patches must apply with `--fuzz=0` to the pinned ref.
- No edits to Wine outside `patches/`; every change to Wine is a patch file.
- radiostrap reads `current/bin/wine` and the first line of `current/share/radiowine/build-info`;
  keep both paths stable.

## Bumping Wine
1. Change `WINE_REF` in `VERSION` (reset `RADIOWINE_REV=1`).
2. Run `./build.sh`.
3. Refresh any patch that fails: apply it by hand in `~/.cache/radiowine/src-<ref>`, fix the
   rejects, regenerate it with `git diff` keeping the original header, and rebuild.

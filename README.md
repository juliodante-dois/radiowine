# radiowine

A build script for a patched Wine tuned for Roblox Studio under
[radiostrap](../radiostrap). It builds Wine `wine-11.23` (see `VERSION`) with:

- **Native file dialogs via xdg-desktop-portal.** comdlg32's open/save dialogs and
  folder pickers (`IFileDialog` with `FOS_PICKFOLDERS`, `SHBrowseForFolder`) use the
  desktop's portal FileChooser. This includes Studio's Script Sync
  "Sync with Directory" folder picker.
- **Dock-panel drags.** Owned windows (Studio's dock panels, palettes) are moved by
  win32u's own move loop instead of the window manager, so Studio receives the
  position updates it needs to show dock guides and dock the panel.
- **Hidden viewports.** A hidden 3D child window no longer paints over what replaced it
  (the play-mode viewport covering a script tab).

## Install a prebuilt release

Releases ship an x86_64 tarball built on Ubuntu 24.04, its `.sha256` and `install.sh`.

```sh
curl -fLO https://github.com/juliodante-dois/radiowine/releases/latest/download/install.sh
bash install.sh             # per user: ~/.local/share/radiowine
bash install.sh --system    # all users: /opt/radiowine (uses sudo)
bash install.sh --uninstall wine-11.23-r2 [--system]
```

The installer verifies the SHA-256 before extracting. Verify the build origin with
`gh attestation verify radiowine-x86_64.tar.gz --repo juliodante-dois/radiowine`.
radiostrap prefers the per-user install and falls back to `/opt/radiowine`.

## Build

Dependencies (Arch): `sudo pacman -S --needed base-devel git mingw-w64-gcc`, plus the
usual Wine build dependencies (X11, freetype, etc.). `dbus` headers are needed for the
native dialogs.

```sh
./build.sh            # clone, patch, build, install
./build.sh --help     # --ref TAG, --jobs N, --keep, --uninstall NAME
```

Sources go to `~/.cache/radiowine/src-<ref>`; the result is installed to
`~/.local/share/radiowine/<ref>-r<rev>` and `~/.local/share/radiowine/current` points
at it. `share/radiowine/build-info` holds a one-line description of the build.

## Releases

Push a tag `v<RADIOWINE_REV>-<WINE_REF>` (e.g. `v2-wine-11.23`, must match `VERSION`).
The Release workflow builds Wine, attests the files and publishes the release. CI checks
that every patch applies to the pinned ref with `--fuzz=0` and runs shellcheck.

## Dialog policy

`HKCU\Software\Wine\X11 Driver\FileDialogPortal` = `auto` | `always` | `never`
(default `auto`: use the portal when it is available). radiostrap's
`studio.file_dialog` setting writes this key. `WINE_FORCE_PORTAL=1` in the
environment forces the portal.

## Use with radiostrap

With `runner.kind = "auto"` or `"wine"`, radiostrap detects
`~/.local/share/radiowine/current/bin/wine` and prefers it. Alternatively set
`runner.wine_bin` to a radiowine `bin/wine`.

## Known limits

- umu/Proton does not use this build; only the plain Wine runner does.
- The dock fix lives in winex11, so it needs radiostrap `display = "xwayland"` or
  `"x11"`; it does not apply to winewayland.
- The first full build takes a long time on slow machines (ccache is used when present).

## Credits

- Portal file dialogs: Alexander Wilms (Wine MR !10060), fixes by Arecsu, wow64 call
  table by ExplosBlue; patches 0002–0004 are copied verbatim from
  [ExplosBlue/WineDesktopPortal](https://github.com/ExplosBlue/WineDesktopPortal)
  at commit `3fe4f821665788689dd25d6f56ef58fde4717636`.
- Dock fix idea from TuxBlox.

## License

LGPL-2.1-or-later, like Wine (see `LICENSE`). The vendored portal patches carry no
explicit license of their own; they modify LGPL-licensed Wine files.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). AI-assisted work is fine; say so in your PR.

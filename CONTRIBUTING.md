# Contributing

Be civil: no insults, no pressure, no entitlement.

## AI disclosure

AI-assisted contributions are welcome. **State in your PR or issue whether you used AI**, and which tool. You must understand and have tested what you submit.

## Rules

- Every change to Wine is a file in `patches/`. Do not edit Wine sources elsewhere.
- Patches must apply with `patch -p1 --forward --fuzz=0` to the ref pinned in `VERSION`.
- Bump `RADIOWINE_REV` in `VERSION` when a patch changes. Bumping `WINE_REF` resets it to `1`.
- Keep `current/bin/wine` and `share/radiowine/build-info` stable: radiostrap reads them.
- Patches 0002-0004 are vendored verbatim from ExplosBlue/WineDesktopPortal. Send changes to them upstream when possible.
- Mark behavior you did not verify as unverified.

## Pull requests

1. Open an issue first for large changes.
2. Keep PRs small. Use Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`), subject ≤ 72 chars.
3. Say how you tested it: distro, Wine ref, and what you ran (Studio, file dialog, dock drag).
4. Say whether AI was used.

See `AGENTS.md` for the layout and the Wine bump procedure.

## License

Contributions are licensed LGPL-2.1-or-later, like Wine.

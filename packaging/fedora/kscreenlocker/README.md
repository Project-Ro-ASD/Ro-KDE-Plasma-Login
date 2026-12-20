# kscreenlocker rebuild (Ro lockscreen loader)

Ro-ASD rebuilds Fedora's `kscreenlocker` with the Ro lockscreen loader patch.
Package names stay Fedora's; the release carries a `.roasdN` tag, e.g.
`kscreenlocker-6.8.4-1.roasd2.fc44`.
Without `ro-plasma-login` installed the loader does nothing.

- `kscreenlocker.spec.fedora`: Fedora's unmodified spec of the baseline
- `baseline.json`: Fedora NEVR, Source0 and SHA256, upstream tag
- `apply-ro-asd-spec.py`: adds only the patch, the `.roasdN` release,
  `Recommends: ro-plasma-login`, `Provides: ro-plasma-login-loader = 1`
  and a changelog entry

Build: `tests/check-rebuild-specs.sh` validates the rebuild spec.
Release: `.github/workflows/release-kscreenlocker.yml`, tag
`kscreenlocker-v<Version>-<Release>` (Ro-Infrastructure component
`ro-kscreenlocker`, `tag_prefix` `kscreenlocker-v`).
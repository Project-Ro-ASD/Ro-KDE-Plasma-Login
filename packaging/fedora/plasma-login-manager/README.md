# plasma-login-manager rebuild (Ro greeter loader)

Ro-ASD rebuilds Fedora's `plasma-login-manager` with the Ro greeter loader patch.
Package names stay Fedora's; the release carries a `.roasdN` tag, e.g.
`plasma-login-manager-6.8.4-1.roasd3.fc44`.
Without `ro-plasma-login` installed the loader does nothing.

- `plasma-login-manager.spec.fedora`: Fedora's unmodified spec of the baseline
- `baseline.json`: Fedora NEVR, Source0 and SHA256, upstream tag
- `apply-ro-asd-spec.py`: adds only the patch, the `.roasdN` release,
  `Recommends: ro-plasma-login`, `Provides: ro-plasma-login-loader = 1`
  and a changelog entry

Build: `tests/check-rebuild-specs.sh` validates the rebuild spec.
Release: `.github/workflows/release-plasma-login-manager.yml`, tag
`plasma-login-manager-v<Version>-<Release>` (Ro-Infrastructure component
`ro-plasma-login-manager`, `tag_prefix` `plasma-login-manager-v`).
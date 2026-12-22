# Fedora packaging

`ro-plasma-login.spec` builds a new package `ro-plasma-login` (noarch). `%prep` unpacks the GitHub source archive (tag `v%{version}`) and installs the `ui/common`, `ui/greeter`, and `ui/lockscreen` trees under `/usr/share/ro-plasma-login/`, and `%install` compiles `po/*/ro-plasma-login.po` into `/usr/share/locale/`. The config file `/etc/xdg/ro-plasma-loginrc` is installed as `%config(noreplace)`. Runtime dependency: `ro-theme` (provides `file:///usr/share/ro-theme/qml` imports used by the QML).

It does not replace any Fedora package. The patched `plasma-login-manager` and `kscreenlocker` (packaged separately) load `/usr/share/ro-plasma-login/greeter/Main.qml` and `/usr/share/ro-plasma-login/lockscreen/LockScreen.qml` respectively. `Main.qml` imports `"../common"`, so the three folders must sit side by side.

Local build (Fedora 44 container):
```bash
dnf builddep packaging/fedora/ro-plasma-login.spec
rpmbuild -ba packaging/fedora/ro-plasma-login.spec
```

## Rebase onto a new version

Update `VERSION`, refresh any patches if needed, update the spec `Version`, add a spec changelog entry, run `tests/check-spec.sh`, build in a Fedora 44 container, verify the installed files, bump `VERSION` and release.
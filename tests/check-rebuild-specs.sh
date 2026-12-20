#!/usr/bin/env bash
# For each package copy the .fedora spec to a temp dir, run the apply script,
# assert Release ends with .roasdN, our patch is listed, Recommends ro-plasma-login is present,
# and the patch applies after Fedora's patches with `patch -p1 --fuzz=0` on the tarball.
set -euo pipefail
cd "$(dirname "$0")/.."

check_package() {
    local pkg_name="$1"
    local spec_fedora="$2"
    local apply_script="$3"
    local patch_dir="$4"
    local baseline_json="$5"
    local source0_url="$6"

    echo "=== Checking $pkg_name ==="

    local tmpdir
    tmpdir=$(mktemp -d)
    trap 'rm -rf "$tmpdir"' RETURN

    # Copy the .fedora spec
    cp "$spec_fedora" "$tmpdir/${pkg_name}.spec"

    # Run the apply script
    python3 "$apply_script" "$tmpdir/${pkg_name}.spec"

    # Check Release ends with .roasdN
    local release
    release=$(sed -n 's/^Release: *\(.*\)%{?dist}$/\1/p' "$tmpdir/${pkg_name}.spec")
    if [[ ! "$release" =~ \.roasd[0-9]+$ ]]; then
        echo "FAIL: Release '$release' does not end with .roasdN"
        exit 1
    fi
    echo "  Release: $release ✓"

    # Check our patch is listed
    local patch_count
    patch_count=$(grep -c '^Patch[0-9][0-9][0-9]:' "$tmpdir/${pkg_name}.spec" || true)
    if [[ "$patch_count" -eq 0 ]]; then
        echo "FAIL: No Patch entries found"
        exit 1
    fi
    echo "  Patch entries: $patch_count ✓"

    # Check Recommends ro-plasma-login is present
    if ! grep -q '^Recommends:    ro-plasma-login$' "$tmpdir/${pkg_name}.spec"; then
        echo "FAIL: 'Recommends: ro-plasma-login' not found"
        exit 1
    fi
    echo "  Recommends: ro-plasma-login ✓"

    # Check Provides ro-plasma-login-loader = 1
    if ! grep -q '^Provides:      ro-plasma-login-loader = 1$' "$tmpdir/${pkg_name}.spec"; then
        echo "FAIL: 'Provides: ro-plasma-login-loader = 1' not found"
        exit 1
    fi
    echo "  Provides: ro-plasma-login-loader = 1 ✓"

    # Download the source tarball
    local source0_name
    source0_name=$(python3 -c "import json; print(json.load(open('$baseline_json'))['source0'])")
    local tarball="$tmpdir/$source0_name"
    echo "  Downloading $source0_url..."
    curl -L --max-time 120 -o "$tarball" "$source0_url"

    # Verify SHA256
    local expected_sha256
    expected_sha256=$(python3 -c "import json; print(json.load(open('$baseline_json'))['source0_sha256'])")
    local actual_sha256
    actual_sha256=$(sha256sum "$tarball" | awk '{print $1}')
    if [[ "$actual_sha256" != "$expected_sha256" ]]; then
        echo "FAIL: SHA256 mismatch for $source0_name"
        echo "  Expected: $expected_sha256"
        echo "  Actual:   $actual_sha256"
        exit 1
    fi
    echo "  SHA256 verified ✓"

    # Extract tarball and apply all patches (Fedora's + ours)
    local srcdir="$tmpdir/src"
    mkdir -p "$srcdir"
    tar -xf "$tarball" -C "$srcdir" --strip-components=1

    # Collect all patch files from the spec in order
    local patches=()
    while IFS= read -r line; do
        if [[ "$line" =~ ^Patch([0-9]+):[[:space:]]*(.+)$ ]]; then
            local patch_num="${BASH_REMATCH[1]}"
            local patch_file="${BASH_REMATCH[2]}"
            # Find the patch file - first check in the patch dir, then in fedora/ subdir
            local patch_path
            if [[ -f "$patch_dir/$patch_file" ]]; then
                patch_path="$patch_dir/$patch_file"
            elif [[ -f "$(dirname "$spec_fedora")/fedora/$patch_file" ]]; then
                patch_path="$(dirname "$spec_fedora")/fedora/$patch_file"
            else
                echo "FAIL: Patch file not found: $patch_file"
                exit 1
            fi
            patches+=("$patch_path")
        fi
    done < "$tmpdir/${pkg_name}.spec"

    # Apply all patches in order
    echo "  Applying ${#patches[@]} patches..."
    for patch in "${patches[@]}"; do
        if ! patch -p1 --fuzz=0 -d "$srcdir" < "$patch"; then
            echo "FAIL: Patch $patch did not apply cleanly"
            exit 1
        fi
    done
    echo "  All patches applied cleanly ✓"

    echo "=== $pkg_name: ALL CHECKS PASSED ==="
    echo
}

# Check plasma-login-manager
check_package \
    "plasma-login-manager" \
    "packaging/fedora/plasma-login-manager/plasma-login-manager.spec.fedora" \
    "packaging/fedora/plasma-login-manager/apply-ro-asd-spec.py" \
    "patches/plasma-login-manager" \
    "packaging/fedora/plasma-login-manager/baseline.json" \
    "https://download.kde.org/stable/plasma/6.8.4/plasma-login-manager-6.8.4.tar.xz"

# Check kscreenlocker
check_package \
    "kscreenlocker" \
    "packaging/fedora/kscreenlocker/kscreenlocker.spec.fedora" \
    "packaging/fedora/kscreenlocker/apply-ro-asd-spec.py" \
    "patches/kscreenlocker" \
    "packaging/fedora/kscreenlocker/baseline.json" \
    "https://download.kde.org/stable/plasma/6.8.4/kscreenlocker-6.8.4.tar.xz"

echo "All rebuild spec checks passed."
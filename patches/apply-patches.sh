#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "Usage: $0 <CRDROID_ROOT>"
    exit 1
fi

CRDROID_ROOT="$(cd "$1" && pwd)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

apply_patch() {
    local repo_rel="$1"
    local patch_file="$SCRIPT_DIR/$2"
    local target_dir="$CRDROID_ROOT/$repo_rel"

    if [ ! -d "$target_dir" ]; then
        echo "ERROR: Target directory not found: $target_dir"
        exit 1
    fi

    if git -C "$target_dir" apply --check "$patch_file" 2>/dev/null; then
        echo "[+] Applying $2 -> $repo_rel"
        git -C "$target_dir" apply "$patch_file"
    elif git -C "$target_dir" apply --reverse --check "$patch_file" 2>/dev/null; then
        echo "[=] Already applied: $2 ($repo_rel)"
    else
        echo "ERROR: Patch $2 failed clean check on $repo_rel"
        exit 1
    fi
}

apply_patch "external/wpa_supplicant_8" "external_wpa_supplicant_8.patch"
apply_patch "frameworks/base" "frameworks_base.patch"

echo "All patches processed cleanly."

#!/usr/bin/env bash
# Download, SHA256-verify, and extract proprietary vendor blobs, Moto Camera 5
# prebuilts, and stock GKI 6.1.145 kernel/DTBO/DLKM prebuilts from GitHub Releases.
#
# Usage:
#   ./tools/fetch_blobs.sh                  # extracts into repo root (.)
#   ./tools/fetch_blobs.sh /path/to/crdroid # extracts into target crDroid root
set -euo pipefail

REPO="${SCOUT_REPO:-Gameknight908/crdroid-17-motorola-scout}"
RELEASE_TAG="${SCOUT_BLOBS_TAG:-v1.0-blobs}"
BASE_URL="https://github.com/${REPO}/releases/download/${RELEASE_TAG}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET_DIR="${1:-${TARGET_DIR:-${CRDROID_ROOT:-$REPO_ROOT}}}"

ASSETS=(
    "scout-vendor-blobs-v1.0.tar.gz"
    "scout-motcamera-blobs-v1.0.tar.gz"
    "scout-kernel-prebuilts-v1.0.tar.gz"
)

mkdir -p "$TARGET_DIR"
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

WORK_DIR="${DOWNLOAD_DIR:-$(mktemp -d)}"
CLEANUP_WORK=0
if [ -z "${DOWNLOAD_DIR:-}" ]; then
    CLEANUP_WORK=1
    trap 'rm -rf "$WORK_DIR"' EXIT
fi
mkdir -p "$WORK_DIR"

sha256_verify() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum -c "$1"
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 -c "$1"
    else
        echo "ERROR: Neither sha256sum nor shasum found."
        exit 1
    fi
}

download_with_curl() {
    echo "[*] Downloading release assets via curl from ${BASE_URL}..."
    curl -fL --retry 3 -o "$WORK_DIR/SHA256SUMS.txt" "${BASE_URL}/SHA256SUMS.txt" || return 1
    for asset in "${ASSETS[@]}"; do
        echo "  -> $asset"
        curl -fL --retry 3 -o "$WORK_DIR/$asset" "${BASE_URL}/${asset}" || return 1
    done
    return 0
}

download_with_gh() {
    if ! command -v gh >/dev/null 2>&1; then
        return 1
    fi
    echo "[*] Downloading release assets via GitHub CLI (gh)..."
    gh release download "$RELEASE_TAG" \
        --repo "$REPO" \
        --dir "$WORK_DIR" \
        --clobber \
        --pattern "SHA256SUMS.txt" \
        --pattern "scout-vendor-blobs-v1.0.tar.gz" \
        --pattern "scout-motcamera-blobs-v1.0.tar.gz" \
        --pattern "scout-kernel-prebuilts-v1.0.tar.gz"
}

if command -v curl >/dev/null 2>&1 && download_with_curl; then
    :
elif download_with_gh; then
    :
else
    echo "ERROR: Failed to download ${RELEASE_TAG} assets from ${REPO}."
    echo "  - If the repository is public, ensure curl has network access to GitHub Releases."
    echo "  - If the repository is private, install GitHub CLI (gh) and run 'gh auth login'."
    exit 1
fi

echo "[*] Verifying SHA256 checksums..."
(cd "$WORK_DIR" && sha256_verify SHA256SUMS.txt)

echo "[*] Extracting archives into ${TARGET_DIR}..."
for asset in "${ASSETS[@]}"; do
    echo "  -> Extracting $asset"
    tar -xzf "$WORK_DIR/$asset" -C "$TARGET_DIR"
done

echo "DONE: Proprietary blobs and prebuilt kernel extracted to ${TARGET_DIR}."

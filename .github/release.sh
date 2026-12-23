#!/usr/bin/env bash
# Publish one CI build as a GitHub Release: the files, their SHA-256, and the
# patch list, so the release page says exactly what differs from upstream.
# The channel post is a separate step: .github/announce.sh.
# Usage (in a workflow, GH_TOKEN set): .github/release.sh android|desktop|linux|windows <version> <upstream> <file>...
set -euo pipefail
sha=${RELEASE_SHA:-$GITHUB_SHA}   # an upstream bump may be rebased onto main first

platform=$1 version=$2 upstream=$3
shift 3
case $platform in
    android) title="Android $version" latest=true ;;
    desktop) title="Desktop $version (Manjaro/Arch)" latest=false ;;
    linux) title="Linux $version (any distro)" latest=false ;;
    windows) title="Windows $version" latest=false ;;
    *) echo "unknown platform: $platform" >&2; exit 1 ;;
esac
# Linux and Windows are other builds of the desktop app: same patches.
patches=desktop/patches
[[ $platform == android ]] && patches=android/patches
tag="$platform-v$version-b$GITHUB_RUN_NUMBER"

{
    echo "Stock Telegram ${platform^} $version ($upstream) plus these patches, nothing else:"
    echo
    for p in "$patches"/*.patch; do
        subject=$(awk '/^Subject: /{s=$0; while ((getline l) > 0 && l ~ /^ /) s = s l; print s; exit}' "$p")
        echo "- ${subject#Subject: \[PATCH\] }, +$(grep -c '^+[^+]' "$p") lines ([source]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/blob/$sha/$p))"
    done
    echo
    [[ $platform == desktop ]] && echo 'Install or update (Manjaro/Arch): from a clone of this repo, run `desktop/install.sh --release`.' && echo
    echo "Built by [this workflow run]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID) from commit $sha."
    echo
    echo '```'
    (cd "$(dirname "$1")" && for f in "$@"; do sha256sum "$(basename "$f")"; done)
    echo '```'
} > notes.md

gh release create "$tag" "$@" --target "$sha" --title "$title (build $GITHUB_RUN_NUMBER)" \
    --notes-file notes.md --latest=$latest

echo "RELEASE_TAG=$tag" >> "$GITHUB_ENV"   # for .github/announce.sh

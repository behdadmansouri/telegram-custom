#!/usr/bin/env bash
# The source the Windows build compiles, as one archive: the same patched tree
# as on Linux (build.sh --tree checks the pinned tarball) plus what is
# generated: purple icons, build label, the name in the .exe's properties.
# Runs on Linux in .github/workflows/windows.yml. Needs python pillow + numpy.
# Usage: desktop/windows/tree.sh <out.tar.gz>     Env: TG_CUSTOM_CACHE
set -euo pipefail

out=$(realpath -m "$1")
desktop=$(cd "$(dirname "$0")/.." && pwd)
source "$desktop/UPSTREAM"
"$desktop/build.sh" --tree
tree=${TG_CUSTOM_CACHE:-$HOME/.cache/telegram-custom}/src/tdesktop-$TDESKTOP_VERSION-full

python3 "$desktop/purple.py" "$tree"

replace() {  # file old new: fails when upstream moved the text
    grep -qF "$2" "$tree/$1" || { echo "error: '$2' not found in $1" >&2; exit 1; }
    sed -i "s|$2|$3|g" "$tree/$1"
}
label=dev
[[ -n ${GITHUB_RUN_NUMBER:-} ]] && label=b$GITHUB_RUN_NUMBER
replace Telegram/SourceFiles/boxes/about_box.cpp 'kCustomBuild = "dev";' "kCustomBuild = \"$label\";"
replace Telegram/Resources/winrc/Telegram.rc '"Telegram FZ-LLC"' '"Telegram Custom (unofficial build)"'
replace Telegram/Resources/winrc/Telegram.rc '"Telegram Desktop"' '"Telegram Custom"'

# Linux input method sources: unused on Windows, and full of symlinks.
tar -C "$(dirname "$tree")" -czhf "$out" --exclude=.git \
    --exclude=ThirdParty/{hime,nimf,fcitx5-qt} \
    --transform "s|^$(basename "$tree")|tdesktop|" "$(basename "$tree")"
git -C "$tree" checkout -q .
echo "source: $out ($(du -h "$out" | cut -f1)), build label $label"

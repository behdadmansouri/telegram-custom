#!/usr/bin/env bash
# Fingerprint of an Arch telegram-desktop PKGBUILD's build recipe: depends,
# makedepends, sources and the prepare/build/package functions (and the
# _build_* helpers build() calls since 7.3), with the version, every pinned
# commit (_td_commit, _tg_owt_commit, ...) and the checksums masked. Same
# fingerprint = only the version and pins moved, so desktop/build.sh still
# matches it and the bump can be automatic.
# Usage: .github/pkgbuild-recipe.sh <PKGBUILD>
#          prints: pkgver td_commit sha512 fingerprint
#        .github/pkgbuild-recipe.sh --commits <PKGBUILD>
#          prints the other pins as desktop/UPSTREAM lines (TG_OWT_COMMIT=...)
set -euo pipefail
mode=
[[ $1 == --commits ]] && { mode=commits; shift; }
# shellcheck disable=SC1090
source "$1"
pins=$(compgen -v | grep -E '^_[a-z0-9_]+_commit$' | grep -vx _td_commit || true)
if [[ $mode == commits ]]; then
    for v in $pins; do
        name=${v#_}
        echo "${name^^}=${!v}"
    done
    exit 0
fi
mask="s/$pkgver/@VER@/g; s/$_td_commit/@TD@/g"
for v in $pins; do mask+="; s/${!v}/@${v}@/g"; done
# shellcheck disable=SC2046
fp=$(
    {
        printf 'dep %s\n' "${depends[@]}" | sort
        printf 'make %s\n' "${makedepends[@]}" | sort
        printf 'src %s\n' "${source[@]}"
        declare -f prepare build package $(compgen -A function | grep '^_build_' || true) 2>/dev/null || true
    } | sed "$mask" | sha256sum | cut -c1-16
)
echo "$pkgver $_td_commit ${sha512sums[0]} $fp"

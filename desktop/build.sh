#!/usr/bin/env bash
# Build our Telegram Desktop: pinned upstream tarball + desktop/patches, against
# Manjaro's system libs (the Arch PKGBUILD recipe), installed to its own prefix
# with its own data dir. Never touches the pacman telegram-desktop.
#
# Builds run on GitHub (.github/workflows/desktop.yml); the laptop installs the
# Release (desktop/install.sh --release) and keeps no build tree.
#
# Usage: desktop/build.sh            (CI)
#        desktop/build.sh --tree     (only the patched git tree, for writing a
#                                     patch; see USAGE.md, delete it after)
#        desktop/build.sh --fetch-only
# Env:   JOBS (default 4), TG_API_ID/TG_API_HASH (or put them in .env),
#        KEEP_GOING=1 to collect every compile error in one run
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
source "$here/UPSTREAM"
[[ -f $root/.env ]] && source "$root/.env"

ver=$TDESKTOP_VERSION
# Source + build trees live outside the project: "AI Projects" has a space,
# and gobject-introspection's libtool step splits paths on it.
cache=${TG_CUSTOM_CACHE:-$HOME/.cache/telegram-custom}
src=$cache/src
tree=$src/tdesktop-$ver-full
td=$src/td
bld=$cache/build/desktop
jobs=${JOBS:-4}
# Official snap key; Arch's package uses it with Telegram's blessing (see the
# PKGBUILD comment). Own key from .env wins.
api_id=${TG_API_ID:-611335}
api_hash=${TG_API_HASH:-d524b414d21f4d37f08684c1df41ac9c}

mkdir -p "$src"

# 1. fetch + verify
tarball=$src/tdesktop-$ver-full.tar.gz
if [[ ! -f $tarball ]]; then
    curl -fL --retry 3 -o "$tarball.part" \
        "https://github.com/telegramdesktop/tdesktop/releases/download/v$ver/tdesktop-$ver-full.tar.gz"
    mv "$tarball.part" "$tarball"
fi
echo "$TDESKTOP_SHA512  $tarball" | sha512sum -c --quiet
# Git sources pinned by commit (the Arch PKGBUILD's _*_commit values). One
# shallow fetch of that commit; a rerun with the same pin does nothing.
fetch_git() {  # url dir commit
    local url=$1 dir=$2 commit=$3
    if [[ ! -d $dir/.git ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "$url"
    fi
    if [[ $(git -C "$dir" rev-parse -q --verify HEAD || true) != "$commit" ]]; then
        git -C "$dir" fetch -q --depth 1 origin "$commit"
        git -C "$dir" checkout -q --detach "$commit"
    fi
}
if [[ ${1:-} != --tree ]]; then
    fetch_git https://github.com/tdlib/td.git "$td" "$TD_COMMIT"
    # tg_owt (WebRTC for calls) is built static from source since 7.3, as
    # Arch does: system abseil and libsrtp, bundled libyuv and sframe.
    fetch_git https://github.com/desktop-app/tg_owt.git "$src/tg_owt" "$TG_OWT_COMMIT"
    if [[ -e $src/tg_owt/src/third_party/abseil-cpp ]]; then
        git -C "$src/tg_owt" rm -q src/third_party/{abseil-cpp,libsrtp}
        git -C "$src/tg_owt" submodule set-url src/third_party/libyuv https://gitlab.com/chromiumsrc/libyuv.git
        git -C "$src/tg_owt" submodule set-url src/third_party/sframe/src https://github.com/cisco/sframe.git
    fi
    git -C "$src/tg_owt" submodule update -q --init
    # The Rust parts (lottie, wallet, speech, math, markdown), linked into one
    # static archive tdesktop_rust, as upstream's snap and Arch do.
    fetch_git https://github.com/dkaraush/tlottie.git "$src/tlottie" "$TLOTTIE_COMMIT"
    fetch_git https://github.com/i582/wallet-engine.git "$src/wallet-engine" "$WALLET_ENGINE_COMMIT"
    fetch_git https://github.com/dkaraush/tinyasr.git "$src/tinyasr" "$TINYASR_COMMIT"
    fetch_git https://github.com/dkaraush/tinylid.git "$src/tinylid" "$TINYLID_COMMIT"
    fetch_git https://github.com/desktop-app/tmath.git "$src/tmath" "$TMATH_COMMIT"
    fetch_git https://github.com/desktop-app/tmarkdown.git "$src/tmarkdown" "$TMARKDOWN_COMMIT"
fi
[[ ${1:-} == --fetch-only ]] && exit 0

# 2. unpack into a git tree (tag "upstream") so patches are plain git commits
if [[ ! -d $tree/.git ]]; then
    tar -C "$src" -xzf "$tarball"
    git -C "$tree" init -q
    git -C "$tree" add -A
    git -C "$tree" -c user.name=upstream -c user.email=upstream@localhost commit -qm "tdesktop $ver"
    git -C "$tree" tag upstream
fi

# 3. re-apply the patch series from scratch. Refuse on uncommitted work: that
#    is a patch being written, export it first (see USAGE.md).
if [[ -n $(git -C "$tree" status --porcelain) ]]; then
    echo "error: $tree has uncommitted changes" >&2
    exit 1
fi
git -C "$tree" checkout -q -B custom upstream
shopt -s nullglob
patches=("$here"/patches/*.patch)
if (( ${#patches[@]} )); then
    git -C "$tree" -c user.name=custom -c user.email=custom@localhost am -q "${patches[@]}"
fi
echo "patches: ${#patches[@]}"
if [[ ${1:-} == --tree ]]; then
    echo "patched tree: $tree (branch custom; tag upstream = stock)"
    exit 0
fi
# The "What's custom" page (patch 0014) reads its cards from cards/, so the texts
# have one home for both apps. Its "before" logo is the stock one: copied here,
# ahead of the recolouring.
res=$tree/Telegram/Resources
python3 "$root/cards/build.py" desktop "$res/custom/whats-custom.json"
cp "$res/art/logo_256_no_margin.png" "$res/custom/telegram-logo.png"
# Purple logo: generated from the stock PNGs, committed so the tree stays clean.
python3 "$here/purple.py" "$tree"
# Build label after the version text (patch 0007): b<CI run number>, "dev"
# outside CI. Only about_box.cpp changes, so ccache misses just that file.
label=dev
[[ -n ${GITHUB_RUN_NUMBER:-} ]] && label=b$GITHUB_RUN_NUMBER
about=$tree/Telegram/SourceFiles/boxes/about_box.cpp
grep -q 'kCustomBuild = "dev";' "$about" || { echo "error: kCustomBuild placeholder not found in $about" >&2; exit 1; }
sed -i "s/kCustomBuild = \"dev\";/kCustomBuild = \"$label\";/" "$about"
echo "build label: $label"
git -C "$tree" add Telegram/Resources/custom
git -C "$tree" -c user.name=custom -c user.email=custom@localhost commit -qam "generated: cards, purple icons, build label"

# ccache when present (CI always has it).
launcher=()
command -v ccache > /dev/null && launcher=(
    -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache)

# 4. bundled deps, each built once (the PKGBUILD's _build_* functions)
# 4a. tdesktop_rust: one crate re-exporting the Rust libs, plus their C headers
rust=$src/tdesktop_rust
if [[ ! -d $rust/install ]]; then
    if [[ ! -f $src/wallet-engine/.patched ]]; then
        # Telegram's wallet bindings depend on the patched wallet-engine API
        patch -d "$src/wallet-engine" -Np1 -i "$tree/Telegram/ThirdParty/patches/wallet-engine.patch"
        touch "$src/wallet-engine/.patched"
    fi
    install -Dm644 "$tree"/Telegram/ThirdParty/patches/tdesktop_rust/Cargo.{toml,lock} -t "$rust/"
    install -Dm644 "$here/tdesktop-rust.lib.rs" "$rust/src/lib.rs"
    (
        cd "$rust"
        export CARGO_PROFILE_RELEASE_LTO=true CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1
        cargo rustc --locked --lib --release --crate-type staticlib,cdylib
        install -Dm644 target/release/libtdesktop_rust.a -t install/lib/
        install -Dm644 ../tlottie/include/tlottie.h -t install/include/tlottie/
        install -Dm644 ../tinyasr/include/tinyasr.h -t install/include/tinyasr/
        install -Dm644 ../tinylid/include/tinylid.h -t install/include/tinylid/
        install -Dm644 ../tmath/include/tmath.h -t install/include/tmath/
        cp -r ../tmath/replay/. install/include/tmath/
        install -Dm644 ../tmarkdown/include/tmarkdown.h -t install/include/tmarkdown/
        install -d install/include/wallet_engine
        cargo run --locked --manifest-path ../wallet-engine/bindgen/cpp/bindgen/Cargo.toml -- \
            --library --out-dir install/include/wallet_engine \
            target/release/libtdesktop_rust.so
    )
fi

# 4b. tde2e (end-to-end call encryption lib from tdlib)
if [[ ! -d $td/install ]]; then
    cmake -S "$td" -B "$td/build" -G Ninja -DCMAKE_BUILD_TYPE=Release "${launcher[@]}" \
        -DCMAKE_INSTALL_PREFIX="$td/install" -DCMAKE_INSTALL_LIBDIR=lib \
        -Wno-dev -DTD_E2E_ONLY=ON
    cmake --build "$td/build" -j "$jobs"
    cmake --install "$td/build"
fi

# 4c. tg_owt, static (upstream supports only static builds)
owt=$src/tg_owt
if [[ ! -d $owt/install ]]; then
    cmake -S "$owt" -B "$owt/build" -G Ninja -DCMAKE_BUILD_TYPE=Release "${launcher[@]}" \
        -DCMAKE_INSTALL_PREFIX="$owt/install" -DCMAKE_INSTALL_LIBDIR=lib \
        -DBUILD_SHARED_LIBS=OFF
    cmake --build "$owt/build" -j "$jobs"
    cmake --install "$owt/build"
fi

# 5. configure + build. Locally memory-capped: the kernel OOM killer here
#    prefers Electron apps (Claude) over the compiler, see PC Manager
#    oom_kills_claude.md.
cmake -S "$tree" -B "$bld" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_INSTALL_LIBEXECDIR=lib \
    "${launcher[@]}" \
    -Dtde2e_DIR="$td/install/lib/cmake/tde2e" \
    -Dtg_owt_DIR="$owt/install/lib/cmake/tg_owt" \
    -DCMAKE_PREFIX_PATH="$rust/install" \
    -DDESKTOP_APP_USE_PACKAGED_FONTS=ON \
    -DTDESKTOP_API_ID="$api_id" \
    -DTDESKTOP_API_HASH="$api_hash"
keep=()
[[ -n ${KEEP_GOING:-} ]] && keep=(-- -k 0)
if [[ -n ${CI:-} ]]; then
    cmake --build "$bld" -j "$jobs" "${keep[@]}"
else
    systemd-run --user --scope --quiet -p MemoryHigh=7G -p MemoryMax=9G \
        cmake --build "$bld" -j "$jobs" "${keep[@]}"
fi

# 6. stage the install; locally, swap it in (desktop/install.sh keeps the
#    previous build for rollback). CI tars the stage instead.
stage=$cache/stage
rm -rf "$stage"
DESTDIR="$stage" cmake --install "$bld" > /dev/null
[[ -n ${CI:-} ]] || "$here/install.sh" "$stage"

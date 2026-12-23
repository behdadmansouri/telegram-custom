#!/bin/sh
# Install or update Telegram Custom on any common 64-bit Linux, without root.
# Paste into a terminal (the same line updates it later):
#
#   (curl -fsSL https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh || wget -qO- https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh) | sh
#
# Options (from the installed copy, ~/.local/opt/telegram-custom-portable/install-linux.sh):
#   (none)                     install, or update to the newest linux release
#   --rollback                 swap back to the build before the last update
#   --uninstall                remove the app; your login and chats stay on disk
#   --uninstall --delete-data  remove those too (cannot be undone)
#   --file <tar.gz>            install a file you already have (nothing to check it against)
#
# Manjaro/Arch can use desktop/install.sh instead. Not both: they share the
# app id and the data folder, so this one refuses when it finds the other.
#
# Plain sh on purpose: people pipe it into whatever sh their distro has. All of
# it is in functions, so a half-downloaded script runs nothing. Every removal
# uses ${var:?}: an empty variable stops the script.
set -eu

repo=behdadmansouri/telegram-custom
id=org.telegram.desktop.custom
# Only for testing against a fake release folder.
api=${TG_CUSTOM_TEST_BASE:+$TG_CUSTOM_TEST_BASE/releases.json}
api=${api:-https://api.github.com/repos/$repo/releases?per_page=100}
files=${TG_CUSTOM_TEST_BASE:-https://github.com/$repo/releases/download}

opt=${HOME:?}/.local/opt
prefix=$opt/telegram-custom-portable
data=$HOME/.local/share/TelegramCustom
icons=$HOME/.local/share/icons/hicolor
launcher=$HOME/.local/share/applications/$id.desktop
autostart=$HOME/.config/autostart/$id.desktop

die() { echo "error: $*" >&2; exit 1; }

fetch() {  # url file
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL --retry 3 -o "$2" "$1"
    elif command -v wget > /dev/null 2>&1; then
        wget -q -O "$2" "$1"
    else
        die "this needs curl or wget; install one of them first"
    fi
}

running() {
    command -v pgrep > /dev/null 2>&1 && pgrep -f "^$prefix(\.prev)?/Telegram( |\$)" > /dev/null
}

# A desktop/install.sh install (Manjaro/Arch build) has the same app id and
# data folder: two launchers would fight, and two versions would share one login.
refuse_clash() {
    for other in "$opt/telegram-custom" "$opt/telegram-custom.prev"; do
        [ ! -e "$other" ] || die "the Manjaro/Arch build of Telegram Custom is installed in $other.
Update that one with desktop/install.sh, or delete that folder and $launcher first.
Your login in $data is kept either way."
    done
    if [ -e "$launcher" ] && ! grep -qF "$prefix/Telegram" "$launcher"; then
        die "$launcher belongs to another install of Telegram Custom; remove that one first"
    fi
}

add_to_menu() {
    for png in "$prefix"/icons/*/icon.png; do
        size=$(basename "$(dirname "$png")")
        mkdir -p "$icons/$size/apps"
        cp "$png" "$icons/$size/apps/$id.png"
    done
    touch "$icons"
    mkdir -p "$(dirname "$launcher")"
    # -workdir: own data folder, never the official client's TelegramDesktop.
    cat > "$launcher" <<DESKTOP
[Desktop Entry]
Name=Telegram Custom
Comment=Own build of Telegram Desktop
Exec="$prefix/Telegram" -workdir "$data" -- %u
Icon=$id
Terminal=false
Type=Application
Categories=Chat;Network;InstantMessaging;Qt;
DESKTOP
}

# Unpack next to the install (same disk, and /tmp may be mounted noexec),
# check it can start here, and only then swap it in.
install_build() {  # tar.gz release-name
    mkdir "$work/new"
    tar -xzf "$1" -C "$work/new" --no-same-owner
    new=$work/new/telegram-custom
    [ -x "$new/Telegram" ] || die "no Telegram program in $(basename "$1")"
    libs=$(ldd "$new/Telegram" 2>&1) || die "this system cannot run the program (it needs glibc 2.28 or newer, so not Alpine): $libs"
    missing=$(printf '%s\n' "$libs" | grep 'not found' || true)
    [ -z "$missing" ] || die "nothing installed, your system lacks:
$missing"
    echo "$2" > "$new/RELEASE"
    if [ -d "$prefix" ]; then
        rm -rf "${prefix:?}.prev"
        mv "$prefix" "$prefix.prev"
    fi
    mv "$new" "$prefix"
    add_to_menu
    echo "Installed $2. Open \"Telegram Custom\" from your app menu."
    if running; then
        echo "It is open now: quit it (menu, Quit) and open it again to switch to the new build."
    fi
}

install_release() {
    fetch "$api" "$work/releases.json" || die "could not reach GitHub"
    # Newest first; the pattern also keeps anything odd out of the paths below.
    tag=$(grep -oE '"tag_name": *"linux-v[0-9][0-9.]*-b[0-9]+"' "$work/releases.json" | head -n 1 | cut -d '"' -f 4)
    [ -n "$tag" ] || die "no linux release published yet"
    if [ "$(cat "$prefix/RELEASE" 2> /dev/null || true)" = "$tag" ]; then
        echo "Up to date: $tag"
        return
    fi
    version=${tag#linux-v}
    name=Telegram-Custom-${version%-b*}-linux-x86_64.tar.gz
    echo "Downloading $tag (about 100 MB)..."
    fetch "$files/$tag/$name" "$work/$name" || die "download failed"
    fetch "$files/$tag/$name.sha256" "$work/$name.sha256" || die "checksum download failed"
    want=$(cut -c 1-64 "$work/$name.sha256")
    have=$(sha256sum "$work/$name" | cut -c 1-64)
    [ "$want" = "$have" ] || die "the download is damaged (SHA-256 differs), nothing installed; try again"
    echo "SHA-256 matches."
    # Proof that this repo's workflow built it. Needs GitHub's own tool, signed in.
    if command -v gh > /dev/null 2>&1 && gh attestation verify --help > /dev/null 2>&1 && gh auth status > /dev/null 2>&1; then
        gh attestation verify "$work/$name" -R "$repo" > /dev/null || die "GitHub has no proof that this file was built by $repo, nothing installed"
        echo "Built by GitHub from $repo: verified."
    fi
    install_build "$work/$name" "$tag"
}

rollback() {
    if [ ! -d "$prefix" ] || [ ! -d "$prefix.prev" ]; then die "no previous build to go back to"; fi
    mv "$prefix" "$work/current"
    mv "$prefix.prev" "$prefix"
    mv "$work/current" "$prefix.prev"
    add_to_menu
    echo "Back on $(cat "$prefix/RELEASE"). Run the same command again to undo; quit and reopen the app if it is open."
}

uninstall() {
    [ -d "$prefix" ] || [ -d "$prefix.prev" ] || die "not installed ($prefix does not exist)"
    ! running || die "Telegram Custom is open: quit it first (menu, Quit)"
    # The icons and launchers go only when they are ours.
    if [ -e "$launcher" ] && grep -qF "$prefix/Telegram" "$launcher"; then
        rm -f "${launcher:?}" "${icons:?}"/*/apps/"${id:?}.png"
    fi
    if [ -e "$autostart" ] && grep -qF "$prefix/Telegram" "$autostart"; then
        rm -f "${autostart:?}"
    fi
    rm -rf "${prefix:?}" "${prefix:?}.prev"
    echo "Telegram Custom removed."
    [ -d "$data" ] || return 0
    if [ "${1:-}" = --delete-data ]; then
        rm -rf "${data:?}"
        echo "Its login and downloaded chats are deleted too ($data)."
    else
        echo "Your login and chats are still in $data; delete that folder if you do not want them."
    fi
}

main() {
    [ "$(id -u)" != 0 ] || die "run it as yourself, without sudo"
    [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || die "only for 64-bit Intel/AMD Linux (this is $(uname -s) $(uname -m))"
    mkdir -p "$opt"
    work=$(mktemp -d "$opt/.telegram-custom.XXXXXX")
    trap 'rm -rf "${work:?}"' EXIT
    trap 'exit 1' HUP INT TERM
    case ${1:-} in
    '') refuse_clash; install_release ;;
    --file)
        [ -f "${2:-}" ] || die "usage: --file <tar.gz>"
        refuse_clash; install_build "$2" "file $(basename "$2")" ;;
    --rollback) refuse_clash; rollback ;;
    --uninstall)
        case ${2:-} in '' | --delete-data) ;; *) die "unknown option: $2" ;; esac
        uninstall "${2:-}" ;;
    *) die "unknown option: $1 (--rollback, --uninstall, --uninstall --delete-data, --file <tar.gz>)" ;;
    esac
}

main "$@"
exit

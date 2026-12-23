#!/usr/bin/env bash
# Does the portable Linux build start on a distro that is not the build image?
# Runs as root inside a plain container (linux-portable.yml, job smoke): adds
# what a normal desktop has, installs the tarball with install-linux.sh as a
# plain user, checks for missing libraries, then keeps the app open for 20 s on
# a virtual X screen (upstream's static Qt has no "offscreen" platform).
# Usage: .github/smoke-linux.sh <tar.gz>
set -euo pipefail
tarball=$(realpath "$1")
here=$(cd "$(dirname "$0")/.." && pwd)

grep PRETTY_NAME /etc/os-release
if command -v apt-get > /dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends \
        libgtk-3-0 libgl1 libegl1 fonts-dejavu-core dbus xvfb procps > /dev/null
else
    dnf install -y -q gtk3 mesa-libGL mesa-libEGL dejavu-sans-fonts dbus-daemon \
        xorg-x11-server-Xvfb procps-ng > /dev/null
fi

useradd -m tester
install -m 644 "$tarball" /home/tester/build.tar.gz
install -m 755 "$here/install-linux.sh" /home/tester/
cat > /home/tester/run.sh <<'RUN'
set -eu
cd "$HOME"
sh ./install-linux.sh --file build.tar.gz
app=$HOME/.local/opt/telegram-custom-portable
for f in "$app/Telegram" "$app/TelegramHelpers/TelegramWidgetHelper"; do
    libs=$(ldd "$f")
    if echo "$libs" | grep 'not found'; then exit 1; fi
done
echo "libraries: none missing"
Xvfb :7 -screen 0 1280x800x24 > /dev/null 2>&1 &
xvfb=$!
sleep 2
data=$HOME/.local/share/TelegramCustom
mkdir -p "$data"
code=0
DISPLAY=:7 QT_QPA_PLATFORM=xcb dbus-run-session -- timeout 20 "$app/Telegram" -workdir "$data" || code=$?
kill "$xvfb"
sed -n 1,25p "$data/log.txt" || true
[ "$code" = 124 ] || { echo "exited by itself with code $code"; exit 1; }
echo "alive after 20 s"
grep -q 'App ID: org.telegram.desktop.custom$' "$data/log.txt" \
    || { echo "wrong app id: the updater is on, or patch 0006 is missing"; exit 1; }
sleep 1
sh "$app/install-linux.sh" --uninstall
[ ! -e "$app" ] && [ -d "$data" ]
RUN
su - tester -c 'sh ./run.sh'

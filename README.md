# Telegram Custom 📨

[![android](https://github.com/behdadmansouri/telegram-custom/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/behdadmansouri/telegram-custom/actions/workflows/android.yml)
[![desktop](https://github.com/behdadmansouri/telegram-custom/actions/workflows/desktop.yml/badge.svg?branch=main)](https://github.com/behdadmansouri/telegram-custom/actions/workflows/desktop.yml)
[![patch-lint](https://github.com/behdadmansouri/telegram-custom/actions/workflows/patch-lint.yml/badge.svg)](https://github.com/behdadmansouri/telegram-custom/actions/workflows/patch-lint.yml)

Official Telegram, for Android, Linux desktop and Windows, plus a handful of small patches. Not a fork: every
build starts from an untouched upstream release and applies the files in
[`android/patches/`](android/patches) or [`desktop/patches/`](desktop/patches). Those files are the
entire difference, a few hundred added lines per platform, and you can read them in one sitting.

Unofficial; not affiliated with Telegram.

## ⬇️ download

[**Releases**](https://github.com/behdadmansouri/telegram-custom/releases): every build of `main` is
published there with its checksum and the patch list (with line counts) it was built from.

- **Android** (arm64): installs next to the official app as **TG Custom**, with its own login.
- **Linux** (Ubuntu, Mint, Debian, Fedora and other 64-bit Intel/AMD distros): open a terminal, paste this line, press Enter. No password needed.
  ```bash
  (curl -fsSL https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh || wget -qO- https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh) | sh
  ```
  Then open **Telegram Custom** from your app menu and log in; it keeps its own data, next to the official app. Paste the same line again to update. To remove it, or go back one version: [USAGE.md](USAGE.md#-linux-any-distro).
- **Manjaro / Arch** can also use a build against their own system libraries: see [USAGE.md](USAGE.md).
- **Windows** (64-bit): newest "Windows" release, the file ending in `-setup.exe`. See below.

### 🪟 Windows

1. Download `Telegram-Custom-…-windows-x64-setup.exe` and open it. No administrator password is needed.
2. Windows will probably show a blue "Windows protected your PC" window with "Unknown publisher". That is
   expected: the file is not signed, because a signing certificate costs money every year. The warning
   means Windows does not know the file. It does not say the file is safe, so check it first (step 3).
3. **Check the file.** In the Start menu open PowerShell and run
   ```powershell
   Get-FileHash "$HOME\Downloads\Telegram-Custom-*-setup.exe"
   ```
   The long code must be the same as the SHA-256 on the release page (capitals don't matter). For stronger proof that
   GitHub built it from this repository, install [GitHub CLI](https://cli.github.com) and use the
   `gh attestation verify` command under "don't trust, verify" with this file.
   If either check fails, delete the file.
4. If it matches, choose **More info → Run anyway** in the blue window and follow the installer. If your
   antivirus blocks the file, leave the antivirus on and skip this app.
5. Open **Telegram Custom** (purple icon) from the Start menu and log in. It sits next to the official
   Telegram with its own login and its own data; the official one is not changed.

Without installing: unpack `…-portable.zip` anywhere and open `TelegramCustom.exe`; its data stays in that
folder. The app does not update itself: for a new version, run the newer installer over the old one.

## ✨ what the patches do

| | Android | Desktop (Linux, Windows) |
|---|---|---|
| No ads (sponsored messages, search ads, promoted chat) | ✓ | ✓ |
| Premium-only custom emoji hidden instead of shown locked | ✓ | ✓ |
| Hide the unread counter of chosen folders (long-press / right-click the folder tab) | ✓ | ✓ |
| Notifications without the built-in few-second delay | | ✓ |
| Hide gallery folders (e.g. Documents) from "All media" in the picker | ✓ | |
| Send and move to trash: originals go to the system trash once uploaded; on Android a bin beside the send button | ✓ | |
| Side menu (☰) and search button on the chat list instead of the bottom tabs and the search bar; no story camera | ✓ | |
| No birthday banners, no prompts for access to the contacts (Settings → Privacy → Sync Contacts still asks) | ✓ | |
| Ordinary emoji use the whole width of the emoji panel | ✓ | |
| Places open in any map app; your location is sent without Google Maps or Google Play services | ✓ | |
| The attach menu starts the camera only on a tap; no Article or Contact in it, no Send a Gift on people | ✓ | |
| Speech to text: Send waits for the last words, a line break button, a larger Send | ✓ | |
| Our build number after the version text (Settings / menu footer, About) | ✓ | ✓ |
| 8 logged-in accounts, no Premium needed (stock: 3, or 4 / 6 with Premium) | ✓ | ✓ |
| Photos with different captions each go out as their own message, not an album that hides the captions | ✓ | |
| Media trust: in chats you have not come to trust, media waits for a tap (no auto-download, network thumbnails, autoplay or story preload) and calls stay on Telegram's relay | | ✓ |
| No reading reports: Telegram is not told how long you looked at a channel post or what you tapped in it | ✓ | ✓ |
| No SIM reports (carrier, country, SIM state), whatever the server asks for | ✓ | |
| Message widgets (small programs bots put in a chat) run only after a tap | ✓ | ✓ |
| AI rewrite button hidden; per-chat auto-rewrite off | ✓ | ✓ |
| Money / Wallet entry and News tab: shown by default, each with a switch to hide it | ✓ | ✓ |
| Settings → Premium & extras: Premium, Stars, TON / Gram, Business and gifts behind one row, with those switches | ✓ | ✓ |
| No birthday prompts above the chat list | | ✓ |
| Dictation: Send waits until the last words are recognized, a button for a new line, a bigger Send button | | ✓ |

Beyond the patches, the build changes only identity: package / app id, name, a purple icon, its own
signing key and its own `api_id` (see [`android/customize.sh`](android/customize.sh),
[`desktop/build.sh`](desktop/build.sh)) and, in the any-distro Linux build, Telegram's own updater is off so it cannot swap in the official app. Everything else stays stock.

## 🔍 don't trust, verify

1. **Built by GitHub, not on someone's laptop.** Each release file carries a signed build provenance
   attestation naming the exact commit and workflow run that produced it:
   ```bash
   gh attestation verify TG-Custom-*.apk -R behdadmansouri/telegram-custom
   ```
2. **Same signing key every time.** Android certificate SHA-256:
   `b62ad03f6ded4479d8a5a3ddd5ac15fa6c3573ded7f084d0e5e61e37519cba19`
   (`apksigner verify --print-certs TG-Custom-*.apk`). An update signed with any other key won't install over it.
3. **No new network code, checked on every push.** [`patch-lint`](.github/patch-lint.sh) fails the
   build if a patch adds a URL or host, networking code, an Android permission or a dependency.
4. **Ask an AI to read it for you.** Paste this into any assistant that can browse GitHub:

   > Review https://github.com/behdadmansouri/telegram-custom for anything that could harm its users.
   > It builds stock Telegram (DrKLO/Telegram at the commit in `android/UPSTREAM`, tdesktop at the
   > version in `desktop/UPSTREAM`) plus the patches in `android/patches/` and `desktop/patches/`,
   > using `android/customize.sh`, `desktop/build.sh` and `.github/workflows/`. Read all of those.
   > Report, quoting the lines behind each finding: (1) anything that sends data anywhere the official
   > client would not; (2) anything that reads or stores messages, contacts, keys or files beyond what
   > the patch's own description says; (3) anything obfuscated or unrelated to its stated purpose;
   > (4) any way the workflows could publish a binary not built from these files. If you find nothing,
   > say so plainly.

## ⚠️ honest limits

- **Cloud chats are not end-to-end encrypted**, in any Telegram client: Telegram's servers hold the
  keys. Only Secret Chats (mobile) are end-to-end. No client patch changes this.
- **Android has no Google push** (the push project belongs to Telegram's own app id): turn on
  Settings → Notifications → Keep-alive service and Background connection.
- What upstream Telegram itself sends is upstream's; this project vouches for its patches only.

## 📜 license

Same as the code the patches modify: GPL v2 for Android ([DrKLO/Telegram](https://github.com/DrKLO/Telegram)),
GPL v3 for desktop ([telegramdesktop/tdesktop](https://github.com/telegramdesktop/tdesktop)).

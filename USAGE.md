# Using Telegram Custom 📨

## 🖥️ desktop
1. **Built on GitHub only.** A push to `main` touching `desktop/` builds (~1h45 without cache) and
   publishes a Release. Nothing gets built on the laptop.
2. **Install or update:** `desktop/install.sh --release`. It fetches the newest desktop Release,
   checks it was built by this repo's workflow, keeps the current build as `.prev`, and says "up to
   date" when there is nothing new. It refuses (and changes nothing) if a library is missing: update
   Manjaro first, since CI links against the current stable libs. If Telegram Custom is open, quit and
   reopen it to switch.
3. **Automatic, daily:** `desktop/auto-update.sh --enable` once. A systemd user timer then runs the
   same install every day around 10:00 and notifies only when it installed something (reopen to switch)
   or refused. `--disable` removes the timer.
4. **A feature-branch build** (not released): Actions → **desktop** → Run workflow → pick the branch,
   then `desktop/install.sh --from-ci` (newest successful run on any branch).
5. Launch **Telegram Custom** from the app menu. Its data lives in `~/.local/share/TelegramCustom`,
   separate from the official client, so it needs its own login.
6. Broken build? `desktop/install.sh --rollback` swaps the previous one back.
7. **Folder counter:** right-click a folder tab → Hide/Show unread counter.
8. **Media trust:** chat ⋮ menu → the trust line (state first, then the action, e.g. "Untrusted · Trust this chat"). Numbers and switches: Settings → Advanced → Automatic media download → Media trust.
9. **Hide Money or News:** Settings → Premium & extras → Show in the app. Both are shown unless you switch them off.
10. **Dictation:** start a voice message and lock it. **↵** starts a new line. **Send** stops listening, finishes the last words, then sends; while it says "Finishing..." a second click sends what is there already. How it works: [docs/voice-to-text.md](docs/voice-to-text.md).

## 🐧 Linux (any distro)
For Ubuntu, Mint, Debian, Fedora and other 64-bit Intel/AMD distros. On a Manjaro/Arch machine that already has the build above, stay with that one: the installer refuses to mix them.
1. **Install:** open a terminal, paste this line, press Enter. It downloads about 100 MB, checks it, and asks for no password.
   ```bash
   (curl -fsSL https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh || wget -qO- https://raw.githubusercontent.com/behdadmansouri/telegram-custom/main/install-linux.sh) | sh
   ```
2. Open **Telegram Custom** from the app menu and log in. Its data is in `~/.local/share/TelegramCustom`, separate from the official app.
3. **Update:** paste the same line again, then quit and reopen the app. It says "Up to date" when there is nothing new. It never updates by itself.
4. **Something broke after an update:** go back to the version before.
   ```bash
   sh ~/.local/opt/telegram-custom-portable/install-linux.sh --rollback
   ```
5. **Uninstall:** quit the app first. Your login and chats stay on disk; add `--delete-data` at the end to delete them too (no undo).
   ```bash
   sh ~/.local/opt/telegram-custom-portable/install-linux.sh --uninstall
   ```
6. **A file you downloaded yourself** (a release page, a branch build's artifact): `sh install-linux.sh --file <the .tar.gz>`.

Built by the **linux-portable** workflow the way upstream builds its official one (Rocky Linux 8), then started in Ubuntu, Debian and Fedora containers before it is released. The first build after upstream changes its build image takes about 1.5 hours longer.

## 🪟 windows
1. **Install:** Releases page → newest "Windows" release → `…-windows-x64-setup.exe`. Per user, no
   administrator rights. It is not signed, so SmartScreen warns: check the SHA-256 against the release
   page first (`Get-FileHash <file>` in PowerShell), or `gh attestation verify <file> -R behdadmansouri/telegram-custom`,
   then More info → Run anyway. Portable: unpack the `.zip`, open `TelegramCustom.exe`.
2. **Update:** run the newer installer over the old one; login and settings stay. The built-in updater is
   compiled out, since it would install the official app.
3. **Data:** `%APPDATA%\Telegram Custom` (portable: the unpacked folder). The official client's
   `%APPDATA%\Telegram Desktop` is never used. Uninstalling removes our folder with the login in it.
4. **`tg://` links** stay with the official app when it is installed. To switch: Windows Settings → Apps →
   Default apps → Telegram Custom.
5. **Build:** a push to `main` touching `desktop/` runs the **windows** workflow. The first run, and one after
   upstream changes its libraries, takes many hours; if it ends with "libraries are not finished", rerun it and it
   carries on. GitHub drops the library cache after 7 days without a build, and `main` cannot see the cache of a
   feature branch; in both cases the libraries are built again.

## 📱 android
1. **Download:** the repo's **Releases** page, newest "Android" release → the `.apk`. A push to
   `main` touching `android/` builds and publishes one (free: the repo is public).
2. **Automatic updates with Obtainium** (free app, F-Droid or its GitHub): ➕ Add app → URL
   `https://github.com/behdadmansouri/telegram-custom`, "Filter release titles by regular expression"
   `^Android`, "Filter APKs by regular expression" `\.apk$`, then Install from Obtainium once. That
   first install asks for a tap; after it Obtainium is the installer of record, and on Android 12+ later
   updates install in the background with no tap (Settings → background updates on). Telegram's own
   "update available" check is dead in this build, so it never offers the official APK.
3. **A branch build** (not released): Actions → **android** → Run workflow → pick the branch; the
   APK is the run's artifact.
4. It sits next to the official Telegram as **TG Custom**.
5. No Google push for this build: in Settings → Notifications, turn on **Keep-alive service** and
   **Background connection**, or notifications arrive late.
5. **Hide a gallery folder** (e.g. Documents, Screenshots) from "All media": attach → tap the album
   name at the top → long-press the folder. It stays in the list marked "hidden"; long-press again to undo.
6. **Send and move to trash:** pick photos or videos and tap the **bin** next to the send button (red = on; it
   stays as you left it, off at first). After everything has uploaded, Android asks once to move the originals
   to its trash, where they can be restored. Nothing is touched if any send fails. Android 11+. With the bin off,
   long-press send → **Send and move to trash** does it once. Not covered: story replies and photos shared
   from another app.
7. **Hide Money or News:** Settings → **Premium & extras** → "Show in the app". Both are on by default and
   change at once. Telegram Premium, Stars, Business and Send a Gift are on the same page. The switches only hide:
   News needs Premium unless Telegram opens it to all, and Money shows only where Telegram offers it.
8. **Side menu:** ☰ at the top left, or swipe right from the left edge of the chat list. Accounts, New Group,
   Contacts, Calls, Saved Messages, Settings; News and Money when they are available.
9. **Contacts:** the app never asks for them by itself. To import the phone's: Settings → Privacy and Security →
   Sync Contacts.
10. **Location:** attach → Location. Without Google Maps it finds the phone itself, shows the coordinates and how
    exact they are, then sends on **Send**. A place in a chat opens in your map app (Organic Maps, OsmAnd…).
11. **Speech to text:** lock a voice recording, the text grows above it. **Send** stops, waits for the last words and
    sends all of it; the pill above says so: tap to cancel, hold to send at once (holding Send does the same).
    **↵** starts a new line. If it cannot finish, nothing is sent and the text and the recording stay.

## 🔁 updating from upstream
Automatic: the **upstream** workflow runs daily (Actions → upstream → Run workflow to run it now). A
newer DrKLO `update to X` commit, or a newer `telegram-desktop` in Manjaro stable, is committed to a
branch `upstream/<platform>-<version>` and built there. Green: `main` moves to it, a Release goes out,
the channel gets a post, and the devices pick it up as above. Red: a GitHub issue says which step failed
(a patch that no longer applies shows in **Customize** or **Build**); nothing is released. One bump at a
time: a failed `upstream/*` branch blocks the next until it is fixed (rerun there) or deleted.
- Desktop only bumps by itself when the Arch PKGBUILD's recipe is unchanged (fingerprint
  `PKGBUILD_RECIPE` in `desktop/UPSTREAM`). A changed one opens an issue: port `desktop/build.sh` and the
  deps in `desktop.yml`, then set the new fingerprint from `.github/pkgbuild-recipe.sh <PKGBUILD>`.
- By hand: edit the pin (`android/UPSTREAM` line 1; `desktop/UPSTREAM` version + hashes) and push to `main`.

## 📣 announcements
Every `main` release is posted to a Telegram channel by a bot (the file itself, or a link if the
upload fails, with what changed since the last release). Until both secrets exist the step skips with a
notice and releases still publish. Setup:
1. @BotFather → `/newbot` → keep the token it shows.
2. Channel → Administrators → Add admin → the bot, with "Post messages".
3. The channel id: copy the link of any post in the channel (right-click it → Copy Message Link) and use that
   link as it is. It works for a public and a private channel; `@name` and `-100…` work too.
4. `gh secret set TELEGRAM_BOT_TOKEN -R behdadmansouri/telegram-custom` (paste at the prompt, so
   it stays out of shell history), then the same for `TELEGRAM_CHANNEL_ID`.
5. Check it without a build: Actions → **announce** → Run workflow; it re-posts the newest release.

## 🌿 branches
`main` = what CI builds and publishes. A new feature lives on its own branch until it has been
tried on the device (a workflow run on the branch), then merges to `main`.

## ✏️ writing an Android patch
A source tree only for the edit (~0.5 GB), deleted after; never a build.
1. Once per patch: `git clone --filter=blob:none https://github.com/DrKLO/Telegram ~/.cache/telegram-custom/android-src`,
   then in it `git checkout -B custom $(head -1 <project>/android/UPSTREAM)` and `git am <project>/android/patches/*.patch`.
2. Edit, commit. From the project root: `git -C ~/.cache/telegram-custom/android-src format-patch -N --zero-commit $(head -1 android/UPSTREAM) -o "$PWD/android/patches"`
3. Push to a branch and run the **android** workflow on it; CI applies the series to a clean checkout, so the patch files are the truth.

## ✏️ writing a desktop patch
A source tree only for the edit (~0.5 GB), deleted after; never a build.
1. `desktop/build.sh --tree` unpacks the pinned tarball into `~/.cache/telegram-custom/src/tdesktop-<ver>-full`
   (a git tree; tag `upstream` = stock, branch `custom` = upstream + our patches).
2. Edit there, commit. From the project root: `git -C ~/.cache/telegram-custom/src/tdesktop-<ver>-full format-patch -N --zero-commit upstream -o "$PWD/desktop/patches"`
3. Push to a branch, run the **desktop** workflow on it, try it with `desktop/install.sh --from-ci`. Then `rm -rf ~/.cache/telegram-custom`.

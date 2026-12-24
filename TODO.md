# TODO: Telegram Custom 📨

## ⚡ Next up
- [ ] 🧍 **Channel posts: make the bot an admin of the channel and set the channel link** `S`: tested 2026-12-23, the bot token works but the bot cannot see the channel; steps in [USAGE.md](USAGE.md) → announcements
- [ ] 🧍 **Laptop: turn on the daily update, then look at Telegram Custom for 2 minutes** `S`: run `desktop/auto-update.sh --enable` once (my attempt was blocked as unapproved persistence). It already starts from its own app-menu entry (7.5.2 build 20 installed 2026-12-23; quit and reopen Telegram once to switch to it). Look for:
  1) the purple icon; right-click a folder tab → Hide unread counter.
  2) ☰ footer reads "Version 7.5.2 · b<run> – About"; the number matches the release tag's `-b<run>`.
  3) A bot's widget shows "Click to run", and scrolling or long-pressing over it still works.
  4) Settings → Premium & extras: turn Money and News off, both leave ☰ at once. No AI button in the message field with 3+ lines typed.
- [ ] 🧍 **Phone: install Obtainium, add this repo, then look at TG Custom for 5 minutes** `S`: steps in [USAGE.md](USAGE.md) → android. Use 13.4.6 build 26 or newer (23 still has ghost mode) (published 2026-12-23). Look for:
  1) It installs next to the official app as TG Custom, purple icon.
  2) No ads; no Ghost mode row in Settings; long-press a folder tab → Hide unread counter; locked emoji gone from the picker.
  3) Settings footer ends "· TG Custom b<run>"; the number matches the release tag's `-b<run>`.
  4) Attach → album name at top → long-press e.g. Documents; it reads "· hidden" and its photos leave All media.
  5) Long-press send → Send and move to trash; after the upload one Android dialog asks to trash the originals.
  6) A bot's widget shows "Tap to run the widget", and scrolling or long-pressing over it still works.
  7) Settings → Premium & extras: turn Money and News off, both disappear. No AI button in the message field with 3+ lines typed.
- [ ] 🧍 **Phone: try the new Android layout, then say merge** `M`: the APK of the newest green run on `feat/android-ui` installs over TG Custom. Look for:
  1) ☰ at the top left and a swipe from the left edge open the side menu; no bottom bar; every row opens; Back closes it.
  2) A search button instead of the search bar; no camera button; no birthday banner; nothing asks for contacts.
  3) Emoji panel: the ordinary emoji and their categories fill the width.
  4) Pick a test photo, turn the bin next to send red, send: Android's trash question comes after the upload, never before.
  5) Tap a location in a chat: your map app opens. Attach → Location shows your coordinates before it sends.
  6) Attach shows a plain camera tile; the camera light comes on only after a tap and goes off on close. No Article or Contact.
  7) Record, lock, talk, tap Send mid-sentence: the pill waits, then the whole text goes. ↵ keeps its line break while you talk on.
- [ ] 🤖 **Publish the Windows and any-distro Linux versions** `S`: waits for the ads answer below. Both built and passed their tests on 2026-12-23 (runs 51484931854 and 51484926474). Merge `feat/linux-portable` and `feat/windows` to `main`, remove both branch names from the workflow triggers, check the Releases, then post them with announce.yml; afterwards delete the `~/.cache/tg-*` worktrees and `~/.cache/telegram-custom`
- [ ] 🤖 **Delete `~/.local/share/TelegramCustom.bak-7.2.5-20261223`** `S`: the profile from before 7.5.2 (784 MB); after a week of 7.5.2 working
- [ ] 🤖 **Trust model on Android: check its first build** `S`: ported to 13.4.6 on `feat/trust-android-13.4.6`; if [run 51334553543](https://github.com/behdadmansouri/telegram-custom/actions/runs/51334553543) is red, fix what the compiler names in patch 0013
- [ ] 🧍 **Trust model on Android: try the branch APK, then say merge** `S`: the artifact of that run installs over TG Custom; try the 13 steps in [docs/trust.md](docs/trust.md) → 4.3. Merging releases it to everyone
- [ ] 🤖 **"What's custom" page, desktop: build it, look at it, merge** `S`: patch 0014 on `feat/whats-custom`, never built or run yet; Actions → desktop on that branch, then ☰ → What's custom; merging to `main` publishes a Release
- [ ] 🤖 **"What's custom" page, Android** `M`: same card file, new screen: `docs/whats-custom.md` on that branch, "as built" → For Android
- [ ] 🤖 **Spy essentials (desktop)** `L`: keep deleted + edited messages; storage question below
- [ ] 🤖 **Message filters (desktop)** `L`: regex hide rules + hide-everything-from list

## 🔍 Verification
- [ ] 🤖 **The laptop runs the newest desktop Release, with no build tree** - `desktop/install.sh --release` says "up to date"; `~/.cache/telegram-custom` absent.
- [ ] 🤖 **Upstream bumps land by themselves** - Actions → upstream daily run; a new `update to X` shows up as a Release, or as an issue when a patch broke.
- [ ] 🤖 **Each `main` release has an attestation and a channel post** - `gh attestation verify` on the APK; the post in the channel.

## 🤔 Needs your call
- [ ] 🧍 **Should the version for other people show Telegram's official ads?** `S` `think`: hiding them breaks API terms 3.3, every copy uses the same key, and losing it stops the app for everyone. My pick: show them for others, keep yours ad-free on a separate key if possible
- [ ] 🧍 **A new name before wide sharing** `S`: the terms (2.2-2.4) allow "Telegram" in a title only after "Unofficial", and no official logo
- [ ] 🧍 **News feed: try it, then say if it goes** `S`: kept for now (2026-12-23), you will probably want it removed; its ads and reading reports are already cut: [what it sends](docs/upstream-privacy.md)
- [ ] 🧍 **More hardening: which of these?** `S`: typing previews, secret-chat previews, static stickers in untrusted chats, local drafts, no Google libs: [plan](docs/Plan_telegram_custom.md) → batch 2 step 6
- [ ] 🧍 **Spy essentials: encrypt the saved deleted messages?** `S` `think`: my pick is encrypted under the local passcode (AyuGram keeps them in plaintext)

## 📋 Backlog
- [ ] 🤖 **Patch: no media auto-play or preview from non-contacts** `M`: for an old phone with frozen drivers, where media from strangers is the main remote route
- [ ] 🤖 **Desktop: send and move to trash: try it, then merge** `S`: patch 0013 on `feat/desktop-send-trash`; first check that branch build [51334932402](https://github.com/behdadmansouri/telegram-custom/actions/runs/51334932402) compiled (still running 2026-12-23 08:33), then try it on a test chat; merging to `main` publishes a Release. Afterwards remove the worktree and source tree in `~/.cache/tg-send-trash`

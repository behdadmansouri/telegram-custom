# TODO: Telegram Custom 📨

## ⚡ Next up
- [ ] 🧍 **Fix the channel id: Telegram answers "chat not found"** `S`: the `TELEGRAM_*` secrets are set, but the post was refused; plain `@name` or the `-100…` id, bot an admin with Post messages, then Actions → announce re-posts 13.0.3: [USAGE.md](USAGE.md) → announcements
- [ ] 🧍 **Delete the stale `TG_BOT_TOKEN` and `TG_CHANNEL` repo secrets** `S`: replaced by `TELEGRAM_*`; `TG_CHANNEL` held a placeholder
- [ ] 🧍 **Turn on the laptop's daily update** `S`: run `desktop/auto-update.sh --enable` once (my attempt was blocked as unapproved persistence)
- [ ] 🤖 **Delete `~/.local/share/TelegramCustom.bak-7.2.5-20261223`** `S`: the profile from before 7.5.2 (784 MB); after a week of 7.5.2 working
- [ ] 🧍 **Install Obtainium on the phone and add this repo** `S`: steps in [USAGE.md](USAGE.md) → android
- [ ] 🤖 **Trust model on Android** `L` `think`: desktop has it; port `feat/trust-android` from 13.0.3 to the current base: [docs/trust.md](docs/trust.md)
- [ ] 🤖 **"What's custom" section** `L`: a card per patch with before/after: [design](docs/whats-custom.md)
- [ ] 🤖 **Spy essentials (desktop)** `L`: keep deleted + edited messages; storage question below
- [ ] 🤖 **Message filters (desktop)** `L`: regex hide rules + hide-everything-from list

## 🔍 Verification
**🖥️ laptop**
- [ ] 🧍 **Desktop: Telegram Custom launches with the purple icon, separate from the official app** - app menu → Telegram Custom. ☰ → Ghost mode; right-click a folder tab → Hide unread counter.

**📱 phone**
- [ ] 🧍 **The APK installs next to the official app as TG Custom, purple icon** - GitHub → Actions → android → newest run → artifact. Log in only after the api_id step.
- [ ] 🧍 **Android features work** - no ads; Settings → Ghost mode row; long-press a folder tab → Hide unread counter; locked emoji gone from the picker.
- [ ] 🧍 **Gallery: a hidden folder drops out of All media** - attach → album name at top → long-press e.g. Documents; it reads "· hidden" and its photos leave All media.
- [ ] 🧍 **Send and move to trash** - long-press send → Send and move to trash; after the upload one Android dialog asks to trash the originals.

**both**
- [ ] 🧍 **Build number shows after the version** - Android: Settings footer ends "· TG Custom b<run>"; desktop: ☰ footer reads "Version 7.5.2 · b<run> – About". The number matches the release tag's `-b<run>`.
- [ ] 🧍 **A bot's widget waits for a tap** - it shows "Tap to run the widget" (desktop: "Click to run"), and scrolling or long-pressing over it still works.
- [ ] 🧍 **No Money / Wallet entry and no AI button** - desktop ☰ menu, Android Settings, and the message field with 3+ lines typed.

**agent checks**
- [ ] 🤖 **The laptop runs the newest desktop Release, with no build tree** - `desktop/install.sh --release` says "up to date"; `~/.cache/telegram-custom` absent.
- [ ] 🤖 **Upstream bumps land by themselves** - Actions → upstream daily run; a new `update to X` shows up as a Release, or as an issue when a patch broke.
- [ ] 🤖 **Each `main` release has an attestation and a channel post** - `gh attestation verify` on the APK; the post in the channel.

## 🤔 Needs your call
- [ ] 🧍 **News feed: try it, then say if it goes** `S`: kept for now (2026-12-23), you will probably want it removed; its ads and reading reports are already cut: [what it sends](docs/upstream-privacy.md)
- [ ] 🧍 **More hardening: which of these?** `S`: typing previews, secret-chat previews, static stickers in untrusted chats, local drafts, no Google libs: [plan](docs/Plan_telegram_custom.md) → batch 2 step 6
- [ ] 🧍 **Back up `.secrets/`** `S`: the Android signing key; lose it and every update needs an uninstall
- [ ] 🧍 **Spy essentials: encrypt the saved deleted messages?** `S` `think`: my pick is encrypted under the local passcode (AyuGram keeps them in plaintext)

## 📋 Backlog
- [ ] 🤖 **Patch: no media auto-play or preview from non-contacts** `M`: for an old phone with frozen drivers, where media from strangers is the main remote route
- [ ] 🤖 **Desktop: send and move to trash: try it, then merge** `S`: patch 0013 on `feat/desktop-send-trash`, build it from Actions → desktop; merging to `main` publishes a Release

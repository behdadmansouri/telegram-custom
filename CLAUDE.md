# CLAUDE.md - Telegram Custom 📨

Own builds of Telegram Desktop and Android: stock upstream + a small patch series of features
learned from AyuGram. Split out of `PC Manager ⚙️/` 2026-09-23.

## Decisions
- **Base: stock upstream, never a fork.** Desktop `telegramdesktop/tdesktop`, Android `DrKLO/Telegram`.
  AyuGram is a reference to read, not a base: its diff is someone else's to rebase through and trust.
  64Gram dropped 2026-09-23 (one maintainer, feature list frozen since 2024-08).
- **Surgical patches.** Each feature = one small patch; no reformatting, no renames upstream would conflict with.
- **Desktop builds against Manjaro stable's system libs** (Arch PKGBUILD recipe), pinned to the
  version Manjaro stable packages, on GitHub in a `manjarolinux/base` container (ccache-cached).
  Installs to `~/.local/opt/telegram-custom` (previous build kept as `.prev`), data in
  `~/.local/share/TelegramCustom`; the pacman `telegram-desktop` stays as fallback.
- **Any-distro Linux build** (2026-12-23): `linux-portable.yml` uses upstream's own Rocky Linux 8 build image, made from the pinned tarball's Dockerfile (upstream's published image only follows its dev branch), updater off. One `.tar.gz` plus `install-linux.sh`, no AppImage: that needs FUSE and adds no menu entry. Same app id and data folder as the Manjaro build, so never both.
- **Both platforms build on GitHub Actions only** (user, 2026-10-24: no build trees on the laptop;
  minutes are free for a public repo). The laptop installs the desktop Release with
  `desktop/install.sh --release`. A patch-writing source tree goes in `~/.cache/telegram-custom`
  (never under this folder: the space in "AI Projects" breaks gobject-introspection's libtool
  step) and is deleted once the patch is exported.
- **Windows** (2026-12-23): x64, same pin and patches as Linux, upstream's own library recipe. Patch 0015 holds
  every identity that could clash with the official app; its AppId GUID must equal the one in
  `desktop/windows/setup.iss`. Unsigned; never tell people to switch a protection off.
- **No ghost mode** (user, 2026-12-23): Telegram's [API terms](https://core.telegram.org/api/terms) §1.4 name it as forbidden, and accounts on unofficial apps are watched. No patch may hide read, online or typing status, or keep self-destructing media.
- **Stories and similar channels stay visible; themes stay stock** (user, 2026-09-23). Purple is the
  logo only, generated at build time, and shows because the app runs under its own id
  `org.telegram.desktop.custom` (launcher + icons installed under that name).
- **Repo is public** (user, 2026-09-23) for unlimited Actions minutes; never commit secrets.
- **Android:** arm64 only, package `org.telegram.messenger.custom` (CI-only since 2026-09-26).
- **Every `main` build publishes a GitHub Release** (user, 2026-09-26); branch builds stay artifacts.
- **Each Release is posted to a Telegram channel by a bot** (user, 2026-10-24): repo secrets
  `TELEGRAM_BOT_TOKEN` + `TELEGRAM_CHANNEL_ID`, skipped while unset. The token never passes through chat.
- **Feature branches until tried on the device** (2026-09-26): `main` is what CI publishes.
- **Secrets never in git:** signing key + passwords in `.secrets/` (gitignored, back it up: losing
  it means uninstall-to-update on the phone), copies in GitHub repo secrets. `api_id` in `.env`.
- **Upstream updates are ours:** bump the pin in `*/UPSTREAM`, rebuild, fix patches that no longer apply.
- **Every version bump comes with a "what's new" report, unasked** (user, 2026-12-23): (1) what upstream added that a user would notice, (2) which of it we could hide or cut and how big each patch is, (3) what other open source clients (AyuGram, Nagram, Forkgram and the like) changed that we could learn from. Dated file in `docs/archive/`, the top few in chat. Automatic bumps happen with nobody watching, so the first session after one writes the report.
- **On every bump, search for new callers of what we block** (2026-12-23): 13.4 added ads to its new News feed that the no-ads patch missed although every patch applied. Compare `git grep` counts between the old and new upstream (`getSponsoredMessages`, read receipts, typing, online status).

Navigation: [INDEX.md](INDEX.md).

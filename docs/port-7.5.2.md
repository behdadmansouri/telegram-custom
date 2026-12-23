# Desktop port: tdesktop 7.2.5 → 7.5.2

Why: Manjaro stable moved `telegram-desktop` to 7.5.2-2 and `libjxl` 0.12 → 0.13 (2026-12-20); the installed 7.2.5 build needs `libjxl.so.0.12` and no longer loads. The Arch recipe changed (fingerprint `c787a64de0b11231` → `4e6fc5c9c24efbc3`), so the daily upstream bump could not do it alone. Branch `port/desktop-7.5.2` (off `batch-2`).

## 🔍 recipe diff (PKGBUILD 7.2.5-1 → 7.5.2-2)

| Area | 7.2.5 | 7.5.2 |
|---|---|---|
| WebRTC (calls) | system `libtg_owt` | `tg_owt` built static from source at a pinned commit; its `abseil-cpp` and `libsrtp` submodules removed (system libs), `libyuv` and `sframe` submodules fetched |
| Rust | none | crate `tdesktop_rust` re-exporting tlottie, wallet-engine, tinyasr, tinylid, tmath, tmarkdown (each pinned); upstream's `wallet-engine.patch` applied; C headers from wallet-engine's bindgen run against the cdylib; linked as `libtdesktop_rust.a` |
| depends added | | cairo, fontconfig, libdispatch, libdrm (dlopen'd by tg_owt), libvpx, libx11, opus, pango, qrcodegencpp-cmake, qt6-declarative, ttf-opensans |
| depends dropped | ada | |
| makedepends | libtg_owt | + cargo, libepoxy, libva, protobuf, yasm; − libtg_owt |
| tdesktop configure | | + `CMAKE_INSTALL_LIBEXECDIR=lib`, `tg_owt_DIR`, `CMAKE_PREFIX_PATH=<rust install>`, `DESKTOP_APP_USE_PACKAGED_FONTS=ON` |
| td (tde2e) | | + Ninja, `CMAKE_INSTALL_LIBDIR=lib` |

New install file: `lib/TelegramDesktop/TelegramWidgetHelper`, found from `bin/Telegram` by a relative path, so `install.sh` copying the whole stage keeps it working.

## 🛠️ what changed here

- `desktop/build.sh`: shallow fetch by commit for every git source; steps 4a-4c build tdesktop_rust, tde2e, tg_owt once each (Release, ccache), then tdesktop with the new flags. `--tree` still fetches only the tarball.
- `desktop/tdesktop-rust.lib.rs`: the crate entry point, copied from Arch (0BSD).
- `desktop/UPSTREAM`: 7.5.2, sha512, `TD_COMMIT`, new fingerprint, plus `TG_OWT_COMMIT` and the six Rust pins.
- `.github/pkgbuild-recipe.sh`: masks every `_*_commit` (a pin move alone no longer counts as a recipe change), fingerprints the `_build_*` helpers too (build() only calls them now), `--commits` prints the pins. 7.2.5's fingerprint is unchanged under it.
- `upstream.yml`: writes those pins on an automatic bump.
- `desktop.yml`: deps per the table; ccache falls back to the previous version's cache.
- Patches: 0001 and 0002 rebased by hand (upstream rewrote both spots), 0003/0004/0007/0009 context drift only. 0009 also gates the new news-feed row previews (`dialogs_news_row.cpp`), which show posts from chats you may not trust. Media caller table updated after reading every new caller (classification in the patch commit message).
- Local checks: `patch-lint` ok, media caller guard ok, trust rule unit test ok.

## 🚦 CI

Green: run 50716630367 (2h30, cold cache), 2026-12-21. Installed on the laptop 2026-12-23.

Off-screen test on 2026-12-23, no network, 35 s: 7.2.5 aborted on both the real profile and an empty one (`free(): invalid pointer` in `QTextEngine::LayoutData`'s destructor); 7.5.2 stayed up on both. 7.2.5 was built against an older Qt and tdesktop uses Qt's private text classes, so the 2026-12-20 Qt 6.12.1 update broke it even with the old libjxl supplied. Only a rebuild fixes that.

## ⚠️ open

- Arch 7.5.3-1 already exists; its recipe only folds `_build_tdesktop` into `build()` (text change, fingerprint `8b0b20c6a97b8aab`). When Manjaro stable gets it, the upstream workflow will open a "recipe changed" issue; porting it is setting the new fingerprint, `build.sh` needs nothing.
- `install.sh`'s ldd guard checks only `bin/Telegram`, not the new widget helper.

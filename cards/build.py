#!/usr/bin/env python3
"""Turn cards/whats-custom.json into the flat card list one app reads.

Usage: python3 cards/build.py check                      (CI: every patch has a card, every card is well-formed)
       python3 cards/build.py <android|desktop> <out>    (write that platform's cards)

A card is written only when its patch is in <platform>/patches/, so a card may land before its patch does.
Standard library only.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORMS = ("android", "desktop")
# Patches that need no card: the page itself.
NO_CARD = ("What-s-custom",)
# What the apps can draw and do. Adding a name here means adding it in the app too.
ICONS = {"channel", "emoji", "read", "stealth", "image", "send", "info", "photo_set", "user", "notifications",
         "logo", "stats", "phone", "payment", "bot", "ticks", "lock", "file", "delete"}
TOGGLES = {"android": {"ghostMode", "autoUngroupCaptioned"}, "desktop": {"ghostMode", "notifyWithoutDelay"}}
OPEN = {"android": {"saved", "attach", "about", "trust"}, "desktop": {"saved", "about", "trust"}}
KEYS = {"id", "patch", "title", "line", "icon", "stock", "ours", "toggle", "open", "hint"}


def slug(name):
    """0004-Ghost-mode.patch -> Ghost-mode"""
    return re.sub(r"^\d+-|\.patch$", "", name)


def patches(platform):
    return sorted(p.name for p in (ROOT / platform / "patches").glob("*.patch"))


def pick(value, platform):
    return value[platform] if isinstance(value, dict) else value


def flat(card, platform):
    """The card as `platform` shows it, or None when it has no such patch there."""
    start = card["patch"].get(platform)
    found = [n for n in patches(platform) if start and slug(n).startswith(start)]
    if len(found) > 1:
        raise ValueError(f"{card['id']}: '{start}' matches {', '.join(found)}")
    if not found:
        return None
    result = {"id": card["id"], "patch": found[0]}
    for key in ("title", "line", "icon", "toggle", "open", "hint"):
        if key in card:
            result[key] = pick(card[key], platform)
    for key in ("stock", "ours"):
        result[key] = [pick(m, platform) for m in card[key]]
    return result


def problems(cards):
    seen = set()
    for card in cards:
        name = card.get("id", "?")
        if missing := {"id", "patch", "title", "line", "icon", "stock", "ours"} - set(card):
            yield f"{name}: missing {', '.join(sorted(missing))}"
            continue
        if extra := set(card) - KEYS:
            yield f"{name}: unknown {', '.join(sorted(extra))}"
        if name in seen:
            yield f"{name}: used twice"
        seen.add(name)
        if card["icon"] not in ICONS:
            yield f"{name}: unknown icon {card['icon']}"
        for platform in card["patch"]:
            for mod in [pick(m, platform) for m in card["stock"] + card["ours"]]:
                kind, _, arg = mod.partition(":")
                if kind not in ("badge", "icon", "label", "strike", "sub") or (kind in ("icon", "sub") and arg not in ICONS):
                    yield f"{name}: unknown drawing {mod}"
            for key, known in (("toggle", TOGGLES), ("open", OPEN)):
                if key in card and pick(card[key], platform) not in known[platform]:
                    yield f"{name}: {platform} has no {key} {card[key]}"
    for platform in PLATFORMS:
        starts = [c["patch"][platform] for c in cards if platform in c.get("patch", {})]
        for patch in patches(platform):
            if not slug(patch).startswith(NO_CARD) and not any(slug(patch).startswith(s) for s in starts):
                yield f"{platform}/patches/{patch}: no card in cards/whats-custom.json"


def main(args):
    cards = json.loads((ROOT / "cards" / "whats-custom.json").read_text(encoding="utf-8"))["cards"]
    if found := list(problems(cards)):
        for line in found:
            print(f"::error file=cards/whats-custom.json::{line}")
        return 1
    if args == ["check"]:
        shown = {p: sum(flat(c, p) is not None for c in cards) for p in PLATFORMS}
        print(f"ok: {len(cards)} cards, every patch has one (shown: {shown})")
        return 0
    if len(args) != 2 or args[0] not in PLATFORMS:
        print(__doc__, file=sys.stderr)
        return 2
    platform, out = args[0], Path(args[1])
    result = {"patches": len(patches(platform)), "cards": [f for c in cards if (f := flat(c, platform))]}
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{platform}: {len(result['cards'])} cards for {result['patches']} patches -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

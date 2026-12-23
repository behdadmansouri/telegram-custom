#!/usr/bin/env python3
"""Mock-up of the desktop "What's custom" page: every card of cards/whats-custom.json, day and night.

Usage: python3 .github/whats-custom-sheet.py <patched tdesktop tree> <out dir>
Writes whats-custom-day.png and whats-custom-night.png. A drawing, not a screenshot: it repeats the sizes of
custom/custom_whats_custom.cpp (patch 0014) by hand, with the real icons, fonts and theme colours of the tree.
Needs python-pillow and Open Sans.
"""
import json
import re
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "desktop"))
from purple import rotate  # noqa: E402

K = 2                      # pixels per interface px
WIDTH, COLUMNS, GAP = 392, 4, 28
FONTS = Path("/usr/share/fonts/TTF")
# custom_whats_custom.cpp, IconByName(), as files under Resources/icons
ICONS = {"payment": "payments/payment_card", "user": "menu/name_show", "notifications": "menu/info_notifications",
         "ticks": "menu/read_ticks"}
COLORS = ("windowBg", "windowFg", "windowBgOver", "windowSubTextFg", "windowActiveTextFg", "windowBgActive",
          "attentionButtonFg", "dialogsUnreadBg", "dialogsUnreadFg", "lightButtonFg")


def palette(tree, night):
    telegram = tree / "Telegram"
    text = (telegram / "lib_ui/ui/colors.palette").read_text(encoding="utf-8")
    if night:
        with zipfile.ZipFile(telegram / "Resources/night.tdesktop-theme") as z:
            text += "\n" + z.read("colors.tdesktop-theme").decode("utf-8")
    raw = dict(re.findall(r"^(\w+):\s*([#\w]+)", text, re.M))   # later lines win

    def value(name):
        return raw[name] if raw[name].startswith("#") else value(raw[name])
    return {name: value(name)[:7] for name in COLORS}


class Page:
    def __init__(self, tree, cards, version, logos, t):
        self.res, self.cards, self.version, self.logos, self.t = tree / "Telegram/Resources", cards, version, logos, t

    def font(self, size, semibold=False):
        return ImageFont.truetype(str(FONTS / f"OpenSans-{'SemiBold' if semibold else 'Regular'}.ttf"), size * K)

    def wrap(self, text, font, width):
        lines = [""]
        for word in text.split():
            longer = f"{lines[-1]} {word}".strip()
            if font.getlength(longer) > width * K and lines[-1]:
                lines.append(word)
            else:
                lines[-1] = longer
        return lines

    def icon(self, im, name, x, y, size):
        path = self.res / "icons" / (ICONS.get(name, f"menu/{name}") + "@3x.png")
        mask = Image.open(path).convert("L").resize((size * K,) * 2, Image.LANCZOS)
        im.paste(Image.new("RGB", mask.size, self.t["windowFg"]), (round(x * K), round(y * K)), mask)

    def glyph(self, im, card, mods, ours, x, width, y):
        big = Image.new("RGB", (width * K, 100 * K), self.t["windowBg"])   # smooth shapes: draw at 4x, shrink
        S, t = 4, self.t
        shapes = big.resize((width * K * S, 100 * K * S))
        d, u = ImageDraw.Draw(shapes), K * S
        dx, dy = (width - 56) // 2, 6

        def ellipse(ax, ay, size, fill):
            d.ellipse([ax * u, ay * u, (ax + size) * u, (ay + size) * u], fill=fill)
        ellipse(dx, dy, 56, t["windowBgOver"])
        big = shapes.resize(big.size, Image.LANCZOS)
        icon = next((m[5:] for m in mods if m.startswith("icon:")), card["icon"])
        if icon == "logo":
            logo = self.logos[ours].resize((40 * K,) * 2, Image.LANCZOS)
            big.paste(logo, ((dx + 8) * K, (dy + 8) * K), logo)
        else:
            self.icon(big, icon, dx + 10, dy + 10, 36)
        for mod in mods:
            kind, _, value = mod.partition(":")
            shapes = big.resize((width * K * S, 100 * K * S))
            d = ImageDraw.Draw(shapes)
            if kind == "strike":
                for color, w in ((t["windowBgOver"], 6), (t["attentionButtonFg"], 3)):
                    d.line([(dx + 9) * u, (dy + 9) * u, (dx + 47) * u, (dy + 47) * u], fill=color, width=w * u)
                    for cx, cy in ((dx + 9, dy + 9), (dx + 47, dy + 47)):
                        ellipse(cx - w / 2, cy - w / 2, w, color)
                big = shapes.resize(big.size, Image.LANCZOS)
            elif kind == "sub":
                ellipse(dx + 32, dy + 32, 26, t["windowBg"])
                big = shapes.resize(big.size, Image.LANCZOS)
                self.icon(big, value, dx + 35, dy + 35, 20)
            elif kind == "badge":
                f, h = self.font(13, True), 20
                w = max(round(f.getlength(value) / K) + 10, h)
                bx, by = dx + 56 - 6 - w // 2, dy - 4
                for grow, color in ((2, t["windowBg"]), (0, t["dialogsUnreadBg"])):
                    d.rounded_rectangle([(bx - grow) * u, (by - grow) * u, (bx + w + grow) * u, (by + h + grow) * u],
                                        (h / 2 + grow) * u, fill=color)
                big = shapes.resize(big.size, Image.LANCZOS)
                ImageDraw.Draw(big).text(((bx + w / 2) * K, (by + h / 2) * K), value, font=f,
                                         fill=t["dialogsUnreadFg"], anchor="mm")
            elif kind == "label":
                text = value.replace("{version}", self.version).replace("{build}", f"{self.version} · b42")
                ImageDraw.Draw(big).text((width * K / 2, (dy + 56 + 6 + 9) * K), text, font=self.font(13), anchor="mm",
                                         fill=t["windowActiveTextFg" if ours else "windowSubTextFg"])
        im.paste(big.crop((0, 0, width * K, 86 * K)), (x * K, y * K))

    def divider(self, text):
        f = self.font(13)
        lines = self.wrap(text, f, WIDTH - 44)
        im = Image.new("RGB", (WIDTH * K, (8 + 18 * len(lines) + 16) * K), self.t["windowBgOver"])
        for i, line in enumerate(lines):
            ImageDraw.Draw(im).text((22 * K, (8 + 18 * i + 9) * K), line, font=f, fill=self.t["windowSubTextFg"], anchor="lm")
        return im

    def card(self, card):
        t, body = self.t, self.font(14)
        lines = self.wrap(card["line"], body, WIDTH - 44)
        im = Image.new("RGB", (WIDTH * K, 700 * K), t["windowBg"])
        d, y = ImageDraw.Draw(im), 6 + 7
        d.text((22 * K, (y + 10) * K), card["title"], font=self.font(14, True), fill=t["windowActiveTextFg"], anchor="lm")
        y += 19 + 9
        for line in lines:
            d.text((22 * K, (y + 11) * K), line, font=body, fill=t["windowFg"], anchor="lm")
            y += 22
        y += 12
        column = (WIDTH - 44 - 28) // 2
        self.glyph(im, card, card["stock"], False, 22, column, y)
        self.glyph(im, card, card["ours"], True, 22 + column + 28, column, y)
        ax, ay = 22 + column, y + 6 + 28
        for line in ([(ax, ay), (ax + 28, ay)], [(ax + 23, ay - 5), (ax + 28, ay), (ax + 23, ay + 5)]):
            d.line([(px * K, py * K) for px, py in line], fill=t["windowSubTextFg"], width=2 * K, joint="curve")
        y += 86 + 12
        if "toggle" in card:
            d.text((22 * K, (y + 20) * K), card["title"], font=body, fill=t["windowFg"], anchor="lm")
            on = card["toggle"] != "ghostMode"          # the defaults
            left, color = WIDTH - 22 - 34, t["windowBgActive"] if on else t["windowSubTextFg"]
            d.rounded_rectangle([left * K, (y + 13) * K, (left + 30) * K, (y + 27) * K], 7 * K, fill=color)
            knob = left + (14 if on else -2)
            d.ellipse([knob * K, (y + 11) * K, (knob + 18) * K, (y + 29) * K], fill=t["windowBg"], outline=color, width=2 * K)
            y += 38
        if "open" in card:
            d.text((22 * K, (y + 20) * K), "Show me", font=body, fill=t["lightButtonFg"], anchor="lm")
            y += 38
        return stack([im.crop((0, 0, WIDTH * K, (y + 6) * K)), self.divider("patch " + card["patch"].split("-")[0])])


def stack(parts):
    im = Image.new("RGB", (parts[0].width, sum(p.height for p in parts)))
    y = 0
    for part in parts:
        im.paste(part, (0, y))
        y += part.height
    return im


def main(tree, out):
    with tempfile.TemporaryDirectory() as tmp:
        flat = Path(tmp) / "cards.json"
        subprocess.run([sys.executable, ROOT / "cards/build.py", "desktop", flat], check=True)
        data = json.loads(flat.read_text(encoding="utf-8"))
        # untouched even when build.sh has recoloured the tree
        stock = subprocess.run(["git", "-C", tree, "show", "upstream:Telegram/Resources/art/logo_256_no_margin.png"],
                               check=True, capture_output=True).stdout
        blue, purple = Path(tmp) / "blue.png", Path(tmp) / "purple.png"
        blue.write_bytes(stock)
        purple.write_bytes(stock)
        rotate(purple)
        logos = {False: Image.open(blue).convert("RGBA"), True: Image.open(purple).convert("RGBA")}
    version = re.search(r"^TDESKTOP_VERSION=(\S+)", (ROOT / "desktop/UPSTREAM").read_text(), re.M)[1]
    for name in ("day", "night"):
        page = Page(tree, data["cards"], version, logos, palette(tree, name == "night"))
        parts = [page.divider(f"Telegram {version} plus {data['patches']} patches. Left: the official app. "
                              "Right: this one.")] + [page.card(c) for c in data["cards"]]
        # One long scrolling page, cut into columns to fit a picture.
        limit, columns = sum(p.height for p in parts) / COLUMNS, [[]]
        for part in parts:
            if sum(p.height for p in columns[-1]) + part.height / 2 > limit and len(columns) < COLUMNS:
                columns.append([])
            columns[-1].append(part)
        columns = [stack(c) for c in columns]
        sheet = Image.new("RGB", ((WIDTH * len(columns) + GAP * (len(columns) + 1)) * K,
                                  max(c.height for c in columns) + 2 * GAP * K), "#9aa7b3" if name == "day" else "#0b1016")
        for i, column in enumerate(columns):
            sheet.paste(column, ((GAP + i * (WIDTH + GAP)) * K, GAP * K))
        sheet.save(out / f"whats-custom-{name}.png", optimize=True)
        print(out / f"whats-custom-{name}.png", sheet.size)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

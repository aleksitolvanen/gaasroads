"""Draws the pictures of The Grid's city into Scripts/fx/. Needs numpy and Pillow.

    python3 raw/grid/make_grid.py [OUT]

grid_racks.png     a wall of server racks that repeats both ways, 8 cabinets by 32 units:
                   R the wall, G lights that stay on, B lights that blink, A red lights
grid_signs.png     the names: R letters, or the poster's black ink; G its red ink; B its paper
grid_eye_name.png  the name round the eye's iris, with room round it for its glow

The names are parodies in plain lettering, with no logo. Only the drawn letters
ship, no font file. The fonts, found by file name among the system's own:
Noto Sans Medium (SIL Open Font License 1.1), Hack Bold (MIT, with parts under
the Bitstream Vera licence), DejaVu Serif Bold and DejaVu Sans Condensed Bold
(Bitstream Vera licence), C059 Bold (AGPL 3 with an exception for documents that
embed it). The seeds are fixed, so a run draws the same pictures again.
"""
import math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# Drawn this much larger, then reduced
S = 2
# One name a row of 128 px: text, font, size, space between letters
NAMES = [("Tyrell Corporation", "NotoSans-Medium.ttf", 96, 6), ("Envydia", "Hack-Bold.ttf", 108, 10),
         ("Misanthropic", "DejaVuSerif-Bold.ttf", 100, 4), ("Obstacle", "DejaVuSansCondensed-Bold.ttf", 112, 14)]
CONDENSED = "DejaVuSansCondensed-Bold.ttf"

def racks():
    rng = np.random.default_rng(12)
    cabs, units, cw, uh = 8, 32, 64, 32
    img = np.zeros((units * uh, cabs * cw, 4), np.float32)
    # Whole stretches of a cabinet are busy or idle, so a far wall still has a pattern
    busy = np.clip(rng.random((units // 4, cabs)) * 1.3 - 0.25, 0.08, 0.9)
    # Two dark joints, one wide and one narrow, so the repeat does not read as floors
    joints = {0, 1, 19}
    for u in range(units):
        for c in range(cabs):
            cell = img[u * uh:(u + 1) * uh, c * cw:(c + 1) * cw]
            shade = rng.random()
            wall = np.full((uh, cw), 0.45 + 0.35 * shade, np.float32)
            if shade > 0.6:
                wall[(np.arange(uh) % 8) < 4] *= 0.55  # air vents
            wall[-3:] *= 0.5  # the gap under a unit
            wall[:, :3] *= 0.3
            wall[:, -3:] *= 0.3
            if u in joints:
                cell[..., 0] = wall * 0.45
                continue
            cell[..., 0] = wall
            rows = 2 if rng.random() > 0.65 else 1
            for r in range(rows):
                for k in range(7):
                    if rng.random() > busy[u // 4, c]:
                        continue
                    x, y = 8 + k * 7, 8 + r * 11
                    kind = rng.random()
                    cell[y:y + 5, x:x + 4, 3 if kind < 0.07 else (2 if kind < 0.5 else 1)] = 1.0
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA")

def signs():
    random.seed(4)
    side = 1024 * S
    red, green, blue = (Image.new("L", (side, side), 0) for _ in range(3))
    ink, ink2, paper = (ImageDraw.Draw(i) for i in (red, green, blue))
    widths = []
    for i, (text, name, size, space) in enumerate(NAMES):
        font = ImageFont.truetype(name, size * S)
        x, base = 24 * S, (i * 128 + 96) * S
        for ch in text:
            ink.text((x, base), ch, font=font, fill=255, anchor="ls")
            x += font.getlength(ch) + space * S
        widths.append(round((x - space * S + 24 * S) / S))
    # The protest poster on the lower half: torn paper, a person's eye wide
    # open and a machine's struck out
    y0 = 512 * S
    edge = [(10 * S + k * 1004 * S / 59, y0 + (10 + random.random() * 8) * S) for k in range(60)]
    edge += [((1014 - random.random() * 8) * S, y0 + (12 + k * 488 / 29) * S) for k in range(30)]
    edge += [((1014 - k * 1004 / 59) * S, y0 + (498 - random.random() * 12) * S) for k in range(60)]
    edge += [((10 + random.random() * 8) * S, y0 + (498 - k * 486 / 29) * S) for k in range(30)]
    paper.polygon(edge, fill=255)
    at = lambda x, y: (x * S, y0 + y * S)
    disc = lambda d, x, y, r, **how: d.ellipse([*at(x - r, y - r), *at(x + r, y + r)], **how)
    cx, cy = 300, 158
    lid = lambda t: cy - 118 * math.sin(math.pi * t) ** 0.8
    ts = [i / 40 for i in range(41)]
    ink.line([at(cx - 190 + 380 * t, lid(t)) for t in ts], fill=255, width=17 * S, joint="curve")
    ink.line([at(cx - 190 + 380 * t, cy + 86 * math.sin(math.pi * t) ** 0.9) for t in ts], fill=255, width=13 * S, joint="curve")
    disc(ink, cx, cy - 14, 62, outline=255, width=13 * S)
    disc(ink, cx, cy - 14, 28, fill=255)
    for a in range(-3, 4):
        x = cx + a * 47.5
        y = lid(0.5 + a * 0.125)
        ink.line([at(x, y - 4), at(x + a * 13, y - 28 + abs(a) * 3)], fill=255, width=11 * S)
    mx, my = 740, 145
    disc(ink, mx, my, 100, fill=255)
    disc(ink, mx, my, 52, fill=0)
    disc(ink, mx, my, 18, fill=255)
    disc(ink2, mx, my, 52, fill=255)
    disc(ink2, mx, my, 18, fill=0)
    for s in (1, -1):
        cross = [at(mx - 135, my - 118 * s), at(mx + 135, my + 118 * s)]
        ink.line(cross, fill=0, width=44 * S)
        ink2.line(cross, fill=255, width=30 * S)
    size = 158 * S
    size = int(size * 940 * S / ImageFont.truetype(CONDENSED, size).getlength("OpenYourAIs"))
    ink.text(at(512, 396), "OpenYourAIs", font=ImageFont.truetype(CONDENSED, size), fill=255, anchor="ms")
    ink2.text(at(512, 468), "wake up. unplug.", font=ImageFont.truetype(CONDENSED, 58 * S), fill=255, anchor="ms")
    # Rough ink: specks bitten out of it, and drips
    specks = np.random.default_rng(4).normal(128, 90, (side // 6, side // 6)).clip(0, 255).astype(np.uint8)
    specks = Image.fromarray(specks).resize((side, side), Image.BICUBIC).filter(ImageFilter.GaussianBlur(2))
    half = (0, y0, side, side)
    bite = specks.point(lambda v: 0 if v < 62 else 255).crop(half)
    for layer in (red, green):
        part = layer.crop(half)
        layer.paste(Image.composite(part, Image.new("L", part.size, 0), bite), (0, y0))
    for x in (214, 338, 560, 700, 838):
        ink.line([at(x, 394), at(x, 394 + random.randint(14, 40))], fill=255, width=7 * S)
    print("GridCity.NAME_WIDTHS, in 1024ths:", widths)
    return Image.merge("RGB", [c.resize((1024, 1024), Image.LANCZOS) for c in (red, green, blue)])

def eye_name(text="SPYLANTIR", space=26):
    font = ImageFont.truetype("C059-Bold.otf", 300)
    img = Image.new("L", (int(sum(font.getlength(c) + space for c in text)) + 40, 420), 0)
    draw, x = ImageDraw.Draw(img), 20
    for c in text:
        draw.text((x, 340), c, font=font, fill=255, stroke_width=5, stroke_fill=255, anchor="ls")
        x += font.getlength(c) + space
    out = Image.new("L", (1024, 192), 0)
    out.paste(img.crop(img.getbbox()).resize((944, 128), Image.LANCZOS), (40, 32))
    return out

if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parents[2] / "Scripts/fx")
    for name, picture in (("racks", racks()), ("signs", signs()), ("eye_name", eye_name())):
        picture.save(out / f"grid_{name}.png", optimize=True)

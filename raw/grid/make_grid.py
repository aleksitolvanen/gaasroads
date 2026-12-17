"""Draws the pictures of The Grid's city into Scripts/fx/. Needs numpy and Pillow.

    python3 raw/grid/make_grid.py [OUT]

grid_racks.png     a wall of server racks that repeats both ways, 8 cabinets by 32 units:
                   R the wall, G lights that stay on, B lights that blink, A red lights
grid_signs.png     the companies' names, a row of 128 px each: R letters, G accent
                   (rules, rim, stripes, lamps), B board
                   and the graffiti, in the lower half and beside the shorter names:
                   R white paint, G red paint, B the black paint sprayed under both
grid_eye_name.png  the name round the eye's iris, with room round it for its glow

The names are parodies with no logo, in letters and colors unlike the real
companies' own. Only the drawn letters ship, no font file. The fonts of
grid_signs.png lie in raw/grid/fonts with their licences, the SIL Open Font
License 1.1. C059 Bold (AGPL 3 with an exception for documents that embed it) is
found by file name among the system's own. The seeds are fixed, so a run draws
the same pictures again.
"""
import math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

# Drawn this much larger, then reduced
S = 2
FONTS = Path(__file__).parent / "fonts"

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

def font(name, size, weight=None):
    f = ImageFont.truetype(FONTS / f"{name}.ttf", int(size * S))
    if weight:
        f.set_variation_by_axes([weight])
    return f

def scaled(*points):
    return [(x * S, y * S) for x, y in points]

# ---------------- the companies ----------------

def width(text, f, space):
    return sum(f.getlength(c) / S + space for c in text) - space

def letters(draw, text, f, x, base, space):
    for c in text:
        draw.text((x * S, base * S), c, font=f, fill=255, anchor="ls")
        x += f.getlength(c) / S + space

# Each draws its name on the layers' ink, accent and board and returns its width

def tyrell(ink, accent, board):
    """Carved capitals, the first of each word larger, between double rules"""
    large, small = font("Cinzel", 86, 900), font("Cinzel", 66, 900)
    x = 34
    for word in ("TYRELL", "CORPORATION"):
        letters(ink, word[0], large, x, 92, 0)
        x += large.getlength(word[0]) / S + 3
        letters(ink, word[1:], small, x, 92, 3)
        x += width(word[1:], small, 3) + 21
    w = x + 13
    board.rectangle(scaled((8, 2), (w - 8, 126)), fill=255)
    for y, thick in ((8, 4), (15, 2), (111, 2), (116, 4)):
        accent.rectangle(scaled((20, y), (w - 20, y + thick)), fill=255)
    return w

def envydia(ink, accent, board):
    """Racing letters on a slanted board with cut corners and a thick rim"""
    f = font("RacingSansOne", 112)
    w = width("ENVYDIA", f, 5) + 110
    outside = scaled((34, 3), (w - 3, 3), (w - 3, 60), (w - 34, 125), (3, 125), (3, 68))
    board.polygon(outside, fill=255)
    accent.polygon(outside, fill=255)
    accent.polygon(scaled((39, 13), (w - 13, 13), (w - 13, 56), (w - 39, 115), (13, 115), (13, 72)), fill=0)
    letters(ink, "ENVYDIA", f, 54, 103, 5)
    return w

def misanthropic(ink, accent, board):
    """Black letter on a panel with pointed ends and a thin line inside its edge"""
    f = font("GrenzeGotisch", 122, 700)
    w = width("Misanthropic", f, 3) + 130
    board.polygon(scaled((46, 2), (w - 46, 2), (w - 2, 64), (w - 46, 126), (46, 126), (2, 64)), fill=255)
    accent.line(scaled((49, 11), (w - 49, 11), (w - 12.8, 64), (w - 49, 117), (49, 117), (12.8, 64), (49, 11)), fill=255, width=3 * S, joint="curve")
    letters(ink, "Misanthropic", f, 65, 94, 3)
    return w

def obstacle(ink, accent, board):
    """Stencil letters on a road barrier: slanted stripes over and under, a lamp at each end"""
    f = font("BlackOpsOne", 88)
    w = width("OBSTACLE", f, 8) + 150
    board.rounded_rectangle(scaled((2, 2), (w - 2, 126)), 8 * S, fill=255)
    for x in range(-176, int(w) + 176, 44):
        accent.polygon(scaled((x, 0), (x + 22, 0), (x - 106, 128), (x - 128, 128)), fill=255)
    for inside in (((0, 0), (w, 7)), ((0, 25), (w, 103)), ((0, 121), (w, 128)), ((0, 0), (7, 128)), ((w - 7, 0), (1024, 128))):
        accent.rectangle(scaled(*inside), fill=0)
    for x in (38, w - 38):
        accent.ellipse(scaled((x - 22, 42), (x + 22, 86)), fill=255)
    letters(ink, "OBSTACLE", f, 75, 96, 8)
    return w

# ---------------- the graffiti ----------------

class Wall:
    """A stretch of wall w x h px to spray on, with a seed of its own"""

    def __init__(self, w, h, seed):
        self.size = (w * S, h * S)
        self.white, self.red = (Image.new("L", self.size, 0) for _ in range(2))
        self.random = random.Random(seed)
        self.noise = np.random.default_rng(seed)

    def write(self, paint, text, f, x, base, space, climb=0.04, off=3, thick=1.5):
        """Letters by hand: each a little turned, higher or lower, the line climbing"""
        for c in text:
            letter = Image.new("L", self.size, 0)
            y = base - climb * x + self.random.uniform(-off, off)
            ImageDraw.Draw(letter).text((x * S, y * S), c, font=f, fill=255, anchor="ls", stroke_width=int(thick * S))
            letter = letter.rotate(self.random.uniform(-5, 5), center=(x * S + f.getlength(c) / 2, y * S - f.size * 0.3), resample=Image.BICUBIC)
            paint.paste(ImageChops.lighter(paint, letter))
            x += f.getlength(c) / S + space

    def stroke(self, paint, points, thick, shake=1.5):
        """One pull of the can, with round ends"""
        draw = ImageDraw.Draw(paint)
        points = scaled(*((x + self.random.uniform(-shake, shake), y + self.random.uniform(-shake, shake)) for x, y in points))
        draw.line(points, fill=255, width=int(thick * S), joint="curve")
        r = thick * S / 2
        for x, y in (points[0], points[-1]):
            draw.ellipse([x - r, y - r, x + r, y + r], fill=255)

    def loop(self, paint, cx, cy, r, start, end, thick, drift=0.1):
        """A circle drawn in one go from start to end degrees, so it is not quite
        round and its end misses its beginning by drift radiuses"""
        phase = self.random.uniform(0, math.tau)
        points = []
        for i in range(61):
            a = math.radians(start + (end - start) * i / 60)
            far = r * (1 + drift * (i / 60 - 0.5) + 0.035 * math.sin(2 * a + phase))
            points.append((cx + far * math.cos(a), cy + far * math.sin(a)))
        self.stroke(paint, points, thick, 0.3)

    def capital_i(self, paint, x, base, high, thick):
        """With bars: the font's own could be a small l"""
        self.stroke(paint, [(x, base - high * 0.95), (x - high * 0.04, base - high * 0.5), (x + high * 0.01, base)], thick, 2)
        self.stroke(paint, [(x - high * 0.28, base - high * 0.96), (x + high * 0.33, base - high * 1.02)], thick * 0.8, 2)
        self.stroke(paint, [(x - high * 0.3, base + high * 0.03), (x + high * 0.34, base - high * 0.02)], thick * 0.8, 2)

    def drips(self, paint, count, long, thick=4.5):
        """Paint running down from where a stroke ends"""
        wet = np.asarray(paint) > 128
        draw = ImageDraw.Draw(paint)
        made = 0
        for _ in range(count * 40):
            x = self.random.randrange(8, self.size[0] - 8)
            ends = [y for y in np.flatnonzero(wet[:-1, x]) if not wet[y + 1:y + 14 * S, x].any()]
            if not ends or made == count:
                continue
            y = self.random.choice(ends)
            # No run reaches the picture's edge, where it would end square
            run = min(self.random.uniform(0.25, 1) ** 1.5 * long * S, self.size[1] - 8 * S - y)
            r = self.random.uniform(0.6, 1) * thick * S / 2
            draw.polygon([(x - r * 1.5, y - 6 * S), (x + r * 1.5, y - 6 * S), (x + r * 0.75, y + 10 * S), (x + r * 0.6, y + run),
                          (x - r * 0.6, y + run), (x - r * 0.75, y + 10 * S)], fill=255)
            draw.ellipse([x - r, y + run - r * 1.6, x + r, y + run + r * 1.3], fill=255)
            made += 1

    def spray(self, paint, soft=2.2, mist=15, amount=0.42):
        """What a can leaves of the strokes: a core with a soft edge, and droplets round it"""
        blurred = lambda by: np.asarray(paint.filter(ImageFilter.GaussianBlur(by * S)), np.float32) / 255
        coarse = lambda values, how: np.asarray(Image.fromarray(values.astype(np.float32)).resize(self.size, how))
        h, w = self.size[1], self.size[0]
        core = np.clip((blurred(soft) - 0.25) / 0.45, 0, 1)
        far = blurred(mist)
        droplets = coarse(self.noise.random((h // 2, w // 2)), Image.BILINEAR)
        # Thin patches in the core, where the can ran dry
        dry = coarse(self.noise.normal(0.5, 0.35, (h // 14, w // 14)).clip(0, 1), Image.BICUBIC)
        core *= 0.93 + 0.07 * np.clip(dry * 2.2, 0, 1)
        return np.maximum(core, np.clip((far * 1.3 - droplets + 0.02) * 6, 0, 1) * amount + far * 0.2)

    def sprayed(self, under, grow):
        """The three layers. Black goes on first round the strokes in under, so
        that no light behind eats into them"""
        small = under.resize((under.width // 4, under.height // 4)).filter(ImageFilter.MaxFilter(grow * S // 4 * 2 + 1))
        black = ImageChops.offset(small.resize(self.size, Image.BICUBIC), 3 * S, 4 * S)
        return self.spray(self.white), self.spray(self.red), self.spray(black, 5, 13, 0.5)

    def scrawled(self):
        """The layers of a slogan on a sign, wet enough to run, on a black patch
        that closes the gaps: a lit letter in one reads as part of the slogan"""
        strokes = ImageChops.lighter(self.white, self.red).resize((self.size[0] // 8, self.size[1] // 8))
        patch = strokes.filter(ImageFilter.MaxFilter(21 * S // 8 * 2 + 1)).filter(ImageFilter.MinFilter(19 * S // 8 * 2 + 1))
        under = ImageChops.lighter(patch.resize(self.size, Image.BICUBIC), ImageChops.lighter(self.white, self.red))
        # The spray fades out before the picture's edge, where it would end square
        inside = Image.new("L", self.size, 0)
        ImageDraw.Draw(inside).rectangle(scaled((20, 18), (self.size[0] / S - 24, self.size[1] / S - 24)), fill=255)
        under = ImageChops.darker(under, inside)
        self.drips(self.white, 4, 20, 5)
        self.drips(self.red, 5, 20, 5)
        return self.sprayed(under, 7)

def piece():
    """OPEN YOUR AIs, with a person's eye wide open, 640 x 512"""
    wall = Wall(640, 512, 4)
    small, large = font("SedgwickAveDisplay", 160), font("SedgwickAveDisplay", 210)
    wall.write(wall.white, "OPEN", small, 24, 164, 9, off=4, thick=2.4)
    wall.write(wall.white, "YOUR", small, 236, 312, 8, off=4, thick=2.4)
    wall.write(wall.red, "A", large, 268, 484, 0, off=2, thick=3)
    wall.capital_i(wall.red, 442, 460, 122, 24)
    wall.write(wall.red, "S", large, 494, 470, 0, 0, off=2, thick=3)
    cx, cy, r, thick = 128, 384, 62, 14
    share = [i / 23 for i in range(24)]
    upper = [(cx - 1.75 * r + 3.5 * r * t, cy - 1.12 * r * math.sin(math.pi * t) ** 0.85) for t in share]
    lower = [(cx + 1.75 * r - 3.6 * r * t, cy + 0.85 * r * math.sin(math.pi * t) ** 0.9) for t in share]
    wall.stroke(wall.white, upper + lower[2:], thick)
    wall.loop(wall.white, cx, cy - 0.1 * r, 0.56 * r, -80, 300, thick)
    ImageDraw.Draw(wall.white).ellipse(scaled((cx - 0.2 * r, cy - 0.3 * r), (cx + 0.2 * r, cy + 0.1 * r)), fill=255)
    for degrees in (-58, -30, 0, 30, 58):
        out = math.sin(math.radians(degrees))
        x, y = cx + out * 1.45 * r, cy - math.cos(math.radians(degrees * 0.8)) * 1.12 * r
        wall.stroke(wall.white, [(x, y - 0.12 * r), (x + out * 0.45 * r, y - 0.48 * r)], thick * 0.8, 1)
    under = ImageChops.lighter(wall.white, wall.red)
    wall.drips(wall.white, 15, 90)
    wall.drips(wall.red, 6, 44, 6)
    return wall.sprayed(under, 13)

def mark():
    """The machine's round eye struck out, over the movement's words, 384 x 512.
    Its upper half is also sprayed alone"""
    wall = Wall(384, 512, 10)
    cx, cy = 192, 122
    wall.loop(wall.white, cx, cy, 82, -120, 290, 15, 0.16)
    wall.loop(wall.white, cx, cy, 35, -40, 350, 14, 0.2)
    wall.stroke(wall.red, [(76, 34), (130, 66), (200, 124), (256, 172), (296, 204)], 24, 4)
    wall.stroke(wall.red, [(312, 20), (250, 76), (190, 128), (128, 176), (94, 212)], 24, 4)
    wall.drips(wall.white, 4, 34, 5)
    wall.drips(wall.red, 5, 34, 7)
    f = font("SedgwickAveDisplay", 92)
    wall.write(wall.white, "WAKE", f, 24, 368, 3)
    wall.write(wall.white, "UP", f, 270, 368, 3)
    wall.write(wall.red, "UNPLUG", f, 36, 474, 2)
    under = ImageChops.lighter(wall.white, wall.red)
    wall.drips(wall.white, 4, 22)
    wall.drips(wall.red, 5, 24)
    return wall.sprayed(under, 9)

def ai_lies():
    """Dashed across a company's sign, 352 x 128"""
    wall = Wall(352, 128, 4)
    f = font("SedgwickAveDisplay", 84)
    wall.write(wall.red, "A", f, 24, 98, 0, off=1, thick=1.6)
    wall.capital_i(wall.red, 104, 94, 58, 15)
    # The font's own L could be a small h
    wall.stroke(wall.white, [(166, 32), (160, 62), (156, 94), (174, 95), (192, 90)], 14)
    wall.capital_i(wall.white, 216, 90, 56, 13)
    wall.write(wall.white, "ES", f, 238, 98, 2, off=1, thick=1.2)
    return wall.scrawled()

def no_ai():
    """Dashed across a company's sign, 288 x 128"""
    wall = Wall(288, 128, 10)
    f = font("SedgwickAveDisplay", 90)
    wall.write(wall.white, "NO", f, 24, 100, 6, off=2, thick=1.2)
    wall.write(wall.red, "A", f, 152, 100, 0, off=1, thick=1.6)
    wall.capital_i(wall.red, 238, 95, 62, 16)
    return wall.scrawled()

def signs():
    picture = np.zeros((1024, 1024, 3), np.uint8)
    def put(layers, x, y, w, h):
        for c, layer in enumerate(layers):
            layer = layer if isinstance(layer, Image.Image) else Image.fromarray((layer * 255).astype(np.uint8))
            picture[y:y + h, x:x + w, c] = np.asarray(layer.resize((w, h), Image.LANCZOS))
    widths = []
    for row, draw_name in enumerate((tyrell, envydia, misanthropic, obstacle)):
        layers = [Image.new("L", (1024 * S, 128 * S), 0) for _ in range(3)]
        widths.append(round(draw_name(*map(ImageDraw.Draw, layers))))
        put(layers, 0, row * 128, 1024, 128)
    # Where GridCity.GRAFFITI finds them
    for draw_paint, x, y, w, h in ((piece, 0, 512, 640, 512), (mark, 640, 512, 384, 512), (ai_lies, 672, 128, 352, 128), (no_ai, 736, 384, 288, 128)):
        put(draw_paint(), x, y, w, h)
        # 32 steps of paint look the same as 256 and take far less room
        part = picture[y:y + h, x:x + w]
        part[:] = np.round(np.round(part / 255 * 31) / 31 * 255)
    print("GridCity.NAME_WIDTHS, in 1024ths:", widths)
    return Image.fromarray(picture)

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

"""Builds Media/ of the addon: the Onest fonts and the textures (docs/ui-kit.md, "Media").

    uv run --no-project --python 3.13 --with fonttools==4.60.1 --with pillow==12.0.0 docs/media/build.py

The font comes from Google Fonts at a fixed commit and is checked by its hash. Everything else is drawn here, but the
logo (sign.png beside this file, our own). Of the icons below the gear and the speech bubble are Lucide's (ISC, its licence goes
into Media/ too); the other lines are our own, in its manner; the last is the mark of Patreon."""
import hashlib
import struct
import urllib.request
from io import BytesIO
from pathlib import Path

from fontTools import subset
from fontTools.pens.recordingPen import RecordingPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
MEDIA = HERE.parents[1] / 'Media'
SOURCE = 'https://raw.githubusercontent.com/google/fonts/4c1db3aec83c67dd223dd82a68c039cab30917a9/ofl/onest/'
SHA = {'Onest%5Bwght%5D.ttf': '966c5c29b4755da84b6854d5c21dd4eaa2420225d0e9874de602de176d4a9f31',
       'OFL.txt': '071195d8806e226faeee60259c28ca67b458227af5195a73f5cfcab06e3003bc'}
LUCIDE = 'https://raw.githubusercontent.com/lucide-icons/lucide/0.460.0/LICENSE'
LUCIDE_SHA = '1e7290b35280a048667bbf0ebabac1c7fd52a75300e8b2946ac165715997f2bc'
TEXT = [*range(0x20, 0x7F), *range(0xA0, 0x180), *range(0x400, 0x460), 0x490, 0x491,           # Latin, Cyrillic
        *range(0x2010, 0x2016), *range(0x2018, 0x201F), 0x2022, 0x2026, 0x2039, 0x203A, 0x2116, 0x2212]
DIGITS = ('zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine')
SUMS = [ord(c) for c in '0123456789 ,.+-gsckM<\u2212\u2013\u2014']
TRACKING = 25              # of 1000: the mock-up's letter-spacing .025em, which the game cannot set itself
SMOOTH = 8                 # shapes are drawn this many times larger


# 24 x 24, as the app's site draws them: the lines, and how thick they are
LINES = {
    'Gold': ('M3 21h18M6 17v-5M12 17V4M18 17V9', 1.8),
    'Bag': ('M5 8h14l1 12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1zM8.5 11V7a3.5 3.5 0 0 1 7 0v4', 1.8),
    'Book': ('M5 4.5h11a3 3 0 0 1 3 3V20H8a3 3 0 0 1-3-3zM9 9h6M9 13h6', 1.8),
    'Gear': ('M15 12a3 3 0 1 1-6 0 3 3 0 0 1 6 0zM12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 '
             '0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 '
             '0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-'
             '.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-'
             '.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z', 1.8),
    'Info': ('M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0zM12 11v5.5M12 7.6v.1', 1.8),
    'Screen': ('M4 5h16v14H4zM4 9.500h16', 1.9),
    'Arrow': ('M6 15l6-6 6 6', 2.2),                                            # upside down for the other way
}
TALK = ('M2.992 16.342a2 2 0 0 1 .094 1.167l-1.065 3.29a1 1 0 0 0 1.236 1.168l3.413-.998a2 2 0 0 1 1.099.092 10 10 0 1 0-4.777-4.719z',
        (7.6, 12), (12, 12), (16.4, 12))
PATREON = ('M1033.05 324.45c-.19-137.9-107.59-250.92-233.6-291.7-156.48-50.64-362.86-43.3-512.28 27.2-181.1 85.46-237.99 272.66-240.11 '
           '459.36-1.74 153.5 13.58 557.79 241.62 560.67 169.44 2.15 194.67-216.18 273.07-321.33 55.78-74.81 127.6-95.94 216.01-117.82 '
           '151.95-37.61 255.51-157.53 255.29-316.38z')


def fetch(url, sha):
    data = urllib.request.urlopen(url, timeout=60).read()
    if hashlib.sha256(data).hexdigest() != sha:
        raise SystemExit(f'{url}: not the file this script was written for')
    return data


def font(data, weight, name, letters, tracking=TRACKING, columns=False):
    """columns: digits of one width, for numbers under each other."""
    f = instancer.instantiateVariableFont(TTFont(BytesIO(data), recalcTimestamp=False), {'wght': weight})
    for table in f['cmap'].tables if columns else ():    # for good: the game knows no font features
        for i, digit in enumerate(DIGITS):
            if 0x30 + i in table.cmap:
                table.cmap[0x30 + i] = f'{digit}.tf'
    options = subset.Options(layout_features=[], hinting=False, name_IDs=[0, 1, 2, 3, 4, 5, 6, 13, 14], notdef_outline=True)
    s = subset.Subsetter(options)
    s.populate(unicodes=letters)
    s.subset(f)
    for glyph, (width, left) in f['hmtx'].metrics.items():
        if width:
            f['hmtx'].metrics[glyph] = (width + tracking, left)
    family = name.replace('-', ' ')
    for record in list(f['name'].names):
        text = {1: family, 2: 'Regular', 3: f'PriceHead {name}', 4: family, 6: name}.get(record.nameID)
        if text:
            f['name'].setName(text, record.nameID, record.platformID, record.platEncID, record.langID)
    f.save(MEDIA / f'{name}.ttf')


def tga(image, name):
    """32 bit, not compressed, rows from the bottom: what every client reads."""
    w, h = image.size
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    r, g, b, a = image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).split()
    (MEDIA / f'{name}.tga').write_bytes(header + Image.merge('RGBA', (b, g, r, a)).tobytes())


def shape(size, draw):
    """White, its form in the alpha channel: the addon gives the colour."""
    mask = Image.new('L', (size * SMOOTH,) * 2, 0)
    draw(ImageDraw.Draw(mask))
    white = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    white.putalpha(mask.resize((size, size), Image.Resampling.BOX))
    return white


def rounded(size, radius, corners=(True, True, True, True), line=False):
    """Corners: top left, top right, bottom right, bottom left."""
    end = size * SMOOTH - 1

    def draw(d):
        d.rounded_rectangle((0, 0, end, end), radius * SMOOTH, fill=255, corners=corners)
        if line:
            d.rounded_rectangle((SMOOTH, SMOOTH, end - SMOOTH, end - SMOOTH), (radius - 1) * SMOOTH, fill=0)

    return shape(size, draw)


def cross(d):
    k, a, b, r = 32 * SMOOTH / 24, 6, 18, 32 * SMOOTH / 24
    for line in ((a, a, b, b), (b, a, a, b)):
        x1, y1, x2, y2 = (v * k for v in line)
        d.line((x1, y1, x2, y2), fill=255, width=round(2 * r))


def stroke(points, width):
    """A line through points of a 24 x 24 drawing, with round ends."""
    def draw(d):
        k = 32 * SMOOTH / 24
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            d.line((x1 * k, y1 * k, x2 * k, y2 * k), fill=255, width=round(width * k))
        for x, y in points:
            r = width * k / 2
            d.ellipse((x * k - r, y * k - r, x * k + r, y * k + r), fill=255)
    return draw


def glass(d):
    k = 32 * SMOOTH / 24
    d.ellipse((3.5 * k, 3.5 * k, 18.5 * k, 18.5 * k), fill=255)
    d.ellipse((5.5 * k, 5.5 * k, 16.5 * k, 16.5 * k), fill=0)
    stroke(((16, 16), (20.5, 20.5)), 2)(d)


def grip(d):
    for line in (((22, 3), (3, 22)), ((22, 13), (13, 22))):
        stroke(line, 2.6)(d)


def outline(path, steps=24):
    """The lines of an SVG path, its curves as many short ones."""
    pen, lines = RecordingPen(), []
    parse_path(path, pen)
    for what, points in pen.value:
        if what == 'moveTo':
            lines.append([points[0]])
        elif what == 'lineTo':
            lines[-1].append(points[0])
        elif what in ('curveTo', 'qCurveTo'):
            ends = [lines[-1][-1], *points]
            for i in range(1, steps + 1):
                t, now = i / steps, ends
                while len(now) > 1:
                    now = [(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t) for (x1, y1), (x2, y2) in zip(now, now[1:])]
                lines[-1].append(now[0])
        elif what == 'closePath':
            lines[-1].append(lines[-1][0])
    return lines


def drawn(path, width):
    def draw(d):
        for line in outline(path):
            stroke(line, width)(d)
    return draw


def talk(d):
    k = 32 * SMOOTH / 24
    d.polygon([(x * k, y * k) for x, y in outline(TALK[0])[0]], fill=255)
    for x, y in TALK[1:]:
        d.ellipse(((x - 1.35) * k, (y - 1.35) * k, (x + 1.35) * k, (y + 1.35) * k), fill=0)


def patreon(d):
    k = 32 * SMOOTH / 1080
    d.polygon([(x * k, y * k) for x, y in outline(PATREON)[0]], fill=255)


def glow(w=256, h=128):
    """The warm light over the top left corner: an ellipse 760 x 300 round a point 90 right of that corner and 40 over it, strongest there.
    The texture is the part 850 x 260 of it that is on the window."""
    light = Image.new('L', (w, h))
    light.putdata([round(255 * max(0, 1 - (((x + .5) * 850 / w - 90) ** 2 / 760 ** 2 + ((y + .5) * 260 / h + 40) ** 2 / 300 ** 2) ** .5))
                   for y in range(h) for x in range(w)])
    white = Image.new('RGBA', (w, h), (255, 255, 255, 0))
    white.putalpha(light)
    return white


def whole(form):
    """A form over the whole texture: "ellipse", or points of it as shares."""
    end = 16 * SMOOTH - 1
    return lambda d: d.ellipse((0, 0, end, end), fill=255) if form == 'ellipse' else d.polygon([(x * end, y * end) for x, y in form], fill=255)


def main():
    MEDIA.mkdir(exist_ok=True)
    data = fetch(SOURCE + 'Onest%5Bwght%5D.ttf', SHA['Onest%5Bwght%5D.ttf'])
    font(data, 400, 'Onest-Regular', TEXT)
    font(data, 500, 'Onest-Medium', TEXT)
    font(data, 400, 'Onest-Sum', SUMS, tracking=0)                                   # the large sums
    font(data, 400, 'Onest-Table', SUMS, columns=True)                               # the axis and the table
    font(data, 700, 'Onest-Mark', [ord(c) for c in 'PriceHead'])
    font(data, 600, 'Onest-Semi', [*range(0x20, 0x7F), 0xB7, 0x2019])                # a page's name, the chosen row of the menu
    font(data, 600, 'Onest-Caps', [0x20, 0x26, *range(0x41, 0x5B)], tracking=110)     # a group's name in the menu
    (MEDIA / 'OFL.txt').write_bytes(fetch(SOURCE + 'OFL.txt', SHA['OFL.txt']))
    (MEDIA / 'LUCIDE.txt').write_bytes(fetch(LUCIDE, LUCIDE_SHA))
    for name, (path, width) in LINES.items():
        tga(shape(32, drawn(path, width)), name)
    tga(shape(32, talk), 'Talk')
    tga(shape(32, patreon), 'Patreon')
    tga(glow(), 'Glow')
    tga(rounded(16, 4), 'Fill4')                                                    # a part of a switch of several
    tga(rounded(16, 4, line=True), 'Line4')                                         # the rim of an item's icon
    tga(rounded(32, 4.5), 'Icon')                                                   # cuts the corners of an item's icon
    tga(rounded(8, 3, (True, False, False, True)), 'Edge3')                         # the strip of a chosen row
    for radius, size in ((10, 32), (8, 32), (7, 16), (6, 16)):                      # window and cards, buttons, the hover card
        tga(rounded(size, radius), f'Fill{radius}')
        tga(rounded(size, radius, line=True), f'Line{radius}')
    tga(rounded(32, 11), 'Fill11')                                                  # a switch, 22 high
    tga(shape(16, whole('ellipse')), 'Knob')
    tga(rounded(8, 3), 'Fill3')                                                     # a check box, the scroll bar
    tga(rounded(8, 3, line=True), 'Line3')
    tga(shape(32, stroke(((4, 12.5), (9.5, 18), (20, 6.5)), 4)), 'Tick')
    tga(shape(32, glass), 'Find')
    tga(shape(16, whole(((0.1, 0.25), (0.9, 0.25), (0.5, 0.8)))), 'Down')             # a sorted column; upside down for "up"
    tga(rounded(32, 13), 'Fill13')                                                  # a pill of the header, 26 high
    tga(rounded(32, 10, (True, True, False, False)), 'Top10')                        # the header of the window
    tga(rounded(32, 10, (False, False, False, True)), 'Foot10')                      # its menu
    tga(rounded(32, 10, (False, False, True, True)), 'Base10')                       # the foot of a table
    tga(rounded(16, 4, (True, True, False, False)), 'Bar')
    tga(Image.new('RGBA', (8, 8), (255, 255, 255, 255)), 'Block')                    # a bar too small for corners
    tga(shape(32, cross), 'Close')
    tga(shape(32, grip), 'Grip')                                                    # the corner that scales the window
    tga(Image.open(HERE / 'sign.png').convert('RGBA').resize((64, 64), Image.Resampling.LANCZOS), 'Sign')
    for path in sorted(MEDIA.iterdir()):
        print(f'{path.stat().st_size:7} {path.name}')


main()

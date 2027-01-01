"""A picture of the UI kit without the game: runs the addon's Lua on the fake of run_tracker.py, works out the anchors and
draws every region with the files of Media/. The places, sizes, colours, textures and letters are the addon's own; how
the game itself sets a line of text or smooths an edge is not known here, so the look is still judged in the game.

    uv run --no-project --python 3.13 --with lupa --with pillow==12.0.0 tests/render_kit.py out.png [Lua to run first]
    ... tests/render_kit.py --trial out.png [Lua]            the trial of the new window, UI/KitTrial.lua

The Lua may use `win` (the preview's window) and `K`: 'local b = win.chart.bars[13]; b._h.OnEnter(b)' shows the hover."""
import os
import re
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import run_tracker as R  # noqa: E402

MEDIA = Path(__file__).resolve().parents[1] / 'Media'
ZOOM = 2
ART = os.environ.get('GAME_ART') and Path(os.environ['GAME_ART'])      # a folder with the game's own .blp files, when there is one
LAYERS = ('BACKGROUND', 'BORDER', 'ARTWORK', 'OVERLAY', 'HIGHLIGHT')

# rect(w): left, bottom, right, top in the units of the window, from all the anchors of a region
LAYOUT = r'''
local AT = { TOPLEFT = { 0, 1 }, TOP = { .5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, .5 }, CENTER = { .5, .5 },
             RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { .5, 0 }, BOTTOMRIGHT = { 1, 0 } }
local function text(w) return w._kind == "FontString" end
function rect(w)
  if w == root then return 0, 0, w._width, w._height end
  if w._all then return rect(w._all == true and w._parent or w._all) end
  if w._parent and w._parent._child == w then                  -- the game holds a scroll child at the top left
    local l, _, _, t = rect(w._parent)
    return l, t - w._height, l + w._width, t
  end
  local xs, ys = {}, {}
  for _, p in ipairs(w._points or {}) do
    local to, there, x, y = w._parent, p[1], 0, 0
    if type(p[2]) == "number" then x, y = p[2], p[3]
    elseif p[2] then to, there, x, y = p[2], p[3] or p[1], p[4] or 0, p[5] or 0 end
    local l, b, r, t = rect(to)
    local here, at = AT[p[1]], AT[there]
    xs[#xs + 1] = { here[1], l + (r - l) * at[1] + x }
    ys[#ys + 1] = { here[2], b + (t - b) * at[2] + y }
  end
  local function span(list, size)
    for _, a in ipairs(list) do for _, c in ipairs(list) do
      if c[1] > a[1] then                                     -- two different points give the size
        local full = (c[2] - a[2]) / (c[1] - a[1])
        return a[2] - a[1] * full, a[2] + (1 - a[1]) * full
      end
    end end
    local a = list[1] or { 0, 0 }
    return a[2] - a[1] * size, a[2] + (1 - a[1]) * size
  end
  local l, r = span(xs, w._width or (text(w) and measure(w)) or 0)
  local b, t = span(ys, w._height or (text(w) and w._font._size0 or 0))
  return l, b, r, t
end
-- what only the picture needs to know of a region; the tests' fake learns a call once the game has shown what it does
function CreateColor(r, g, b, a) return { r, g, b, a or 1 } end
drawn = {
  SetVertexColor = function(w, r, g, b, a) w._vertex, w._grad = { r, g, b, a or 1 }, nil end,
  SetGradient = function(w, way, from, to) w._grad, w._vertex = { way, from, to }, nil end,
  SetFont = function(w, file, size) w._file0, w._size0 = file, size end,
  SetWidth = function(w, n)
    if text(w) then w._width = n > 0 and n or nil else meta_(w, "SetWidth")(w, n) end
  end,
  SetWordWrap = function(w, on) w._wrap = on end,
  SetClipsChildren = function(w, on) w._clips = on end,
  CreateMaskTexture = function(w) local m = w:CreateTexture(nil, "BACKGROUND"); m._mask = true; return m end,
  GetWrappedWidth = function(w) return wrappedwidth(w) end,
  AddMaskTexture = function(w, mask) w._cut = mask end,
}
local meta = getmetatable(UIParent).__index
meta_ = meta
local proto = getmetatable(UIParent)
proto.__index = function(t, k)
  if k == "GetWidth" and t ~= UIParent then return function(w) local l, _, r = rect(w); return r - l end end
  if k == "GetHeight" and t ~= UIParent then return function(w) local _, b, _, top = rect(w); return top - b end end
  if k == "GetStringWidth" then return measure end
  if drawn[k] then return drawn[k] end
  return meta(t, k)
end
local family = CreateFontFamily
CreateFontFamily = function(name, members)
  local f = family(name, members)
  f._file0, f._size0 = members[1].file, members[1].height
  return f
end
'''


def media(path):
    return MEDIA / str(path).rsplit('\\', 1)[1]


def pieces(text, colour):
    """|cffrrggbb...|r as (text, colour) pieces."""
    out, now = [], colour
    text = re.sub(r'\|T[^|]*UI-(\w+)Icon[^|]*\|t', lambda m: f'|m{m[1][0]}', text)         # a coin in the text
    while text:
        i = text.find('|')
        if i < 0:
            out.append((text, now))
            break
        if i:
            out.append((text[:i], now))
        if text[i:i + 2] == '|m':
            out.append((COINS[text[i + 2]], None))
            text = text[i + 3:]
        elif text[i:i + 2] == '|c':
            now, text = tuple(int(text[i + k:i + k + 2], 16) for k in (4, 6, 8)), text[i + 10:]
        else:
            now, text = colour, text[i + 2:]
    return out


COINS = {'G': (226, 178, 62), 'S': (186, 190, 196), 'C': (190, 112, 70)}
KOREAN = Path('/System/Library/Fonts/AppleSDGothicNeo.ttc')                      # the game has letters of its own for these


def font(widget):
    if KOREAN.is_file() and re.search('[\uac00-\ud7a3]', str(widget._text or '')):
        return ImageFont.truetype(str(KOREAN), widget._font._size0 * ZOOM)
    return ImageFont.truetype(str(media(widget._font._file0)), widget._font._size0 * ZOOM)


def width(widget):
    return sum(length(font(widget), t) for t, _ in pieces(str(widget._text or ''), None)) / ZOOM


def length(f, piece):
    return 14 * ZOOM if isinstance(piece, tuple) else f.getlength(piece)          # a coin is 12 wide, 2 from its number


def wrapped(text, f, room):
    """The text in lines no wider than room; the third and later ones become an ellipsis."""
    lines = ['']
    for word in text.split(' '):
        longer = f'{lines[-1]} {word}'.strip()
        if lines[-1] and f.getlength(longer) > room:
            lines.append(word)
        else:
            lines[-1] = longer
    if len(lines) > 2:
        while f.getlength(lines[1] + '...') > room:
            lines[1] = lines[1][:-1]
        lines = [lines[0], lines[1] + '...']
    return lines


def faded(way, one, two, size):
    """A gradient of the game: HORIZONTAL from the left, VERTICAL from the bottom."""
    ramp = Image.linear_gradient('L')                                            # dark at the top
    ramp = ramp.transpose(Image.Transpose.ROTATE_90 if way == 'HORIZONTAL' else Image.Transpose.FLIP_TOP_BOTTOM).resize(size)
    return Image.merge('RGBA', [ramp.point([round((one[i] + (two[i] - one[i]) * v / 255) * 255) for v in range(256)]) for i in (1, 2, 3, 4)])


def sliced(image, size, margins):
    if not margins:
        return image.resize(size, Image.Resampling.BICUBIC)
    left, top, right, bottom = (margins[i] for i in (1, 2, 3, 4))
    w, h = image.size
    out = Image.new('RGBA', size)
    xs = ((0, left, 0, left * ZOOM), (left, w - right, left * ZOOM, size[0] - right * ZOOM), (w - right, w, size[0] - right * ZOOM, size[0]))
    ys = ((0, top, 0, top * ZOOM), (top, h - bottom, top * ZOOM, size[1] - bottom * ZOOM), (h - bottom, h, size[1] - bottom * ZOOM, size[1]))
    for x1, x2, u1, u2 in xs:
        for y1, y2, v1, v2 in ys:
            if x2 > x1 and y2 > y1 and u2 > u1 and v2 > v1:
                out.paste(image.crop((x1, y1, x2, y2)).resize((u2 - u1, v2 - v1), Image.Resampling.BICUBIC), (u1, v1))
    return out


def main(out, extra='', trial=False):
    lua = R.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(R.PRELUDE)
    g = lua.globals()
    g.measure = width
    g.wrappedwidth = lambda w: max(font(w).getlength(x) for x in wrapped(str(w._text), font(w), w._width * ZOOM)) / ZOOM
    lua.execute(LAYOUT)
    lua.execute('PriceHeadDB = nil; UIParent._width, UIParent._height = 1366, 768; '
                'C_Item.GetItemQualityColor = function() return 0.12, 1, 0 end')
    ns = R.load_addon(lua)
    # the window is the origin; it is known to the layout before anything is anchored to it
    lua.execute('local make = CreateFrame; CreateFrame = function(k, n, p, t) local w = make(k, n, p, t); '
                'if p == UIParent then root = w end return w end')
    R.load_kit(lua, ns)
    g.ns = ns
    # the game's own letters: any narrow face will do for the picture
    lua.execute('for f, size in pairs({ [ChatFontNormal] = 14, [GameTooltipText] = 12, [GameTooltipHeaderText] = 14 }) do '
                'f._file0, f._size0 = "x\\\\Onest-Regular.ttf", size end')
    if trial:
        run = lua.eval('function(src, ns) assert((loadstring or load)(src, "@KitTrial"))("PriceHead", ns) end')
        run((MEDIA.parent / 'UI/KitTrial.lua').read_text(encoding='utf-8'), ns)
        lua.execute('local q = { [13468] = 1, [14047] = 1, [12001] = 2, [10196] = 2, [12811] = 2, [12363] = 2, [14344] = 3 }; '
                    'local c = { [0] = { .62, .62, .62 }, { 1, 1, 1 }, { .12, 1, 0 }, { 0, .44, .87 } }; '
                    'C_Item.GetItemQualityByID = function(id) return q[id] or 1 end; C_Item.GetItemIconByID = function() return 1 end; '
                    'C_Item.GetItemQualityColor = function(n) return unpack(c[n]) end; ns.KitPreview = ns.KitTrial')
    lua.execute('K = ns.Kit; win = ns.KitPreview(); assert(win, _said[1]); win:Show()\n' + extra)
    root = g.root
    size = (int(root._width * ZOOM), int(root._height * ZOOM))
    canvas = Image.new('RGBA', size, (0x2F, 0x36, 0x2E, 255))

    def region(w):
        l, b, r, t = lua.globals().rect(w)
        x1, y1, x2, y2 = (round(v * ZOOM) for v in (l, root._height - t, r, root._height - b))
        if w._kind == 'FontString':
            colour = tuple(round(w._color[i] * 255) for i in (1, 2, 3))
            x, f, d = l * ZOOM, font(w), ImageDraw.Draw(canvas)
            middle = (y1 + y2) / 2 + (f.getmetrics()[0] - f.getmetrics()[1]) / 2
            if w._wrap and w._width and f.getlength(str(w._text or '')) > w._width * ZOOM:
                for i, line in enumerate(wrapped(str(w._text), f, w._width * ZOOM)):
                    d.text((x, middle + (i - 0.5) * w._font._size0 * 1.2 * ZOOM), line, font=f, fill=colour, anchor='ls')
                return
            for text, c in pieces(str(w._text or ''), colour):
                if isinstance(text, tuple):
                    d.ellipse((x + 3 * ZOOM, (y1 + y2) / 2 - 5 * ZOOM, x + 13 * ZOOM, (y1 + y2) / 2 + 5 * ZOOM), fill=text)
                    x += length(f, text)
                    continue
                d.text((x, middle), text, font=f, fill=c, anchor='ls')
                x += f.getlength(text)
            return
        if x2 <= x1 or y2 <= y1 or w._mask:
            return
        if w._colortex:
            image = Image.new('RGBA', (x2 - x1, y2 - y1), tuple(round(w._colortex[i] * 255) for i in (1, 2, 3)) + (255,))
        elif w._tex and 'PriceHead' in str(w._tex):
            image = sliced(Image.open(media(w._tex)).convert('RGBA'), (x2 - x1, y2 - y1), w._slice)
            if w._coord and w._coord[3] == 1:                                    # upside down
                image = image.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            if w._vertex:
                alpha = 1 if w._vertex[4] is None else w._vertex[4]
                tint = Image.new('RGBA', image.size, tuple(round(v * 255) for v in (w._vertex[1], w._vertex[2], w._vertex[3], alpha)))
                image = ImageChops.multiply(image, tint)
            if w._grad:
                image = ImageChops.multiply(image, faded(w._grad[1], w._grad[2], w._grad[3], image.size))
        elif ART and (ART / (str(w._tex).rsplit('\\', 1)[-1] + '.blp')).is_file():
            icon = Image.open(ART / (str(w._tex).rsplit('\\', 1)[-1] + '.blp')).convert('RGBA')
            image = icon.resize((x2 - x1, y2 - y1), Image.Resampling.BICUBIC)
        else:                                                                    # an icon of the game: a grey square
            image = Image.new('RGBA', (x2 - x1, y2 - y1), (90, 90, 90, 255))
        if w._cut:
            cut = sliced(Image.open(media(w._cut._tex)).convert('RGBA'), image.size, w._cut._slice)
            image.putalpha(ImageChops.multiply(image.getchannel('A'), cut.getchannel('A')))
        x, y = max(0, -x1), max(0, -y1)
        if image.width > x and image.height > y:
            canvas.alpha_composite(image.crop((x, y, *image.size)), (x1 + x, y1 + y))

    def typed(w):
        l, b, r, t = lua.globals().rect(w)
        f, text = font(w), str(w._text or '')
        x = r * ZOOM - f.getlength(text) if w._justify == 'RIGHT' else l * ZOOM
        middle = (root._height - (t + b) / 2) * ZOOM + (f.getmetrics()[0] - f.getmetrics()[1]) / 2
        ImageDraw.Draw(canvas).text((x, middle), text, font=f, fill=(255, 255, 255), anchor='ls')

    def frame(w):
        nonlocal canvas
        if not w._shown:
            return
        if (w._alpha or 1) < 1:                                                  # a dim frame: drawn whole, then laid over
            under, alpha, w._alpha = canvas.copy(), w._alpha, 1
            frame(w)
            canvas, w._alpha = Image.blend(under, canvas, alpha), alpha
            return
        if w._clips:                                                             # drawn whole, then only its own place is kept
            under, w._clips = canvas.copy(), False
            frame(w)
            l, b, r, t = (round(v * ZOOM) for v in lua.globals().rect(w))
            box, w._clips = (l, size[1] - t, r, size[1] - b), True
            under.paste(canvas.crop(box), box)
            canvas = under
            return
        if w._kind == 'EditBox':
            typed(w)
        kids = list(w._kids.values()) if w._kids else []
        regions = [k for k in kids if k._kind in ('Texture', 'FontString') and k._shown]
        for k in sorted(regions, key=lambda k: (LAYERS.index(k._layer), k._sublevel or 0, k._kind == 'FontString')):
            region(k)
        for k in sorted((k for k in kids if k._kind not in ('Texture', 'FontString')), key=lambda k: k._level or 1):
            frame(k)

    frame(root)
    canvas.convert('RGB').save(out)


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--trial']
    main(*args, trial='--trial' in sys.argv)

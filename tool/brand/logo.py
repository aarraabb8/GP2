"""JordanSide logo system generator (V1 palette).

Geometry is defined once on a 100x100 grid (centre 50,50) and reused by
every variant, by the Figma import and by the Flutter painter.
"""
import math, os, json
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

BASALT, LIME, OLIVE, BRASS = '#141615', '#F6F4EF', '#2E473B', '#C59B5F'
BRASS_DEEP = '#7E5F33'  # text-accent token: brass that passes 4.5:1 on limestone
OUT = os.path.join(os.path.dirname(__file__), '../../assets/brand/svg')
os.makedirs(OUT, exist_ok=True)
FONT = os.path.join(os.path.dirname(__file__), '../../assets/fonts/CormorantGaramond-SemiBold.ttf')
UI_FONT = os.path.join(os.path.dirname(__file__), '../../assets/fonts/ReadexPro-Medium.ttf')

C = 50.0
RING_R, RING_W = 33.0, 4.6


def pt(r, deg):  # screen angle: 0 = east, 90 = south
    a = math.radians(deg)
    return C + r * math.cos(a), C + r * math.sin(a)


def arc(a0, a1, r=RING_R):
    x0, y0 = pt(r, a0); x1, y1 = pt(r, a1)
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return f'M{x0:.2f} {y0:.2f}A{r} {r} 0 {large} 1 {x1:.2f} {y1:.2f}'


# Ring: open at N, E, W for the pointers, and at the lower right where the
# route leaves the compass.
RING_ARCS = [(283, 347), (193, 257), (112, 167)]


def kite(deg, r_out, r_mid, r_in, half):
    """A compass pointer pointing outwards at screen angle [deg]."""
    o = pt(r_out, deg); i = pt(r_in, deg); m = pt(r_mid, deg)
    nx, ny = -math.sin(math.radians(deg)), math.cos(math.radians(deg))
    a = (m[0] + nx * half, m[1] + ny * half); b = (m[0] - nx * half, m[1] - ny * half)
    return f'M{o[0]:.2f} {o[1]:.2f}L{a[0]:.2f} {a[1]:.2f}L{i[0]:.2f} {i[1]:.2f}L{b[0]:.2f} {b[1]:.2f}Z'


POINTERS = [kite(270, 47.5, 38.5, 33.5, 3.4), kite(180, 47.5, 38.5, 33.5, 3.4), kite(0, 47.5, 38.5, 33.5, 3.4)]
POINTER_S = kite(90, 46, 39, 35, 2.6)  # app icon / seal only


def star(r_out=20.5, r_in=13.0, cx=C, cy=C - 4):
    pts = []
    for k in range(16):
        r = r_out if k % 2 == 0 else r_in
        a = math.radians(-90 + k * 22.5)
        pts.append(f'{cx + r * math.cos(a):.2f} {cy + r * math.sin(a):.2f}')
    return 'M' + 'L'.join(pts) + 'Z'


STAR = star()
STAR_INNER = star(10.5, 6.7)  # used by the solid small-size star cut-out
CENTRE = 'M50 42L52.5 46L50 50L47.5 46Z'
# Route: a tapered road that sweeps up from the lower left towards the star.
ROAD = 'M32.5 85.5C37 76.2 44.2 69.6 53 65.2L55.8 68.4C48.6 72.6 43.4 78.6 40.6 85.8Z'
# Leaf/landscape: Jordan's hills and fields, closing the compass.
LEAF = 'M45.2 86.6C52.6 71.2 66.6 60.2 84.4 55.6C83.4 71.8 69.6 85.6 45.2 86.6Z'


def symbol(ring=OLIVE, starc=OLIVE, pointer=BRASS, road=BRASS, leaf=OLIVE, centre=BRASS,
           small=False, south=False):
    w = RING_W + (1.6 if small else 0)
    parts = [f'<path d="{arc(a, b)}" fill="none" stroke="{ring}" stroke-width="{w}" stroke-linecap="butt"/>'
             for a, b in RING_ARCS]
    ptrs = POINTERS[:1] if small else POINTERS + ([POINTER_S] if south else [])
    parts += [f'<path d="{p}" fill="{pointer}"/>' for p in ptrs]
    if small:
        parts.append(f'<path d="{star(22, 14)}" fill="{starc}"/>')
    else:
        parts.append(f'<path d="{STAR}" fill="none" stroke="{starc}" stroke-width="3.6" stroke-linejoin="miter"/>')
        parts.append(f'<path d="{CENTRE}" fill="{centre}"/>')
    parts.append(f'<path d="{ROAD}" fill="{road}"/>')
    parts.append(f'<path d="{LEAF}" fill="{leaf}"/>')
    return '\n'.join(parts)


def glyph_run(text, font_path, size, x, y, fill, tracking=0.0):
    """Text converted to outlines so SVGs need no font."""
    f = TTFont(font_path); gs = f.getGlyphSet(); cmap = f.getBestCmap(); upm = f['head'].unitsPerEm
    hmtx = f['hmtx']; s = size / upm; out = []; cx = x
    for ch in text:
        g = cmap.get(ord(ch))
        if g is None:
            cx += size * 0.3; continue
        pen = SVGPathPen(gs)
        gs[g].draw(TransformPen(pen, (s, 0, 0, -s, cx, y)))
        d = pen.getCommands()
        if d:
            out.append(f'<path d="{d}" fill="{fill}"/>')
        cx += hmtx[g][0] * s + tracking
    return '\n'.join(out), cx - x - tracking


def text_width(text, font_path, size, tracking=0.0):
    return glyph_run(text, font_path, size, 0, 0, '#000', tracking)[1]


def svg(w, h, body, bg=None, rx=0):
    b = f'<rect width="{w}" height="{h}" rx="{rx}" fill="{bg}"/>' if bg else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">'
            f'{b}{body}</svg>')


def place(sym, x, y, size):
    return f'<g transform="translate({x} {y}) scale({size / 100})">{sym}</g>'


WORD = 'JordanSide'
PAL = {
    'light': dict(sym={}, word=BASALT, bg=LIME),
    'dark': dict(sym=dict(ring=LIME, starc=LIME, pointer=BRASS, road=LIME, leaf=BRASS, centre=BRASS), word=LIME, bg=BASALT),
    'mono-black': dict(sym=dict(ring=BASALT, starc=BASALT, pointer=BASALT, road=BASALT, leaf=BASALT, centre=BASALT), word=BASALT, bg=None),
    'mono-white': dict(sym=dict(ring=LIME, starc=LIME, pointer=LIME, road=LIME, leaf=LIME, centre=LIME), word=LIME, bg=None),
    'brass': dict(sym=dict(ring=BRASS, starc=BRASS, pointer=BRASS, road=BRASS, leaf=BRASS, centre=BRASS), word=BRASS, bg=BASALT),
}


def horizontal(p, preview_bg=False):
    sz = 120; fs = 92; tw = text_width(WORD, FONT, fs)
    w = sz + 22 + tw + 8; h = sz
    word, _ = glyph_run(WORD, FONT, fs, sz + 22, 84, p['word'])
    return svg(round(w), h, place(symbol(**p['sym']), 0, 0, sz) + word, p['bg'] if preview_bg else None)


def stacked(p, preview_bg=False):
    fs = 76; tw = text_width(WORD, FONT, fs); w = max(tw, 150) + 20; sz = 150
    word, _ = glyph_run(WORD, FONT, fs, (w - tw) / 2, sz + 70, p['word'])
    return svg(round(w), sz + 92, place(symbol(**p['sym']), (w - sz) / 2, 0, sz) + word, p['bg'] if preview_bg else None)


def symbol_only(p, size=200, small=False):
    return svg(size, size, place(symbol(small=small, **p['sym']), 0, 0, size))


def app_icon(size=1024, rounded=True, padding=0.17):
    s = size * (1 - 2 * padding)
    sym = symbol(ring=BRASS, starc=BRASS, pointer=BRASS, road=LIME, leaf=BRASS, centre=LIME, south=False)
    return svg(size, size, place(sym, size * padding, size * padding, s), OLIVE, rx=size * 0.2237 if rounded else 0)


def favicon(size=64):
    sym = symbol(ring=LIME, starc=BRASS, pointer=BRASS, road=LIME, leaf=BRASS, small=True)
    return svg(size, size, place(sym, size * 0.06, size * 0.06, size * 0.88), OLIVE, rx=size * 0.22)


def seal(colour=OLIVE, accent=BRASS, size=240):
    """Digital Passport stamp/seal: double ring, circular legend, emblem."""
    c = size / 2; parts = [
        f'<circle cx="{c}" cy="{c}" r="{c - 4}" fill="none" stroke="{colour}" stroke-width="3"/>',
        f'<circle cx="{c}" cy="{c}" r="{c - 12}" fill="none" stroke="{colour}" stroke-width="1.2"/>',
        f'<circle cx="{c}" cy="{c}" r="{c * 0.56}" fill="none" stroke="{colour}" stroke-width="1.2" stroke-dasharray="2 3"/>']
    legend = 'JORDANSIDE  ·  DIGITAL PASSPORT  ·  جوازك الرقمي  · '
    legend = 'JORDANSIDE · DIGITAL PASSPORT · EXPLORE JORDAN · '
    f = TTFont(UI_FONT); gs = f.getGlyphSet(); cmap = f.getBestCmap(); upm = f['head'].unitsPerEm; hm = f['hmtx']
    fs = size * 0.068; sc = fs / upm; r = c - 24
    widths = [hm[cmap[ord(ch)]][0] * sc + fs * 0.12 for ch in legend]
    total = sum(widths); ang = -90.0; step = 360 / total
    for ch, wch in zip(legend, widths):
        g = cmap[ord(ch)]; mid = ang + wch * step / 2
        a = math.radians(mid); x = c + r * math.cos(a); y = c + r * math.sin(a)
        pen = SVGPathPen(gs); gw = hm[g][0] * sc
        gs[g].draw(TransformPen(pen, (sc, 0, 0, -sc, -gw / 2, fs * 0.36)))
        d = pen.getCommands()
        if d:
            parts.append(f'<path transform="translate({x:.2f} {y:.2f}) rotate({mid + 90:.2f})" d="{d}" fill="{colour}"/>')
        ang += wch * step
    sym = symbol(ring=colour, starc=colour, pointer=accent, road=accent, leaf=colour, centre=accent)
    parts.append(place(sym, c - size * 0.27, c - size * 0.27, size * 0.54))
    return svg(size, size, '\n'.join(parts))


def write(name, s):
    open(os.path.join(OUT, name + '.svg'), 'w').write(s)


if __name__ == '__main__':
    for k, p in PAL.items():
        write(f'jordanside-horizontal-{k}', horizontal(p))
        write(f'jordanside-stacked-{k}', stacked(p))
        write(f'jordanside-symbol-{k}', symbol_only(p))
    write('jordanside-primary', stacked(PAL['light']))
    write('jordanside-symbol-small', symbol_only(PAL['light'], 64, small=True))
    write('jordanside-app-icon', app_icon())
    write('jordanside-app-icon-square', app_icon(rounded=False))
    write('jordanside-favicon', favicon())
    write('jordanside-passport-seal', seal())
    write('jordanside-passport-seal-brass', seal(BRASS, LIME))
    json.dump(dict(ring_arcs=RING_ARCS, ring_r=RING_R, ring_w=RING_W, pointers=POINTERS, star=STAR,
                   centre=CENTRE, road=ROAD, leaf=LEAF), open(os.path.join(OUT, 'geometry.json'), 'w'), indent=1)
    print('ok', len(os.listdir(OUT)))

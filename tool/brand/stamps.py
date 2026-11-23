"""Digital Passport catalog + stamp illustrations (single source).

Each illustration is line art on a 100x100 grid made of a few primitives,
so the same data renders as SVG (Figma, exports) and as Flutter canvas calls.
Ops: l=polyline, p=closed polygon, f=filled polygon, c=circle, fc=filled
circle, a=arc (cx,cy,r,startDeg,endDeg; screen angles, clockwise), q=quadratic
(x0,y0,cx,cy,x1,y1), r=rect(x,y,w,h).
"""
import math, json

REGIONS = [
    # id, EN, AR, ink light, ink dark, motif
    ('amman', 'Amman', 'عمّان', '#141615', '#F6F4EF'),
    ('ajloun', 'Ajloun', 'عجلون', '#2E473B', '#A9C7B3'),
    ('jerash', 'Jerash', 'جرش', '#7E5F33', '#D8B784'),
    ('petra', 'Petra', 'البترا', '#A3392D', '#EF8E82'),
    ('wadirum', 'Wadi Rum', 'وادي رم', '#93600F', '#E0B160'),
    ('aqaba', 'Aqaba', 'العقبة', '#3F6B4C', '#8CC09B'),
    ('deadsea', 'Dead Sea', 'البحر الميت', '#4E524F', '#C9C6BD'),
    ('more', 'More of Jordan', 'المزيد من الأردن', '#7E5F33', '#D8B784'),
]

# id, region, EN name, AR name, theme, linked app place id (or None)
STAMPS = [
    ('amman-citadel', 'amman', 'Amman Citadel', 'جبل القلعة', 'heritage', None),
    ('roman-theatre', 'amman', 'Roman Theatre', 'المدرج الروماني', 'heritage', None),
    ('rainbow-street', 'amman', 'Rainbow Street', 'شارع الرينبو', 'hidden', 'rainbow'),
    ('ajloun-castle', 'ajloun', 'Ajloun Castle', 'قلعة عجلون', 'heritage', None),
    ('ajloun-forest', 'ajloun', 'Ajloun Forest', 'غابات عجلون', 'nature', 'ajloun'),
    ('oval-plaza', 'jerash', 'Oval Plaza', 'الساحة البيضاوية', 'heritage', None),
    ('hadrians-arch', 'jerash', "Hadrian's Arch", 'قوس هادريان', 'heritage', None),
    ('treasury', 'petra', 'The Treasury', 'الخزنة', 'heritage', None),
    ('monastery', 'petra', 'The Monastery', 'الدير', 'adventure', None),
    ('petra-siq', 'petra', 'Hidden Siq', 'السيق الخفي', 'hidden', 'petra'),
    ('royal-tombs', 'petra', 'Royal Tombs', 'الأضرحة الملكية', 'heritage', None),
    ('high-place', 'petra', 'High Place of Sacrifice', 'المذبح', 'nature', None),
    ('rum-camp', 'wadirum', 'Desert Camp', 'مخيم الصحراء', 'adventure', 'rum'),
    ('um-fruth', 'wadirum', 'Um Fruth Arch', 'جسر أم فرث', 'adventure', None),
    ('aqaba-reef', 'aqaba', 'Coral Reef', 'الشعاب المرجانية', 'nature', None),
    ('aqaba-gulf', 'aqaba', 'Gulf Shore', 'شاطئ الخليج', 'nature', None),
    ('deadsea-shore', 'deadsea', 'Salt Shore', 'شاطئ الملح', 'nature', 'deadsea'),
    ('mujib-siq', 'deadsea', 'Mujib Siq', 'سيق الموجب', 'adventure', 'mujib'),
    ('dana-village', 'more', 'Dana Village', 'قرية ضانا', 'nature', 'dana'),
    ('qusayr-amra', 'more', 'Qusayr Amra', 'قصير عمرة', 'hidden', 'amra'),
    ('salt-old-town', 'more', 'As-Salt Old Town', 'السلط القديمة', 'hidden', 'touqan'),
]

ACHIEVEMENTS = [
    # id, EN, AR, rule, threshold
    ('first-stamp', 'First Destination', 'الوجهة الأولى', 'any', 1),
    ('first-region', 'First Region Completed', 'أول منطقة مكتملة', 'region', 1),
    ('heritage', 'Heritage Explorer', 'مستكشف التراث', 'heritage', 3),
    ('nature', 'Nature Explorer', 'مستكشف الطبيعة', 'nature', 3),
    ('adventure', 'Adventure Seeker', 'باحث عن المغامرة', 'adventure', 3),
    ('hidden', 'Hidden Gems Explorer', 'مستكشف الجواهر الخفية', 'hidden', 3),
]


def cols(xs, base, top_fn, cap=4):
    o = []
    for x in xs:
        t = top_fn(x)
        o += [('l', [(x, base), (x, t)]), ('l', [(x - cap, t), (x + cap, t)])]
    return o


ART = {
    'amman-citadel': [('q', 6, 86, 50, 62, 94, 86), ('l', [(24, 72), (76, 72)]),
                      *cols([34, 50, 66], 72, lambda x: 34), ('l', [(29, 29), (55, 29)]), ('c', 78, 20, 5)],
    'roman-theatre': [('a', 50, 80, 38, 180, 360), ('a', 50, 80, 29, 180, 360), ('a', 50, 80, 20, 180, 360),
                      ('l', [(6, 80), (94, 80)]), ('l', [(50, 42), (50, 60)]), ('l', [(23, 53), (36, 66)]),
                      ('l', [(77, 53), (64, 66)]), ('r', 38, 82, 24, 6)],
    'rainbow-street': [('l', [(8, 86), (8, 78), (20, 78), (20, 70), (32, 70), (32, 62), (44, 62)]),
                       ('r', 50, 38, 20, 48), ('r', 70, 52, 22, 34), ('r', 55, 46, 4, 7), ('r', 62, 46, 4, 7),
                       ('r', 55, 60, 4, 7), ('r', 62, 60, 4, 7), ('a', 60, 86, 5, 180, 360), ('r', 76, 60, 4, 6),
                       ('r', 84, 60, 4, 6), ('a', 30, 40, 18, 200, 340), ('a', 30, 40, 12, 200, 340)],
    'ajloun-castle': [('q', 6, 88, 50, 72, 94, 88),
                      ('l', [(22, 76), (22, 46), (28, 46), (28, 40), (34, 40), (34, 46), (42, 46), (42, 30), (47, 30),
                             (47, 24), (53, 24), (53, 30), (58, 30), (58, 46), (66, 46), (66, 40), (72, 40), (72, 46),
                             (78, 46), (78, 76)]), ('a', 50, 76, 6, 180, 360), ('l', [(50, 36), (50, 42)]),
                      ('l', [(30, 54), (30, 60)]), ('l', [(70, 54), (70, 60)])],
    'ajloun-forest': [('p', [(30, 30), (17, 66), (43, 66)]), ('p', [(54, 18), (39, 62), (69, 62)]),
                      ('p', [(77, 38), (66, 68), (88, 68)]), ('l', [(6, 80), (94, 80)]),
                      ('l', [(30, 66), (30, 80)]), ('l', [(54, 62), (54, 80)]), ('l', [(77, 68), (77, 80)])],
    'oval-plaza': [('q', 6, 84, 50, 72, 94, 84),
                   *[op for x, h in [(12, 22), (24, 30), (36, 36), (50, 40), (64, 36), (76, 30), (88, 22)]
                     for op in (('l', [(x, 80 - (6 if x in (36, 50, 64) else 3)), (x, 80 - h - (6 if x in (36, 50, 64) else 3))]),
                                ('l', [(x - 3, 80 - h - (6 if x in (36, 50, 64) else 3)), (x + 3, 80 - h - (6 if x in (36, 50, 64) else 3))]))],
                   ('l', [(33, 37), (67, 37)])],
    'hadrians-arch': [('l', [(14, 84), (86, 84)]), ('p', [(18, 84), (18, 36), (82, 36), (82, 84)]),
                      ('p', [(30, 36), (30, 26), (70, 26), (70, 36)]), ('l', [(38, 84), (38, 60)]),
                      ('a', 50, 60, 12, 180, 360), ('l', [(62, 84), (62, 60)]), ('l', [(23, 84), (23, 66)]),
                      ('a', 28, 66, 5, 180, 360), ('l', [(33, 84), (33, 66)]), ('l', [(67, 84), (67, 66)]),
                      ('a', 72, 66, 5, 180, 360), ('l', [(77, 84), (77, 66)])],
    'treasury': [('l', [(10, 92), (14, 8)]), ('l', [(90, 92), (86, 8)]), ('l', [(18, 84), (82, 84)]),
                 *cols([26, 37, 63, 74], 84, lambda x: 54, 3), ('l', [(20, 52), (80, 52)]),
                 ('l', [(24, 52), (50, 42), (76, 52)]), ('r', 44, 66, 12, 18), ('r', 42, 20, 16, 20),
                 ('l', [(42, 20), (50, 12), (58, 20)]), ('l', [(22, 40), (34, 33), (34, 40)]),
                 ('l', [(78, 40), (66, 33), (66, 40)]), ('l', [(22, 40), (34, 40)]), ('l', [(66, 40), (78, 40)])],
    'monastery': [('r', 16, 46, 68, 40), ('r', 43, 62, 14, 24), ('l', [(26, 86), (26, 50)]),
                  ('l', [(36, 86), (36, 50)]), ('l', [(64, 86), (64, 50)]), ('l', [(74, 86), (74, 50)]),
                  ('r', 42, 24, 16, 22), ('l', [(42, 24), (50, 15), (58, 24)]), ('c', 50, 11, 3),
                  ('l', [(16, 46), (30, 36), (30, 46)]), ('l', [(84, 46), (70, 36), (70, 46)])],
    'petra-siq': [('l', [(30, 6), (37, 28), (28, 50), (39, 72), (33, 94)]),
                  ('l', [(70, 6), (62, 28), (71, 50), (60, 72), (67, 94)]),
                  ('l', [(12, 18), (24, 22)]), ('l', [(10, 40), (22, 44)]), ('l', [(76, 24), (88, 20)]),
                  ('l', [(78, 46), (90, 42)]), ('r', 45, 74, 10, 12), ('l', [(44, 74), (50, 68), (56, 74)])],
    # Traced from Figma "Stamp Art/royal-tombs" and "Stamp Art/high-place" (node 2035:506 / 2035:519).
    'royal-tombs': [('l', [(6, 86), (94, 86)]), ('r', 10, 40, 22, 46), ('r', 39, 30, 24, 56), ('r', 70, 44, 20, 42),
                    ('l', [(10, 40), (14, 34), (18, 40), (22, 34), (26, 40), (30, 34), (32, 40)]),
                    ('l', [(39, 30), (43, 23), (47, 30), (51, 23), (55, 30), (59, 23), (63, 30)]),
                    ('l', [(70, 44), (74, 38), (78, 44), (82, 38), (86, 44), (90, 38)]),
                    ('r', 46, 62, 10, 24), ('r', 17, 66, 8, 20), ('r', 76, 68, 8, 18), ('l', [(39, 50), (63, 50)])],
    'high-place': [('l', [(6, 88), (30, 52), (44, 62), (58, 30), (74, 56), (94, 88)]), ('r', 52, 14, 12, 16),
                   ('l', [(58, 8), (58, 14)]), ('l', [(20, 88), (34, 72), (40, 78)]), ('l', [(66, 64), (70, 70), (76, 68)]),
                   ('c', 26, 22, 5)],
    'rum-camp': [('l', [(6, 62), (16, 34), (24, 40), (32, 22), (44, 30), (52, 56)]),
                 ('l', [(52, 56), (60, 36), (70, 42), (78, 28), (94, 62)]), ('q', 6, 78, 38, 64, 68, 76),
                 ('q', 38, 88, 70, 74, 94, 84), ('p', [(62, 82), (72, 68), (82, 82)]), ('l', [(72, 68), (72, 82)]),
                 ('c', 22, 14, 4)],
    'um-fruth': [('l', [(6, 86), (94, 86)]), ('l', [(14, 86), (18, 42), (30, 28), (70, 26), (82, 38), (86, 86)]),
                 ('l', [(34, 86), (36, 58)]), ('q', 36, 58, 51, 38, 66, 58), ('l', [(66, 58), (66, 86)]),
                 ('l', [(51, 72), (51, 80)]), ('fc', 51, 68.5, 2), ('l', [(22, 50), (30, 46)]), ('l', [(74, 46), (80, 52)])],
    'aqaba-reef': [('q', 26, 50, 44, 34, 62, 50), ('q', 26, 50, 44, 66, 62, 50), ('p', [(62, 50), (74, 40), (74, 60)]),
                   ('fc', 36, 48, 2.2), ('l', [(20, 92), (20, 74), (13, 66)]), ('l', [(20, 74), (27, 64)]),
                   ('l', [(80, 92), (80, 72), (87, 64)]), ('l', [(80, 79), (73, 70)]),
                   ('q', 8, 20, 18, 14, 28, 20), ('q', 28, 20, 38, 26, 48, 20), ('q', 52, 20, 62, 14, 72, 20),
                   ('q', 72, 20, 82, 26, 92, 20), ('c', 58, 80, 2.5), ('c', 64, 72, 1.8)],
    'aqaba-gulf': [('a', 54, 56, 12, 180, 360), ('l', [(6, 56), (94, 56)]), ('l', [(20, 64), (88, 64)]),
                   ('l', [(34, 72), (78, 72)]), ('q', 22, 92, 16, 62, 26, 36), ('q', 26, 36, 12, 34, 8, 44),
                   ('q', 26, 36, 40, 30, 44, 40), ('q', 26, 36, 22, 22, 12, 22), ('q', 26, 36, 34, 22, 44, 26),
                   ('p', [(74, 48), (74, 28), (86, 48)]), ('l', [(68, 50), (90, 50)])],
    'deadsea-shore': [('l', [(6, 30), (22, 22), (38, 28), (56, 18), (74, 26), (94, 20)]),
                      ('q', 6, 42, 28, 36, 50, 42), ('q', 50, 42, 72, 48, 94, 42), ('q', 18, 52, 40, 48, 60, 52),
                      ('q', 12, 84, 24, 60, 36, 84), ('q', 32, 84, 46, 54, 60, 84), ('q', 56, 84, 70, 64, 84, 84),
                      ('l', [(6, 84), (94, 84)]), ('p', [(46, 66), (49, 62), (52, 66), (49, 70)]),
                      ('p', [(24, 72), (26, 69), (28, 72), (26, 75)])],
    'mujib-siq': [('l', [(10, 6), (22, 38), (13, 68), (24, 94)]), ('l', [(90, 6), (78, 38), (87, 68), (76, 94)]),
                  ('q', 28, 82, 39, 76, 50, 82), ('q', 50, 82, 61, 88, 72, 82), ('q', 32, 90, 42, 86, 52, 90),
                  ('l', [(46, 26), (46, 62)]), ('l', [(53, 30), (53, 66)]), ('l', [(40, 22), (59, 22)])],
    'dana-village': [('l', [(6, 40), (28, 20), (48, 32), (70, 14), (94, 34)]), ('l', [(6, 86), (94, 64)]),
                     ('r', 18, 60, 18, 18), ('r', 36, 50, 20, 24), ('r', 56, 56, 20, 14), ('r', 30, 38, 14, 12),
                     ('r', 24, 66, 4, 6), ('r', 42, 58, 4, 6), ('r', 50, 58, 4, 6), ('r', 62, 60, 4, 5)],
    'qusayr-amra': [('l', [(6, 86), (94, 86)]), ('l', [(14, 84), (14, 60)]), ('l', [(90, 84), (90, 60)]),
                    ('l', [(14, 84), (90, 84)]), ('a', 26, 60, 12, 180, 360), ('a', 50, 60, 12, 180, 360),
                    ('a', 74, 60, 12, 180, 360), ('a', 82, 48, 8, 180, 360), ('l', [(74, 48), (90, 48)]),
                    ('a', 40, 84, 6, 180, 360), ('l', [(62, 68), (62, 74)])],
    'salt-old-town': [('l', [(6, 88), (94, 76)]), ('r', 14, 52, 22, 30), ('a', 25, 66, 4, 180, 360),
                      ('l', [(21, 66), (21, 72)]), ('l', [(29, 66), (29, 72)]), ('r', 38, 40, 26, 40),
                      ('a', 45, 54, 3, 180, 360), ('a', 51, 54, 3, 180, 360), ('a', 57, 54, 3, 180, 360),
                      ('l', [(38, 62), (64, 62)]), ('r', 66, 54, 18, 24), ('l', [(78, 54), (78, 26)]),
                      ('r', 75, 22, 6, 6), ('l', [(78, 16), (78, 22)])],
}
assert set(ART) == {s[0] for s in STAMPS}


def arc_pts(cx, cy, r, a0, a1):
    x0, y0 = cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0))
    x1, y1 = cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1))
    return x0, y0, x1, y1


def art_svg(sid, ink, sw=3.2):
    o = []
    st = f'fill="none" stroke="{ink}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"'
    for op in ART[sid]:
        k = op[0]
        if k in ('l', 'p', 'f'):
            pts = ' '.join(f'{x:g},{y:g}' for x, y in op[1])
            if k == 'l': o.append(f'<polyline points="{pts}" {st}/>')
            elif k == 'p': o.append(f'<polygon points="{pts}" {st}/>')
            else: o.append(f'<polygon points="{pts}" fill="{ink}"/>')
        elif k == 'c': o.append(f'<circle cx="{op[1]}" cy="{op[2]}" r="{op[3]}" {st}/>')
        elif k == 'fc': o.append(f'<circle cx="{op[1]}" cy="{op[2]}" r="{op[3]}" fill="{ink}"/>')
        elif k == 'r': o.append(f'<rect x="{op[1]}" y="{op[2]}" width="{op[3]}" height="{op[4]}" {st}/>')
        elif k == 'q': o.append(f'<path d="M{op[1]} {op[2]}Q{op[3]} {op[4]} {op[5]} {op[6]}" {st}/>')
        elif k == 'a':
            x0, y0, x1, y1 = arc_pts(*op[1:])
            large = 1 if (op[5] - op[4]) % 360 > 180 else 0
            o.append(f'<path d="M{x0:.2f} {y0:.2f}A{op[3]} {op[3]} 0 {large} 1 {x1:.2f} {y1:.2f}" {st}/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">{"".join(o)}</svg>'


def dart_ops(sid):
    """Dart statements drawing [sid] on a 100x100 canvas with `s` (stroke) and `f` (fill)."""
    out = []
    for op in ART[sid]:
        k = op[0]
        if k in ('l', 'p', 'f'):
            pts = ', '.join(f'Offset({x:g}, {y:g})' for x, y in op[1])
            fn = {'l': '_poly', 'p': '_closed', 'f': '_filled'}[k]
            out.append(f'{fn}(c, [{pts}], {"f" if k == "f" else "s"});')
        elif k == 'c': out.append(f'c.drawCircle(const Offset({op[1]:g}, {op[2]:g}), {op[3]:g}, s);')
        elif k == 'fc': out.append(f'c.drawCircle(const Offset({op[1]:g}, {op[2]:g}), {op[3]:g}, f);')
        elif k == 'r': out.append(f'c.drawRect(const Rect.fromLTWH({op[1]:g}, {op[2]:g}, {op[3]:g}, {op[4]:g}), s);')
        elif k == 'q': out.append(f'_quad(c, {op[1]:g}, {op[2]:g}, {op[3]:g}, {op[4]:g}, {op[5]:g}, {op[6]:g}, s);')
        elif k == 'a': out.append(f'_arc(c, {op[1]:g}, {op[2]:g}, {op[3]:g}, {op[4]:g}, {op[5]:g}, s);')
    return out


if __name__ == '__main__':
    json.dump({sid: art_svg(sid, '#141615') for sid in ART}, open('/home/claude/brand/stamp_svgs.json', 'w'))
    import subprocess, os
    os.makedirs('/tmp/st', exist_ok=True)
    from PIL import Image
    board = Image.new('RGB', (10 * 130, 2 * 140), (246, 244, 239))
    for i, s in enumerate(STAMPS):
        open('/tmp/st/a.svg', 'w').write(art_svg(s[0], dict((r[0], r[3]) for r in REGIONS)[s[1]]))
        subprocess.run(['rsvg-convert', '-w', '120', '-o', '/tmp/st/a.png', '/tmp/st/a.svg'], check=True)
        im = Image.open('/tmp/st/a.png').convert('RGBA'); board.paste(im, ((i % 10) * 130 + 5, (i // 10) * 140 + 10), im)
    board.save('/tmp/stamps.png'); print('ok')

# Contact sheets of the photo candidates, to be checked by eye.
# python ai/scripts/photo_sheet.py <output folder>
import io, json, sys, time, urllib.request
from pathlib import Path
from PIL import Image, ImageDraw
out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
rows = [(k, i, p) for k, v in json.load(open('ai/images/candidates.json', encoding='utf-8')).items() for i, p in enumerate(v)]
W, H, N = 300, 230, 20
for s in range(0, len(rows), N):
    sheet = Image.new('RGB', (W * 5, H * 4), 'white'); d = ImageDraw.Draw(sheet)
    for j, (k, i, p) in enumerate(rows[s:s + N]):
        f = out / f'{k}_{i}.jpg'
        if not f.exists():
            try:
                req = urllib.request.Request(p.get('thumb') or p['url'], headers={'User-Agent': 'jordan-tourism-research/1.0 (student project)'})
                f.write_bytes(urllib.request.urlopen(req, timeout=30).read()); time.sleep(.6)
            except Exception as e:
                print(k, i, e); continue
        im = Image.open(f).convert('RGB'); im.thumbnail((W - 6, H - 26)); x, y = (j % 5) * W, (j // 5) * H
        sheet.paste(im, (x + 3, y + 20)); d.text((x + 4, y + 4), f'{k} {i}', fill='black')
    sheet.save(out / f'sheet{s // N}.png')
print(len(rows))

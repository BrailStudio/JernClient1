#!/usr/bin/env python3
"""Regenerates every brand image from ONE source logo (a PNG on a dark background, e.g. your emblem).

    python3 tools/brand-assets.py path/to/logo.png

Writes: src-tauri/icons/* (app + Windows tile icons, .ico/.icns), src-tauri/icons/alt/<variant>/* (recoloured alternates),
public/app-icons/*, public/jern-logo.svg, public/favicon.svg, public/hero-11.png, public/bg/*, public/capes/jern.png.
Needs Pillow (pip install pillow). Run it from the repository root.
"""
import base64, io, os, shutil, sys
from PIL import Image, ImageDraw, ImageFilter

SRC = sys.argv[1] if len(sys.argv) > 1 else 'logo.png'
ROOT = os.getcwd()

def tile(src, size=1024, pad=1.32, radius=0.205):
    """Square, padded, rounded-corner tile (transparent corners) around the logo."""
    im = Image.open(src).convert('RGB')
    l, t, r, b = im.convert('L').point(lambda v: 255 if v > 24 else 0).getbbox()
    cx, cy, side = (l + r) // 2, (t + b) // 2, int(max(r - l, b - t) * pad)
    sq = im.crop((cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)).resize((size, size), Image.LANCZOS)
    m = Image.new('L', (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), radius=int(size * radius), fill=255)
    out = sq.convert('RGBA'); out.putalpha(m); return out

def shift(img, hue=None, sat=1.0, val=1.0):
    """Recolour: rotate hue (0-360) and scale saturation/value. The black background is unaffected."""
    a = img.getchannel('A'); h, s, v = img.convert('RGB').convert('HSV').split()
    if hue is not None: h = h.point(lambda x: int(hue / 360 * 255) % 256)
    s = s.point(lambda x: min(255, int(x * sat))); v = v.point(lambda x: min(255, int(x * val)))
    out = Image.merge('HSV', (h, s, v)).convert('RGB').convert('RGBA'); out.putalpha(a); return out

def save(img, path, size=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (img.resize((size, size), Image.LANCZOS) if size else img).save(path)

def ico_icns(img, folder):
    img.save(os.path.join(folder, 'icon.ico'), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    img.resize((1024, 1024), Image.LANCZOS).save(os.path.join(folder, 'icon.icns'))

base = tile(SRC)
# ---- main app icons ----
icons = os.path.join(ROOT, 'src-tauri', 'icons')
for d in ('android', 'ios'): shutil.rmtree(os.path.join(icons, d), ignore_errors=True)   # mobile sets: not used by the desktop app
for name, s in {'32x32.png': 32, '64x64.png': 64, '128x128.png': 128, '128x128@2x.png': 256, 'icon.png': 512, 'StoreLogo.png': 50,
                **{f'Square{n}x{n}Logo.png': n for n in (30, 44, 71, 89, 107, 142, 150, 284, 310)}}.items():
    save(base, os.path.join(icons, name), s)
ico_icns(base, icons)
# ---- recoloured alternates (names match the in-app "app icon" picker) ----
VARIANTS = {'amethyst': dict(hue=280), 'diamond': dict(hue=190), 'emerald': dict(hue=140), 'flame': dict(hue=18), 'gold': dict(hue=44),
            'legend': dict(hue=330), 'obsidian': dict(sat=0.12, val=0.8), 'quartz': dict(sat=0.18, val=1.0), 'spark': dict(hue=62)}
for name, kw in VARIANTS.items():
    v = shift(base, **kw); d = os.path.join(icons, 'alt', name)
    for s in (32, 128, 256, 512): save(v, os.path.join(d, f'{s}x{s}.png'), s)
    save(v, os.path.join(d, 'runtime-256.png'), 256); ico_icns(v, d)
    save(v, os.path.join(ROOT, 'public', 'app-icons', f'{name}.png'), 256)
save(base, os.path.join(ROOT, 'public', 'app-icons', 'default.png'), 256)
# ---- SVG wrappers (the UI loads these as <img>) ----
def svg(img, size):
    buf = io.BytesIO(); img.resize((size, size), Image.LANCZOS).save(buf, 'PNG')
    b64 = base64.b64encode(buf.getvalue()).decode()
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}"><image href="data:image/png;base64,{b64}" width="{size}" height="{size}"/></svg>\n'
open(os.path.join(ROOT, 'public', 'jern-logo.svg'), 'w').write(svg(base, 256))
open(os.path.join(ROOT, 'public', 'favicon.svg'), 'w').write(svg(base, 64))

def gradient(w, h, c1, c2, angle=0.0):
    g = Image.linear_gradient('L').resize((w, h) if angle == 0 else (h, w))
    if angle: g = g.rotate(90, expand=True).resize((w, h))
    return Image.composite(Image.new('RGB', (w, h), c2), Image.new('RGB', (w, h), c1), g)
# ---- hero image (684x900) ----
hero = gradient(684, 900, (6, 10, 24), (10, 40, 90)).convert('RGBA')
glow = Image.new('RGBA', hero.size, (0, 0, 0, 0)); ImageDraw.Draw(glow).ellipse((92, 250, 592, 750), fill=(30, 140, 255, 90))
hero = Image.alpha_composite(hero, glow.filter(ImageFilter.GaussianBlur(70)))
hero.alpha_composite(base.resize((420, 420), Image.LANCZOS), (132, 240))
hero.convert('RGB').save(os.path.join(ROOT, 'public', 'hero-11.png'))
# ---- background wallpapers ----
PAL = {'bg1': ((7, 10, 22), (12, 50, 110)), 'bg2': ((14, 8, 28), (70, 30, 120)), 'bg3': ((6, 18, 22), (10, 90, 90)),
       'bg4': ((22, 10, 8), (120, 50, 20)), 'bg5': ((8, 8, 12), (40, 44, 64))}
for name, (c1, c2) in PAL.items():
    im = gradient(1280, 720, c1, c2, angle=1)
    # soft diagonal light and film grain, so the wallpapers look like images (and are not flat gradients)
    light = Image.new('RGB', (1280, 720), c2); mask = Image.new('L', (1280, 720), 0)
    ImageDraw.Draw(mask).polygon([(640, 0), (1000, 0), (520, 720), (160, 720)], fill=70)
    im = Image.composite(light, im, mask.filter(ImageFilter.GaussianBlur(90)))
    grain = Image.effect_noise((1280, 720), 28).convert('RGB')
    im = Image.blend(im, grain, 0.2)
    im.resize((480, 270), Image.LANCZOS).save(os.path.join(ROOT, 'public', 'bg', f'{name}.jpg'), quality=86)
    if name in ('bg2', 'bg3', 'bg4'): im.save(os.path.join(ROOT, 'public', 'bg', f'{name}-wide.webp'), quality=88)
# ---- cape (64x32): dark cloth with the emblem on the back face ----
cape = Image.new('RGBA', (64, 32), (10, 16, 34, 255)); ImageDraw.Draw(cape).rectangle((0, 0, 63, 31), outline=(20, 90, 200, 255))
cape.alpha_composite(base.resize((10, 10), Image.LANCZOS), (1, 4))
save(cape, os.path.join(ROOT, 'public', 'capes', 'jern.png'))
print('brand assets generated from', SRC)

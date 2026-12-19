"""Draws every app icon from the FitFlex Africa symbol.  python3 tool/brand/gen_icons.py"""
import glob, os
from PIL import Image, ImageDraw, ImageChops
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
BLACK, WHITE, LIME = (9, 10, 10), (255, 255, 255), (212, 239, 104)
BAR = [(28.23, 0), (22.32, 20.62), (77.83, 20.62), (98.45, 0)]
BOLT = [(20.71, 26.23), (0, 98.45), (31.16, 67.28), (37.02, 46.85), (51.60, 46.85), (72.21, 26.23)]
# The F is heavier at the top left, so it sits a touch right and down of centre.
NUDGE = (0.018, 0.028)

def draw(px, share, ground=None, shape='square'):
    k = 8 if px < 200 else 4
    n = px * k
    im = Image.new('RGBA', (n, n), (*BLACK, 0))
    d = ImageDraw.Draw(im)
    if ground:
        if shape == 'circle': d.ellipse([0, 0, n - 1, n - 1], fill=(*ground, 255))
        elif shape == 'tile': d.rounded_rectangle([0, 0, n - 1, n - 1], n * .225, fill=(*ground, 255))
        else: d.rectangle([0, 0, n, n], fill=(*ground, 255))
    s = n * share / 98.45
    ox, oy = (n - n * share) / 2 + NUDGE[0] * n, (n - n * share) / 2 + NUDGE[1] * n
    for poly, c in ((BAR, WHITE), (BOLT, LIME)):
        d.polygon([(ox + x * s, oy + y * s) for x, y in poly], fill=(*c, 255))
    return im.resize((px, px), Image.LANCZOS)

def save(im, path, rgb=False):
    (im.convert('RGB') if rgb else im).save(path); print(os.path.relpath(path, ROOT), im.size)

def each(pattern):
    for p in sorted(glob.glob(os.path.join(ROOT, pattern))): yield p, Image.open(p).size[0]

for p, n in each('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png'): save(draw(n, .56, BLACK), p, True)
for p, n in each('android/app/src/main/res/mipmap-*/ic_launcher.png'): save(draw(n, .56, BLACK), p, True)
for p, n in each('android/app/src/main/res/mipmap-*/ic_launcher_round.png'): save(draw(n, .48, BLACK, 'circle'), p)
for p, n in each('android/app/src/main/res/drawable-*/ic_launcher_foreground.png'): save(draw(n, .36), p)
for p, n in each('android/app/src/main/res/drawable-*/launch_logo.png'): save(draw(n, .8, BLACK, 'tile'), p)
for p, n in each('web/icons/Icon-[0-9]*.png'): save(draw(n, .56, BLACK), p, True)
for p, n in each('web/icons/Icon-maskable-*.png'): save(draw(n, .44, BLACK), p, True)
save(draw(32, .72, BLACK), os.path.join(ROOT, 'web/favicon.png'), True)
B = os.path.join(ROOT, 'assets/brand')
save(draw(1024, .56, BLACK), B + '/app_icon_master.png', True)
save(draw(1024, .36), B + '/app_icon_foreground.png')
save(draw(1024, .54, BLACK, 'tile'), B + '/fitflex-icon.png')

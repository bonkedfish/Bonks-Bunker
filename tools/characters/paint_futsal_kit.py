"""paint_futsal_kit.py - D-226 the colours of the futsal kits (run from the project root: paint_futsal_kit.py <folder>): kit_<blue|red>_<number>.png, laid out as
build_futsal_kit.gd says (v 0..0.55 shirt, u 0.1 + 0.9 round the body with 0.325 = middle of the chest and 0.775 = middle of the back; u 0..0.1 sleeves; 0.55..0.8 shorts;
0.8..1 socks). Washed out, with twenty years of grass, dust and mending in them. Needs Pillow and numpy; font assets/fonts/oswald.ttf."""
import glob, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]; W = H = 1024
FONT = [f for f in glob.glob("assets/fonts/*.ttf") if "oswald" in f.lower()][0]
TEAMS = {"blue": ((38, 82, 168), (232, 232, 224), (28, 44, 86), "CHILLERS"), "red": ((172, 40, 34), (30, 30, 32), (30, 30, 32), "LOPERS")}
NUMBERS = {"blue": [10, 7, 4], "red": [9, 11, 5]}


def noise(rng, n, blur):
    a = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(a, np.float32) / 255; return (a - a.mean()) / (a.std() + 1e-6)


def text(im, s, cx, cy, size, col, squeeze=1.0):
    f = ImageFont.truetype(FONT, size); l, t, r, b = f.getbbox(s); m = Image.new("L", (r - l + 8, b - t + 8)); ImageDraw.Draw(m).text((4 - l, 4 - t), s, font=f, fill=255)
    m = m.resize((max(1, int(m.width * squeeze)), m.height), Image.LANCZOS)
    im.paste(Image.new("RGB", m.size, col), (int(cx - m.width / 2), int(cy - m.height / 2)), m)


for team, (shirt, trim, shorts, club) in TEAMS.items():
    for num in NUMBERS[team]:
        rng = np.random.default_rng(num * 7 + len(team)); im = Image.new("RGB", (W, H), shirt); d = ImageDraw.Draw(im)
        y1 = int(0.55 * H); y2 = int(0.8 * H)
        d.rectangle([0, 0, W, 16], fill=trim)                                       # collar
        for u in (0.1 + 0.9 * 0.0, 0.1 + 0.9 * 0.5):                                # stripes down the sides
            x = int(u * W); d.rectangle([x - 16, 120, x + 16, y1], fill=trim); d.rectangle([x - 16 + int(.9 * W), 120, x + 16 + int(.9 * W), y1], fill=trim)
        d.rectangle([0, 0, int(.1 * W) - 2, y1], fill=shirt); d.rectangle([int(.054 * W), 0, int(.064 * W), y1], fill=trim)   # sleeve band
        # the texture runs round the body the other way than you read: mirror the lettering
        back = Image.new("RGB", (460, 420), shirt); text(back, str(num), 230, 210, 300, trim, 1.0); im.paste(back.resize((250, 330)).transpose(Image.FLIP_LEFT_RIGHT), (int(.775 * W) - 125, 150))
        front = Image.new("RGB", (460, 110), shirt); text(front, club, 230, 55, 88, trim); im.paste(front.resize((230, 74)).transpose(Image.FLIP_LEFT_RIGHT), (int(.325 * W) - 115, 205))
        d.rectangle([0, y1, W, y2], fill=shorts); d.rectangle([0, y2 - 14, W, y2], fill=trim if team == "blue" else shirt)
        d.rectangle([0, y2, W, H], fill=shirt); d.rectangle([0, y2, W, y2 + 66], fill=trim)                                     # socks, turned over
        a = np.asarray(im, np.float32) / 255
        g = a.mean(2, keepdims=True); a = a * .82 + g * .18                          # washed out
        a = a * (1 + .05 * noise(rng, 40, 5)[..., None] + .035 * noise(rng, 12, 14)[..., None])
        folds = np.sin(np.linspace(0, 40 * np.pi, W))[None, :] * noise(rng, 9, 20) * .03; a *= 1 + folds[..., None]
        dirt = np.clip(noise(rng, 26, 4) - 1.15, 0, 1)[..., None] * .5; dirt[y1:y2] *= 1.7; dirt[y2:] *= 1.8
        a = a * (1 - dirt) + np.array([.30, .27, .17]) * dirt
        grass = np.clip(noise(rng, 34, 3) - 1.5, 0, 1)[..., None] * .5; grass[:y1] *= .4
        a = a * (1 - grass) + np.array([.18, .27, .10]) * grass
        Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/kit_{team}_{num}.png")
print("ok")

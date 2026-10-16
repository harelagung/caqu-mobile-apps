"""One-shot logo extraction for Caqu. Reads assets/images/splash-screen.png
(NEVER writes to it) and derives a transparent navy glyph. Stages:

  verify  - sample corners, check size, locate the coin disc, report only
  extract - un-premultiply gradient bg -> transparent, recolor to #0F172A,
            save tight glyph + halo previews to the temp dir
  rp      - fill the "$" cutout navy, punch an "Rp" cutout, save previews
  pad     - scale tight glyph so its farthest pixel sits within 30% of the
            canvas from center, save assets/images/logo_glyph.png
"""

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC = 'assets/images/splash-screen.png'
FONT = 'assets/fonts/Sora-700.ttf'
TMP = 'C:/Users/hrlag/AppData/Local/Temp/opencode/caqu_logo'
TIGHT = os.path.join(TMP, 'glyph_tight.png')
TIGHT_RP = os.path.join(TMP, 'glyph_tight_rp.png')

NAVY_SRC = np.array([0x0A, 0x18, 0x30], dtype=np.float64)
NAVY_DST = np.array([0x0F, 0x17, 0x2A], dtype=np.float64)
EXPECTED_TL = np.array([0x5E, 0xF3, 0xD8], dtype=np.float64)
EXPECTED_BR = np.array([0x1C, 0xD2, 0xC1], dtype=np.float64)
GUESS_1254 = (755.0, 730.0, 147.0)

N = 0


def lum(rgb):
    return (0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]) / 255.0


def load():
    global N
    im = Image.open(SRC)
    print(f'source size={im.size} mode={im.mode}')
    N = im.width
    assert im.width == im.height, 'non-square canvas'
    return np.asarray(im.convert('RGB'), dtype=np.float64)


def sample_corners(px):
    pts = {
        'TL': px[4:12, 4:12].reshape(-1, 3).mean(axis=0),
        'TR': px[4:12, N - 12:N - 4].reshape(-1, 3).mean(axis=0),
        'BL': px[N - 12:N - 4, 4:12].reshape(-1, 3).mean(axis=0),
        'BR': px[N - 12:N - 4, N - 12:N - 4].reshape(-1, 3).mean(axis=0),
    }
    for name, rgb in pts.items():
        print(f'corner {name} = #{int(rgb[0]):02X}{int(rgb[1]):02X}{int(rgb[2]):02X}')
    print(f'TL deviation from #5EF3D8 = {np.abs(pts["TL"] - EXPECTED_TL).max():.1f}')
    print(f'BR deviation from #1CD2C1 = {np.abs(pts["BR"] - EXPECTED_BR).max():.1f}')
    mid_top = px[4:12, N // 2 - 4:N // 2 + 4].reshape(-1, 3).mean(axis=0)
    mid_pred = (pts['TL'] + pts['TR']) / 2
    print(f'top-edge bilinearity error = {np.abs(mid_top - mid_pred).max():.2f}')
    return pts


def bilinear_bg(pts):
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    fx = (xx / (N - 1))[..., None]
    fy = (yy / (N - 1))[..., None]
    top = pts['TL'] * (1 - fx) + pts['TR'] * fx
    bot = pts['BL'] * (1 - fx) + pts['BR'] * fx
    return top * (1 - fy) + bot * fy


def coin_profile(lum_px, alpha=None):
    dark = lum_px < 0.25 if alpha is None else alpha > 0.5
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    region = dark & (xx > N * 0.55) & (yy > N * 0.42)
    ys, xs = np.nonzero(region)
    print(f'seed centroid = ({xs.mean():.1f}, {ys.mean():.1f})')
    best, bx, by = -1.0, 0.0, 0.0
    for cx in range(int(N * 0.65), int(N * 0.85), 25):
        for cy in range(int(N * 0.57), int(N * 0.75), 25):
            inside = ((xx - cx) ** 2 + (yy - cy) ** 2) < (N * 0.15) ** 2
            score = (dark & inside).sum() / inside.sum()
            if score > best:
                best, bx, by = score, float(cx), float(cy)
    for cx in range(int(bx - 25), int(bx + 26), 5):
        for cy in range(int(by - 25), int(by + 26), 5):
            inside = ((xx - cx) ** 2 + (yy - cy) ** 2) < (N * 0.15) ** 2
            score = (dark & inside).sum() / inside.sum()
            if score > best:
                best, bx, by = score, float(cx), float(cy)
    mx, my = bx, by
    print(f'coin center = ({mx:.1f}, {my:.1f}) solidity={best:.3f}')
    dist = np.sqrt((xx - mx) ** 2 + (yy - my) ** 2)
    step = max(2, N // 600)
    edge = 0.0
    for r in range(int(N * 0.10), N // 2, step):
        ring = (dist >= r) & (dist < r + step)
        frac = (dark & ring).sum() / max(ring.sum(), 1)
        if r % (step * 25) == 0 or frac < 0.5:
            print(f'dark fraction r={r}-{r + step}: {frac:.3f}')
        if frac < 0.5:
            edge = float(r)
            break
    print(f'disc edge ~{edge:.0f} (task guess r=147 @1254 -> {147 * N / 1254:.0f})')
    return mx, my, edge


def cmd_verify():
    px = load()
    pts = sample_corners(px)
    bg = bilinear_bg(pts)
    print(f'mean abs bg residual = {np.abs(px - bg).mean():.2f} (gradient smoothness)')
    coin_profile(lum(px))


def extract_alpha(px, bg):
    l_bg, l_px = lum(bg), lum(px)
    l_navy = float(lum(NAVY_SRC.reshape(1, 1, 3))[0, 0])
    alpha = (l_bg - l_px) / np.maximum(l_bg - l_navy, 1e-6)
    alpha = np.clip(alpha, 0, 1)
    alpha[alpha < 0.03] = 0
    return alpha


def save_rgba(path, alpha):
    h, w = alpha.shape
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[..., 0:3] = NAVY_DST.astype(np.uint8)
    out[..., 3] = (alpha * 255).round().astype(np.uint8)
    Image.fromarray(out, 'RGBA').save(path)
    print(f'saved {path}')


def halo_previews(src_path, tag):
    glyph = Image.open(src_path).convert('RGBA')
    for name, color in (('teal', (45, 212, 191)), ('white', (255, 255, 255))):
        bg = Image.new('RGB', glyph.size, color)
        bg.paste(glyph, mask=glyph.split()[3])
        path = os.path.join(TMP, f'halo_{tag}_{name}.png')
        bg.save(path)
        print(f'saved {path}')


def cmd_extract():
    px = load()
    pts = sample_corners(px)
    raw = extract_alpha(px, bilinear_bg(pts))
    print(f'raw opaque fraction = {(raw > 0.5).mean():.3f}')
    hard = (raw > 0.45).astype(np.uint8) * 255
    feathered = np.asarray(
        Image.fromarray(hard, 'L').filter(ImageFilter.GaussianBlur(1.2)),
        dtype=np.float64,
    ) / 255.0
    alpha = np.clip(feathered, 0, 1)
    save_rgba(TIGHT, alpha)
    halo_previews(TIGHT, 'tight')


def cmd_rp():
    glyph = Image.open(TIGHT).convert('RGBA')
    a = np.asarray(glyph.split()[3], dtype=np.float64) / 255.0
    load()
    mx, my, edge = coin_profile(None, alpha=a)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    dist = np.sqrt((xx - mx) ** 2 + (yy - my) ** 2)
    r_fill = edge - 4
    print(f'filling disc r<={r_fill:.0f} navy solid')
    a[dist <= r_fill] = 1.0
    target_w, target_h = 0.55 * 2 * r_fill, 0.50 * 2 * r_fill
    size = 320
    while size > 10:
        font = ImageFont.truetype(FONT, size)
        box = font.getbbox('Rp')
        wbox, hbox = box[2] - box[0], box[3] - box[1]
        if wbox <= target_w and hbox <= target_h:
            break
        size -= 4
    print(f'Rp font size={size} box={wbox}x{hbox} target={target_w:.0f}x{target_h:.0f}')
    mask = Image.new('L', (N, N), 0)
    ImageDraw.Draw(mask).text((mx, my), 'Rp', font=font, fill=255, anchor='mm')
    m = np.asarray(mask, dtype=np.float64) / 255.0
    a = a * (1 - m)
    save_rgba(TIGHT_RP, a)
    halo_previews(TIGHT_RP, 'rp')
    half = int(r_fill + 40)
    coin = Image.open(TIGHT_RP).convert('RGBA').crop(
        (int(mx - half), int(my - half), int(mx + half), int(my + half)),
    )
    coin.save(os.path.join(TMP, 'coin_full.png'))
    for wpx, name in ((96, 'coin_96'), (48, 'coin_48')):
        coin.resize((wpx, wpx), Image.LANCZOS).save(os.path.join(TMP, f'{name}.png'))
    full = Image.open(TIGHT_RP).convert('RGBA')
    for hpx, name in ((192, 'glyph_192'), (48, 'glyph_48')):
        wpx = round(full.width * hpx / full.height)
        full.resize((wpx, hpx), Image.LANCZOS).save(os.path.join(TMP, f'{name}.png'))
    print('saved coin_full/coin_96/coin_48/glyph_192/glyph_48 previews')


def cmd_pad():
    glyph = Image.open(TIGHT).convert('RGBA')
    N = glyph.width
    a = np.asarray(glyph.split()[3])
    ys, xs = np.nonzero(a > 8)
    c = N / 2
    dmax = float(np.sqrt(((xs - c) ** 2 + (ys - c) ** 2)).max())
    print(f'farthest glyph pixel from center = {dmax:.1f}px ({dmax / N * 100:.1f}%)')
    S = 1024
    scale = (0.295 * S) / dmax
    print(f'scale = {scale:.4f}')
    gw, gh = round(glyph.width * scale), round(glyph.height * scale)
    small = glyph.resize((gw, gh), Image.LANCZOS)
    canvas = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    canvas.paste(small, ((S - gw) // 2, (S - gh) // 2), small)
    canvas.save('assets/images/logo_glyph.png')
    print('saved assets/images/logo_glyph.png')
    a2 = np.asarray(canvas.split()[3])
    ys2, xs2 = np.nonzero(a2 > 8)
    d2 = float(np.sqrt(((xs2 - S / 2) ** 2 + (ys2 - S / 2) ** 2)).max())
    print(f'verify farthest = {d2 / S * 100:.2f}% (limits: splash 33%, launcher 30%)')


os.makedirs(TMP, exist_ok=True)
stage = sys.argv[1] if len(sys.argv) > 1 else 'verify'
{'verify': cmd_verify, 'extract': cmd_extract, 'rp': cmd_rp, 'pad': cmd_pad}[stage]()

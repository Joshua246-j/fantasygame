"""
Generate crisp botanical RGBA + Normal maps for Lumenwood's realistic wind-swaying forest trees and grass tufts:
- leaf_branch_lush.png / _nor.png (1024px)
- leaf_branch_autumn.png / _nor.png (1024px)
- pine_frond_rgba.png / _nor.png (1024px dense layered evergreen needles)
- grass_tuft_rgba.png / _nor.png (512px dark-rooted organic meadow/forest grass blades & fern shoots)
"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = r"d:\PROGRAMING\MY_Portfolio\game\assets\textures"
os.makedirs(OUT_DIR, exist_ok=True)


def _dilate_rgba_edges(img: Image.Image, fallback_rgb):
    arr = np.asarray(img, dtype=np.uint8).copy()
    alpha = arr[:, :, 3]
    rgb = arr[:, :, :3].copy()
    avg_rgb = np.array(fallback_rgb, dtype=np.uint8)
    mask0 = alpha == 0
    dil = Image.fromarray(rgb, "RGB").filter(ImageFilter.MaxFilter(5))
    dil_arr = np.asarray(dil, dtype=np.uint8)
    rgb[mask0] = np.where(dil_arr[mask0].sum(axis=-1, keepdims=True) > 10, dil_arr[mask0], avg_rgb)
    return Image.fromarray(np.dstack([rgb, alpha]), "RGBA")


def _save_normal_from_height(height_map: Image.Image, out_path: str, strength: float = 3.2):
    h_blur = np.asarray(height_map.filter(ImageFilter.GaussianBlur(1.8)), dtype=np.float32) / 255.0
    dy, dx = np.gradient(h_blur)
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(nx)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([(nx / nlen * 0.5 + 0.5), (ny / nlen * 0.5 + 0.5), (nz / nlen * 0.5 + 0.5)], axis=-1)
    Image.fromarray((np.clip(nrm, 0.0, 1.0) * 255).astype(np.uint8), "RGB").save(out_path, "PNG", optimize=True)


def draw_woody_twig(draw, x0, y0, angle, length, width, depth, max_depth, leaf_list, rng, is_pine=False):
    x1 = x0 + math.cos(angle) * length
    y1 = y0 + math.sin(angle) * length
    w_mid = max(2, int(width))
    col = (64, 45, 29, 255) if depth < 2 else (78, 56, 35, 255)
    draw.line([(x0, y0), (x1, y1)], fill=col, width=w_mid)

    steps = 7 if not is_pine else 18
    for s in range(1, steps + 1):
        t = s / float(steps)
        px = x0 + (x1 - x0) * t
        py = y0 + (y1 - y0) * t
        if depth >= 1 or s >= 2:
            for side in (-1, 1):
                leaf_list.append((px, py, angle + side * rng.uniform(0.38, 0.92), depth, rng.uniform(0.82, 1.28)))

    if depth < max_depth:
        branches = 2 if depth > 0 else 3
        for i in range(branches):
            t_b = 0.36 + 0.58 * (i / max(1, branches - 1))
            bx = x0 + (x1 - x0) * t_b
            by = y0 + (y1 - y0) * t_b
            spread = (-1 if i % 2 == 0 else 1) * rng.uniform(0.36, 0.72) if i < 2 else rng.uniform(-0.18, 0.18)
            draw_woody_twig(
                draw, bx, by, angle + spread,
                length * rng.uniform(0.58, 0.76), width * 0.62,
                depth + 1, max_depth, leaf_list, rng, is_pine=is_pine,
            )


def generate_broadleaf_atlas(filename_base, palette, seed=101):
    N = 1024
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    height_map = Image.new("L", (N, N), 0)
    draw = ImageDraw.Draw(img)
    h_draw = ImageDraw.Draw(height_map)
    rng = random.Random(seed)
    leaves = []

    draw_woody_twig(draw, 512, 995, -math.pi * 0.5, 360, 24, 0, 3, leaves, rng, is_pine=False)
    draw_woody_twig(draw, 512, 860, -math.pi * 0.5 - 0.55, 310, 16, 1, 3, leaves, rng, is_pine=False)
    draw_woody_twig(draw, 512, 860, -math.pi * 0.5 + 0.55, 310, 16, 1, 3, leaves, rng, is_pine=False)

    rng.shuffle(leaves)
    for (lx, ly, ang, depth, sc) in leaves:
        L = (84 - depth * 8) * sc
        W = L * rng.uniform(0.46, 0.60)
        ca, sa = math.cos(ang), math.sin(ang)
        na, nb = -sa, ca
        pts = [
            (lx, ly),
            (lx + ca * (L * 0.25) + na * (W * 0.42), ly + sa * (L * 0.25) + nb * (W * 0.42)),
            (lx + ca * (L * 0.55) + na * (W * 0.52), ly + sa * (L * 0.55) + nb * (W * 0.52)),
            (lx + ca * (L * 0.80) + na * (W * 0.30), ly + sa * (L * 0.80) + nb * (W * 0.30)),
            (lx + ca * L, ly + sa * L),
            (lx + ca * (L * 0.80) - na * (W * 0.30), ly + sa * (L * 0.80) - nb * (W * 0.30)),
            (lx + ca * (L * 0.55) - na * (W * 0.52), ly + sa * (L * 0.55) - nb * (W * 0.52)),
            (lx + ca * (L * 0.25) - na * (W * 0.42), ly + sa * (L * 0.25) - nb * (W * 0.42)),
        ]
        base_c = rng.choice(palette)
        jitter = rng.randint(-12, 16)
        col = tuple(int(max(0, min(255, c + jitter))) for c in base_c) + (255,)
        edge_col = tuple(int(max(0, c * 0.72)) for c in col[:3]) + (255,)
        draw.polygon(pts, fill=col, outline=edge_col)
        vein_c = tuple(int(min(255, c * 1.16)) for c in col[:3]) + (255,)
        draw.line([(lx + ca * 4, ly + sa * 4), (lx + ca * (L * 0.86), ly + sa * (L * 0.86))], fill=vein_c, width=2)
        h_draw.polygon(pts, fill=rng.randint(120, 235))

    out_rgba = _dilate_rgba_edges(img, palette[1])
    out_rgba.save(os.path.join(OUT_DIR, f"{filename_base}.png"), "PNG", optimize=True)
    _save_normal_from_height(height_map, os.path.join(OUT_DIR, f"{filename_base}_nor.png"), 3.5)
    print("GENERATED FOLIAGE:", filename_base)


def generate_pine_frond():
    N = 1024
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    height_map = Image.new("L", (N, N), 0)
    draw = ImageDraw.Draw(img)
    h_draw = ImageDraw.Draw(height_map)
    rng = random.Random(303)
    needles = []

    draw_woody_twig(draw, 512, 995, -math.pi * 0.5, 480, 18, 0, 3, needles, rng, is_pine=True)
    draw_woody_twig(draw, 512, 900, -math.pi * 0.5 - 0.58, 390, 14, 1, 3, needles, rng, is_pine=True)
    draw_woody_twig(draw, 512, 900, -math.pi * 0.5 + 0.58, 390, 14, 1, 3, needles, rng, is_pine=True)
    draw_woody_twig(draw, 512, 760, -math.pi * 0.5 - 0.45, 310, 12, 1, 3, needles, rng, is_pine=True)
    draw_woody_twig(draw, 512, 760, -math.pi * 0.5 + 0.45, 310, 12, 1, 3, needles, rng, is_pine=True)

    palette = [
        (26, 56, 32),
        (36, 72, 38),
        (46, 88, 44),
        (22, 46, 28),
        (54, 96, 48),
    ]
    for (nx, ny, ang, depth, sc) in needles:
        for _ in range(7):
            a = ang + rng.uniform(-0.38, 0.38)
            L = rng.uniform(56, 102) * sc * (0.95 - depth * 0.08)
            x2 = nx + math.cos(a) * L
            y2 = ny + math.sin(a) * L
            c = rng.choice(palette)
            jit = rng.randint(-8, 12)
            col = tuple(int(max(0, min(255, ch + jit))) for ch in c) + (255,)
            draw.line([(nx, ny), (x2, y2)], fill=col, width=rng.randint(3, 5))
            h_draw.line([(nx, ny), (x2, y2)], fill=rng.randint(135, 240), width=4)

    out_rgba = _dilate_rgba_edges(img, (32, 64, 36))
    out_rgba.save(os.path.join(OUT_DIR, "pine_frond_rgba.png"), "PNG", optimize=True)
    _save_normal_from_height(height_map, os.path.join(OUT_DIR, "pine_frond_nor.png"), 3.0)
    print("GENERATED FOLIAGE: pine_frond_rgba")


def generate_grass_tuft_atlas():
    N = 512
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    height_map = Image.new("L", (N, N), 0)
    draw = ImageDraw.Draw(img)
    h_draw = ImageDraw.Draw(height_map)
    rng = random.Random(505)

    # 34 arched organic woodland grass & sedge blades rooted at bottom y=506
    palettes = [
        ((38, 56, 26), (78, 114, 46)),
        ((46, 66, 28), (94, 132, 52)),
        ((34, 52, 24), (66, 98, 42)),
        ((58, 72, 32), (118, 136, 56)), # sunlit warm tip
    ]
    for i in range(36):
        bx = 44 + (i / 35.0) * 424 + rng.uniform(-10, 10)
        by = 508
        h = rng.uniform(220, 465)
        lean = ((bx - 256.0) / 256.0) * rng.uniform(55, 130) + rng.uniform(-24, 24)
        base_w = rng.uniform(8.5, 15.0)
        c_bot, c_top = rng.choice(palettes)

        segs = 8
        pts_l, pts_r = [], []
        prev_c = (bx, by)
        for s in range(segs + 1):
            t = s / float(segs)
            px = bx + lean * (t * t)
            py = by - h * t
            w = base_w * (1.0 - t * 0.94)
            pts_l.append((px - w, py))
            pts_r.append((px + w, py))
            if s > 0:
                seg_poly = [
                    (prev_c[0] - prev_w, prev_c[1]),
                    (prev_c[0] + prev_w, prev_c[1]),
                    (px + w, py),
                    (px - w, py),
                ]
                r = int(c_bot[0] * (1.0 - t) + c_top[0] * t)
                g = int(c_bot[1] * (1.0 - t) + c_top[1] * t)
                b = int(c_bot[2] * (1.0 - t) + c_top[2] * t)
                draw.polygon(seg_poly, fill=(r, g, b, 255))
                h_draw.polygon(seg_poly, fill=int(70 + t * 170))
            prev_c = (px, py)
            prev_w = w

    out_rgba = _dilate_rgba_edges(img, (54, 82, 34))
    out_rgba.save(os.path.join(OUT_DIR, "grass_tuft_rgba.png"), "PNG", optimize=True)
    _save_normal_from_height(height_map, os.path.join(OUT_DIR, "grass_tuft_nor.png"), 2.8)
    print("GENERATED FOLIAGE: grass_tuft_rgba")


if __name__ == "__main__":
    lush_palette = [(48, 88, 36), (64, 110, 44), (84, 132, 52), (38, 72, 28), (98, 140, 58)]
    autumn_palette = [(164, 102, 28), (194, 136, 40), (142, 76, 24), (112, 102, 34), (208, 162, 54)]
    generate_broadleaf_atlas("leaf_branch_lush", lush_palette, seed=101)
    generate_broadleaf_atlas("leaf_branch_autumn", autumn_palette, seed=202)
    generate_pine_frond()
    generate_grass_tuft_atlas()

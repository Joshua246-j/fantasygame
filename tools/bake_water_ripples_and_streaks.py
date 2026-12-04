"""
Synthesize crisp 1024x1024 seamless secondary cross-ripple normal map (water_normal_b.png),
cellular aerated water foam mask (water_foam.png), and vertically seamless waterfall
streak/foam map (waterfall_streaks.png) into assets_work/water/ & game/assets/water/.
"""
from __future__ import annotations

import pathlib
import shutil
import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORK_DIR = ROOT / "assets_work" / "water"
GAME_DIR = ROOT / "game" / "assets" / "water"
WORK_DIR.mkdir(parents=True, exist_ok=True)
GAME_DIR.mkdir(parents=True, exist_ok=True)


def periodic_anisotropic_fbm(
    res: int, fx_base: float, fy_base: float, octaves: int, seed: int
) -> np.ndarray:
    rng = np.random.default_rng(seed)
    field = np.zeros((res, res), dtype=np.float32)
    amp = 0.55
    for oct_i in range(octaves):
        scale = 2.0 ** oct_i
        ky = np.fft.fftfreq(res, d=1.0 / res)[:, None]
        kx = np.fft.fftfreq(res, d=1.0 / res)[None, :]
        k_ell = np.hypot(kx / max(1.0, fx_base * scale), ky / max(1.0, fy_base * scale))
        spec = np.exp(-((k_ell - 1.0) ** 2) / 0.55)
        phase = np.exp(1j * rng.uniform(0, 2 * np.pi, (res, res)))
        comp = np.fft.ifft2(spec * phase).real
        comp = (comp - comp.mean()) / (comp.std() + 1e-6)
        field += comp * amp
        amp *= 0.54
    return field


def periodic_foam_lace(res: int, cells: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    pts_x = rng.uniform(0.0, 1.0, (cells, cells)) + np.arange(cells)[None, :]
    pts_y = rng.uniform(0.0, 1.0, (cells, cells)) + np.arange(cells)[:, None]
    gy, gx = np.mgrid[0:res, 0:res]
    ux = (gx / res) * cells
    uy = (gy / res) * cells
    d1 = np.full((res, res), 1e9, dtype=np.float32)
    d2 = np.full((res, res), 1e9, dtype=np.float32)
    ix = np.floor(ux).astype(np.int32) % cells
    iy = np.floor(uy).astype(np.int32) % cells
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            nx = (ix + dx) % cells
            ny = (iy + dy) % cells
            ddx = ux - pts_x[ny, nx]
            ddx -= np.round(ddx / cells) * cells
            ddy = uy - pts_y[ny, nx]
            ddy -= np.round(ddy / cells) * cells
            dist = np.hypot(ddx, ddy)
            mask = dist < d1
            d2 = np.where(mask, d1, np.minimum(d2, dist))
            d1 = np.where(mask, dist, d1)
    edge_web = np.clip(1.0 - (d2 - d1) * 3.1, 0.0, 1.0)
    return edge_web


def save_both(img: Image.Image, name: str) -> None:
    wp = WORK_DIR / name
    gp = GAME_DIR / name
    img.save(wp, optimize=True)
    shutil.copy2(wp, gp)
    print(f"Saved {gp} ({gp.stat().st_size:,} B)")


def main() -> None:
    res = 1024
    # 1. Secondary OpenGL tangent-space ripple normal map
    h1 = periodic_anisotropic_fbm(res, 7.0, 9.0, octaves=4, seed=42)
    h2 = periodic_anisotropic_fbm(res, 18.0, 22.0, octaves=3, seed=99)
    h = h1 * 0.65 + h2 * 0.35
    dx = np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)
    dy = np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)
    strength = 1.45
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(h)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([nx / norm * 0.5 + 0.5, ny / norm * 0.5 + 0.5, nz / norm * 0.5 + 0.5], axis=-1)
    save_both(Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB"), "water_normal_b.png")

    # 2. Organic cellular lacework foam texture (bright filaments + bubbly FBM breakup)
    lace_coarse = periodic_foam_lace(res, cells=14, seed=31)
    lace_fine = periodic_foam_lace(res, cells=30, seed=77)
    fbm_foam = periodic_anisotropic_fbm(res, 10.0, 10.0, octaves=4, seed=19)
    fbm_norm = np.clip(fbm_foam * 0.35 + 0.55, 0.0, 1.0)
    foam = np.clip((lace_coarse * 0.62 + lace_fine * 0.48) * (0.45 + 0.75 * fbm_norm), 0.0, 1.0)
    foam = np.clip((foam - 0.14) / 0.72, 0.0, 1.0) ** 1.15
    foam_rgb = np.stack([foam, foam, foam], axis=-1)
    save_both(Image.fromarray(np.clip(foam_rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB"), "water_foam.png")

    # 3. Vertically stretched whitewater cascade streaks
    s_main = periodic_anisotropic_fbm(res, 14.0, 2.5, octaves=4, seed=108)
    s_fine = periodic_anisotropic_fbm(res, 32.0, 5.0, octaves=3, seed=211)
    s_turb = periodic_anisotropic_fbm(res, 8.0, 8.0, octaves=3, seed=307)
    r_ch = np.clip((s_main * 0.5 + 0.52), 0.0, 1.0) ** 1.25
    g_ch = np.clip((s_fine * 0.5 + 0.48), 0.0, 1.0) ** 1.35
    b_ch = np.clip((s_turb * 0.5 + 0.5), 0.0, 1.0)
    wf_rgb = np.stack([r_ch, g_ch, b_ch], axis=-1)
    save_both(Image.fromarray(np.clip(wf_rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB"), "waterfall_streaks.png")


if __name__ == "__main__":
    main()

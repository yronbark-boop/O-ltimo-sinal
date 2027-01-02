"""Texturas originais (cor em tons de cinza, rugosidade e relevo), sem emendas.
A cor de cada superfície vem do jogo. Uso: python3 -I tools/build_textures.py"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
N = 512
rng = np.random.default_rng(3)

def noise(scale_x, scale_y=None):
    """Ruído suave periódico: filtra ruído branco no domínio da frequência."""
    scale_y = scale_y or scale_x
    fx = np.fft.fftfreq(N)[None, :] * scale_x
    fy = np.fft.fftfreq(N)[:, None] * scale_y
    f = np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-(fx ** 2 + fy ** 2) * 18)
    a = np.fft.ifft2(f).real
    return (a - a.mean()) / (a.std() + 1e-9)

def save(name, albedo, rough, height, strength):
    def img(a):
        return Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    img(albedo).convert("RGB").save(os.path.join(OUT, name + "_albedo.png"), optimize=True)
    img(rough).resize((256, 256)).save(os.path.join(OUT, name + "_rough.png"), optimize=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    img(n * 0.5 + 0.5).resize((256, 256)).save(os.path.join(OUT, name + "_normal.png"), optimize=True)

y, x = np.mgrid[0:N, 0:N]

# assoalho: 8 tábuas por ladrilho, emendas alternadas e veios
board = y * 8 // N
tone = rng.uniform(0.74, 1.04, 8)[board]
shift = rng.integers(0, N, 8)[board]
xx = (x + shift) % N
grain = np.sin((y + noise(220, 30) * 5) * 0.55) * 0.5 + noise(140, 6) * 0.6
gap = np.maximum(((y * 8) % N) < 18, (xx < 3))
save("floor", tone + grain * 0.045 - gap * 0.20 + noise(60) * 0.03,
     0.46 + noise(25) * 0.07 + gap * 0.4 - grain * 0.03, grain * 0.08 - gap * 0.6, 1.0)
# madeira de móveis: veios longos
grain = np.sin((y + noise(260, 40) * 9) * 0.22) * 0.5 + noise(180, 5) * 0.7
save("wood", 0.90 + grain * 0.065 + noise(8) * 0.015, 0.50 - grain * 0.05 + noise(40) * 0.05, grain * 0.25, 1.0)
# reboco com pintura: granulado fino e manchas discretas
fine = noise(5)
save("plaster", 0.95 + noise(150) * 0.016 + fine * 0.006, 0.88 + noise(30) * 0.03, fine * 0.10 + noise(14) * 0.05, 0.6)
# tecido trançado
weave = np.sin(x * np.pi / 4) * np.sin(y * np.pi / 4)
save("fabric", 0.90 + weave * 0.055 + noise(6) * 0.035 + noise(60) * 0.025, 0.94 + weave * 0.03, weave + noise(40) * 0.6, 0.55)
# metal e vidro: quase liso, levemente escovado
brush = noise(200, 2)
save("stone", 0.95 + brush * 0.018 + noise(20) * 0.012, 0.75 + brush * 0.08, brush * 0.08, 0.6)
# azulejo: 4 x 4 por ladrilho com rejunte
cell = N // 4
line = ((x % cell) < 5) | ((y % cell) < 5)
tile = rng.uniform(0.93, 1.02, (4, 4))[y // cell, x // cell]
bevel = np.minimum(np.minimum(x % cell, cell - x % cell), np.minimum(y % cell, cell - y % cell))
save("tile", np.where(line, 0.55, tile + noise(50) * 0.012), np.where(line, 0.95, 0.24), np.clip(bevel / 9.0, 0, 1), 2.2)

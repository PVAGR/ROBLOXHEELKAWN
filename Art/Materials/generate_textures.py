"""HeelKawn PBR texture generator v01 (no Blender required).

Ports the exact periodic-coordinate grain math of build_material_library.py to
seamless 256x256 PNG sets with numpy + Pillow, matching Art/build_studies.py's
convention. Outputs into ./v01 beside this script:

    HK_<Name>_Albedo.png     sRGB color
    HK_<Name>_Roughness.png  linear grayscale
    HK_<Name>_Height.png     linear grayscale (bump source)
    HK_<Name>_Metallic.png   linear grayscale (copper only)

Also writes HK_MaterialLibrary_v01_ContactSheet.png (flat tile preview).

Review only. No upload, no Roblox import. PENDING Richard Torres.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent / "v01"
OUT.mkdir(exist_ok=True)
N = 256
TAU = 2 * np.pi
rng = np.random.default_rng(37401)
y, x = np.mgrid[0:N, 0:N] * TAU / N

# name: (base hex, rough lo, rough hi, metallic, family, second hex or None)
SPEC = {
 'Wood_Oak':      ('8a5a2a', .55, .85, 0, 'wood',    '3a2210'),
 'Wood_Dark':     ('4a2c16', .50, .80, 0, 'wood',    '1a0e06'),
 'Iron_Forged':   ('2e2e33', .30, .70, 1, 'metal',   None),
 'Steel_Edge':    ('a0a3a8', .10, .30, 1, 'metal',   None),
 'Stone_Granite': ('666669', .65, .95, 0, 'stone',   'b0b0b6'),
 'Stone_Limestone': ('c8bf9e', .55, .85, 0, 'stone', 'ebe6d2'),
 'Leather_Wrap':  ('5a3a1c', .55, .75, 0, 'leather', None),
 'Rope_Hemp':     ('a08a5a', .80, .95, 0, 'rope',    None),
 'Bark_Greatwood': ('3a2416', .85, .98, 0, 'bark',   '140a04'),
 'Leaves_Canopy': ('3c7a1e', .60, .80, 0, 'leaf',    '1c4810'),
 'Grass_Meadow':  ('5a9a30', .65, .85, 0, 'leaf',    '2e6018'),
 'Thatch_Roof':   ('b89a4a', .85, .98, 0, 'thatch',  '6a5020'),
 'Clay_Tile':     ('a84a24', .70, .88, 0, 'clay',    '702a10'),
 'Cloth_Linen':   ('e0d8c4', .90, .98, 0, 'cloth',   'b8b09c'),
 'Copper_Aged':   ('b05a2a', .30, .85, 1, 'copper',  None),
}

def lin(h):
    return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)], np.float32) ** 2.2

def srgb_u8(linear):
    return np.clip(np.where(linear <= 0.0031308, linear * 12.92,
                            1.055 * np.power(np.maximum(linear, 0), 1/2.4) - 0.055), 0, 1)

def grain(family):
    g = np.zeros((N, N), np.float32)
    if family == 'wood':
        z = x*2 + np.sin(y*3 + 2*np.sin(x)) + 1.3*np.sin(3*x + y)
        g += .16*np.sin(z*4) + .06*np.sin(3*z*4) - .25*np.maximum(0, np.cos(z*4))**9
        g += .03*np.sin(x*40 + y*2)
    elif family == 'metal':
        for _ in range(40):
            cx, cy = rng.uniform(0, TAU, 2)
            r = rng.uniform(.12, .5); a = rng.uniform(-.12, .12)
            dx = np.minimum(np.abs(x-cx), TAU-np.abs(x-cx))
            dy = np.minimum(np.abs(y-cy), TAU-np.abs(y-cy))
            g += a*np.exp(-((dx*dx + dy*dy)/(r*r)))
        g += .02*rng.normal(0, 1, (N, N)).astype(np.float32)
    elif family == 'stone':
        z = y*8 + np.sin(2*x + y) + .5*np.cos(5*x)
        g += .10*np.sin(z) + .14*np.maximum(0, np.cos(z*3))**10
        g += .04*np.sin(x*30)*np.sin(y*30)
    elif family == 'leather':
        g += .07*np.sin(x*9 + np.sin(y*7)) + .05*np.sin(y*11 + np.sin(x*5))
        g += .02*rng.normal(0, 1, (N, N)).astype(np.float32)
    elif family == 'rope':
        d = (x + y) * 6
        g += .20*np.sin(d) + .08*np.sin(3*d)
        g -= .30*np.maximum(0, np.cos(d))**7
    elif family == 'bark':
        z = x*7 + np.sin(y*2)
        g += .22*np.sin(z) + .10*np.sin(3*z) - .40*np.maximum(0, np.cos(z))**8
        g += .04*np.sin(y*25 + x*3)
    elif family == 'leaf':
        g += .09*np.sin(17*y - 6*np.abs(np.sin(x))) + .22*np.exp(-60*(np.sin(x - np.pi/2))**2) + .07*np.cos(x*2)
        g += .03*rng.normal(0, 1, (N, N)).astype(np.float32)
    elif family == 'thatch':
        z = y*14 + np.sin(x*2)*.6
        g += .14*np.sin(z) + .06*np.sin(3*z) - .18*np.maximum(0, np.cos(z))**6
        g += .03*np.sin(x*20)
    elif family == 'clay':
        z = y*6 + np.sin(2*x + y)*.8
        g += .06*np.sin(z) + .05*np.cos(x*9)
        g += .015*rng.normal(0, 1, (N, N)).astype(np.float32)
    elif family == 'cloth':
        g += .06*(np.sin(48*x)*np.sin(48*y))
        g += .02*np.sin(x*4 + y*4)
    elif family == 'copper':
        g += .30*np.sin(x*2 + np.sin(y*3)) + .20*np.sin(y*3 + np.cos(x*2)) + .12*np.sin(x*5 + y*4)
    return g

def save_rgb(name, linear):
    u8 = (srgb_u8(linear) * 255 + .5).astype(np.uint8)
    Image.fromarray(u8, 'RGB').save(OUT / name)

def save_gray(name, field01):
    u8 = (np.clip(field01, 0, 1) * 255 + .5).astype(np.uint8)
    Image.fromarray(u8, 'L').save(OUT / name)

tiles = []
for name, (hb, rlo, rhi, metal, fam, hs) in SPEC.items():
    base = lin(hb)
    second = lin(hs) if hs else None
    g = grain(fam)
    color = np.clip(base[None, None, :] * (1 + g[:, :, None]), 0, 1)
    if second is not None:
        t = np.clip((g - .08) / .35, 0, 1)[:, :, None]
        color = color * (1 - t*.55) + second[None, None, :] * (t*.55)
    rough = np.clip(rlo + (rhi - rlo) * np.clip(.5 + g*2.2, 0, 1), 0, 1)
    height = np.clip(.5 + g*.5, 0, 1)
    metallic = None
    if fam == 'copper':
        pat = np.clip((g - .12) / .18, 0, 1)
        teal = lin('2e8570')
        color = color * (1 - pat[:, :, None]) + teal[None, None, :] * pat[:, :, None]
        rough = np.clip(rlo + (rhi - rlo) * pat, 0, 1)
        metallic = np.clip(1 - pat, 0, 1)
    save_rgb(f'HK_{name}_Albedo.png', color)
    save_gray(f'HK_{name}_Roughness.png', rough)
    save_gray(f'HK_{name}_Height.png', height)
    if metallic is not None:
        save_gray(f'HK_{name}_Metallic.png', metallic)
    # tile for contact sheet (albedo only)
    tile = (srgb_u8(color) * 255 + .5).astype(np.uint8)
    tiles.append((name, Image.fromarray(tile, 'RGB')))
    print('built', name)

# ---- Contact sheet: 5 columns, labeled ----
cols = 5
cell = 256
label_h = 26
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new('RGB', (cols*cell, rows*(cell+label_h)), (24, 26, 30))
draw = ImageDraw.Draw(sheet)
for i, (name, img) in enumerate(tiles):
    r, c = divmod(i, cols)
    px, py = c*cell, r*(cell+label_h)
    sheet.paste(img, (px, py + label_h))
    draw.text((px + 6, py + 6), name, fill=(235, 232, 220))
sheet.save(OUT / 'HK_MaterialLibrary_v01_ContactSheet.png')
print('CONTACT SHEET ->', OUT / 'HK_MaterialLibrary_v01_ContactSheet.png')
print('DONE', len(tiles), 'materials')

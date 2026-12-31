"""HeelKawn World Tree authored master v01 - reproducible Blender 4.5 bpy script.

Run from a dedicated Python 3.11 process with the bundled art runtime:
    python build_worldtree_master.py
The script resets the current Blender scene and writes only inside this folder.
It builds LOD0, LOD1 and collision proxy collections from approved procedural
Greatwood-inspired proportions, exports FBX/GLB, renders review turns plus a
scale reference, and writes metadata. No asset is uploaded or imported.

Proposal status: PENDING Richard Torres. This is a Blender review master only.
"""
import bpy
import hashlib
import json
import math
import sys
from pathlib import Path
from math import sin, cos, pi, exp, sqrt
from mathutils import Vector
import numpy as np

OUT = Path(__file__).resolve().parent
TAU = pi * 2.0
SEED = 37301
TRUNK_H = 124.5
NOMINAL_H = 124.5
TRUNK_BASE_Z = -0.9
BARK_UV_SCALE = 6.0
TEX_N = 768

# ---------------------------------------------------------------------------
# Deterministic texture + material authoring
# ---------------------------------------------------------------------------

def spectral_noise(n, rng, beta=1.7, stretch_y=3.2, stretch_x=1.0):
    """Seamlessly tileable spectral noise, optionally stretched vertically."""
    white = rng.normal(0.0, 1.0, (n, n)).astype(np.float64)
    spec = np.fft.fft2(white)
    ky = np.fft.fftfreq(n)[:, None] * TAU
    kx = np.fft.fftfreq(n)[None, :] * TAU
    k = np.sqrt((kx * stretch_x) ** 2 + (ky * stretch_y) ** 2)
    k[0, 0] = 1.0
    filt = 1.0 / np.power(k, beta)
    filt[0, 0] = 0.0
    field = np.fft.ifft2(spec * filt).real
    field -= field.min()
    field /= (field.max() + 1e-9)
    return field


def hex_rgb(value):
    value = value.lstrip("#")
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float64) / 255.0


def bark_fields(n, rng, style):
    base = spectral_noise(n, rng, beta=1.80, stretch_y=4.6)
    fine = spectral_noise(n, rng, beta=1.05, stretch_y=5.4)
    micro = spectral_noise(n, rng, beta=1.15, stretch_y=2.1)
    broad = spectral_noise(n, rng, beta=2.35, stretch_y=1.5)
    # long vertical furrow ridges and cross-cracks
    ridge_src = spectral_noise(n, rng, beta=1.65, stretch_y=7.2)
    ridge = 1.0 - np.abs(ridge_src * 2.0 - 1.0)
    ridge = np.power(np.clip(ridge, 0.0, 1.0), 1.6)
    cracks_src = spectral_noise(n, rng, beta=1.35, stretch_y=1.1)
    cracks = np.clip(1.0 - np.abs(cracks_src * 2.0 - 1.0) * 3.4, 0.0, 1.0)
    height = np.clip(0.34 * ridge + 0.22 * base + 0.24 * fine + 0.11 * micro + 0.04 * broad - 0.15 * cracks, 0.0, 1.0)
    if style == "trunk":
        dark, mid, light, accent = "#211711", "#553825", "#98704c", "#4d5e3c"
        accent_amt = np.clip((broad - 0.64) * 1.4, 0.0, 0.20) * (1.0 - 0.45 * ridge)
    elif style == "root":
        dark, mid, light, accent = "#19130f", "#443024", "#7d5e43", "#465738"
        accent_amt = np.clip((broad - 0.52) * 1.5, 0.0, 0.32)
    else:
        dark, mid, light, accent = "#22150e", "#56351f", "#966a43", "#756044"
        accent_amt = np.clip((broad - 0.65) * 1.3, 0.0, 0.12)
    d, m, l, a = (hex_rgb(x) for x in (dark, mid, light, accent))
    tone = np.clip(height * 0.76 + 0.22 * base, 0.0, 1.0)
    albedo = np.zeros((n, n, 3), dtype=np.float64)
    lo = tone < 0.52
    hi = ~lo
    tl = np.clip(tone / 0.52, 0.0, 1.0)
    th = np.clip((tone - 0.52) / 0.48, 0.0, 1.0)
    albedo[lo] = (d[None, :] * (1.0 - tl[lo, None]) + m[None, :] * tl[lo, None])
    albedo[hi] = (m[None, :] * (1.0 - th[hi, None]) + l[None, :] * th[hi, None])
    albedo = albedo * (1.0 - accent_amt[:, :, None]) + a[None, None, :] * accent_amt[:, :, None]
    # fine dark furrows and pale fibres
    furrow = np.clip((ridge - 0.72) * 2.2, 0.0, 1.0)
    albedo *= (1.0 - 0.34 * furrow[:, :, None])
    albedo *= (1.0 - 0.20 * cracks[:, :, None])
    fibre = np.clip((fine - 0.70) * 2.2, 0.0, 1.0)
    albedo += np.array([0.11, 0.080, 0.048])[None, None, :] * fibre[:, :, None]
    return np.clip(albedo, 0.0, 1.0), height


def make_texture(name, rgb, path, colorspace="sRGB"):
    h, w = rgb.shape[:2]
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = rgb.astype(np.float32)
    im = bpy.data.images.new(name, w, h, alpha=False)
    im.colorspace_settings.name = colorspace
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = str(path)
    im.file_format = "PNG"
    im.save()
    im.pack()
    return im


def make_bark_material(name, style, rng):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bs = nodes.get("Principled BSDF")
    albedo, height = bark_fields(TEX_N, rng, style)
    albedo_path = OUT / ("WorldTree_v01_" + name + "_Albedo.png")
    height_path = OUT / ("WorldTree_v01_" + name + "_Height.png")
    img_a = make_texture(name + "_Albedo", albedo, albedo_path, "sRGB")
    img_h = make_texture(name + "_Height", np.repeat(height[:, :, None], 3, axis=2), height_path, "Non-Color")
    tex_a = nodes.new("ShaderNodeTexImage")
    tex_a.name = name + "_Albedo_Texture"
    tex_a.image = img_a
    tex_a.location = (-540, 220)
    tex_h = nodes.new("ShaderNodeTexImage")
    tex_h.name = name + "_Height_Texture"
    tex_h.image = img_h
    tex_h.location = (-540, -120)
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.78 if style != "bough" else 0.62
    bump.inputs["Distance"].default_value = 0.19 if style != "bough" else 0.10
    bump.location = (-220, -120)
    links.new(tex_a.outputs["Color"], bs.inputs["Base Color"])
    links.new(tex_h.outputs["Color"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bs.inputs["Normal"])
    bs.inputs["Roughness"].default_value = 0.86 if style != "bough" else 0.82
    bs.inputs["Metallic"].default_value = 0.0
    bs.inputs["Specular IOR Level"].default_value = 0.30
    mat.diffuse_color = (0.22, 0.16, 0.105, 1.0) if style == "trunk" else (0.18, 0.13, 0.09, 1.0)
    mat["asset_material_role"] = style + "_bark"
    mat["albedo_texture"] = albedo_path.name
    mat["height_texture"] = height_path.name
    mat["uv_tiling_m"] = BARK_UV_SCALE
    return mat


def make_flat_material(name, color, roughness=0.9, emission=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Roughness"].default_value = roughness
    if emission > 0.0:
        bs.inputs["Emission Color"].default_value = (*color, 1.0)
        bs.inputs["Emission Strength"].default_value = emission
    mat.diffuse_color = (*color, 1.0)
    return mat


# ---------------------------------------------------------------------------
# Geometry helpers
# ---------------------------------------------------------------------------

def lerp(a, b, t):
    return a + (b - a) * t


def bezier(ctrl, u):
    pts = [Vector(p) for p in ctrl]
    while len(pts) > 1:
        pts = [pts[i].lerp(pts[i + 1], u) for i in range(len(pts) - 1)]
    return pts[0]


def tangent_at(ctrl, u):
    d = 1e-4
    a = bezier(ctrl, max(0.0, u - d))
    b = bezier(ctrl, min(1.0, u + d))
    return (b - a).normalized()


class Builder:
    """Collects one named mesh object from one or more parametric tubes."""

    def __init__(self, name, material, collection, uv_name, component, lod):
        self.name = name
        self.material = material
        self.collection = collection
        self.uv_name = uv_name
        self.component = component
        self.lod = lod
        self.verts = []
        self.faces = []
        self.uvs = []

    def add_tube(self, points, radii=None, sides=8, lobes=0, amp=None, twist=0.0, phase=0.0,
                 uv_repeat=None, u_repeat=None, u_shift=0.0, cap=True, radii_fn=None):
        points = [Vector(p) for p in points]
        if len(points) < 2:
            return
        if radii_fn is None:
            if callable(radii):
                radii_fn = radii
            else:
                radii_fn = lambda t, i: radii[i]
        length = sum((points[i + 1] - points[i]).length for i in range(len(points) - 1))
        rep = uv_repeat if uv_repeat is not None else max(1.0, length / BARK_UV_SCALE)
        if u_repeat is None:
            avg_r = sum(max(0.2, float(radii_fn(i / (len(points) - 1), i))) for i in range(len(points))) / len(points)
            u_repeat = max(1.0, TAU * avg_r / BARK_UV_SCALE)
        base = len(self.verts)
        n = sides
        u_ref = None
        cum = 0.0
        prev_t = None
        for i, p in enumerate(points):
            if i == 0:
                t = (points[1] - points[0]).normalized()
                ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.9 else Vector((1.0, 0.0, 0.0))
                u_axis = t.cross(ref).normalized()
            else:
                cum += (p - points[i - 1]).length
                t = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
                u_axis = (u_ref - t * u_ref.dot(t))
                if u_axis.length < 1e-5:
                    u_axis = t.orthogonal()
                u_axis.normalize()
            v_axis = t.cross(u_axis).normalized()
            u_ref = u_axis
            prev_t = t
            tt = i / (len(points) - 1)
            rb = radii_fn(tt, i)
            if amp is not None:
                each = amp(tt) if callable(amp) else amp
            else:
                each = 0.0
            for j in range(n):
                theta = TAU * j / n
                shape = 1.0
                if lobes:
                    shape += each * cos(lobes * theta + twist * tt * TAU + phase)
                    shape += 0.38 * each * cos(max(2, lobes - 3) * theta - twist * tt * TAU * 1.45 + phase * 0.7 + 0.9)
                r = rb * shape
                self.verts.append(tuple(p + (u_axis * cos(theta) + v_axis * sin(theta)) * r))
        for i in range(len(points) - 1):
            v0 = rep * (i / (len(points) - 1))
            v1 = rep * ((i + 1) / (len(points) - 1))
            for j in range(n):
                b = (j + 1) % n
                a0 = base + i * n + j
                b0 = base + i * n + b
                c1 = base + (i + 1) * n + b
                d1 = base + (i + 1) * n + j
                self.faces.append((a0, b0, c1, d1))
                u0 = u_shift + u_repeat * j / n
                u1 = u_shift + u_repeat * (j + 1) / n
                self.uvs.extend([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
        if cap:
            # start cap (reversed ring)
            c0 = Vector((0.0, 0.0, 0.0))
            for p in points:
                c0 += p
            c0 /= len(points)
            # use actual start/end centers for visual cap placement
            c_start = points[0]
            c_end = points[-1]
            ci = len(self.verts)
            self.verts.append(tuple(c_start))
            for j in range(n):
                b = (j + 1) % n
                self.faces.append((ci, base + b, base + j))
                a0 = TAU * j / n
                a1 = TAU * b / n
                self.uvs.extend([(u_shift + 0.5 * u_repeat, 0.5),
                                 (u_shift + 0.5 * u_repeat + 0.45 * u_repeat * cos(a1), 0.5 + 0.45 * sin(a1)),
                                 (u_shift + 0.5 * u_repeat + 0.45 * u_repeat * cos(a0), 0.5 + 0.45 * sin(a0))])
            ce = len(self.verts)
            self.verts.append(tuple(c_end))
            last = base + (len(points) - 1) * n
            for j in range(n):
                b = (j + 1) % n
                self.faces.append((ce, last + j, last + b))
                a0 = TAU * j / n
                a1 = TAU * b / n
                self.uvs.extend([(u_shift + 0.5 * u_repeat, 0.5),
                                 (u_shift + 0.5 * u_repeat + 0.45 * u_repeat * cos(a0), 0.5 + 0.45 * sin(a0)),
                                 (u_shift + 0.5 * u_repeat + 0.45 * u_repeat * cos(a1), 0.5 + 0.45 * sin(a1))])

    def finish(self):
        mesh = bpy.data.meshes.new(self.name + "_mesh")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        bad = mesh.validate(clean_customdata=False, verbose=False)
        if bad:
            raise ValueError("Invalid mesh:" + self.name)
        uv = mesh.uv_layers.new(name=self.uv_name)
        uv.data.foreach_set("uv", np.asarray(self.uvs, dtype=np.float32).ravel())
        for poly in mesh.polygons:
            poly.use_smooth = True
        ob = bpy.data.objects.new(self.name, mesh)
        self.collection.objects.link(ob)
        ob.data.materials.append(self.material)
        ob["heelkawn_component"] = self.component
        ob["heelkawn_lod"] = self.lod
        ob["heelkawn_uv_layer"] = self.uv_name
        return ob


# ---------------------------------------------------------------------------
# World Tree anatomy (meter scale, Z up, front is -Y)
# ---------------------------------------------------------------------------

def trunk_point(t):
    z = TRUNK_BASE_Z + (TRUNK_H - TRUNK_BASE_Z) * t
    # gentle lean plus slow S-curve; all terms are deterministic
    k = min(1.0, t / 0.095)
    x = (2.7 * t + 5.6 * sin(pi * t * 1.22 + 0.10) * (0.34 + 0.66 * t)
         + 1.8 * sin(pi * t * 2.72 + 1.05) * (1.0 - 0.25 * t)) * k
    y = (1.25 * t + 3.3 * sin(pi * t * 1.05 + 0.78) * (0.40 + 0.60 * t)
         + 1.1 * sin(pi * t * 2.25 + 0.15)) * k
    return Vector((x, y, z))


def trunk_t_for_z(z):
    return (z - TRUNK_BASE_Z) / (TRUNK_H - TRUNK_BASE_Z)


def trunk_radius(t):
    tt = max(0.0, min(1.0, t))
    base = 10.2
    top = 0.42
    r = top + (base - top) * ((1.0 - tt) ** 1.28)
    r += 1.35 * exp(-tt * 10.5)
    # soft swell below the crown and asymmetric historical burls
    r *= 1.0 + 0.10 * exp(-((tt - 0.18) / 0.07) ** 2) + 0.075 * exp(-((tt - 0.47) / 0.06) ** 2)
    return r


def trunk_ring(t, theta):
    base = trunk_point(t)
    d = 0.0008
    tgg = (trunk_point(min(1.0, t + d)) - trunk_point(max(0.0, t - d))).normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(tgg.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    u_axis = tgg.cross(ref).normalized()
    v_axis = tgg.cross(u_axis).normalized()
    amp = 0.075 + 0.28 * exp(-max(0.0, t) * 5.2) + 0.060 * exp(-((t - 0.13) / 0.065) ** 2)
    shape = 1.0 + amp * cos(8.0 * theta + 2.15 * t * TAU + 0.4)
    shape += 0.42 * amp * cos(5.0 * theta - 2.45 * t * TAU + 1.1)
    shape += 0.18 * amp * cos(11.0 * theta + 3.1 * t * TAU + 2.0)
    # bark burls/historical branch knots: shallow raised whorls
    for tk, ak, wk, hk in ((0.23, 0.90, 1.02, 0.13), (0.40, 3.15, 0.72, 0.10), (0.62, 5.05, 0.95, 0.085), (0.78, 1.70, 0.55, 0.065)):
        shape += hk * exp(-((t - tk) / 0.037) ** 2) * exp(-(math.atan2(sin(theta - ak), cos(theta - ak)) / 0.52) ** 2)
    # swelling where each primary bough leaves the trunk
    for defn in BOUGH_DEFS:
        ta = trunk_t_for_z(defn["attach_z"])
        da = math.atan2(sin(theta - defn["angle"]), cos(theta - defn["angle"]))
        shape += 0.19 * exp(-((t - ta) / 0.021) ** 2) * exp(-(da / 0.48) ** 2)
    # taper smoothly into an irregular living spire rather than a flat cut
    shape *= 1.0 + 0.05 * sin(7.0 * theta + 19.0 * t) * smoothstep01((t - 0.86) / 0.14)
    r = trunk_radius(t) * shape
    return base + (u_axis * cos(theta) + v_axis * sin(theta)) * r


def smoothstep01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


def root_point(u, defn):
    ang = defn["angle"]
    out = Vector((cos(ang), sin(ang), 0.0))
    side = Vector((-sin(ang), cos(ang), 0.0))
    L = defn["length"]
    k = defn.get("lift", 1.0)
    p0 = defn["base"]
    p1 = root_ground_surface(defn, L * 0.16, side, 6.5 * k)
    p2 = root_ground_surface(defn, L * 0.47, side, 0.62)
    p3 = root_ground_surface(defn, L, side, -0.58)
    ctrl = [p0, p1, p2, p3]
    p = bezier(ctrl, u)
    p += side * (defn.get("bend", 0.0) * 0.55 * sin(pi * u))
    p.z += defn.get("wobble", 0.0) * sin(pi * u * 1.6 + defn["phase"]) * max(0.0, u - 0.35) * (1.0 - u) * 0.7
    return p


def root_ground_surface(defn, radial, side, z):
    ang = defn["angle"]
    out = Vector((cos(ang), sin(ang), 0.0))
    p = defn["base"] + out * radial + side * defn.get("bend", 0.0) * 0.38
    p.z = z
    return p


def make_root_defs():
    angles = [0.18, 0.77, 1.38, 2.02, 2.67, 3.29, 3.97, 4.62, 5.31]
    lengths = [27.8, 24.4, 29.6, 25.8, 23.0, 28.5, 26.3, 23.9, 30.4]
    defs = []
    for i, ang in enumerate(angles):
        phase = 0.41 + i * 0.73
        a = ang + 0.055 * sin(phase * 1.7)
        attach_z = 8.8 + 1.0 * sin(phase * 2.1)
        t = trunk_t_for_z(attach_z)
        base = trunk_point(t) + Vector((cos(a), sin(a), 0.0)) * (trunk_radius(t) * 0.42)
        defs.append({
            "index": i + 1, "angle": a, "base": base, "length": lengths[i],
            "bend": 3.2 + 2.0 * sin(phase * 1.9), "phase": phase,
            "lift": 0.88 + 0.17 * sin(phase * 1.3), "wobble": 0.70 + 0.25 * sin(phase * 2.3),
            "start_r": 2.0, "r0": 5.55 + 0.70 * sin(phase * 1.4),
        })
    return defs


def make_ridge_defs(roots):
    specs = [(0, 0.55, 0.52, 8.2), (2, 0.50, -0.55, 7.3), (4, 0.60, 0.48, 9.0), (5, 0.52, -0.50, 8.5), (7, 0.57, 0.58, 7.0)]
    out = []
    for i, (idx, u, da, length) in enumerate(specs):
        parent = roots[idx]
        sprout = root_point(u, parent)
        ang = parent["angle"] + da
        out.append({"index": i + 1, "parent": idx + 1, "angle": ang, "start": sprout, "length": length, "phase": 0.7 + i * 1.1})
    return out


def ridge_point(u, defn):
    ang = defn["angle"]
    out = Vector((cos(ang), sin(ang), 0.0))
    start = defn["start"]
    length = defn["length"]
    p0 = start
    p1 = start + out * (length * 0.34) + Vector((0.0, 0.0, 0.38))
    p2 = start + out * (length * 0.70) + Vector((0.0, 0.0, 0.22))
    p3 = start + out * length + Vector((0.0, 0.0, -(max(0.35, start.z) + 0.15)))
    p = bezier([p0, p1, p2, p3], u)
    p.z += 0.12 * sin(pi * u * 1.8 + defn["phase"]) * (1.0 - u)
    return p


BOUGH_DEFS = [
    {"attach_z": 52.0, "angle": 0.22, "length": 44.0, "rise": 12.0, "bend": 5.5, "phase": 0.3, "curl": 3.2},
    {"attach_z": 58.0, "angle": 0.94, "length": 50.0, "rise": 16.5, "bend": -6.0, "phase": 1.1, "curl": 3.8},
    {"attach_z": 64.0, "angle": 1.72, "length": 38.0, "rise": 13.0, "bend": 6.5, "phase": 2.0, "curl": 3.0},
    {"attach_z": 70.0, "angle": 2.45, "length": 47.0, "rise": 18.5, "bend": -5.5, "phase": 2.9, "curl": 4.2},
    {"attach_z": 76.0, "angle": 3.18, "length": 42.0, "rise": 15.0, "bend": 5.0, "phase": 3.7, "curl": 3.5},
    {"attach_z": 82.0, "angle": 3.92, "length": 45.0, "rise": 20.5, "bend": -6.0, "phase": 4.5, "curl": 4.5},
    {"attach_z": 88.0, "angle": 4.68, "length": 34.0, "rise": 17.5, "bend": 5.5, "phase": 5.3, "curl": 3.0},
    {"attach_z": 94.0, "angle": 5.38, "length": 34.0, "rise": 20.5, "bend": -4.0, "phase": 6.0, "curl": 1.8},
]


def make_bough_controls(defn):
    t_attach = trunk_t_for_z(defn["attach_z"])
    base = trunk_point(t_attach)
    out = Vector((cos(defn["angle"]), sin(defn["angle"]), 0.0))
    side = Vector((-sin(defn["angle"]), cos(defn["angle"]), 0.0))
    L = defn["length"]
    R = defn["rise"]
    B = defn["bend"]
    p0 = base - out * (trunk_radius(t_attach) * 0.12)
    p1 = base + out * (L * 0.12) + side * (B * 0.36) + Vector((0.0, 0.0, R * 0.43))
    p2 = base + out * (L * 0.66) + side * (B * 0.96) + Vector((0.0, 0.0, R * 0.48))
    p3 = base + out * L + side * B + Vector((0.0, 0.0, R))
    return t_attach, base, out, side, [p0, p1, p2, p3]


def bough_point(u, ctrl, defn):
    p = bezier(ctrl, u)
    out = Vector((cos(defn["angle"]), sin(defn["angle"]), 0.0))
    side = Vector((-sin(defn["angle"]), cos(defn["angle"]), 0.0))
    p += side * (1.55 * sin(pi * u * 1.9 + defn["phase"]) * sin(pi * u) * u)
    p.z += (1.35 * sin(pi * u * 1.5 + defn["phase"]) * sin(pi * u)
            - 1.20 * sin(pi * u) ** 2 * (0.55 + 0.35 * sin(defn["phase"]))
            + defn.get("curl", 3.0) * max(0.0, (u - 0.68) / 0.32) ** 2.15)
    return p


def bough_radius(u, r0, r1=0.42):
    return r1 + (r0 - r1) * ((1.0 - u) ** 1.14) * (1.0 + 0.18 * exp(-((u - 0.13) / 0.10) ** 2)
                                                                + 0.065 * sin(pi * u * 2.7 + 0.5))


# ---------------------------------------------------------------------------
# Build functions
# ---------------------------------------------------------------------------

def build_trunk(col, material, lod):
    b = Builder("WT_Trunk_LOD" + str(lod), material, col, "UV_TrunkBark", "trunk", lod)
    rings = 72 if lod == 0 else 26
    sides = 36 if lod == 0 else 14
    pts = [trunk_point(i / (rings - 1)) for i in range(rings)]
    # trunk radii via shape; add_tube shape already lobes; use radii=1 then extend via custom points? easier:
    def radii_fn(t, i):
        return trunk_radius(t) * (1.0 + (0.055 + 0.22 * exp(-max(0.0, t) * 6.5) + 0.040 * exp(-((t - 0.12) / 0.06) ** 2)) * 0.40)
    # Build rings manually so burl lumps + non-circular cross-section match trunk_ring.
    base = len(b.verts)
    n = sides
    u_rep_trunk = max(1.0, TAU * trunk_radius(0.35) / BARK_UV_SCALE)
    for i in range(rings):
        t = i / (rings - 1)
        for j in range(n):
            b.verts.append(tuple(trunk_ring(t, TAU * j / n)))
    for i in range(rings - 1):
        v0 = (TRUNK_H * (i / (rings - 1))) / BARK_UV_SCALE
        v1 = (TRUNK_H * ((i + 1) / (rings - 1))) / BARK_UV_SCALE
        for j in range(n):
            jb = (j + 1) % n
            a0 = base + i * n + j
            b0 = base + i * n + jb
            c1 = base + (i + 1) * n + jb
            d1 = base + (i + 1) * n + j
            b.faces.append((a0, b0, c1, d1))
            u0 = u_rep_trunk * j / n
            u1 = u_rep_trunk * (j + 1) / n
            b.uvs.extend([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
    if lod == 0 or lod == 1:
        for tt, flip in ((0, True), (1, False)):
            c_i = len(b.verts)
            b.verts.append(tuple(trunk_point(tt)))
            ring_base = base + (0 if flip else (rings - 1) * n)
            for j in range(n):
                jb = (j + 1) % n
                if flip:
                    b.faces.append((c_i, ring_base + jb, ring_base + j))
                else:
                    b.faces.append((c_i, ring_base + j, ring_base + jb))
                a0 = TAU * j / n
                a1 = TAU * jb / n
                b.uvs.extend([(0.5, 0.5), (0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1)), (0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0))])
    return b.finish()


def build_roots(roots, ridges, col, material, lod):
    objs = []
    for defn in roots:
        b = Builder("WT_Root_%02d_LOD%d" % (defn["index"], lod), material, col, "UV_RootBark", "root_flare", lod)
        rings = 25 if lod == 0 else 8
        sides = 18 if lod == 0 else 8
        pts = [root_point(i / (rings - 1), defn) for i in range(rings)]
        r0 = defn["r0"]
        def radii_fn(t, i, r0=r0):
            r = 0.34 + (r0 - 0.34) * ((1.0 - t) ** 1.10)
            r *= 1.0 + 0.16 * exp(-((t - 0.16) / 0.11) ** 2) + 0.07 * sin(pi * t * 2.4 + defn["phase"])
            return r
        b.add_tube(pts, radii_fn=radii_fn, sides=sides, lobes=5,
                   amp=lambda t: 0.09 * (1.0 - t) ** 1.2 + 0.035, twist=1.1, phase=defn["phase"],
                   uv_repeat=max(1.0, defn["length"] / BARK_UV_SCALE))
        objs.append(b.finish())
    for defn in ridges:
        b = Builder("WT_RootRidge_%02d_LOD%d" % (defn["index"], lod), material, col, "UV_RootBark", "root_flare_ridge", lod)
        rings = 13 if lod == 0 else 6
        sides = 10 if lod == 0 else 6
        pts = [ridge_point(i / (rings - 1), defn) for i in range(rings)]
        def radii_fn(t, i, L=defn["length"]):
            return 0.16 + (0.92 - 0.16) * ((1.0 - t) ** 1.35) * (1.0 + 0.10 * sin(pi * t * 2.0 + defn["phase"]))
        b.add_tube(pts, radii_fn=radii_fn, sides=sides, lobes=4, amp=0.08, twist=0.95, phase=defn["phase"],
                   uv_repeat=max(1.0, defn["length"] / BARK_UV_SCALE))
        objs.append(b.finish())
    return objs


def build_boughs(col, material, lod):
    objs = []
    for index, defn in enumerate(BOUGH_DEFS, start=1):
        b = Builder("WT_Bough_%02d_LOD%d" % (index, lod), material, col, "UV_BoughBark", "primary_bough", lod)
        t_attach, base, out, side, ctrl = make_bough_controls(defn)
        r0 = max(1.9, trunk_radius(t_attach) * 0.95)
        r1 = 0.42
        rings = 27 if lod == 0 else 11
        sides = 20 if lod == 0 else 10
        pts = [bough_point(i / (rings - 1), ctrl, defn) for i in range(rings)]
        b.add_tube(pts, radii_fn=lambda t, i: bough_radius(t, r0, r1), sides=sides, lobes=5,
                   amp=lambda t: 0.115 * (1.0 - t) + 0.032, twist=1.35, phase=defn["phase"],
                   uv_repeat=max(1.0, defn["length"] / BARK_UV_SCALE))
        fork_count = 3 if lod == 0 else 1
        fork_us = (0.40, 0.60, 0.80) if lod == 0 else (0.58,)
        twig_count = 2 if lod == 0 else 0
        for s, u_fork_base in enumerate(fork_us):
            u_fork = min(0.86, u_fork_base + 0.055 * sin(defn["phase"] + s * 1.7))
            fork_p = bough_point(u_fork, ctrl, defn)
            tang = tangent_at(ctrl, u_fork)
            h = Vector((tang.x, tang.y, 0.0))
            if h.length < 1e-4:
                h = out.copy()
            h.normalize()
            sign = 1.0 if ((index + s) % 2 == 0) else -1.0
            rot = 0.50 + 0.12 * sin(defn["phase"] + s)
            dir_h = Vector((h.x * cos(sign * rot) - h.y * sin(sign * rot),
                            h.x * sin(sign * rot) + h.y * cos(sign * rot), 0.0)).normalized()
            sec_len = defn["length"] * (0.48 - 0.085 * s + 0.07 * sin(index * 1.3 + s))
            sec_rise = max(3.2, sec_len * (0.38 + 0.10 * cos(index * 0.9 + s)))
            sp0 = fork_p
            sp1 = fork_p + dir_h * (sec_len * 0.11) + Vector((0.0, 0.0, sec_rise * 0.46))
            sp2 = fork_p + dir_h * (sec_len * 0.66) + Vector((0.0, 0.0, sec_rise * 0.48))
            sp3 = fork_p + dir_h * sec_len + Vector((0.0, 0.0, sec_rise)) + side * (sign * 1.5)
            sec_ctrl = [sp0, sp1, sp2, sp3]
            sec_r0 = max(0.52, bough_radius(u_fork, r0, r1) * 0.62)
            sec_rings = 14 if lod == 0 else 8
            sec_sides = 12 if lod == 0 else 6
            sec_pts = [bezier(sec_ctrl, i / (sec_rings - 1)) for i in range(sec_rings)]
            b.add_tube(sec_pts, radii_fn=lambda t, i, sr=sec_r0: 0.20 + (sr - 0.20) * ((1.0 - t) ** 1.20),
                       sides=sec_sides, lobes=4, amp=lambda t: 0.07 * (1.0 - t) + 0.02, twist=1.4,
                       phase=defn["phase"] + s * 1.1, uv_repeat=max(1.0, sec_len / BARK_UV_SCALE))
            if lod == 0 and twig_count:
                for w in range(twig_count):
                    ut = 0.56 + 0.12 * w
                    tp = bezier(sec_ctrl, ut)
                    tt = tangent_at(sec_ctrl, ut)
                    th = Vector((tt.x, tt.y, 0.0))
                    th = th.normalized() if th.length > 1e-4 else dir_h
                    tw_ang = (0.62 if w == 0 else -0.65) * (1.0 if (index + s) % 2 == 0 else -1.0)
                    tdir = Vector((th.x * cos(tw_ang) - th.y * sin(tw_ang),
                                   th.x * sin(tw_ang) + th.y * cos(tw_ang), 0.0)).normalized()
                    tw_len = sec_len * (0.32 + 0.08 * w)
                    tw_rise = max(1.8, tw_len * 0.35)
                    tw_ctrl = [tp,
                               tp + tdir * (tw_len * 0.12) + Vector((0.0, 0.0, tw_rise * 0.42)),
                               tp + tdir * (tw_len * 0.64) + Vector((0.0, 0.0, tw_rise * 0.48)),
                               tp + tdir * tw_len + Vector((0.0, 0.0, tw_rise))]
                    tw_rings, tw_sides = 8, 8
                    tw_pts = [bezier(tw_ctrl, i / (tw_rings - 1)) for i in range(tw_rings)]
                    tw_r0 = max(0.24, sec_r0 * 0.36)
                    b.add_tube(tw_pts, radii_fn=lambda t, i, tr0=tw_r0: 0.095 + (tr0 - 0.095) * ((1.0 - t) ** 1.22),
                               sides=tw_sides, uv_repeat=max(0.6, tw_len / BARK_UV_SCALE))
        objs.append(b.finish())
    return objs


def build_collision(roots, col, material):
    objs = []
    # trunk proxy: simplified tapered volume along the same spine
    b = Builder("WT_Proxy_Trunk", material, col, "UV_CollisionProxy", "collision_trunk", "Collision")
    zs = [0.0, 26.0, 54.0, 82.0, TRUNK_H]
    pts = [trunk_point(trunk_t_for_z(z)) for z in zs]
    radii = [trunk_radius(trunk_t_for_z(z)) * 0.92 for z in zs]
    b.add_tube(pts, radii=radii, sides=8, cap=True, uv_repeat=1.0)
    objs.append(b.finish())
    for defn in roots:
        b = Builder("WT_Proxy_Root_%02d" % defn["index"], material, col, "UV_CollisionProxy", "collision_root", "Collision")
        pts = [root_point(u, defn) for u in (0.0, 0.28, 0.58, 0.82, 1.0)]
        radii = [defn["r0"] * 0.88, defn["r0"] * 0.74, defn["r0"] * 0.52, defn["r0"] * 0.30, 0.22]
        b.add_tube(pts, radii=radii, sides=6, cap=True, uv_repeat=1.0)
        objs.append(b.finish())
    for index, defn in enumerate(BOUGH_DEFS, start=1):
        b = Builder("WT_Proxy_Bough_%02d" % index, material, col, "UV_CollisionProxy", "collision_bough", "Collision")
        _, _, _, _, ctrl = make_bough_controls(defn)
        r0 = max(1.55, trunk_radius(trunk_t_for_z(defn["attach_z"])) * 0.78)
        us = (0.0, 0.25, 0.55, 0.82, 1.0)
        pts = [bough_point(u, ctrl, defn) for u in us]
        radii = [r0 * 0.88, r0 * 0.75, r0 * 0.48, r0 * 0.28, 0.28]
        b.add_tube(pts, radii=radii, sides=6, cap=True, uv_repeat=1.0)
        objs.append(b.finish())
    return objs


# ---------------------------------------------------------------------------
# Stage, lights, cameras, scale reference
# ---------------------------------------------------------------------------

def add_text(label, text, loc, size, material, collection, align="CENTER"):
    curve = bpy.data.curves.new(label + "_font", type="FONT")
    curve.body = text
    curve.align_x = align
    curve.align_y = "CENTER"
    curve.size = size
    curve.extrude = 0.01
    ob = bpy.data.objects.new(label, curve)
    ob.data.materials.append(material)
    ob.location = loc
    ob.rotation_euler = (pi * 0.5, 0.0, 0.0)
    collection.objects.link(ob)
    return ob


def add_box(label, lo, hi, material, collection):
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    verts = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
             (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    mesh = bpy.data.meshes.new(label + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    ob = bpy.data.objects.new(label, mesh)
    ob.data.materials.append(material)
    collection.objects.link(ob)
    return ob


def add_prism(label, poly, thickness, material, collection, loc):
    # poly is list of (x,z), extruded along Y
    yf = -thickness * 0.5
    yb = thickness * 0.5
    n = len(poly)
    verts = [(x, yf, z) for x, z in poly] + [(x, yb, z) for x, z in poly]
    faces = []
    faces.append(tuple(reversed(range(n))))  # front facing -Y
    faces.append(tuple(range(n, 2 * n)))
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    mesh = bpy.data.meshes.new(label + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    ob = bpy.data.objects.new(label, mesh)
    ob.data.materials.append(material)
    ob.location = loc
    collection.objects.link(ob)
    return ob


def build_stage(stage_col, scale_col, measured_height):
    ground_mat = make_flat_material("RENDER_StageMoss", (0.040, 0.055, 0.041), roughness=0.95)
    nodes = ground_mat.node_tree.nodes
    links = ground_mat.node_tree.links
    bs = nodes.get("Principled BSDF")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.11
    noise.inputs["Detail"].default_value = 3.0
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.28
    ramp.color_ramp.elements[0].color = (0.022, 0.034, 0.025, 1.0)
    ramp.color_ramp.elements[1].position = 0.76
    ramp.color_ramp.elements[1].color = (0.070, 0.082, 0.050, 1.0)
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bs.inputs["Base Color"])
    # circular stage disk with gentle undulating edge, flat around root contact
    radius = 72.0
    rings = 10
    segs = 96
    verts = [(0.0, 0.0, -0.06)]
    for r_i in range(1, rings + 1):
        rr = radius * (r_i / rings) ** 0.82
        for s_j in range(segs):
            a = TAU * s_j / segs
            wob = 1.0 + (0.045 * sin(3.0 * a + 0.7) + 0.025 * sin(7.0 * a)) * (r_i / rings) ** 2
            z = -0.055 - 0.018 * sin(2.0 * a) * (r_i / rings) - (0.035 * (r_i / rings) ** 2)
            verts.append((rr * wob * cos(a), rr * wob * sin(a), z))
    faces = []
    for s_j in range(segs):
        faces.append((0, 1 + s_j, 1 + (s_j + 1) % segs))
    for r_i in range(rings - 1):
        a0 = 1 + r_i * segs
        a1 = 1 + (r_i + 1) * segs
        for s_j in range(segs):
            sj = (s_j + 1) % segs
            faces.append((a0 + s_j, a1 + s_j, a1 + sj, a0 + sj))
    mesh = bpy.data.meshes.new("RENDER_StageGround_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for p in mesh.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("RENDER_StageGround", mesh)
    ob.data.materials.append(ground_mat)
    stage_col.objects.link(ob)

    # scale reference: 1.8 m human silhouette, 10 m ruler, labels (never exported)
    ref_mat = make_flat_material("RENDER_ScaleHuman", (0.93, 0.77, 0.44), roughness=0.55, emission=1.1)
    ruler_a = make_flat_material("RENDER_RulerLight", (0.90, 0.70, 0.34), roughness=0.5, emission=0.8)
    ruler_b = make_flat_material("RENDER_RulerDark", (0.055, 0.105, 0.115), roughness=0.6)
    text_mat = make_flat_material("RENDER_ScaleText", (0.96, 0.93, 0.82), roughness=0.4, emission=1.5)

    # simple human silhouette (height 1.8 m), composed of a head disk and body/legs/arms prism
    head = []
    for i in range(14):
        a = TAU * i / 14
        head.append((0.105 * cos(a), 1.665 + 0.125 * sin(a)))
    body = [(-0.105, 1.52), (0.105, 1.52), (0.17, 1.48), (0.225, 1.26),
            (0.245, 0.90), (0.205, 0.88), (0.18, 0.12), (0.07, 0.02),
            (0.02, 0.02), (0.0, 0.56), (-0.02, 0.02), (-0.07, 0.02),
            (-0.18, 0.12), (-0.205, 0.88), (-0.245, 0.90), (-0.225, 1.26),
            (-0.17, 1.48), (-0.105, 1.52)]
    add_prism("RENDER_ScaleHuman_Head", head, 0.10, ref_mat, scale_col, (46.0, -34.0, 0.0))
    add_prism("RENDER_ScaleHuman_Body", body, 0.10, ref_mat, scale_col, (46.0, -34.0, 0.0))
    add_text("RENDER_ScaleHumanLabel", "1.8 m human", (46.0, -34.15, 3.4), 2.25, text_mat, scale_col)

    bar_x, bar_y = -52.0, -34.0
    max_tick = math.ceil(measured_height / 10.0) * 10.0
    band_count = int(max_tick // 10)
    for k in range(band_count):
        z0, z1 = k * 10.0, min((k + 1) * 10.0, max_tick)
        add_box("RENDER_RulerBand_%02d" % k, (bar_x - 0.32, bar_y - 0.12, z0),
                (bar_x + 0.32, bar_y + 0.12, z1), ruler_a if k % 2 == 0 else ruler_b, scale_col)
    for k in range(0, band_count + 1):
        z = k * 10.0
        add_box("RENDER_RulerTick_%02d" % k, (bar_x - 1.7, bar_y - 0.15, z - 0.12),
                (bar_x + 0.1, bar_y + 0.15, z + 0.12), ruler_a, scale_col)
        if k > 0 and k % 2 == 0:
            add_text("RENDER_RulerLabel_%02d" % k, "%d m" % (k * 10), (bar_x - 2.4, bar_y - 0.18, z),
                     2.0, text_mat, scale_col, align="RIGHT")
    add_text("RENDER_ScaleTopLabel", "WORLD TREE · %0.1f m" % measured_height,
             (18.0, -34.2, max_tick + 0.8), 2.6, text_mat, scale_col)
    add_text("RENDER_ScaleNote", "10 m ruler bands · Blender proposal v01 · PENDING review",
             (0.0, -34.2, -4.8), 1.65, text_mat, scale_col)
    return ground_mat


def add_light(name, kind, loc, target, energy, color, size, collection, shape="DISK"):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = color
    if kind == "AREA":
        data.shape = shape
        data.size = size
    ob = bpy.data.objects.new(name, data)
    ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    collection.objects.link(ob)
    return ob


def add_camera(name, loc, target, lens_or_ortho, collection, ortho=False, up_track=True, elevation_deg=0.0):
    data = bpy.data.cameras.new(name)
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = lens_or_ortho
    else:
        data.lens = lens_or_ortho
    ob = bpy.data.objects.new(name, data)
    ob.location = loc
    if elevation_deg != 0.0:
        ob.rotation_euler = (pi * 0.5 + math.radians(elevation_deg), 0.0, 0.0)
    else:
        ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    collection.objects.link(ob)
    return ob


# ---------------------------------------------------------------------------
# Export and metadata helpers
# ---------------------------------------------------------------------------

def select_only(objs, collection=None):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.hide_set(False)
        ob.select_set(True)
    if objs:
        bpy.context.view_layer.objects.active = objs[0]


def export_formats(objs, stem, collection=None):
    if collection is not None:
        was_hidden_v = collection.hide_viewport
        was_hidden_r = collection.hide_render
        collection.hide_viewport = False
        collection.hide_render = False
    select_only(objs)
    fbx_path = OUT / (stem + ".fbx")
    glb_path = OUT / (stem + ".glb")
    r1 = bpy.ops.export_scene.fbx(filepath=str(fbx_path), use_selection=True, axis_forward="-Z", axis_up="Y",
                                  bake_anim=False, path_mode="COPY", embed_textures=True, add_leaf_bones=False,
                                  object_types={"MESH"})
    if "FINISHED" not in r1:
        raise RuntimeError("FBX export failed: " + stem)
    r2 = bpy.ops.export_scene.gltf(filepath=str(glb_path), export_format="GLB", use_selection=True,
                                   export_yup=True, export_materials="EXPORT", export_texcoords=True,
                                   export_normals=True, export_cameras=False, export_lights=False)
    if "FINISHED" not in r2:
        raise RuntimeError("GLB export failed: " + stem)
    if collection is not None:
        collection.hide_viewport = was_hidden_v
        collection.hide_render = was_hidden_r
    return [fbx_path, glb_path]


def mesh_stats(objs):
    tris = 0
    verts = 0
    mats = []
    uvs = []
    min_v = np.array([1e9, 1e9, 1e9])
    max_v = np.array([-1e9, -1e9, -1e9])
    for ob in objs:
        verts += len(ob.data.vertices)
        tris += sum(len(p.vertices) - 2 for p in ob.data.polygons)
        coords = np.asarray([v.co[:] for v in ob.data.vertices], dtype=np.float64)
        min_v = np.minimum(min_v, coords.min(0))
        max_v = np.maximum(max_v, coords.max(0))
        for m in ob.data.materials:
            if m and m.name not in mats:
                mats.append(m.name)
        for uv in ob.data.uv_layers:
            if uv.name not in uvs:
                uvs.append(uv.name)
    return {
        "objects": len(objs),
        "vertices": verts,
        "triangles": tris,
        "bounds_m": {"min": [round(float(x), 4) for x in min_v], "max": [round(float(x), 4) for x in max_v],
                     "size": [round(float(x), 4) for x in (max_v - min_v)]},
        "materials": mats,
        "uv_layers": uvs,
    }


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


# ---------------------------------------------------------------------------
# Main build
# ---------------------------------------------------------------------------

def main():
    for p in [OUT / "WorldTree_Master_v01.blend", OUT / "WorldTree_Master_v01_LOD0.fbx",
              OUT / "WorldTree_Master_v01_LOD1.fbx", OUT / "WorldTree_Master_v01_CollisionProxies.fbx",
              OUT / "WorldTree_Master_v01_metadata.json"]:
        if p.exists():
            p.unlink()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 2
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.threads_mode = "AUTO"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.color_depth = "8"
    scene.render.image_settings.compression = 30
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    bpy.context.preferences.filepaths.save_version = 0

    rng = np.random.default_rng(SEED)
    mats = {
        "trunk": make_bark_material("WT_Trunk_Bark", "trunk", rng),
        "root": make_bark_material("WT_Root_Bark", "root", rng),
        "bough": make_bark_material("WT_Bough_Bark", "bough", rng),
    }
    proxy_mat = make_flat_material("WT_Collision_Proxy", (0.20, 0.23, 0.25), roughness=0.9)

    col_lod0 = bpy.data.collections.new("LOD0_Detail")
    col_lod1 = bpy.data.collections.new("LOD1_Simplified")
    col_coll = bpy.data.collections.new("COLLISION_Proxies")
    col_stage = bpy.data.collections.new("RENDER_Stage")
    col_scale = bpy.data.collections.new("RENDER_ScaleReference")
    col_lights = bpy.data.collections.new("RENDER_Cameras_Lights")
    for c in (col_lod0, col_lod1, col_coll, col_stage, col_scale, col_lights):
        scene.collection.children.link(c)

    roots = make_root_defs()
    ridges = make_ridge_defs(roots)

    # LOD0
    lod0 = [build_trunk(col_lod0, mats["trunk"], 0)]
    lod0 += build_roots(roots, ridges, col_lod0, mats["root"], 0)
    lod0 += build_boughs(col_lod0, mats["bough"], 0)
    # LOD1
    lod1 = [build_trunk(col_lod1, mats["trunk"], 1)]
    lod1 += build_roots(roots, ridges, col_lod1, mats["root"], 1)
    lod1 += build_boughs(col_lod1, mats["bough"], 1)
    # collision proxies
    coll = build_collision(roots, col_coll, proxy_mat)

    stats0 = mesh_stats(lod0)
    stats1 = mesh_stats(lod1)
    statsc = mesh_stats(coll)
    export_files = []
    export_files += export_formats(lod0, "WorldTree_Master_v01_LOD0", col_lod0)
    export_files += export_formats(lod1, "WorldTree_Master_v01_LOD1", col_lod1)
    export_files += export_formats(coll, "WorldTree_Master_v01_CollisionProxies", col_coll)

    col_lod1.hide_viewport = True
    col_lod1.hide_render = True
    col_coll.hide_viewport = True
    col_coll.hide_render = True
    for ob in lod1 + coll:
        ob.hide_render = True

    build_stage(col_stage, col_scale, stats0["bounds_m"]["max"][2])
    col_scale.hide_viewport = True
    col_scale.hide_render = True
    for ob in col_scale.objects:
        ob.hide_render = True

    world = bpy.data.worlds.new("WorldTree_ReviewWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.048, 0.072, 0.094, 1.0)
    bg.inputs["Strength"].default_value = 0.62
    scene.world = world
    scene.view_settings.exposure = 0.12

    # neutral-cool sky fill + warm key + golden rim
    add_light("Review_Key_Warm", "AREA", (-82.0, -116.0, 145.0), (0.0, 0.0, 62.0), 430000.0,
              (1.0, 0.82, 0.64), 58.0, col_lights)
    add_light("Review_Fill_Cool", "AREA", (105.0, -72.0, 92.0), (0.0, 0.0, 65.0), 240000.0,
              (0.62, 0.77, 1.0), 72.0, col_lights)
    add_light("Review_Rim_Gold", "AREA", (10.0, 115.0, 132.0), (0.0, 0.0, 77.0), 340000.0,
              (1.0, 0.84, 0.58), 52.0, col_lights)
    add_light("Review_Overhead", "AREA", (0.0, 0.0, 218.0), (0.0, 0.0, 55.0), 280000.0,
              (0.80, 0.89, 1.0), 120.0, col_lights)

    cams = {
        "front": add_camera("Camera_Front", (0.0, -240.0, 63.0), (0.0, 0.0, 63.0), 148.0, col_lights, ortho=True),
        "side": add_camera("Camera_Side", (240.0, 0.0, 63.0), (0.0, 0.0, 63.0), 148.0, col_lights, ortho=True),
        "top": add_camera("Camera_Top", (0.0, 0.0, 240.0), (0.0, 0.0, 0.0), 124.0, col_lights, ortho=True),
        "perspective": add_camera("Camera_Perspective", (136.0, -214.0, 101.0), (0.0, 0.0, 61.0), 50.0, col_lights),
        "scale": add_camera("Camera_ScaleReference", (0.0, -245.0, 63.0), (0.0, 0.0, 63.0), 154.0, col_lights, ortho=True),
    }
    scene.camera = cams["perspective"]

    render_jobs = [
        ("front", "WorldTree_Master_v01_turn_front.png", 1024),
        ("side", "WorldTree_Master_v01_turn_side.png", 1024),
        ("top", "WorldTree_Master_v01_turn_top.png", 1024),
        ("perspective", "WorldTree_Master_v01_turn_perspective.png", 1024),
        ("scale", "WorldTree_Master_v01_scale_reference.png", 1400),
    ]
    rendered = []
    for cam_key, filename, res in render_jobs:
        scene.camera = cams[cam_key]
        scene.render.resolution_x = res
        scene.render.resolution_y = res
        is_scale = (cam_key == "scale")
        col_stage.hide_render = cam_key in ("front", "side", "top")
        col_scale.hide_viewport = not is_scale
        col_scale.hide_render = not is_scale
        for ob in col_scale.objects:
            ob.hide_render = not is_scale
        scene.render.filepath = str(OUT / filename)
        bpy.ops.render.render(write_still=True)
        rendered.append(OUT / filename)

    # restore default inspection state: LOD0 + stage visible, perspective camera
    col_stage.hide_render = False
    col_scale.hide_viewport = True
    col_scale.hide_render = True
    for ob in col_scale.objects:
        ob.hide_render = True
    scene.camera = cams["perspective"]
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.filepath = str(OUT / "WorldTree_Master_v01_turn_perspective.png")
    bpy.context.preferences.filepaths.save_version = 0
    blend_path = OUT / "WorldTree_Master_v01.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # metadata (written last; hashes cover all artifacts except itself)
    script_path = Path(__file__).resolve()
    files_out = []
    candidates = sorted(p for p in OUT.iterdir() if p.is_file() and p.name != "WorldTree_Master_v01_metadata.json" and not p.name.startswith("WorldTree_Master_v01.blend1"))
    for p in candidates:
        files_out.append({"path": p.name, "bytes": p.stat().st_size, "sha256": sha256_file(p)})
    meta = {
        "schema": "heelkawn.world_tree_master.proposal/1",
        "asset": "HeelKawn World Tree authored master",
        "proposal": "v01",
        "status": "PENDING Richard Torres creator review",
        "approval": "pending",
        "uploaded_or_imported": False,
        "production_replaced": False,
        "native_robox_integration": "none — Art/REVIEW.md proposal only",
        "generated_utc": __import__("datetime").datetime.now(__import__("datetime").timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "generator": {
            "script": script_path.name,
            "script_sha256": sha256_file(script_path),
            "blender": bpy.app.version_string,
            "python": sys.version.split()[0],
            "numpy": np.__version__,
            "seed": SEED,
        },
        "units": {"system": "METRIC", "scale_length": 1.0, "blender_up": "Z", "front": "-Y", "interchange_up": "Y"},
        "design": {
            "trunk_height_m": TRUNK_H,
            "nominal_total_height_m": NOMINAL_H,
            "trunk_rings_lod0": 72,
            "trunk_sides_lod0": 36,
            "primary_boughs": len(BOUGH_DEFS),
            "major_roots": len(roots),
            "secondary_roots_ridges": len(ridges),
            "secondary_boughs_lod0": len(BOUGH_DEFS) * 3,
            "tertiary_twigs_lod0": len(BOUGH_DEFS) * 3 * 2,
            "notes": [
                "Organic taper, asymmetry, spin-curved spine, basal fluting, burls and irregular limb spacing authored in world meters.",
                "LOD0 adds secondaries, twig forks, higher ring/side fidelity and burl cross-section detail; LOD1 reduces them for distance.",
                "Collision proxies are simplified tapered trunk/root/bough volumes only; no leaf canopy is part of this master proposal.",
                "Bark grain is authored as packed procedural albedo + height/bump textures, not baked unique wear; a second UV set for unique wear remains future work.",
            ],
        },
        "components": [
            {"name": "trunk", "objects": ["WT_Trunk_LOD0", "WT_Trunk_LOD1"], "material": "WT_Trunk_Bark", "uv": "UV_TrunkBark"},
            {"name": "root_flare", "objects": ["WT_Root_01_LOD0..09", "WT_RootRidge_01_LOD0..05"], "material": "WT_Root_Bark", "uv": "UV_RootBark"},
            {"name": "primary_boughs", "objects": ["WT_Bough_01_LOD0..08"], "material": "WT_Bough_Bark", "uv": "UV_BoughBark"},
        ],
        "materials": [
            {"name": m.name, "role": m.get("asset_material_role", "review_stage_or_proxy"),
             "albedo": m.get("albedo_texture"), "height": m.get("height_texture"),
             "texture_pixels": TEX_N if m.name.startswith("WT_") and m.name != "WT_Collision_Proxy" else None}
            for m in (mats["trunk"], mats["root"], mats["bough"], proxy_mat)
        ],
        "lod0": stats0,
        "lod1": stats1,
        "collision_proxies": statsc,
        "collision_proxy_files": ["WorldTree_Master_v01_CollisionProxies.fbx", "WorldTree_Master_v01_CollisionProxies.glb"],
        "exports": [p.name for p in export_files],
        "masters": [blend_path.name],
        "renders": [
            {"view": "front", "file": "WorldTree_Master_v01_turn_front.png", "camera": "Camera_Front", "ortho": True},
            {"view": "side", "file": "WorldTree_Master_v01_turn_side.png", "camera": "Camera_Side", "ortho": True},
            {"view": "top", "file": "WorldTree_Master_v01_turn_top.png", "camera": "Camera_Top", "ortho": True},
            {"view": "perspective", "file": "WorldTree_Master_v01_turn_perspective.png", "camera": "Camera_Perspective", "ortho": False},
            {"view": "scale_reference", "file": "WorldTree_Master_v01_scale_reference.png", "camera": "Camera_ScaleReference", "ortho": True,
             "notes": "1.8 m human silhouette and 10 m ruler bands in front of the authored tree; nominal height 124.5 m."},
        ],
        "files": files_out,
        "review": {
            "required": "Richard Torres creator must review the .blend and preview PNG screenshots before any upload, import or production replacement.",
            "upload_allowed_until_approval": False,
            "import_allowed_until_approval": False,
            "live_presentation_touch": "none",
        },
        "limitations": [
            "Blender-bpy authored proposal only; not natively imported, uploaded or validated inside Roblox.",
            "No leaf canopy is included in v01; components are trunk, root flare and primary boughs as directed.",
            "FBX/GLB carry base geometry, UVs and base-color textures; Blender bump/height shading detail is authored for the master .blend.",
            "Procedural bark textures are tiling maps; unique baked wear and a second UV set remain future work.",
            "Collision proxies are simplified geometric shells for future review, not live Roblox collision.",
        ],
    }
    meta_path = OUT / "WorldTree_Master_v01_metadata.json"
    meta_path.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("WORLD TREE MASTER v01 COMPLETE")
    print(json.dumps({"lod0_tris": stats0["triangles"], "lod0_bounds": stats0["bounds_m"]["size"],
                      "lod1_tris": stats1["triangles"], "collision_tris": statsc["triangles"],
                      "height_m": stats0["bounds_m"]["size"][2]}, indent=2))
    return meta


if __name__ == "__main__":
    main()

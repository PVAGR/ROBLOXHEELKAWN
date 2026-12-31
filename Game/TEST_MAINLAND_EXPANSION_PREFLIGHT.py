"""Offline preflight for the baked central mainland; does not alter game files.

Run with Python 3.14 or later: python -I -B Game/TEST_MAINLAND_EXPANSION_PREFLIGHT.py
This measures the stored height chart, before runtime terrain and settlement edits.
The rescaled raster is an offline capacity model, not generated Roblox terrain.
"""

import base64
import collections
import hashlib
import json
import math
import re
import struct
import unittest
from compression import zstd
from pathlib import Path


GAME = Path(__file__).resolve().parent
SOURCE = GAME / "Complete_Embedded_Source" / "ServerStorage" / "HeelKawn"
CHART = GAME / "WideTerrain"
CELL_STUDS = 4
SEA_CELL_HEIGHT = 10 * 256  # Chart heights are in four-stud voxels.


def connected_component(land, width, height, start_x, start_z):
    """Count four-neighbour-connected dry cells without altering the input."""
    remaining = bytearray(land)
    start = start_x * height + start_z
    if not remaining[start]:
        raise ValueError("The chosen start is not dry in the baked chart")
    remaining[start] = 0
    queue = collections.deque([start])
    count = 0
    min_x = min_z = math.inf
    max_x = max_z = -math.inf
    while queue:
        index = queue.popleft()
        x, z = divmod(index, height)
        count += 1
        min_x = min(min_x, x)
        max_x = max(max_x, x)
        min_z = min(min_z, z)
        max_z = max(max_z, z)
        for candidate in (
            index - height if x > 0 else -1,
            index + height if x + 1 < width else -1,
            index - 1 if z > 0 else -1,
            index + 1 if z + 1 < height else -1,
        ):
            if candidate >= 0 and remaining[candidate]:
                remaining[candidate] = 0
                queue.append(candidate)
    return count, (min_x, max_x, min_z, max_z)


def read_core_chart():
    config = (SOURCE / "Config.luau").read_text(encoding="utf-8")
    match = re.search(r"^Config\.WORLD_SIZE\s*=\s*(\d+)", config, re.MULTILINE)
    if not match:
        raise ValueError("Cannot determine current core half-extent")
    half = int(match.group(1))
    if half % CELL_STUDS:
        raise ValueError("Core half-extent is not voxel-aligned")
    side = 2 * half // CELL_STUDS
    ground = bytearray(side * side)
    covered = bytearray(side * side)
    index = json.loads((CHART / "index.json").read_text(encoding="utf-8"))
    records = 0
    for name, raw_size, encoded_size, digest in index["pages"]:
        encoded = (CHART / (name + ".txt")).read_bytes()
        if len(encoded) != encoded_size or hashlib.sha256(encoded).hexdigest() != digest:
            raise ValueError("Terrain chart integrity mismatch: " + name)
        page = zstd.decompress(base64.b64decode(encoded, validate=True))
        if len(page) != raw_size:
            raise ValueError("Terrain page size mismatch: " + name)
        offset = 0
        while offset < len(page):
            x, z, width, depth, _low, _high = struct.unpack_from("<hhBBhh", page, offset)
            offset += 10
            end = offset + width * depth * 3
            if end > len(page):
                raise ValueError("Truncated chart tile: " + name)
            if x >= -half and x + width * CELL_STUDS <= half and z >= -half and z + depth * CELL_STUDS <= half:
                x0 = (x + half) // CELL_STUDS
                z0 = (z + half) // CELL_STUDS
                for a in range(width):
                    row = (x0 + a) * side + z0
                    for b in range(depth):
                        cell = row + b
                        if covered[cell]:
                            raise ValueError("Overlapping central chart tiles")
                        covered[cell] = 1
                        height = struct.unpack_from("<h", page, offset + (a * depth + b) * 3)[0]
                        ground[cell] = height > SEA_CELL_HEIGHT
                records += 1
            offset = end
        if offset != len(page):
            raise ValueError("Malformed chart page: " + name)
    if sum(covered) != side * side:
        raise ValueError("Central terrain chart has missing cells")
    return half, side, ground, records


def projected_ground(ground, side, factor):
    """Nearest-neighbour area model; never used as game terrain."""
    new_side = round(side * factor)
    lookup = [min(side - 1, int(i / factor)) for i in range(new_side)]
    projected = bytearray(new_side * new_side)
    for x, source_x in enumerate(lookup):
        source_row = source_x * side
        output_row = x * new_side
        for z, source_z in enumerate(lookup):
            projected[output_row + z] = ground[source_row + source_z]
    return new_side, projected


class MainlandPreflight(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.half, cls.side, cls.ground, cls.records = read_core_chart()
        cls.base, cls.bounds = connected_component(cls.ground, cls.side, cls.side, cls.side // 2, cls.side // 2)
        cls.projected_side, projected = projected_ground(cls.ground, cls.side, math.sqrt(3))
        cls.expanded, cls.projected_bounds = connected_component(
            projected, cls.projected_side, cls.projected_side, cls.projected_side // 2, cls.projected_side // 2
        )

    def test_baked_connected_mainland_baseline(self):
        self.assertEqual(self.half, 2400)
        self.assertEqual(self.records, 625)
        self.assertGreater(self.base, 700000)
        area = self.base * CELL_STUDS**2
        bounds = tuple(value * CELL_STUDS - self.half for value in self.bounds)
        print(f"\nBaked connected dry mainland: {area:,} square studs; cell bounds {bounds}")
        print("Excludes subsequent runtime terrain and settlement modifications.")

    def test_threefold_land_area_model(self):
        ratio = self.expanded / self.base
        self.assertLess(abs(ratio - 3.0), 0.02)
        print(f"Threefold raster model: {self.expanded * CELL_STUDS**2:,} square studs, {ratio:.4f}x baseline")
        print("This is a measurement model, not a generated or tested Roblox world.")

    def test_baseline_community_spacing(self):
        council = (SOURCE / "RiverCouncil.luau").read_text(encoding="utf-8")
        world = (GAME / "Complete_Embedded_Source" / "ServerScriptService" / "HeelKawnWorld.luau").read_text(encoding="utf-8")
        founding = re.search(r"stockpilePart\.Position\s*=\s*findFlatGround\((-?\d+)\s*\*\s*siteScale\s*,\s*(-?\d+)\s*\*\s*siteScale\)", world)
        ember = re.search(r'\{"Emberfell"\s*,\s*(-?\d+)\s*,\s*(-?\d+)', council)
        lapis = re.search(r'\{"Lapis Ford"\s*,\s*(-?\d+)\s*,\s*(-?\d+)', council)
        self.assertTrue(founding and ember and lapis, "Review changed community site definitions")
        sites = [tuple(map(int, m.groups())) for m in (founding, ember, lapis)]
        distances = [math.dist(sites[a], sites[b]) for a, b in ((0, 1), (0, 2), (1, 2))]
        print("Baseline direct community distances (studs): Fork–Emberfell %.0f, Fork–Lapis Ford %.0f, Emberfell–Lapis Ford %.0f" % tuple(distances))
        print("These are straight-line source coordinates, not physical road lengths or travel times.")

    def test_current_southern_streamer_overlaps_projection(self):
        source = (SOURCE / "GreatRange.luau").read_text(encoding="utf-8")
        match = re.search(r"local\s+homeN\s*,\s*homeS\s*=\s*(-?\d+)\s*,\s*(-?\d+)", source)
        self.assertIsNotNone(match, "Review the changed outer-belt boundaries")
        southern_start = int(match.group(2))
        projected_half = self.projected_side * CELL_STUDS / 2
        self.assertLess(southern_start, projected_half)
        print(f"Southern streamer begins at Z={southern_start}; projected chart reaches about Z={projected_half:.0f}.")
        print("The overlap must be resolved before the expanded profile is enabled.")


if __name__ == "__main__":
    unittest.main(verbosity=2)

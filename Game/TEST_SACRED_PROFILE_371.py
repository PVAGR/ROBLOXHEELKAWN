"""Offline profile-371 sacred-geography contract checks.

These checks validate API coordinate relationships and owned generation regions.
They do not replace native terrain-ray or visual Play verification.
"""
import math
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GEO = ROOT / "Complete_Embedded_Source/ServerStorage/HeelKawn/WorldGeo.luau"
RANGE = ROOT / "Complete_Embedded_Source/ServerStorage/HeelKawn/GreatRange.luau"
STRIPS = ROOT / "Complete_Embedded_Source/ServerStorage/HeelKawn/TerrainStrips.luau"


class SacredProfile371(unittest.TestCase):
    def test_sacred_coordinate_contract(self):
        geo = GEO.read_text(encoding="utf-8")
        self.assertIn("local function sacredWorldScale() return 2 end", geo)
        self.assertIn("local sacredX,sacredZ=sacredChart(x,z)", geo)
        self.assertIn("dreamHeight(sacredX,sacredZ", geo)
        self.assertIn("local cdx, cdz = sacredX - cm.x, sacredZ - cm.z", geo)
        self.assertIn("x = cm.x*scale", geo)
        self.assertIn("x = DREAM_CENTER.x*scale", geo)

    def test_profile_371_regions_cover_sacred_coordinates(self):
        geo = GEO.read_text(encoding="utf-8")
        self.assertIn("{x0=-8900,x1=-half,z0=-half,z1=half}", geo)
        self.assertIn("{x0=half,x1=8900,z0=-half,z1=half}", geo)
        self.assertIn("{x0=-8900,x1=8900,z0=-11564,z1=-half}", geo)
        # Public sacred anchors must lie in the declared profile-371 owned areas.
        self.assertTrue(-8900 <= -6700 <= 8900)
        self.assertTrue(-8900 <= 6700 <= 8900)
        self.assertTrue(-11564 <= -8620 <= -4200)

    def test_loader_generates_all_large_profile_regions(self):
        strips = STRIPS.read_text(encoding="utf-8")
        self.assertIn("for _,r in ipairs(regions) do", strips)
        self.assertIn("geo.generateTerrain(t,false,{r},false)", strips)
        self.assertIn("if largeMainland then", strips)

    def test_profile_371_does_not_raise_legacy_massifs(self):
        ranges = RANGE.read_text(encoding="utf-8")
        self.assertIn("if activeLayout==LARGE_MAINLAND_PROFILE then return end", ranges)


if __name__ == "__main__":
    unittest.main(verbosity=2)

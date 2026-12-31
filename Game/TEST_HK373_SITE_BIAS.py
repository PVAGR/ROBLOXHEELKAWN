"""Offline contracts for HK373 temperate/green World Tree site preference."""
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent
HOST = (ROOT / "Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau").read_text(encoding="utf-8")


class WorldTreeSiteBias(unittest.TestCase):
    def setUp(self):
        self.site = HOST[HOST.index("local treeSiteRay=RaycastParams.new()"):HOST.index("\n     local p=groundPos(site[1],site[2])")]

    def test_ranks_existing_52_candidates_by_living_grass_climate(self):
        self.assertIn("{0,0},{0,-280},{0,280},{-280,0},{280,0},{-280,-280},{280,-280},{-280,280},{280,280},{0,-520},{-520,-240},{520,-240}", HOST)
        self.assertIn("for _,r in ipairs({560,840,1120,1400,1680}) do", HOST)
        self.assertIn("if WorldGeo.isFreshWorld() then", self.site)
        self.assertIn("WorldGeo.climateAt(x,z)", self.site)
        self.assertIn("hit.Material==Enum.Material.Grass or hit.Material==Enum.Material.LeafyGrass", self.site)
        self.assertIn("table.sort(search,function(a,b)", self.site)
        self.assertIn("if a.score==b.score then return a.order<b.order end", self.site)
        self.assertIn('climate=="temperate" and 300', self.site)
        self.assertIn('climate=="winter" and -500', self.site)

    def test_existing_saves_keep_legacy_order_and_refusal_behavior(self):
        self.assertIn("else\n     for _,site in ipairs(candidates) do search[#search+1]={site[1],site[2]} end\n    end", self.site)
        self.assertIn("return scenic,nil,nil,nil,true", HOST)
        self.assertIn('assert(center,"No safe World Tree site; existing world preserved")', HOST)
        self.assertTrue(self.site.index("if WorldGeo.isFreshWorld() then") < self.site.index("else\n     for _,site in ipairs(candidates)"))

    def test_site_bias_is_presentation_selection_only(self):
        self.assertNotIn("WriteVoxels", self.site)
        self.assertNotIn("FillBlock", self.site)
        self.assertNotIn("generateTerrain", self.site)
        self.assertNotIn("WorldSave", self.site)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeSiteClimate",climate)', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeSiteGreenSamples",green)', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeSiteSampleCount",total)', HOST)


if __name__ == "__main__":
    unittest.main(verbosity=2)

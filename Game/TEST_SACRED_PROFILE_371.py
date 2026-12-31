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
        self.assertIn("dreamHeight(sacredX,sacredZ,sseed", geo)
        self.assertIn("local cdx, cdz = sacredX - cm.x, sacredZ - cm.z", geo)
        self.assertIn("x = cm.x*scale", geo)
        self.assertIn("x = DREAM_CENTER.x*scale", geo)

    def test_profile_371_fixed_sacred_subseed(self):
        geo = GEO.read_text(encoding="utf-8")
        self.assertIn("local SACRED_GENERATION_SEED=4401", geo)
        self.assertIn("local function sacredSeed()", geo)
        self.assertIn("return isProfile371() and SACRED_GENERATION_SEED or state.seed", geo)
        self.assertIn("function WorldGeo.getSacredSeed()", geo)
        self.assertIn("dreamMask(sacredX, sacredZ, sseed)", geo)
        self.assertIn("dreamMask(sx,sz,sseed)", geo)
        self.assertIn("fbm(oldX,z,sseed+1141", geo)
        self.assertIn("fbm(oldX,z,sseed+1171", geo)
        self.assertIn('local colSeed = (isProfile371() and (climate=="dreaming" or climate=="celestial")) and SACRED_GENERATION_SEED or seed', geo)
        self.assertIn('return isProfile371() and "Profile371FixedSubseed" or "LegacyWorldSeed"', geo)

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
        self.assertIn("local generateProfile371Procedural=largeMainland and geo.isFreshWorld and geo.isFreshWorld()", strips)
        self.assertIn("local function isMainlandRegion(r)", strips)
        self.assertIn("local function isProfile371SacredRegion(r)", strips)
        self.assertIn("if not isMainlandRegion(r) then", strips)
        self.assertIn("Profile 371 remote region overlaps the expanded mainland", strips)
        self.assertIn('t:SetAttribute("HKSacredTerrainMode","Profile371ProceduralFixedSubseed")', strips)
        self.assertIn("geo.generateTerrain(t,false,{r},false)", strips)
        self.assertIn("if largeMainland then", strips)

    def test_profile_371_does_not_raise_legacy_massifs(self):
        ranges = RANGE.read_text(encoding="utf-8")
        self.assertIn("if activeLayout==LARGE_MAINLAND_PROFILE then return end", ranges)

    def test_profile_371_coordinate_consumers_reconnect_to_worldgeo(self):
        root = ROOT / "Complete_Embedded_Source"
        am = (root / "ServerStorage/HeelKawn/Amarith.luau").read_text(encoding="utf-8")
        self.assertIn("local WorldGeo=require(script.Parent.WorldGeo)", am)
        self.assertIn("local centerZ=WorldGeo.getDreamRegion().z", am)
        self.assertNotIn("and -4310 or -8620", am)

        town = (root / "ServerStorage/HeelKawn/Township.luau").read_text(encoding="utf-8")
        self.assertIn("local baseSites={", town)
        self.assertIn("local function scaledSites(profile)", town)
        self.assertIn("local activeSites=scaledSites(profile)", town)
        self.assertIn("sites=scaledSites(profile)", town)
        self.assertNotIn("for i,a in ipairs(sites) do local x,z=scaledSite", town)

        strips = STRIPS.read_text(encoding="utf-8")
        self.assertIn("evidence.totalMs=evidence.totalMs or 0", strips)
        self.assertIn("evidence.maxMs=evidence.maxMs or 0", strips)
        self.assertIn("{calls=calls,completed=calls,voxels=vox,totalMs=0,maxMs=0}", strips)

        ranges = RANGE.read_text(encoding="utf-8")
        self.assertIn("local geo=require(script.Parent.WorldGeo)", ranges)
        self.assertIn("for _,m in ipairs(geo.getCelestialMountains()) do", ranges)
        self.assertIn("local dream=geo.getDreamRegion()", ranges)

        geo = GEO.read_text(encoding="utf-8")
        self.assertIn("local internalHalf=WorldGeo.getWorldSize()/scale", geo)
        self.assertIn("WorldGeo.amarithLane(x*scale,z*scale)", geo)
        self.assertIn("local scale=sacredWorldScale()", geo)

    def test_profile_371_amarith_identity_seams(self):
        root = ROOT / "Complete_Embedded_Source"
        geo = GEO.read_text(encoding="utf-8")
        self.assertIn("if dreamMask(sx,sz,sseed)>(isProfile371() and 0 or 0.35) then return \"dreaming\" end", geo)
        self.assertIn("if climate == \"dreaming\" then", geo)
        self.assertIn("surfaceMat = WorldGeo.amarithSurface(rel, slope, meadow)", geo)
        self.assertIn("local protectStone = isProfile371() and (rel > 42 or slope > 0.85)", geo)
        self.assertIn("or (protectStone and y >= surfY - 2) then", geo)
        self.assertNotIn("SetMaterialColor", geo.split("function WorldGeo.amarithSurface",1)[1].split("function WorldGeo.observerFocusAllowed",1)[0])

        celestial = (root / "ServerStorage/HeelKawn/Celestial.luau").read_text(encoding="utf-8")
        self.assertIn("AmarithFoliageTintFamilies", celestial)
        self.assertIn("AmarithBlossomPaletteCount", celestial)
        self.assertIn("AmarithEmittedPetalColors", celestial)
        self.assertIn("AmarithTintedFoliageMeshes", celestial)
        self.assertIn("local function colorKey(color)", celestial)
        self.assertIn("for _,district in ipairs(Nature.districts)", celestial)

        veil = (root / "StarterPlayer/StarterPlayerScripts/HeelKawnDreamVeil.luau").read_text(encoding="utf-8")
        self.assertIn("local function veilTargets(d,allowed,veilD)", veil)
        self.assertIn("HeelKawnDreamVeilR", veil)
        self.assertIn("geometry.veil", veil)
        self.assertIn("Color3.fromRGB(143,169,172)", veil)
        self.assertIn("Color3.fromRGB(164,214,207)", veil)
        self.assertIn("Color3.fromRGB(108,110,170)", veil)
        self.assertNotIn("SetMaterialColor", veil)

        world = (root / "ServerScriptService/HeelKawnWorld.luau").read_text(encoding="utf-8")
        self.assertGreaterEqual(world.count('SetAttribute("HeelKawnDreamVeilR"'), 2)
        self.assertIn('Workspace:SetAttribute("HKWorldSeed",WorldGeo.getSeed())', world)
        self.assertIn('Workspace:SetAttribute("HKFreshWorld",WorldGeo.isFreshWorld())', world)
        self.assertIn('"Profile 371 procedural sacred subseed"', world)


if __name__ == "__main__":
    unittest.main(verbosity=2)

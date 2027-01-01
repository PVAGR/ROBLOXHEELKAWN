"""Offline presentation/site contracts for HK373 World Tree work."""
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent
HOST = (ROOT / "Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau").read_text(encoding="utf-8")


class WorldTreeComposition(unittest.TestCase):
    def setUp(self):
        self.tree = HOST[HOST.index('PresentationSource","GreatwoodMeshComposition"'):HOST.index('rootGarden:SetAttribute("RootSectionCount"')]

    def test_uses_only_approved_greatwood_mesh_components(self):
        self.assertIn('trunkMesh=trunkGroup and trunkGroup:FindFirstChildWhichIsA("MeshPart",true)', self.tree)
        self.assertIn('branchMesh=branchGroup and branchGroup:FindFirstChildWhichIsA("MeshPart",true)', self.tree)
        self.assertIn('leafMesh=leafGroup and leafGroup:FindFirstChildWhichIsA("MeshPart",true)', self.tree)
        self.assertIn('layerMesh(trunkMesh,"TrunkSection_', self.tree)
        self.assertIn('layerMesh(trunkMesh,"PrimaryBough_', self.tree)
        self.assertIn('layerMesh(leafMesh,"CanopyCluster"', self.tree)
        self.assertIn('layerMesh(trunkMesh,name,rootGarden', self.tree)
        self.assertIn('HKWorldTreeMeshComponent', self.tree)
        self.assertIn('if material then p.Material=material end', self.tree)
        self.assertNotIn('treeTube', self.tree)

    def test_spine_bough_canopy_roots_counts(self):
        self.assertIn('local trunkBaseW=500', self.tree)
        self.assertEqual(self.tree.count('{base='), 3)
        self.assertIn('local TAPER={1,.86,.72,.6}', self.tree)
        self.assertEqual(self.tree.count('{radius='), 8)
        self.assertIn('local count=4', self.tree)
        self.assertIn('"CanopyFiller_"', self.tree)
        self.assertIn('"CrownCap_"', self.tree)
        self.assertIn('anchor.Name="CanopyAnchor_"..index', self.tree)
        self.assertIn('leaf:SetAttribute("HKCanopyAnchor",anchor.Name)', self.tree)
        self.assertIn('for i=1,10 do', self.tree)
        self.assertIn('for b2=1,2 do', self.tree)
        self.assertIn('g.Y+0.60-bottomY', self.tree)
        self.assertIn('trunkBaseW*.33', self.tree)
        self.assertIn('rootGarden.ModelStreamingMode=Enum.ModelStreamingMode.Persistent', self.tree)

    def test_centred_on_range_371_without_displacing_buildings(self):
        self.assertIn('local centred=Workspace:GetAttribute("HKRangeProfile")==371', HOST)
        self.assertIn('table.insert(search,1,{0,0,middle=true})', HOST)
        self.assertIn('Construction.hasComponentsNearXZ(site[1],site[2],baseClear+100)', HOST)
        self.assertIn('HKWorldTreeMovedNodes', HOST)

    def test_preserves_civic_and_ascent_contract(self):
        self.assertIn('local treeTop=center.Y+treeHeight+102.72', HOST)
        self.assertIn('local top=treeTop', HOST)
        self.assertLess(HOST.index('if scenicOnly then'), HOST.index('cylinder(landmark,"TrunkCore"'))
        self.assertIn('local coreDiam=usingNewTree and (28*(scale/28)) or (42*(scale/28))', HOST)
        self.assertIn('local radius,scale,segments,turns=675,84,120,2', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeAscentColliders",ascentColliderCount)', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeLandingGuards",landingGuardCount)', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreeUnsuppressedCivicOverlaps",unsuppressedCivicOverlaps)', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreePrimaryBoughs",anchorCount)', HOST)

    def test_hk379_inner_spiral_and_stations(self):
        self.assertIn('local ascent=group("The Inner Spiral")', HOST)
        self.assertIn('local interiorRadius=220', HOST)
        self.assertIn('beam(ascent,"SpiralTread"', HOST)
        self.assertIn('beam(ascent,"SpiralStringer"', HOST)
        self.assertIn('for j=1,8 do', HOST)
        self.assertIn('StationTree_', HOST)
        self.assertIn('HKWorldTreeStations",stationCount', HOST)
        self.assertIn('HKWorldTreeInteriorTrees",treeCount', HOST)
        self.assertNotIn('GroundApproach', HOST)
        self.assertIn('RootApproach', HOST)

    def test_hk376_new_world_tree_hub(self):
        self.assertIn('rbxassetid://93092631933506', HOST)
        self.assertIn('rbxassetid://80193674086394', HOST)
        self.assertIn('local newTreeSX,newTreeSY,newTreeSZ=2.34,1.68,2.34', HOST)
        self.assertIn('leaf canopy_wing_', HOST)
        self.assertIn('HKWorldTreeMainMesh', HOST)
        self.assertIn('local function ascentRadius(u)', HOST)
        self.assertIn('HeartstonePlaza', HOST)
        self.assertIn('HeartstoneCrystalSpire', HOST)
        self.assertIn('VillagePromenade_', HOST)
        self.assertIn('PoolWater_', HOST)
        self.assertIn('Waterfall_', HOST)
        self.assertIn('ShrineCrest', HOST)
        self.assertIn('VaultLantern_', HOST)
        self.assertIn('MarketAwning_', HOST)
        self.assertIn('CrownPier', HOST)
        self.assertIn('Workspace:SetAttribute("HKWorldTreePresentationRevision",378)', HOST)


if __name__ == "__main__":
    unittest.main(verbosity=2)

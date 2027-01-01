"""Cross-check the actual shipped place against the authored texture sets."""
from pathlib import Path
import json
import unittest
from lxml import etree as ET

GAME = Path(__file__).resolve().parent


class MaterialRelease(unittest.TestCase):
    def test_variants(self):
        data = json.loads((GAME / "material_maps.json").read_text())
        manifest = json.loads((GAME / "MANIFEST_UNIFIED.json").read_text())
        tree = ET.parse(str(GAME / manifest["canonical_place"]), ET.XMLParser(huge_tree=True))
        service = tree.find('Item[@class="MaterialService"]')
        variants = {p.findtext('string[@name="Name"]'): p for p in
                    service.findall('Item[@class="MaterialVariant"]/Properties')}
        folders = {p.name.replace(" ", ""): p for p in
                   (GAME.parent / "Art/Materials/Maps").iterdir() if p.is_dir()}
        self.assertEqual(set(folders), set(data["maps"]))
        self.assertEqual(len(data["maps"]), 9)
        used = set()
        for name, base, token, scale in data["variants"]:
            props = variants[f"HK376_{name}_{base}"]
            self.assertEqual(props.findtext('token[@name="BaseMaterial"]'), str(token))
            self.assertEqual(float(props.findtext('float[@name="StudsPerTile"]')), scale)
            for kind in ("Color", "Metalness", "Normal", "Roughness"):
                self.assertTrue((folders[name] / (kind + ".png")).is_file())
                url = props.findtext(f'Content[@name="{kind}MapContent"]/uri')
                self.assertRegex(url, r"^rbxassetid://[1-9][0-9]*$")
                self.assertEqual(url.split("//")[1], data["maps"][name][kind])
                used.add((name, kind))
        self.assertEqual(len(used), 36)
        self.assertEqual(len([k for k in variants if k.startswith("HK376_")]), 11)

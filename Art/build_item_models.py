#!/usr/bin/env python3
"""Convert Roblox part-model rbxmx files into a game-side Luau ItemModels module.

Reads Art/{Assets_HK047,Props_01,Items_20}/*.rbxmx, groups parts per model,
normalizes each model to its own origin (x/z centered, y base=0) and writes
Game/Complete_Embedded_Source/ServerStorage/HeelKawn/ItemModels.luau.

Only renderable parts are spawned by the module. Items_20 carries custom
mesh parts that Luau cannot recreate as plain Parts; those are flagged
hasMesh=true and skipped by the spawner (use the attached .rbxmx for Studio).
"""
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Game" / "Complete_Embedded_Source" / "ServerStorage" / "HeelKawn" / "ItemModels.luau"

PROPS = {
    "HK_TradeCrate":      ["hk_trade_crate",  "Trade crate",     "prop", 2],
    "HK_OakBarrel":       ["hk_oak_barrel",   "Oak barrel",      "prop", 2],
    "HK_TravelChest":     ["hk_travel_chest",  "Travel chest",    "prop", 3],
    "HK_AmberLantern":    ["hk_amber_lantern", "Amber lantern",   "prop", 5],
}

ITEMS_HK047 = {
    "StoneAxe":      ["hk_stone_axe",     "Stone axe",         "item", 1],
    "HeartwoodStaff":["hk_heartwood_staff","Heartwood staff",  "item", 1],
    "SunMoonLantern":["hk_sunmoon_lantern","Sun/Moon lantern", "item", 3],
    "TaurCoin":      ["hk_taur_coin",     "Taur coin",         "item", 10],
    "WaterGourd":    ["hk_water_gourd",   "Water gourd",       "item", 4],
    "HarvestBasket": ["hk_harvest_basket","Harvest basket",    "item", 3],
    "StonePickaxe":  ["hk_stone_pickaxe", "Stone pickaxe",     "item", 1],
    "Bread":         ["hk_bread",         "Bread",             "item", 4],
    "ClayPot":       ["hk_clay_pot",      "Clay pot",          "item", 4],
    "HerbBundle":    ["hk_herb_bundle",   "Herb bundle",       "item", 4],
    "Campfire":      ["hk_campfire",      "Campfire",          "item", 2],
    "Bedroll":       ["hk_bedroll",       "Bedroll",           "item", 2],
    "WaterBucket":   ["hk_water_bucket",  "Water bucket",      "item", 3],
    "HandCart":      ["hk_hand_cart",     "Hand cart",         "item", 1],
}

ITEMS_20 = {
    "01_waterskin":  ["hk_waterskin",    "Wayfarer Waterskin", "item", 3],
    "02_bedroll":    ["hk_traveler_bedroll","Traveler Bedroll","item", 2],
    "03_seed_satchel":["hk_seed_satchel","Seedkeeper Satchel","item", 3],
    "04_mortar":     ["hk_herbalist_mortar","Herbalist Mortar","item", 2],
    "05_creel":      ["hk_fishing_creel", "Riverfolk Fishing Creel", "item", 3],
    "06_axe":        ["hk_ironwood_hatchet","Ironwood Hatchet","item", 1],
    "07_pickaxe":    ["hk_miner_pick",    "Miner Pick",         "item", 1],
    "08_loom":       ["hk_weaver_frame",  "Weaver Frame",       "item", 1],
    "09_potter_wheel":["hk_potter_wheel", "Potter Wheel",       "item", 1],
    "10_forge":      ["hk_hearthsmith_forge","Hearthsmith Forge","item", 1],
    "11_balance":    ["hk_merchant_balance","Merchant Balance", "item", 1],
    "12_treaty":     ["hk_accord_scroll", "Accord Scroll",      "item", 2],
    "13_compass":    ["hk_frontier_compass","Frontier Compass", "item", 1],
    "14_journal":    ["hk_chronicle_journal","Living Chronicle Journal","item", 1],
    "15_signet":     ["hk_council_signet","Council Signet",     "item", 1],
    "16_solar":      ["hk_suryael_sunshard","Suryael Sunshard", "item", 1],
    "17_lunar":      ["hk_chandrael_moon_vessel","Chandrael Moon Vessel","item", 1],
    "18_feather":    ["hk_amarith_witness_feather","Amarith Witness Feather","item", 1],
    "19_wayfinder":  ["hk_veil_wayfinder","Veil Wayfinder",     "item", 1],
    "20_prism":      ["hk_echo_memory_prism","Echo Memory Prism","item", 1],
}

RESIDENTS = ["Forager","Builder","SanctuaryKeeper","Farmer","Fisher","Healer","Trader"]


def parse_rbxmx(path):
    tree = ET.parse(path)
    root = tree.getroot()
    models = {}
    for model_el in root.findall(".//Item[@class='Model']"):
        name_el = model_el.find("./Properties/string[@name='Name']")
        model_name = name_el.text.strip() if name_el is not None else "?"
        parts = []
        lights = []
        special = 0
        for part_el in model_el.findall("./Item[@class='Part']"):
            props = part_el.find("./Properties")
            pname = props.find("./string[@name='Name']").text
            anchored = props.find("./bool[@name='Anchored']").text == "true"
            can_collide = props.find("./bool[@name='CanCollide']").text == "true"
            size = props.find("./Vector3[@name='size']")
            sz = [float(size.find("./X").text), float(size.find("./Y").text), float(size.find("./Z").text)]
            cf = props.find("./CoordinateFrame")
            p_pos = [float(cf.find("./X").text), float(cf.find("./Y").text), float(cf.find("./Z").text)]
            R = {}
            for i in range(3):
                for j in range(3):
                    el = cf.find(f"./R{i}{j}")
                    R[(i, j)] = float(el.text) if el is not None else None
            col_el = props.find("./Color3uint8")
            col = int(col_el.text) if col_el is not None else 0xFFFFFFFF
            mat_el = props.find("./token[@name='Material']")
            shape_el = props.find("./token[@name='shape']")
            mat = int(mat_el.text) if mat_el is not None else 272
            shape = int(shape_el.text) if shape_el is not None else 1
            r, g, b = (col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF
            axes = [[R[(0, j)], R[(1, j)], R[(2, j)]] for j in range(3)]
            has_mesh = part_el.find("./Item[@class='SpecialMesh']") is not None
            if has_mesh:
                special += 1
            for light_el in part_el.findall("./Item[@class='PointLight']"):
                props = light_el.find("./Properties")
                lname = props.find("./string[@name='Name']").text
                brightness = float(props.find("./float[@name='Brightness']").text)
                rng = float(props.find("./float[@name='Range']").text)
                c3 = props.find("./Color3")
                cr = float(c3.find("./R").text)
                cg = float(c3.find("./G").text)
                cb = float(c3.find("./B").text)
                shadows = props.find("./bool[@name='Shadows']")
                lights.append({"name": lname, "brightness": brightness, "range": rng,
                               "r": cr, "g": cg, "b": cb,
                               "shadows": (shadows.text == "true" if shadows is not None else False),
                               "pos": list(p_pos)})
            parts.append({
                "name": pname, "size": sz, "pos": p_pos, "axes": axes,
                "r": r, "g": g, "b": b, "mat": mat, "shape": shape,
                "anchored": anchored, "canCollide": can_collide, "hasMesh": has_mesh,
            })
        models[model_name] = {"parts": parts, "lights": lights, "special": special}
    return models


def normalize(model):
    parts = model["parts"]
    if not parts:
        return model
    minX = min(p["pos"][0] - p["size"][0] / 2 for p in parts)
    maxX = max(p["pos"][0] + p["size"][0] / 2 for p in parts)
    minZ = min(p["pos"][2] - p["size"][2] / 2 for p in parts)
    maxZ = max(p["pos"][2] + p["size"][2] / 2 for p in parts)
    minY = min(p["pos"][1] - p["size"][1] / 2 for p in parts)
    cx = (minX + maxX) / 2
    cz = (minZ + maxZ) / 2
    for p in parts:
        p["pos"] = [p["pos"][0] - cx, p["pos"][1] - minY, p["pos"][2] - cz]
    for l in model["lights"]:
        if l.get("pos"):
            l["pos"] = [l["pos"][0] - cx, l["pos"][1] - minY, l["pos"][2] - cz]
    model["bbox"] = [
        maxX - minX,
        max(p["pos"][1] + p["size"][1] / 2 for p in parts),
        maxZ - minZ,
    ]
    return model


def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def fmt_num(x, ndigits=6):
    return f"{x:.{ndigits}f}"


def main():
    assets = {}

    for src, idmap in [("Art/Props_01/HeelKawn_Props_01.rbxmx", PROPS),
                       ("Art/Assets_HK047/HeelKawn_Assets.rbxmx",
                        {**ITEMS_HK047, **{r: [None, None, "resident", None] for r in RESIDENTS}}),
                       ("Art/Items_20/HeelKawn_Items_20.rbxmx", ITEMS_20)]:
        parsed = parse_rbxmx(ROOT / src)
        for model_name, model in parsed.items():
            match_key = None
            for k in idmap:
                # Items_20 models are stored as "01_waterskin Wayfarer Waterskin"
                if model_name == k or model_name.startswith(k + " ") or model_name.startswith(k + "_"):
                    match_key = k
                    break
            if match_key is None:
                continue
            norm = normalize(model)
            entry = idmap[match_key]
            assets[match_key] = {
                "id": entry[0], "name": entry[1], "kind": entry[2], "limit": entry[3],
                "parts": norm["parts"], "lights": norm["lights"],
                "special": norm["special"], "bbox": norm["bbox"],
            }

    item_entries = {n: e for n, e in assets.items() if e["kind"] in ("item", "prop")}

    lines = []
    A = lines.append
    A("-- ItemModels: in-game models for HeelKawn art assets.")
    A("-- Generated by Art/build_item_models.py. Do not hand-edit the tables.")
    A("-- Models are authored at their own origin (x/z centered, y base=0).")
    A("-- Plain parts render via the spawner; Items_20 special-mesh parts are skipped.")
    A("")
    A("local ItemModels = {}")
    A("")
    A("ItemModels.metadata = {")
    for model_name, e in sorted(item_entries.items()):
        A(f"  {lua_str(e['id'])} = {{name = {lua_str(e['name'])}, kind = {lua_str(e['kind'])}, limit = {e['limit']}, model = {lua_str(model_name)}}},")
    A("}")
    A("")
    A("ItemModels.models = {")
    for model_name, e in sorted(assets.items()):
        A(f"  [{lua_str(model_name)}] = {{")
        if e["id"]:
            A(f"    id = {lua_str(e['id'])},")
        else:
            A("    id = nil,")
        A(f"    kind = {lua_str(e['kind'])}, parts = {{")
        for p in e["parts"]:
            ax = p["axes"]
            A(f"      {{name={lua_str(p['name'])},size={{{fmt_num(p['size'][0])},{fmt_num(p['size'][1])},{fmt_num(p['size'][2])}}},pos={{{fmt_num(p['pos'][0])},{fmt_num(p['pos'][1])},{fmt_num(p['pos'][2])}}},axes={{{fmt_num(ax[0][0])},{fmt_num(ax[0][1])},{fmt_num(ax[0][2])},{fmt_num(ax[1][0])},{fmt_num(ax[1][1])},{fmt_num(ax[1][2])},{fmt_num(ax[2][0])},{fmt_num(ax[2][1])},{fmt_num(ax[2][2])}}},r={p['r']},g={p['g']},b={p['b']},mat={p['mat']},shape={p['shape']},canCollide={'true' if p['canCollide'] else 'false'},hasMesh={'true' if p['hasMesh'] else 'false'}}},")
        A("    },")
        if e["lights"]:
            A("    lights = {")
            for l in e["lights"]:
                pos = f",pos={{{fmt_num(l['pos'][0])},{fmt_num(l['pos'][1])},{fmt_num(l['pos'][2])}}}" if l.get("pos") else ""
                A(f"      {{name={lua_str(l['name'])},brightness={fmt_num(l['brightness'],4)},range={fmt_num(l['range'],4)},r={fmt_num(l['r'],4)},g={fmt_num(l['g'],4)},b={fmt_num(l['b'],4)},shadows={'true' if l['shadows'] else 'false'}{pos}}},")
            A("    },")
        A(f"    special = {e['special']},")
        A(f"    bbox = {{{fmt_num(e['bbox'][0])},{fmt_num(e['bbox'][1])},{fmt_num(e['bbox'][2])}}},")
        A("  },")
    A("}")
    A("")
    A("local MaterialByToken = {")
    A("  [272]=Enum.Material.SmoothPlastic,")
    A("  [512]=Enum.Material.Wood,")
    A("  [800]=Enum.Material.Slate,")
    A("  [1088]=Enum.Material.Metal,")
    A("  [1312]=Enum.Material.Fabric,")
    A("  [288]=Enum.Material.Neon,")
    A("  [784]=Enum.Material.Marble,")
    A("  [1280]=Enum.Material.Grass,")
    A("}")
    A("")
    A("local ShapeByToken = {[0]=Enum.PartType.Ball,[1]=Enum.PartType.Block,[2]=Enum.PartType.Cylinder}")
    A("")
    A("local function spawnModel(modelName, parent, cframe)")
    A("  local data = ItemModels.models[modelName]")
    A("  if not data then")
    A("    warn('ItemModels: unknown model ' .. tostring(modelName))")
    A("    return nil")
    A("  end")
    A("  local model = Instance.new('Model')")
    A("  model.Name = modelName")
    A("  for _, p in ipairs(data.parts) do")
    A("    if p.hasMesh then")
    A("      -- Custom-mesh parts (Items_20 silhouettes) cannot be reconstructed as parts.")
    A("      -- Skip rather than render a wrong block; use the attached .rbxmx for Studio.")
    A("      continue")
    A("    end")
    A("    local part = Instance.new('Part')")
    A("    part.Name = p.name")
    A("    part.Anchored = true")
    A("    part.CanCollide = p.canCollide")
    A("    part.Shape = ShapeByToken[p.shape] or Enum.PartType.Block")
    A("    part.Size = Vector3.new(p.size[1], p.size[2], p.size[3])")
    A("    part.Color = Color3.fromRGB(p.r, p.g, p.b)")
    A("    part.Material = MaterialByToken[p.mat] or Enum.Material.SmoothPlastic")
    A("    part.Parent = model")
    A("    local x = Vector3.new(p.axes[1], p.axes[2], p.axes[3])")
    A("    local y = Vector3.new(p.axes[4], p.axes[5], p.axes[6])")
    A("    local z = Vector3.new(p.axes[7], p.axes[8], p.axes[9])")
    A("    part.CFrame = CFrame.fromMatrix(Vector3.new(p.pos[1], p.pos[2], p.pos[3]), x, y, z)")
    A("  end")
    A("  for _, light in ipairs(data.lights or {}) do")
    A("    local pl = Instance.new('PointLight')")
    A("    pl.Name = light.name")
    A("    pl.Brightness = light.brightness")
    A("    pl.Range = light.range")
    A("    pl.Color = Color3.fromRGB(math.floor(light.r * 255), math.floor(light.g * 255), math.floor(light.b * 255))")
    A("    pl.Shadows = light.shadows")
    A("    if light.pos then")
    A("      pl.Position = Vector3.new(light.pos[1], light.pos[2], light.pos[3])")
    A("    end")
    A("    pl.Parent = model")
    A("  end")
    A("  model.Parent = parent")
    A("  if cframe then")
    A("    model:PivotTo(cframe)")
    A("  end")
    A("  return model")
    A("end")
    A("")
    A("ItemModels.spawn = function(id, parent, cframe)")
    A("  local entry = ItemModels.metadata[id]")
    A("  if not entry then return spawnModel(id, parent, cframe) end")
    A("  return spawnModel(entry.model, parent, cframe)")
    A("end")
    A("")
    A("ItemModels.get = function(id)")
    A("  return ItemModels.metadata[id]")
    A("end")
    A("")
    A("ItemModels.spawnResident = function(modelName, parent, cframe)")
    A("  return spawnModel(modelName, parent, cframe)")
    A("end")
    A("")
    A("ItemModels.itemIds = function()")
    A("  local result = {}")
    A("  for id in pairs(ItemModels.metadata) do result[#result + 1] = id end")
    A("  table.sort(result)")
    A("  return result")
    A("end")
    A("")
    A("ItemModels.itemCount = function()")
    A("  local n = 0")
    A("  for _ in pairs(ItemModels.metadata) do n = n + 1 end")
    A("  return n")
    A("end")
    A("")
    A("return ItemModels")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8")

    print(f"wrote {OUT}")
    print(f"  models parsed: {len(assets)} (items+props {len(item_entries)}, residents {sum(1 for e in assets.values() if e['kind']=='resident')})")
    total_parts = sum(len(e["parts"]) for e in assets.values())
    special_parts = sum(e["special"] for e in assets.values())
    print(f"  total parts: {total_parts}, special-mesh (skipped at spawn): {special_parts}")


if __name__ == "__main__":
    main()

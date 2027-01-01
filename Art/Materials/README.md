# HeelKawn materials · Collection 01

![Nine materials rendered in Cycles](Collection.png)

## Use in Blender

Download this folder and add it under **Edit → Preferences → File Paths → Asset Libraries**. In the Asset Browser, select **HeelKawn → Materials** and drag a material onto a UV-unwrapped object. For a single-file download, [HeelKawn.blend](HeelKawn.blend) contains all textures and previews. Use **File → Append → HeelKawn.blend → Material**. The file contains material data only, so opening it directly shows an empty scene.

Adjust the Mapping node scale for repeats. Start with one tile per metre for wood and masonry, two for metals and four for cloth. Grain follows the V axis. Previews use two repeats around the sphere. All materials use Principled BSDF.

| Material | Suggested use |
| --- | --- |
| Honey Ash | Hewn posts, hand tools and furniture |
| Greatwood Bark | Trunks and rough timber |
| Lichen Granite | Damp foundations and boulders |
| Tide Slate | Coastal paving and roofs |
| Kiln Brick | Hearths and walls |
| Forged Iron | Hinges and straps |
| Verdigris Copper | Weathered fittings |
| Flax Canvas | Sacks and awnings |
| Woad Linen | Dyed clothing and banners |

## Standalone textures

Each [Maps](Maps) folder contains four tileable 1024 × 1024 PNGs. Color is sRGB. Roughness, Metalness and tangent-space Normal (+Y) are non-color data. Use matching maps together. No geometry, collision, animation or gameplay changes. Blender verification only. In-game scale, lighting and performance remain untested.

## Rebuild

From this directory, run the following with Python, NumPy, Pillow, Blender 5.3.1 and Segoe UI for the optional contact sheet. The first two commands replace generated assets. On Windows Store installations use blender-launcher.exe for blender.

    python maps.py
    blender -b --factory-startup --python-exit-code 1 -P library.py
    blender -b --factory-startup --python-exit-code 1 -P verify.py
    python sheet.py

The verifier opens a copy without the Maps folder, checks thumbnails and shader inputs, and compares all packed bytes with the standalone PNGs.

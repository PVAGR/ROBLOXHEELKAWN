# HeelKawn reusable props - Batch 01 (prototype) - REVIEW ONLY

**Status: PROTOTYPE — NOT approved, NOT wired into gameplay.** Pending Richard Torres review and explicit creator approval. Record approval in Art/REVIEW.md only after Richard inspects these files. Do not use the combined display GLB for import; individual GLBs are the review unit.

Four standalone game asset meshes: trade crate, oak barrel, travel chest, amber lantern. Warm timber, dark iron, bronze and teal. No World Tree geometry.

## Review in Blender
Import HK_Props_01_Display.glb using File > Import > glTF 2.0. Press Home, switch to Material Preview. Individual GLBs are included for editing and export. Each mesh is separately editable. Chest lid is separate but not rigged; lantern glass is opaque emissive, not a physical light. Models are untextured material-color prototypes.

## Integration for xKCode
Use a disposable Blender scene. Import the four individual GLBs, save a .blend master after creator approval, then export FBX as needed for Roblox Studio. Calibrate scale against the current resident/avatar and preserve the asset pivot. Join meshes by material or bake textures if required by the Roblox import workflow; verify appearance in Studio. Use simple collision proxies for crates, chests and barrels; hung lanterns should not obstruct movement. Connect existing inventory/storage/commerce/lighting logic only after review. Do not create duplicate gameplay systems or grant resources. Do not replace existing assets or change the permanent game until Richard approves the prototypes. Store approved masters and exports in the existing Art library.

## Verification
Individual GLBs exported and reimported programmatically with matching triangle counts. No native Blender or Roblox Studio test was performed. No actual game files changed. The generated concept image in chat is a separate artistic target, not a render of these meshes.

## Source
Copied from the Props Batch 01 attachments (2027-01-02). Roblox part-model rebuilds live alongside in Art/Props_01/ (HeelKawn_Props_01.rbxmx, build_props.py). GLB pivots and dimensions: see asset_manifest.json; scale must be calibrated against the current avatar.

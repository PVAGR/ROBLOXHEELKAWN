-- Optional, read-only Studio Command Bar helper for a reported asset type warning.
local hits=0
local fields={Animation={"AnimationId"},Sound={"SoundId"},Decal={"Texture"},Texture={"Texture"},SpecialMesh={"MeshId","TextureId"},MeshPart={"MeshId","TextureID"},ImageLabel={"Image"},ImageButton={"Image","HoverImage","PressedImage"},Shirt={"ShirtTemplate"},Pants={"PantsTemplate"},ParticleEmitter={"Texture"},Beam={"Texture"},Trail={"Texture"},VideoFrame={"Video"},SurfaceAppearance={"ColorMap","NormalMap","MetalnessMap","RoughnessMap"}}
for _,item in ipairs(game:GetDescendants()) do
 local props=fields[item.ClassName]
 if props then
  for _,field in ipairs(props) do
   local ok,value=pcall(function() return item[field] end)
   if ok and tostring(value):match("%f[%d]203785492%f[%D]") then
    hits+=1
    print(item.ClassName,item:GetFullName(),field)
   end
  end
 end
end
print("Loaded references to the reported asset",hits)

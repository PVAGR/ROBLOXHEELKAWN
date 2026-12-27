function Construction.workPoints(c,origin,groundY,radius)
 local b=aabb(c); if not b then return {} end
 local pad=radius+0.35; local out,seen={},{}
 local horizontal={}
 for _,z in ipairs({b.minZ+0.2,c.position.Z,b.maxZ-0.2}) do horizontal[#horizontal+1]={b.minX-pad,z}; horizontal[#horizontal+1]={b.maxX+pad,z} end
 for _,x in ipairs({b.minX+0.2,c.position.X,b.maxX-0.2}) do horizontal[#horizontal+1]={x,b.minZ-pad}; horizontal[#horizontal+1]={x,b.maxZ+pad} end
 -- Under a roof, a clear supported position within the footprint is useful.
 horizontal[#horizontal+1]={math.clamp(origin.X,b.minX,b.maxX),math.clamp(origin.Z,b.minZ,b.maxZ)}
 horizontal[#horizontal+1]={c.position.X,c.position.Z}
 for _,xy in ipairs(horizontal) do
  for _,foot in ipairs({origin.Y-3,groundY or origin.Y-3,b.minY}) do
   local y=standSurface(xy[1],xy[2],foot,false)
   if y then
    local q=Vector3.new(xy[1],y+3,xy[2]); local key=string.format("%.3f:%.3f:%.3f",q.X,q.Y,q.Z)
    if not seen[key] and Construction.workStanding(c,q,radius) then
     local aim=Construction.workAim(c,q+Vector3.new(0,1.5,0))[1]
     if aim and (aim-(q+Vector3.new(0,1.5,0))).Magnitude<=Construction.workReach(c) then seen[key]=true; out[#out+1]=q end
    end
   end
  end
 end
 table.sort(out,function(a,b) local da,db=(a-origin).Magnitude,(b-origin).Magnitude; if da~=db then return da<db end; if a.X~=b.X then return a.X<b.X end; if a.Y~=b.Y then return a.Y<b.Y end; return a.Z<b.Z end)
 return out
end

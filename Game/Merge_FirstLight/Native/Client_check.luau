-- Optional Command Bar check in the client view during Studio Play.
do
 local rs=game:GetService("RunService")
 assert(rs:IsStudio() and rs:IsRunning() and rs:IsClient(),"Switch to Client during Studio Play")
 local p=game:GetService("Players").LocalPlayer
 local pg=p:FindFirstChild("PlayerGui")
 local core=pg and pg:FindFirstChild("HeelKawnPlayerUI")
 local nav=pg and pg:FindFirstChild("HeelKawnInterface")
 local book=pg and pg:FindFirstChild("HKFieldBook")
 local guide=pg and pg:FindFirstChild("HeelKawnOnboarding")
 local view=workspace.CurrentCamera
 local values={hud=core and core:GetAttribute("HUDReady"),state=core and core:GetAttribute("PlayerStateReady"),
  navigation=nav and nav:GetAttribute("NavigationReady"),active=core and core:GetAttribute("ActivePanel"),
  target=core and core:GetAttribute("GuideTarget"),loading=pg and pg:FindFirstChild("FirstLight")~=nil,
  guide=guide and guide:FindFirstChild("GuideWindow")~=nil,book=book and book:FindFirstChild("FieldBook")~=nil,
  width=view and view.ViewportSize.X,height=view and view.ViewportSize.Y}
 print("[HK286 CLIENT] "..game:GetService("HttpService"):JSONEncode(values))
 if values.hud and values.state and values.navigation and values.book and values.guide and not values.loading then
  print("[HK286] Client received state. Check visible controls, movement and audio in the viewport.")
 else warn("Client still waiting or missing a widget. Check the first error in Output.") end
end

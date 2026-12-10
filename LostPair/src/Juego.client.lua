local RS=game:GetService("ReplicatedStorage")
local C=require(RS:WaitForChild("Catalogo"))
local T=require(RS:WaitForChild("Taller"))
local api=RS:WaitForChild("Mostrador")
local player=game.Players.LocalPlayer
local gui=Instance.new("ScreenGui"); gui.Name="ParPerdido"; gui.ResetOnSpawn=false; gui.Parent=player:WaitForChild("PlayerGui")
local s=api:InvokeServer("sync")
local locales=require(RS:WaitForChild("Locales"))
local language=1
local function L(key,...)
 local text=locales[language].text[key] or key
 if select("#",...)==0 then return text end
 return string.format(text,...)
end
local function status()
 if type(s.message)=="string" then return L(s.message) end
 local arg=s.message[2]
 return L(s.message[1],type(arg)=="string" and L(arg) or arg)
end
gui.AutoLocalize=false
local page="Mostrador"
local selected,angle=1,0
local busy=false
local scene,viewer
local render
local function obj(class,parent,props)
 local o=Instance.new(class)
 for k,v in pairs(props) do o[k]=v end
 o.Parent=parent; return o
end
local function tint(h) return Color3.fromHex(h) end
local function round(o) obj("UICorner",o,{CornerRadius=UDim.new(0,8)}) end
local function label(parent,t,size)
 return obj("TextLabel",parent,{Text=t,TextSize=size,Font=Enum.Font.GothamMedium,TextColor3=tint("F4E9D1"),BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(1,-8,0,24)})
end
local function button(parent,t,fn)
 local b=obj("TextButton",parent,{Text=t,TextSize=15,Font=Enum.Font.GothamMedium,TextColor3=tint("FFF4DC"),BackgroundColor3=tint("38574D"),Size=UDim2.new(1,-8,0,38),TextWrapped=true})
 round(b); b.Activated:Connect(fn); return b
end
local function world()
 if scene then scene:Destroy() end
 scene=T.scene(C,s,L("LOST PAIR"))
 local camera=workspace.CurrentCamera
 camera.CameraType=Enum.CameraType.Scriptable
 camera.FieldOfView=51
 camera.CFrame=CFrame.lookAt(Vector3.new(2.2,6.35,12.6),Vector3.new(0,3,-1))
end
local function action(a,n,dest)
 if busy then return end
 busy=true
 local success,result=pcall(function() return api:InvokeServer(a,n,s.version,angle) end)
 if success then s=result; page=dest or page; world()
 else s.message="Connection lost. Please try again." end
 busy=false; render()
end
local function nav(p)
 if busy then return end
 page=p; angle=0; render()
end
local function view(parent,id,photoAngle)
 local rotation=photoAngle or angle
 viewer=obj("ViewportFrame",parent,{Size=UDim2.new(1,-8,0,117),BackgroundColor3=tint("B6AA93"),Ambient=tint("E6DBCB"),LightColor=tint("FFDFB6")}); round(viewer)
 T.shoe(viewer,CFrame.new(),C.pairs[id][6],id)
 local cam=obj("Camera",viewer,{FieldOfView=36})
 cam.CFrame=CFrame.lookAt(Vector3.new(math.sin(rotation)*4.2,2.4,math.cos(rotation)*4.2),Vector3.new(0,.5,0))
 viewer.CurrentCamera=cam
end
render=function()
 gui:ClearAllChildren()
 local header=obj("TextLabel",gui,{Position=UDim2.fromScale(.025,.025),Size=UDim2.fromScale(.71,.075),BackgroundColor3=tint("23342F"),Text=L("%s   /   %s   •   €%d",L("LOST PAIR"),L(C.stores[s.tier]),s.cash),TextColor3=tint("F3D69B"),TextScaled=true,Font=Enum.Font.GothamBold})
 round(header); obj("UITextSizeConstraint",header,{MaxTextSize=22})
 local switch=button(gui,locales[language % #locales+1].name,function()
  language=language % #locales+1
  world()
  render()
 end)
 switch.Position=UDim2.fromScale(.75,.025)
 switch.Size=UDim2.fromScale(.225,.075)
 local frame=obj("Frame",gui,{Position=UDim2.fromScale(.025,.56),Size=UDim2.fromScale(.95,.425),BackgroundColor3=tint("1D2D29")}); round(frame)
 local tabs=obj("Frame",frame,{Size=UDim2.fromScale(.97,.21),Position=UDim2.fromScale(.015,.02),BackgroundTransparency=1})
 obj("UIListLayout",tabs,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(.01,0),SortOrder=Enum.SortOrder.LayoutOrder})
 for _,name in ipairs({"Mostrador","Móvil","Ordenador","Vitrina"}) do
  local b=button(tabs,L(({Mostrador="Counter",["Móvil"]="Phone",Ordenador="Computer",Vitrina="Display"})[name]),function() nav(name) end)
  b.Size=UDim2.fromScale(.242,1); b.TextScaled=true; obj("UITextSizeConstraint",b,{MaxTextSize=16})
  if name==page then b.BackgroundColor3=tint("88603D") end
 end
 local body=obj("ScrollingFrame",frame,{Position=UDim2.fromScale(.025,.27),Size=UDim2.fromScale(.95,.70),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
 obj("UIListLayout",body,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
 local function txt(t) label(body,t,16) end
 local function btn(t,fn) return button(body,t,fn) end
 local p=C.pairs[s.id]
 if page=="Mostrador" then
  txt(L("%s   /   Visit %d   ·   %s", p[8],s.turn,status()))
  if not s.opened then
   btn(L("Open %s’s box", p[8]),function() action("open",nil,"Revelación") end)
  else
   txt(L("%s   •   %s   •   Asking €%d", L(p[1]),L(p[2]),p[3]))
   btn(L("Inspect with loupe"),function() nav("Lupa") end)
   btn(L("Buy for €%d", p[3]),function() action("buy") end)
   btn(L("Next customer"),function() action("pass") end)
  end
 elseif page=="Revelación" then
  local strip=label(body,L("COMMON     RARE     EPIC     LEGENDARY     MYTHIC"),19)
  local function reveal()
   if page=="Revelación" and strip.Parent then nav("Mostrador") end
  end
  btn(L("Skip reveal"),reveal)
  task.spawn(function()
   for i=1,8 do
    if not strip.Parent then return end
    strip.Text="◇    "..L(C.pairs[(s.id+i)%7+1][1]).."    ◇"
    task.wait(.055+i*.018)
   end
   if strip.Parent then strip.Text="✦   "..L(p[2]).."   /   "..L(p[1]); task.wait(.65); reveal() end
  end)
 elseif page=="Lupa" then
  view(body,s.id)
  btn(L("Rotate and check the insole"),function() angle=angle+1.3; render() end)
  txt(angle==0 and L("Check inside the shoe and compare it with the archive on your phone.") or L(p[7]))
  btn(L("Appraise as authentic"),function() action("appraise",true,"Mostrador") end)
  btn(L("Appraise as a replica"),function() action("appraise",false,"Mostrador") end)
 elseif page=="Móvil" then
  txt(L("DISTRICT RADIO   /   Issue %d", s.turn))
  txt(L(C.news[(s.turn-1)%#C.news+1]))
  txt(L("News archive"))
  for _,headline in ipairs(C.news) do txt(L(headline)) end
  if s.posted then txt(L("Your latest photo   /   %s", L(C.pairs[s.posted][1]))); view(body,s.posted,s.photoAngle) end
 elseif page=="Vitrina" then
  txt(L("COLLECTION   /   Half Moon pairs reunited: %d", s.completed))
  txt(status())
  local count=0
  for i,item in ipairs(C.pairs) do
   if (s.inventory[tostring(i)] or 0)>0 then
    count=count+1
    btn(L(item[1]).."   ×"..s.inventory[tostring(i)],function() selected=i; nav("Ficha") end)
   end
  end
  if count==0 then txt(L("Buy a sneaker at the counter to display it here.")) end
  if (s.inventory["3"] or 0)>0 and (s.inventory["5"] or 0)>0 then btn(L("Reunite the Half Moon pair"),function() action("join") end) end
 elseif page=="Ficha" then
  local item=C.pairs[selected]; txt(L(item[1])); view(body,selected)
  btn(L("Try another camera angle"),function() angle=angle+.9; render() end)
  btn(L("Post photo to the neighborhood feed"),function() action("post",selected,"Vitrina") end)
  btn(L("Sell for €%d", item[4]),function() action("sell",selected,"Vitrina") end)
 elseif page=="Ordenador" then
  txt(L("SHOP TERMINAL   /   %s", status()))
  if s.tier<3 then btn(L("Move to %s · €%d", L(C.stores[s.tier+1]),s.tier==1 and 10000 or 100000),function() action("upgrade") end) end
  txt(L("Sales archive · price per item"))
  for i,item in ipairs(C.pairs) do txt(L(item[1]).." · "..(item[5] and L("authentic") or L("replica")).." · "..item[4].." €") end
  txt(L("Stock market · prices update after each customer"))
  if s.tier<2 then txt(L("Unlocks when you buy the boutique.")) else
   for i,brand in ipairs(C.brands) do
    txt(L("%s   €%d   /   previous €%d   /   shares %d", brand,s.prices[i],s.previous[i],s.shares[i]))
    btn(L("Buy 1 share of %s", brand),function() action("invest",i) end)
    btn(L("Sell 1 share of %s", brand),function() action("divest",i) end)
   end
  end
 end
end
world()
render()
player.CharacterAdded:Connect(function() task.defer(world) end)

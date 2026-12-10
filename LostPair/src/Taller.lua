local T={}
local function col(h) return Color3.fromHex(h) end
local function part(parent,name,size,cf,color,material)
 local p=Instance.new("Part")
 p.Name=name; p.Anchored=true; p.CanCollide=false; p.Size=size; p.CFrame=cf
 p.Color=col(color); p.Material=material or Enum.Material.SmoothPlastic
 p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent; return p
end
function T.shoe(parent,base,color,id)
 local model=Instance.new("Model"); model.Name="Pieza de archivo"; model.Parent=parent
 local function piece(n,x,y,z,w,h,d,c,tilt)
  return part(model,n,Vector3.new(w,h,d),base*CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(tilt or 0)),c)
 end
 piece("Suela",0,0.12,0,2.4,.24,.89,"E8DABB")
 piece("Puntera",-.74,.34,0,.92,.3,.84,color)
 piece("Empeine",-.14,.51,0,1.08,.44,.79,color,12)
 piece("Talon",.65,.62,0,.83,.97,.79,color)
 piece("Interior",.65,1.115,0,.61,.038,.56,"282E31")
 piece("Lengüeta",.17,.92,0,.32,.49,.61,color,18)
 for i=0,3 do piece("Cordón",-.48+i*.16,.59+i*.068,0,.074,.07,.63,"FCEDCB",12) end
 for _,side in ipairs({-1,1}) do
  for i=1,id==7 and 3 or 2 do piece("Panel lateral",.06+i*.18,.51+i*.055,side*.405,.10,.41,.035,id==7 and "E4AF51" or "D8C8A6",-32) end
 end
 local mark=piece("Marca de edición",.66,1.145,.01,.23,.022,.09,"DFAC64",0)
 if id==2 then mark.CFrame=mark.CFrame*CFrame.Angles(0,math.rad(45),0)
 else piece("Segundo trazo",.66,1.146,.01,.08,.024,.23,"DFAC64") end
 return model
end
local function sign(parent,cf,size,label)
 local board=part(parent,label,size,cf,"263C38")
 local surface=Instance.new("SurfaceGui"); surface.AutoLocalize=false; surface.Face=Enum.NormalId.Back; surface.PixelsPerStud=45; surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; surface.Parent=board
 local l=Instance.new("TextLabel"); l.Size=UDim2.fromScale(1,1); l.BackgroundTransparency=1; l.Text=label; l.TextColor3=col("F7DBA2"); l.Font=Enum.Font.GothamBold; l.TextScaled=true; l.Parent=surface
end
function T.scene(C,s,title)
 local m=Instance.new("Model"); m.Name="Local privado"; m.Parent=workspace
 local function block(n,x,y,z,w,h,d,c,mat) return part(m,n,Vector3.new(w,h,d),CFrame.new(x,y,z),c,mat) end
 local wood=Enum.Material.WoodPlanks
 local wall=({"49685E","365563","302F45"})[s.tier]
 block("Parqué",0,-.25,0,30,.5,20,"A57E59",wood)
 block("Pared de archivo",0,5,-7,30,10,.4,wall)
 block("Muro oeste",-15,5,0,.4,10,20,wall)
 for i=-6,6 do block("Listón",i*2.15,4.6,-6.7,.075,9,.12,"698174") end
 sign(m,CFrame.new(0,7.3,-6.35),Vector3.new(10,1.3,.25),title)
 for _,x in ipairs({-9,8}) do
  for j=1,2 do
   local y=j*2
   block("Balda",x,y,-5.7,6,.16,1.7,"B78C62",wood)
   for i=1,2 do
    local id=(j+i+s.tier)%7+1
    T.shoe(m,CFrame.new(x-4+i*2.7,y+.1,-5.55),C.pairs[id][6],id)
   end
  end
 end
 block("Mueble",0,1.35,.2,9,2.7,2.8,"485049")
 block("Encimera",0,2.82,.2,9.4,.28,3.15,"B88558",wood)
 for i=-9,9 do block("Ranura",i*.44,1.42,1.64,.075,2.35,.06,"99734F") end
 block("Caja",.5,3.21,.35,3.15,.54,1.75,"BF7043")
 if s.opened then
  block("Papel",.5,3.5,.35,3,.04,1.65,"F1E3C9")
  T.shoe(m,CFrame.new(.5,3.53,.35),C.pairs[s.id][6],s.id)
 else block("Tapa",.5,3.53,.35,3.28,.19,1.88,"D58C53") end
 local jacket=C.pairs[s.id][6]
 block("Chaqueta",-2.5,3.55,-1.85,1.65,1.7,.83,jacket)
 block("Cabeza",-2.5,5,-1.85,1.2,1.15,1,"DDA77D")
 block("Gorro",-2.5,5.6,-1.85,1.38,.35,1.13,"EDCC92")
 for _,x in ipairs({-2.78,-2.22}) do block("Ojo",x,5,-1.33,.1,.15,.035,"332D2A") end
 for _,side in ipairs({-1,1}) do block("Manga",-2.5+side,3.6,-1.85,.45,1.35,.8,jacket) end
 if s.tier>=2 then
  block("Expositor",5.7,1.9,-1,2.9,3.8,2,"D7C8AA")
  T.shoe(m,CFrame.new(5.7,3.83,-1),"397560",7)
 end
 if s.tier==3 then
  for x=-10,10,2 do block("Luz de galería",x,8.5,-5.8,1.35,.08,.25,"FFCE83",Enum.Material.Neon) end
 end
 return m
end
return T

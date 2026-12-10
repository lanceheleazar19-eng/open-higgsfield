local Players = game:GetService("Players")
Players.CharacterAutoLoads=false
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Catalogo)
local api = RS.Mostrador
local sessions = {}
local function create()
 return {cash=2800, tier=1, turn=1, id=1, opened=false, inventory={}, shares={0,0,0}, prices={80,60,95}, previous={80,60,95}, posted=false, lead=false, completed=0, message="Uma brings in a box from the new collection."}
end
local function advance(s)
 s.turn=s.turn+1
 s.previous=table.clone(s.prices)
 for i=1,3 do
  s.prices[i]=math.clamp(s.prices[i]+math.random(-8,8),25,185)
 end
 if s.lead then s.id=5; s.lead=false
 elseif s.turn<=4 then s.id=s.turn
 else
  local draw=math.random(100)
  local nextId=draw<=4 and 7 or draw<=20 and 6 or math.random(1,5)
  if nextId==s.id and nextId~=7 then nextId=nextId%6+1 end
  s.id=nextId
 end
 s.opened=false
end
local function owns(s,id) return (s.inventory[tostring(id)] or 0)>0 end
local function add(s,id,n)
 local k=tostring(id)
 s.inventory[k]=(s.inventory[k] or 0)+n
end
local function act(s,a,n,shot)
 local p=C.pairs[s.id]
 if a=="open" and not s.opened then s.opened=true; s.message="Box opened. Inspect the sneaker before you decide."
 elseif a=="appraise" and s.opened and type(n)=="boolean" then
  local ok=n==p[5]
  s.cash=s.cash+(ok and 550 or 75)
  s.message=ok and "Correct appraisal. You earned €550." or "The archive contradicts your appraisal. Your consultation fee is €75."
  advance(s)
 elseif a=="buy" and s.opened then
  if s.cash<p[3] then s.message="Insufficient funds. You can still appraise the shoe."; return end
  s.cash=s.cash-p[3]; add(s,s.id,1)
  s.message="Sneaker purchased. Find it in your display."
  advance(s)
 elseif a=="pass" and s.opened then advance(s); s.message="Your next customer is at the counter."
 elseif a=="sell" and owns(s,n) then
  add(s,n,-1); local value=C.pairs[n][4]; s.cash=s.cash+value
  s.message={"Item sold for €%d.",value}
 elseif a=="post" and owns(s,n) then
  s.posted=n; s.photoAngle=shot
  if n==3 and not owns(s,5) then s.lead=true; s.message="Inés commented: “I have the right shoe.” She’ll visit after your current customer."
  else s.message="Photo posted to your neighborhood profile." end
 elseif a=="join" and owns(s,3) and owns(s,5) then
  add(s,3,-1); add(s,5,-1); s.completed=s.completed+1; s.cash=s.cash+3200
  s.message="Half Moon reunited. Exhibition bonus: €3,200."
 elseif a=="upgrade" and s.tier<3 then
  local price=s.tier==1 and 10000 or 100000
  if s.cash<price then s.message={"You need another €%d to move.",price-s.cash}; return end
  s.cash=s.cash-price; s.tier=s.tier+1; s.message={"Welcome to your new shop: %s.",C.stores[s.tier]}
 elseif (a=="invest" or a=="divest") and s.tier>=2 and C.brands[n] then
  local price=s.prices[n]
  if a=="invest" and s.cash>=price then s.cash=s.cash-price; s.shares[n]=s.shares[n]+1; s.message={"Bought one share for €%d.",price}
  elseif a=="divest" and s.shares[n]>0 then s.cash=s.cash+price; s.shares[n]=s.shares[n]-1; s.message={"Sold one share for €%d.",price}
  else s.message="Check your balance and shares before placing this order." end
 end
end
api.OnServerInvoke=function(player,a,n,version,shot)
 local s=sessions[player]
 if not s then s=create(); s.version=0; sessions[player]=s end
 if a~="sync" and version==s.version and (typeof(n)=="nil" or typeof(n)=="boolean" or (typeof(n)=="number" and n%1==0 and n>=1 and n<=7)) then
  act(s,a,n,typeof(shot)=="number" and shot==shot and math.clamp(shot,-1000,1000) or 0); s.version=s.version+1
 end
 return s
end
Players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)

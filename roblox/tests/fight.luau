-- Run with Roblox Studio RunScript on a built Ante Motum place.
local Fight=require(game.ServerScriptService.Game.Fight)
local v=Vector3.new
local map=Instance.new("Model")
local function block(cf,size)
    local wall=Instance.new("Part")
    wall.Anchored,wall.CFrame,wall.Size=true,cf,size
    wall.Parent=map
    return wall
end
block(CFrame.new(0,-1,0),v(180,2,180))
map.Parent=workspace
local p1,p2={sliding=false},{}
function p1:GetAttribute(name) return name=="Sliding" and self.sliding end
function p2:GetAttribute(_) return false end
local pos=v(0,3.5,8)
local forward=v(0,0,-1)
local callbacks={hits=0,events={},inventories={},intercepts={}}
callbacks.targets=function()return {{player=p1,position=pos}} end
callbacks.hitPlayer=function() callbacks.hits+=1 end
callbacks.event=function(k,a,p,d)
    callbacks.events[k]=(callbacks.events[k]or 0)+1
    if k=="Intercept" then table.insert(callbacks.intercepts,{at=a,player=p,weapon=d}) end
end
callbacks.inventory=function(p,name,ammo)callbacks.inventories[p]={name,ammo}end
local function fresh(enemies,drops)
    local f=Fight.new({model=map,spawn=CFrame.new(pos),enemies=enemies,drops=drops or {},waypoints={}},callbacks)
    f:equip(p1,"Fists")
    return f
end
local function ticks(f,n)
    for i=1,n do f:step(1/60) end
end
local f=fresh({{position=v(0,0,3),weapon="Pistol"}})
assert(f:act(p1,"Primary",pos,forward))
assert(f.enemies[1].stun>0 and f.enemies[1].weapon=="Fists" and #f.loose==1)
assert(not f:act(p1,"Primary",pos,forward),"double-punch cooldown")
task.wait(0.34)
assert(f:act(p1,"Grab",pos,forward),"could not catch disarmed equipment")
assert(callbacks.events.Catch==1 and #f.loose==0 and callbacks.inventories[p1][1]=="Pistol")
task.wait(.12)
assert(f:act(p1,"Primary",pos,forward))
assert(#f.shots==1 and callbacks.inventories[p1][2]==4 and f:remaining()==1)
local at=f.shots[1].at
f:step(0)
assert(at==f.shots[1].at and f:remaining()==1,"unfrozen player shot")
ticks(f,12)
assert(f:remaining()==0 and #f.splinters==26 and callbacks.events.Shatter==1,"shot did not shatter")
local fragment=f.splinters[1].frame
f:step(0)
assert(f.splinters[1].frame==fragment)
ticks(f,180)
assert(#f.splinters==0 and #f.shardPool==26)
f:destroy()
f=fresh({{position=v(0,0,0),weapon="Auto"}})
f:equip(p1,"Scatter",0)
assert(not f:act(p1,"Primary",pos,forward) and callbacks.events.Dry==1)
task.wait(.70)
assert(f:act(p1,"Throw",pos,forward))
assert(#f.loose==1 and f.loose[1].ammo==0 and f.hands[p1].name=="Fists")
ticks(f,10)
assert(f.enemies[1].weapon=="Fists" and #f.loose==2,"thrown empty gun did not disarm")
f:destroy()
f=fresh({})
f:equip(p1,"Pistol",0)
f:equip(p2,"Fists")
assert(f:act(p1,"Throw",pos,forward))
ticks(f,2)
assert(f:act(p2,"Grab",pos,forward) and f.hands[p2].name=="Pistol" and f.hands[p2].ammo==0)
f:destroy()
f=fresh({{position=v(0,0,3),weapon="Fists"}})
assert(not f:act(p1,"SlideHit",pos,forward) and f:remaining()==1)
p1.sliding=true
assert(f:act(p1,"SlideHit",pos,forward))
assert(f:remaining()==0)
p1.sliding=false
f:equip(p1,"Scatter",2)
assert(f:act(p1,"Primary",pos,forward) and #f.shots==5 and f.hands[p1].ammo==1)
f:equip(p2,"Auto",2)
assert(f:act(p2,"Primary",pos,forward))
assert(not f:act(p2,"Primary",pos,forward))
task.wait(.14)
assert(f:act(p2,"Primary",pos,forward) and f.hands[p2].ammo==0)
f:destroy()
f=fresh({{position=v(0,0,-16),weapon="Pistol"}})
local wall=block(CFrame.new(0,5,-6),v(100,10,2))
ticks(f,180)
assert(callbacks.hits==0 and #f.shots==0,"occluded foe should not shoot")
wall:Destroy()
ticks(f,240)
assert(callbacks.hits>0,"unblocked enemy projectile never reached avatar")
f:destroy()
local crowd={}
for i=1,7 do table.insert(crowd,{position=v(i*4,0,-20),weapon="Fists"})end
f=fresh(crowd)
for i=#f.enemies,1,-1 do f:shatter(f.enemies[i],p1,forward,"Pistol") end
assert(#f.splinters==130)
ticks(f,160)
assert(#f.splinters==0 and #f.shardPool==130)
f:destroy()

local cross=v(28,10,22)
local x,z=Vector3.xAxis,Vector3.zAxis
local function crossing(fight,offset,otherOwner)
    fight:fire("Pistol",cross-x*3.6,x,p1)
    fight:fire("Pistol",cross-z*3.6+offset,z,otherOwner)
end
f=fresh({})
crossing(f,Vector3.zero,nil)
f:step(0)
assert(#f.shots==2 and #callbacks.intercepts==0 and #f.splinters==0,"paused rounds intersected")
f:step(.1)
local intercept=callbacks.intercepts[1]
assert(#f.shots==0 and intercept and intercept.player==p1 and intercept.weapon=="Pistol")
assert((intercept.at-cross).Magnitude<0.8 and #f.splinters==6,"crossing missed its spark")
local spark=f.splinters[1]
local frozen=spark.body.CFrame
f:step(0)
assert(spark.body.CFrame==frozen,"paused spark moved")
ticks(f,30)
assert(#f.splinters==0,"spark did not expire")
f:destroy()

f=fresh({})
crossing(f,Vector3.yAxis*0.9,nil)
f:step(.1)
assert(#f.shots==2 and #callbacks.intercepts==1,"near miss collided")
f:destroy()
f=fresh({})
crossing(f,Vector3.zero,p2)
f:step(.1)
assert(#f.shots==2 and #callbacks.intercepts==1,"allied rounds collided")
f:destroy()
f=fresh({})
crossing(f,Vector3.zero,nil)
f:fire("Pistol",cross-z*4.2,z,nil)
f:step(.1)
assert(#f.shots==1 and not f.shots[1].owner and #callbacks.intercepts==2,"a single round cancelled twice")
assert((f.shots[1].at-(cross+z*3)).Magnitude<.02,"interceptions resolved out of time order")
f:destroy()

f=fresh({})
wall=block(CFrame.new(cross-x*1.8),v(.3,4,2))
crossing(f,Vector3.zero,nil)
f:step(.1)
assert(#f.shots==1 and not f.shots[1].owner and #callbacks.intercepts==2,"round intercepted through earlier cover")
wall:Destroy()
f:destroy()
f=fresh({})
wall=block(CFrame.new(cross),v(.1,4,4))
f:fire("Pistol",cross-x*3.6,x,p1)
f:fire("Pistol",cross+x*3.6,-x,nil)
f:step(.1)
assert(#f.shots==0 and #callbacks.intercepts==2,"opposite sides of thin cover produced an interception")
wall:Destroy()
f:destroy()

f=fresh({})
local body=pos+Vector3.yAxis*.45
local hitsBefore=callbacks.hits
f:fire("Pistol",body-z*3.6,z,nil)
f:fire("Pistol",body-x*6.2+z*2.6,x,p1)
f:step(.1)
assert(#f.shots==1 and f.shots[1].owner==p1 and callbacks.hits==hitsBefore+1 and #callbacks.intercepts==2,
    "interception erased an earlier actor hit")
f:destroy()
map:Destroy()
print("ANTE_MOTUM_FIGHT_PASS",callbacks.events.Shatter,callbacks.events.Catch,callbacks.events.Disarm,callbacks.hits)

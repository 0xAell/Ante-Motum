local rs=game:GetService("ReplicatedStorage")
local qa=rs.QA
local tests=game:GetService("StudioTestService")
local size=rs.PartySize.Value
local ready, report, seen={},{},{}
qa.OnServerEvent:Connect(function(player,op,ok)
	if op=="ready" then ready[player]=ok elseif op=="report" then report[player]=ok elseif op=="ui" then seen[player]=ok end
end)
local function check(label,fn,limit)
	local untilTime=os.clock()+(limit or 5)
	repeat if fn() then return end task.wait(.035) until os.clock()>untilTime
	error(label.." phase="..tostring(workspace:GetAttribute("Phase")).." room="..tostring(workspace:GetAttribute("StageTitle")))
end
local function allPlayers(readings, predicate)
	for member in ready do
		if not predicate(readings[member]) then return false end
	end
	return true
end
local function phase(p) return workspace:GetAttribute("Phase")==p end
local function input(p,action,arg)
	task.wait(.09)
	qa:FireClient(p,"input",action,arg)
end
local function root(p) return p.Character.HumanoidRootPart end
local function teleport(p,pos)
	root(p):SetNetworkOwner(nil)
	p.Character:PivotTo(CFrame.new(pos))
	root(p).AssemblyLinearVelocity=Vector3.zero
end
local function approach(p,model)
	local hit=model.PrimaryPart.Position
	local room=workspace:FindFirstChild(workspace:GetAttribute("StageTitle"))
	local overlap=OverlapParams.new()
	overlap.FilterType=Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances={room}
	overlap.RespectCanCollide=true
	local position
	for _,side in {Vector3.zAxis, -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis} do
		local test=hit+Vector3.yAxis*.25+side*3.4
		local obstructions=workspace:GetPartBoundsInBox(CFrame.new(test),Vector3.new(2.2,4.2,2.2),overlap)
		if #obstructions==0 then position=test; break end
	end
	assert(position,"attendant has no adjacent attack position")
	teleport(p,position)
	task.wait(.06)
	return (hit-p.Character.Head.Position).Unit
end
local function punchRoom(p)
	local expected=workspace:GetAttribute("StageIndex")
	for attempt=1,4 do
		local fight=workspace.AnteFight
		local strikes=0
		while phase("Playing") and #fight.Attendants:GetChildren()>0 do
			strikes+=1
			assert(strikes<=30,"room did not clear")
			if not p:GetAttribute("Alive") then
				for member in ready do if member:GetAttribute("Alive") then p=member;break end end
			end
			local foe=fight.Attendants:GetChildren()[1]
			local dir=approach(p,foe)
			if p:GetAttribute("Weapon")~="Fists" and (p:GetAttribute("Ammo") or 0)==0 then
				input(p,"Throw",dir)
				task.wait(.25)
			end
			input(p,"Primary",dir)
			task.wait(.36)
		end
		if phase("Playing") then check("round resolves",function() return not phase("Playing") end) end
		if phase("Exit") then return p end
		assert(phase("Defeat") and attempt<4,"scripted squad failed to clear room")
		for member in ready do if member.UserId==workspace:GetAttribute("LeaderId") then p=member;break end end
		input(p,"Retry")
		check("checkpoint",function() return phase("Playing") and workspace:GetAttribute("StageIndex")==expected end)
	end
end
local function exit(p)
	teleport(p,workspace:GetAttribute("ExitPosition")+Vector3.new(0,-1,1.4))
end
local function play()
	local function connected()
		local count = 0
		for p, ok in ready do
			if ok and p.Character and p.Character:FindFirstChild("Head") then count += 1 end
		end
		return count
	end
	-- Launch additional Studio clients one at a time; simultaneous native
	-- client initialization can contend over Studio's startup resources.
	for target = math.min(size, 2), size do
		if target > 2 then tests:AddPlayers(1) end
		check("waiting for client "..target,function() return connected() >= target and phase("Menu") end,90)
		print("AM_CHECK",target,"clients connected")
	end
	local leader,other
	for member in ready do if member.UserId==workspace:GetAttribute("LeaderId") then leader=member else other=member end end
	assert(leader)
	qa:FireAllClients("ui")
	check("menu rendered",function() return allPlayers(seen,function(v) return v==true end) end)
	if other then
		input(other,"Select","Professional")
		task.wait(.25);assert(phase("Menu"))
	end
	input(leader,"Select","Story")
	check("start",function() return phase("Playing") and leader:GetAttribute("Alive") end)
	for member in ready do
		print("AM_CHECK spawn", member:GetAttribute("SquadSeat"), member:GetAttribute("Alive"), root(member).Anchored)
		assert(member:GetAttribute("Alive") and not root(member).Anchored,"a squad member did not enter the room")
	end
	task.wait(.6)
	check("clock stopped",function() return workspace:GetAttribute("TimeScale")==0 end)
	local combat=workspace.AnteFight
	local first=combat.Attendants:GetChildren()[1]
	if other then
		local h=other.Character.Humanoid
		assert(other:GetAttribute("Alive"), "stationary teammate was downed before movement")
		qa:FireClient(other,"walk",Vector3.new(-0.6,0,-0.8))
		check("any player drives time",function() return workspace:GetAttribute("TimeScale")>.4 end)
		qa:FireAllClients("report")
		check("whole squad saw motion",function() return allPlayers(report,function(v) return (v or 0)>0 end) end)
		qa:FireClient(other,"walk")
		check("stops again",function() return workspace:GetAttribute("TimeScale")==0 end)
		qa:FireAllClients("report")
		check("whole squad frozen",function()
			return workspace:GetAttribute("TimeScale")==0 and allPlayers(report,function(v) return v==0 end)
		end,10)
		h.Health=0
		check("one remains",function() return other:GetAttribute("Alive")==false and leader:GetAttribute("Alive") end)
		assert(phase("Playing"))
		task.wait(5.8)
		assert(not other:GetAttribute("Alive"),"reset revived downed teammate")
		exit(punchRoom(leader))
		check("return at next room",function() return workspace:GetAttribute("StageIndex")==2 and other:GetAttribute("Alive") end)
		print("AM_CHECK",size,"clients shared time, held still, and revived a teammate at the next room")
		return
	end
	local look=(first.PrimaryPart.Position-leader.Character.Head.Position).Unit
	input(leader,"Primary",look)
	check("opening disarm",function() return first:FindFirstChild("Pistol")==nil end)
	task.wait(.36)
	local gun
	for _,d in combat.Pickups:GetChildren() do if d:GetAttribute("Airborne") then gun=d end end
	assert(gun,"opening weapon catch")
	input(leader,"Grab",(gun:GetPivot().Position-leader.Character.Head.Position).Unit)
	check("catch",function() return leader:GetAttribute("Weapon")=="Pistol" end)
	task.wait(.22)
	input(leader,"Primary",(first.PrimaryPart.Position-leader.Character.Head.Position).Unit)
	check("shot shatters first enemy",function() return not first.Parent end)
	local fragments=combat.Motion:GetChildren()
	check("freeze fragments",function() return workspace:GetAttribute("TimeScale")==0 end)
	task.wait(.12)
	local frozen=fragments[1].Position
	task.wait(.18)
	assert((fragments[1].Position-frozen).Magnitude<.001,"fragment drift")
	input(leader,"Throw",Vector3.new(0,0,-1))
	check("throw releases weapon",function() return leader:GetAttribute("Weapon")=="Fists" end)
	local start=root(leader).Position
	input(leader,"Slide",Vector3.new(1,0,0))
	check("slide ends displaced",function() return (root(leader).Position-start).Magnitude>5 and not leader:GetAttribute("Sliding") end)
	print("AM_CHECK opening punch to airborne gun to single shot, frozen shards, weapon throw, slide")
	for i=1,5 do
		check("story room",function() return workspace:GetAttribute("StageIndex")==i and phase("Playing") end)
		local survivor=punchRoom(leader);print("AM_CLEAR",workspace:GetAttribute("StageTitle"))
		exit(survivor)
	end
	check("story victory",function() return phase("Victory") end)
	assert(leader:GetAttribute("Credits")>=7)
	local beforeClaim=leader:GetAttribute("Credits")
	qa:FireClient(leader,"locker","DailyReward")
	check("daily grant",function() return leader:GetAttribute("Credits")==beforeClaim+3 end)
	task.wait(.32)
	qa:FireClient(leader,"locker","DailyReward")
	task.wait(.32)
	assert(leader:GetAttribute("Credits")==beforeClaim+3,"granted twice")
	qa:FireClient(leader,"locker","Case")
	check("case equips unowned finish",function() return leader:GetAttribute("Finish")~="Paper" and leader:GetAttribute("Credits")==beforeClaim end)
	task.wait(.32)
	qa:FireClient(leader,"locker","Kit","Porter")
	check("kit rewarded",function() return leader:GetAttribute("Kit")=="Porter" end)
	input(leader,"Menu")
	check("menu after clear",function() return phase("Menu") end)
	input(leader,"Select","Daily")
	check("daily",function() return phase("Playing") and workspace:GetAttribute("StageCount")==3 and leader:GetAttribute("Weapon")=="Prop" end)
	local title=workspace:GetAttribute("StageTitle")
	leader.Character.Humanoid.Health=0
	check("daily defeat",function() return phase("Defeat") end)
	task.wait(5.7)
	input(leader,"Retry")
	check("daily checkpoint retry",function() return phase("Playing") and workspace:GetAttribute("StageTitle")==title and leader:GetAttribute("Alive") end)
	print("AM_CHECK five exits and victory, credit award, purchased/equipped kit, daily route and checkpoint retry")
end
local ok,msg=xpcall(play,debug.traceback)
print("AM_VERIFY",size,ok,msg)
tests:EndTest(if ok then "PASS" else tostring(msg))

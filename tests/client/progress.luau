-- Run the packaged server and profile with an in-memory store. The adapter
-- can interrupt reads, overwrite a key between read and write, and fail a flush.
local luau = require("@lune/luau")

return function(place, signal, scripts, loadModule)
	local replicated = place:GetService("ReplicatedStorage")
	local Vault = loadModule(replicated.AnteMotum.Vault)
	assert(replicated.AnteMotumVault.ClassName=="RemoteEvent")
	local a,b,c={UserId=19},{UserId=20},{UserId=21}
	local player=a
	local saved,updates,miss={},0,0
	local reads,late=0,{UserId=22}
	local store={}
	function store:GetAsync(key)
		if key=="v1/20" then error("Read refused") end
		if key=="v1/22" then
			reads+=1
			if reads<3 then error("Transient read failure") end
		end
		return saved[key]
	end
	function store:UpdateAsync(key,change)
		assert(key=="v1/19" or (key=="v1/22" and reads==3),"unexpected write")
		updates+=1
		if miss>0 then
			miss-=1
			error("Transient write failure")
		end
		local result=change(saved[key])
		saved[key]=result or saved[key]
		return result
	end
	local remote = {OnServerEvent=signal(),OnClientEvent=signal()}
	function remote:FireClient(owner,tag,data)
		assert(owner==player)
		self.OnClientEvent:fire(tag,data)
	end
	function remote:FireServer(tag,data) self.OnServerEvent:fire(player,tag,data) end
	local players={PlayerRemoving=signal()}
	local services = {
		Players=players,
		DataStoreService={GetDataStore=function(_,name) assert(name=="AnteMotumVault_v1") return store end},
		RunService={IsStudio=function() return false end},
		ReplicatedStorage={WaitForChild=function(_,name)
			if name=="AnteMotumVault" then return remote end
			return replicated:FindFirstChild(name)
		end},
	}
	local shutdown,worker,timeout
	local game = {GameId=123,
		GetService=function(_,name) return services[name] end,
		BindToClose=function(_,cb) shutdown=cb end,
	}
	local function spawn(fn,...)
		local thread=coroutine.create(fn)
		assert(coroutine.resume(thread,...))
		if coroutine.status(thread)=="suspended" then worker=thread end
	end
	local task = {
		spawn=spawn, delay=function(_,fn) timeout=fn end,
		wait=function(s)
			if s==1 then return coroutine.yield() end
			return s
		end,
	}
	local function boot(mod)
		return luau.load(mod.Source,{environment={game=game,task=task,require=loadModule},debugName=mod.Name})()
	end
	boot(place:GetService("ServerScriptService").Session)
	assert(players.CharacterAutoLoads==false and worker and shutdown)
	local Profile = boot(scripts.Profile)
	local vault=Vault.new(1)
	local calls=0
	-- Upgrade a real 24-slot record. A second device raises the first
	-- track while the owner earns a mark and changes the starting gun.
	local original="06000"..string.rep("0",5).."1"..string.rep("0",18)
	saved["v1/19"]=original
	local profile=Profile.new(vault,function() calls+=1 end)
	timeout()
	assert(calls==1 and vault.status=="CLOUD" and vault.selected==2 and vault.marks[2]==1)
	for _,bad in {{},string.rep("7",29),string.rep("0",300),"D21"..string.rep("0",10)} do
		remote:FireServer("save",bad)
	end
	assert(coroutine.resume(worker,1))
	assert(updates==0)
	local other=Vault.new(1)
	assert(other:merge(original,true))
	other.marks[0]=36
	other.cards[1],other.cards[8]=5,0
	vault.cards[1]=26
	assert(vault:pin(1))
	saved["v1/19"]=other:pack()
	vault.marks[2]=3
	vault:equip(0)
	profile:sync()
	vault:equip(2)
	profile:sync()
	assert(vault.status=="SAVING")
	assert(coroutine.resume(worker,1))
	assert(updates==1 and vault.status=="CLOUD" and vault.marks[0]==36)
	assert(vault.pinned==1 and vault:pass().uses==2 and vault.cards[8]==0)
	assert(vault.marks[2]==3 and saved["v1/19"]==vault:pack())
	vault.marks[2]=12
	vault:equip(0)
	profile:sync()
	miss=1
	players.PlayerRemoving:fire(player)
	assert(updates==3 and saved["v1/19"]==vault:pack())
	local reopened=Vault.new(1)
	assert(reopened:merge(saved["v1/19"],true) and reopened.legacy==original)
	assert(reopened.pinned==1 and reopened.cards[1]==31 and reopened.cards[8]==0)
	assert(reopened.selected==0 and reopened:current().grade==3 and reopened:second().grade==2)
	profile:destroy()
	saved["v1/21"]="unknown-version"
	for _,p in {b,c} do
		player=p
		local session=Vault.new(1)
		local offline=Profile.new(session,function() error("Unexpected load") end)
		timeout()
		assert(session.status=="SESSION")
		session:equip(2)
		offline:sync()
		remote:FireServer("save",session:pack())
		assert(coroutine.resume(worker,1))
		assert(updates==3)
		offline:destroy()
		players.PlayerRemoving:fire(player)
	end
	player=late
	local prior=Vault.new(1)
	prior.marks[0],prior.cards[1]=30,4
	saved["v1/22"]=prior:pack()
	local active=Vault.new(1)
	local synced=0
	local reconnect=Profile.new(active,function() synced+=1 end)
	assert(reads==1 and active.status=="SESSION")
	active.marks[2],active.cards[1]=9,1
	assert(active:equip(2))
	reconnect:sync()
	for i=1,8 do
		remote:FireServer("load")
		assert(coroutine.resume(worker,1))
		assert(reads==(if i<2 then 1 elseif i<8 then 2 else 3))
		assert(updates==3)
	end
	assert(active.status=="SAVING" and active.selected==2 and active.cards[1]==5)
	assert(active.marks[0]==30 and active.marks[2]==9 and synced==1)
	assert(coroutine.resume(worker,1))
	assert(updates==4 and active.status=="CLOUD" and saved["v1/22"]==active:pack())
	reconnect:destroy()
	shutdown()
	assert(not saved["v1/20"] and saved["v1/21"]=="unknown-version")
	print("Packaged save bridge merges concurrent unlocks, coalesces updates, retries final writes and protects failed reads")
end

-- Render a short walk through the office using the actual client cue scheduler.
-- Run after audition.py. Pass "mix" for the action sequence or "tour"
-- for the eight locations with the actual Still and Flow envelopes.
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local process, luau = require("@lune/process"), require("@lune/luau")
local game = roblox.deserializePlace(fs.readFile("dist/Ante-Motum-Audition.rbxl"))
local storage = game:GetService("ReplicatedStorage")
local scripts = game:GetService("StarterPlayer").StarterPlayerScripts.AnteMotum
local geometry = require("../../tests/client/geometry")
local services = {EncodingService=geometry, RunService={IsStudio=function() return false end}}
local modules = {}
roblox.implementMethod("Instance","WaitForChild",function(obj,key) return assert(obj:FindFirstChild(key)) end)
roblox.implementMethod("Sound","Stop",function() end)
local function loadModule(module)
	if modules[module] then return modules[module] end
	local env = table.clone(roblox)
	env.script, env.require = module, loadModule
	env.game = {GetService=function(_,k) return services[k] or game:GetService(k) end}
	local entry = luau.load(module.Source,{environment=env,debugName=module.Name})
	modules[module] = entry()
	return modules[module]
end
local monitor = loadModule(scripts.Audition).new(storage.OfficeRecordings)
function monitor:render() return true end
local comfort = {sound="ON",bus=roblox.Instance.new("SoundGroup")}
comfort.bus.Volume=.83
local music = loadModule(scripts.Music).new(comfort)
music.preview = monitor
local audio = loadModule(scripts.Audio).new(game:GetService("Workspace"),comfort)
local mix = process.args[1]=="mix"
local eye, V = roblox.CFrame.identity, roblox.Vector3
local center, right = V.new(.28,-.3,-.62), V.new(3,0,-4)
local run, state = {mode="play", vault={}, level={scene="loom"}, shift={concourse={}}}, {wave=3}
if process.args[1]=="cast" then
	require("./cast")(scripts,storage.AnteMotum,loadModule,music,audio)
	return
end
if process.args[1]=="tour" then
	local tour={"bindery","lightwell","eclipse","press","loom","gallery","skyline","express"}
	local out=buffer.create(96*48000*8)
	for n=0,96*48000-1,256 do
		local t=n/48000
		run.level.scene=tour[1+math.floor(t/12)]
		state.clock=if t%12>4.5 and t%12<9.75 then 1 else 0
		state.wave=if t<48 then 2 else 3
		music:update(run,state,nil,256/48000,{})
		local l,r=monitor:mix(music,nil,eye)
		for j=0,255 do
			local fade=math.clamp((96-(n+j)/48000)/1.85,0,1)
			buffer.writef32(out,(n+j)*8,buffer.readf32(l,j*4)*fade)
			buffer.writef32(out,(n+j)*8+4,buffer.readf32(r,j*4)*fade)
		end
	end
	assert(monitor.cursor==0)
	fs.writeFile("dist/Tour.pcm",buffer.tostring(out))
	print("Eight 12-second room changes, one continuous loop")
	return
end
local timeline = {}
local function cue(at,kind,...)
	table.insert(timeline,{t=at,method=kind,args={...}})
end
cue(.17,"note","paper",V.new(-.86,0,-1),.95,.52,.31,-.12)
cue(.52,"note","knock",center,.78,.51,.19,-.28)
cue(.589,"note","latch",center,1.12,.47,.153,-.38)
cue(1.21,"exchange",center,0,45)
for i=1,6 do cue(1.49+.32*i,"stride",V.zero,V.xAxis,i,.93,.58,0) end
cue(3.84,"focus",center,true,0)
local idx = 0
local function report(at,frame)
	idx+=1
	local event={id=idx,frame=frame,focus=.75,left=6,right=14,cells=8}
	cue(at,"release",center,event)
	cue(at,"reflections",center,-V.zAxis,event)
end
report(4.56,0)
cue(4.75,"afterglow",center,0,.47)
cue(4.69,"breakPane",right,false)
cue(5.32,"fracture",right,true)
cue(5.56,"spill",right)
report(6.31,0)
cue(6.51,"breach",-right)
cue(6.84,"separate",-right,true)
cue(7.37,"exchange",center,1,49)
for i=1,5 do report(8.17+i*.132,1) end
cue(8.94,"afterglow",center,1,.8)
cue(8.96,"fracture",V.new(-3,0,-3),false)
cue(9.24,"land",V.new(-2,0,-3),13)
cue(10.75,"exchange",center,5,74)
report(11.94,5)
cue(12.23,"afterglow",center,5,.9)
cue(12.25,"breakPane",right,true)
cue(12.52,"fracture",right,true)
cue(12.65,"separate",right,true)
for i=0,6 do cue(13.57+.27*i,"windingCue",center,i) end
cue(16.05,"award",center,3,true)
table.sort(timeline,function(a,b) return a.t<b.t end)
local nextCue, frames = 1, (if mix then 24 else 18)*48000
local out=buffer.create(frames*4)
local dt = 256/48000
for n=0,frames-1,256 do
	local t=n/48000-(if mix then 3 else 0)
	local speed=if t>1.2 and t<3.6 or t>7.12 and t<10.9 or t>11.8 and t<13 then .97 else 0
	local events={}
	if n%768==0 then
		audio:update(3*dt,speed,1)
		local x=(t-10.04)*33
		local pos=V.new(x,0,-1.5)
		audio:flyby(dt*3,if math.abs(x)<12 then pos else nil,pos.Magnitude,-x/5)
	end
	while timeline[nextCue] and t>=timeline[nextCue].t do
		local c=timeline[nextCue]
		audio[c.method](audio,table.unpack(c.args))
		if c.method=="release" then table.insert(events,{kind="fire"}) end
		if c.method=="fracture" then table.insert(events,{kind="kill"}) end
		nextCue+=1
	end
	if mix then
		run.mode=if t<0 then "title" elseif t<1.2 or t>16.75 then "concourse" else "play"
		run.shift.concourse.read=t>.59
		state.clock=speed
		music:update(run,state,audio,dt,events)
		comfort.bus.Volume=.83*math.clamp((21-t)/2.4,0,1)^2
	end
	local a,b=monitor:mix(music,audio,eye)
	for i=0,math.min(255,frames-n-1) do
		buffer.writei16(out,(n+i)*4,math.round(buffer.readf32(a,i*4)*32767))
		buffer.writei16(out,(n+i)*4+2,math.round(buffer.readf32(b,i*4)*32767))
	end
end
local path="dist/"..(if mix then "Mix" else "Effects")..".pcm"
fs.writeFile(path,buffer.tostring(out))
print(path, "48 kHz stereo interleaved signed 16-bit PCM, little endian")

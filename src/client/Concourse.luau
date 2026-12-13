-- A playable space on its own side of the time clock. No encounter
-- models, equipment or countdowns are running behind the conversation.
local Room=require(script.Parent:WaitForChild("Room"))
local Returns=require(script.Parent:WaitForChild("Returns"))
local Daylight=require(script.Parent:WaitForChild("Daylight"))
local Audio=require(script.Parent:WaitForChild("Audio"))
local Lighting=game:GetService("Lighting")
local Concourse={}
Concourse.__index=Concourse
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb,at=Color3.fromRGB,UDim2.fromOffset
local navy,cream=rgb(13,26,46),rgb(248,249,242)
local amber,mint=rgb(255,204,75),rgb(126,248,201)
local function band(gui,name,color)
	local f=Instance.new("Frame")
	f.Name,f.BackgroundColor3,f.BorderSizePixel=name,color,0
	f.Parent=gui
	return f
end
local function text(parent,name,face,color)
	local label=Instance.new("TextLabel")
	label.Name,label.Font,label.TextColor3=name,face,color
	label.TextXAlignment=Enum.TextXAlignment.Left
	label.TextYAlignment=Enum.TextYAlignment.Center
	label.Text,label.BackgroundTransparency="",1
	label.Parent=parent
	return label
end

local function display(self,parent)
	local gui=Instance.new("ScreenGui")
	gui.Name,gui.DisplayOrder,gui.ResetOnSpawn="AnteMotumHUD",1,false
	gui.IgnoreGuiInset=true
	gui.ScreenInsets=Enum.ScreenInsets.None
	local page=band(gui,"Returns window",navy)
	page.AnchorPoint=Vector2.new(0,0)
	page.BackgroundTransparency=.058
	local line=band(page,"Marker",amber)
	line.Size=UDim2.new(0,4,1,0)
	local caption=band(gui,"Conversation",navy)
	caption.BackgroundTransparency=.05
	caption.AnchorPoint=Vector2.new(.5,1)
	self.chapter=text(page,"Chapter",Enum.Font.GothamBold,cream)
	self.floor=text(page,"Lift destination",Enum.Font.Code,mint)
	self.mic=text(caption,"Speaker",Enum.Font.GothamBold,mint)
	self.words=text(caption,"Message",Enum.Font.GothamMedium,cream)
	self.words.TextWrapped=true
	self.command=text(caption,"Action",Enum.Font.Code,amber)
	self.command.TextXAlignment=Enum.TextXAlignment.Right
	self.page,self.caption,self.gui=page,caption,gui
	gui.Parent=parent
end
local function layout(self,size,device,departing)
	local s=self.stop
	if size==self.size and self.device==device and self.read==s.read and self.cue==s.cue and self.departing==departing then return end
	self.cue,self.departing=s.cue,departing
	self.size,self.device,self.read=size,device,s.read
	local touch,controller=device=="touch",device=="gamepad"
	local small=size.X<800 or size.Y<500
	local portrait=size.Y>size.X
	local y=if small then 10 else 22
	local w=math.min(size.X-(if small then 20 else 40),if small then 610 else 748)
	local compact=small or w<620
	local h=if w<382 then 123 elseif w<501 then 103 elseif compact then 86 else 94
	local topWidth=math.min(if touch then size.X-132 else size.X-34,if small then 286 else 383)
	self.page.Position=at(y,if portrait then 56 else y)
	local titleHeight=if small then 29 else 36
	self.page.Size=at(topWidth,titleHeight+20)
	self.chapter.TextSize=if small then 12 else 16
	self.chapter.Position=at(15,0)
	self.chapter.Size=UDim2.new(1,-22,0,titleHeight)
	self.chapter.Text=if s.final then "18:01    /    ONE MINUTE PAST"
		else string.format("%02d    /    %s",s.id,string.upper(s.title))
	self.floor.TextSize=if small then 11 else 14
	self.floor.Position=at(15,titleHeight-4)
	self.floor.Size=UDim2.new(1,-22,0,20)
	self.floor.Text=if departing then "‹   LAST BUS LEAVING" elseif s.final then "LAST TRAIN    /    OVERTIME"
		else string.format("LIFT   /   %s   %d OF 5",string.upper(self.level.title),self.level.floor)
	-- Leave the thumb areas clear, including on a narrow portrait display.
	local margin=if touch then 169 else y
	if touch and not portrait and size.Y<450 then
		w=math.min(590,size.X-244)
		h=if w<390 then 113 else 98
		margin=10
	end
	self.caption.Position=UDim2.new(.5,if touch and not portrait and size.Y<450 then 14 else 0,1,-margin)
	self.caption.Size=at(w,h)
	local inset=if compact then 12 else 20
	local scale=if compact then 12 else 14
	self.mic.Position=at(inset,4)
	self.mic.Size=at(w*.45,26)
	self.mic.TextSize=scale
	local name=if s.voice=="wire" and s.turn>0 then "LINE   /   "..s.speaker:match("^%S+") else s.speaker
	self.mic.Text=name
	self.mic.TextColor3=if s.voice=="copy" then rgb(255,148,132)
		elseif s.voice=="wire" then rgb(153,206,255) else mint
	local verb=if s.read then (if s.final then "OVERTIME" else "ENTER") else s.task
	local extra=if s.bell then (if controller then "LT " else "Q ")..s.bell.."   " else ""
	if touch then
		self.command.Text="USE   /   "..verb
	elseif w<480 then
		self.command.Text=extra..(if controller then "A " else "SPACE ")..(if s.read then "GO" else verb)
			..(if s.bell and w<390 then "" elseif controller then "   Y SKIP" else "   R SKIP")
	else
		self.command.Text=extra..(if controller then "A  "..verb.."     Y  SKIP" else "SPACE  "..verb.."     R  SKIP")
	end
	self.command.Position=at(w*.36,4)
	self.command.Size=at(w*.64-inset-4,26)
	self.command.TextSize=if w<480 then 12 elseif compact then 14 else 17
	self.words.TextSize=if w<350 then 14 elseif compact then 16 else 20
	self.words.Position=at(inset,27)
	self.words.Size=at(w-2*inset,h-34)
	self.words.Text=s.caption
end

function Concourse.new(stop,parent,comfort,level)
	local folder=Instance.new("Folder")
	folder.Name,folder.Parent="AnteMotumScene",workspace
	local hall=Instance.new("Model")
	hall.Name,hall.Parent="Returns",folder
	local saved={}
	for _,key in {"Ambient","OutdoorAmbient","ClockTime","Brightness","ExposureCompensation","FogColor","FogStart","FogEnd"} do
		saved[key]=Lighting[key]
	end
	local bloom,grade=Daylight.apply(Lighting,if stop.platform or stop.final then "eclipse" else "gallery")
	local add,letter=Room.fixtures(hall)
	local self=setmetatable({
		stop=stop,folder=folder,move=Returns.build(add,letter,stop),level=level,
		bloom=bloom,grade=grade,saved=saved,audio=Audio.new(folder,comfort),comfort=comfort,
		last=stop.time,punch=stop.read,heard=stop.cue,step=math.floor(stop.stride/2.55),
	},Concourse)
	display(self,parent)
	return self
end

-- Keys hit the platen, then the relay answers from the other booth.
-- An empty chair has no reply. Resuming a visit must never ring twice.
function Concourse:sound(dt,eye,focused)
	local s,bank=self.stop,self.audio
	if not focused then
		bank:update(0,0,1)
		return
	end
	-- Resume before dispatching new cues. Advancing a just-issued note
	-- by the entire preceding frame used to eat its attack on a slow phone.
	if dt>0 then bank:update(dt,if s.platform then .168 else .062,1) end
	local left,right=V(-3.84,3.5,-6.3),V(3.84,3.5,-6.3)
	if not self.rang then
		self.rang=true
		if s.time==0 and not s.read then
			bank:note("tone",left,.82,.41,.41,-.04)
			bank:note("tone",left,1.23,.47,.58,-.01,.154)
			if s.final then bank:note("tone",V(0,8,-7),1.64,.55,.79,-.01,.416) end
		end
	end
	if s.read and not self.punch then
		self.punch=true
		bank:note("paper",left,.94,.108,.26,.067)
		bank:note("latch",left,.723,.39,.123,-.07,.098)
		bank:note("knock",left,.93,.23,.114,-.05,.15)
		if not s.final and not (s.platform and s.id==8) then
			bank:note("latch",right,.632,.25,.135,-.074,.378)
			bank:note("paper",right,1.04,.12,.267,-.16,.43)
		end
		bank:note("air",V(0,4,-7),.74,.06,.6,-.09,.074)
		bank:note("ring",V(0,4,-7),1.52,.45,.44,-.076,.562)
	end
	-- Incoming lines are above the lift. The only sound from an empty
	-- counter is the bell the player just pressed. Never re-ring on resume.
	if self.heard~=s.cue then
		self.heard=s.cue
		local speaker=V(2.164,7.418,-7.076)
		if s.turn==1 then
			local bell=V(-7.301,3.246,-6.486)
			bank:note("latch",bell,1.37,.075,.055,-.16)
			bank:note("ring",bell,1.92,.49,.46,-.073,.034)
			bank:note("tone",bell,1.26,.156,.39,-.022,.067)
		end
		if s.hiredAt and s.hiredAt==s.cueAt then
			local coat=V(-8.82,4.5,-7.26)
			bank:note("paper",coat,1.04,.124,.19,-.02,.31)
			bank:note("latch",coat,1.26,.192,.101,-.12,.442)
		end
		if s.turn>0 and s.voice=="wire" then
			bank:note("paper",speaker,1.43,.053,.15,-.058)
			if s.platform and s.id==5 then
				-- Lev swears he's being quiet. The bag gives him away.
				bank:note("paper",speaker,.83,.156,.31,.12,.411)
				bank:note("paper",speaker,1.07,.118,.25,-.21,.629)
			elseif s.platform and s.id==4 and s.turn==3 then
				bank:note("tone",speaker,1.625,.448,.41,0,.062)
				bank:note("tone",speaker,1.625,.39,.32,0,.326)
			end
		end
	end
	local index=math.floor(s.stride/2.55)
	if index>self.step then
		self.step=index
		bank:note("click",eye-V(0,3,0),if index%2==0 then .82 else .92,.092,.123,-.24)
	end
end

function Concourse:renderDesk(camera,device,focused,busMask,bus)
	local s=self.stop
	local dt=s.time-self.last
	self.last=s.time
	local previous=bus and bus.elapsed or 0
	local elapsed=bus and bus:atStop(busMask,if focused then dt else 0)
	self.move(busMask or 0,elapsed,bus and bus.departed)
	local tilt=1-math.exp(-dt*12)
	self.sway=(self.sway or 0)+(s.speed-(self.sway or 0))*tilt
	local sway=if self.comfort and self.comfort.steady then 0 else self.sway*.75
	local phase=s.stride*math.pi/2.55
	local eye=V(s.x,3.881-.045*sway*math.cos(phase*2),s.z)
	local size=camera.ViewportSize
	-- Keep both faces inside the frustum at the call line in portrait.
	local aspect=size.X/math.max(1,size.Y)
	camera.FieldOfView=math.clamp(2*math.deg(math.atan(.6/math.max(.1,aspect))),64,109)
	camera.CFrame=C(eye)*A(0,-s.yaw,0)*A(s.pitch,0,-.004*sway*math.sin(phase))*C(.025*sway*math.sin(phase),0,0)
	layout(self,size,device,elapsed and not bus.departed)
	self:sound(dt,eye,focused)
	if elapsed and focused then
		local window=V(-16.6,3,-5.91)
		if previous<.83 and elapsed>=.83 then self.audio:note("air",window,.68,.22,.68,-.08) end
		if previous<1.64 and elapsed>=1.64 then self.audio:note("latch",window,.78,.21,.19,-.05) end
	end
end

function Concourse:destroy()
	self.audio:reset()
	self.gui:Destroy()
	self.folder:Destroy()
	self.bloom:Destroy()
	self.grade:Destroy()
	for key,value in self.saved do Lighting[key]=value end
end

return Concourse

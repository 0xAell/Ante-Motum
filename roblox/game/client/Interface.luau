local Input = game:GetService("UserInputService")
local Interface = {}
Interface.__index = Interface

local coal=Color3.fromRGB(22,29,32)
local paper=Color3.fromRGB(247,242,222)
local moss=Color3.fromRGB(166,228,181)
local ash=Color3.fromRGB(173,188,183)
local tile=Color3.fromRGB(44,54,55)
local orange=Color3.fromRGB(255,177,116)
local mono=Enum.Font.Code
local heavy=Enum.Font.GothamBold
local normal=Enum.Font.GothamMedium
local function xy(x,y) return UDim2.fromOffset(x,y) end

local function box(parent,name,color,alpha)
	local item=Instance.new("Frame")
	item.Name=name
	item.BackgroundColor3=color
	item.BackgroundTransparency=alpha or 0
	item.BorderSizePixel=0
	item.Parent=parent
	return item
end
local function label(parent,name,value,font,size,color)
	local item=Instance.new("TextLabel")
	item.Name=name
	item.Text=value
	item.Font=font
	item.TextSize=size
	item.TextColor3=color
	item.TextXAlignment=Enum.TextXAlignment.Left
	item.BackgroundTransparency=1
	item.Parent=parent
	return item
end
local function button(parent,name)
	local b=Instance.new("TextButton")
	b.Name=name
	b.Text=""
	b.BackgroundColor3=tile
	b.AutoButtonColor=true
	b.BorderSizePixel=0
	b.Selectable=false
	b.Parent=parent
	return b
end
local function put(item,x,y,w,h)
	item.Position=xy(x,y)
	item.Size=xy(w,h)
	return item
end
local function gui(parent,name,insets,order)
	local s=Instance.new("ScreenGui")
	s.Name=name
	s.ScreenInsets=insets
	s.DisplayOrder=order
	s.ResetOnSpawn=false
	s.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	s.Parent=parent
	return s
end
local function edge(parent)
	local e=Instance.new("UIStroke")
	e.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	e.Color=ash
	e.Transparency=.68
	e.Parent=parent
end
local function autoScale(parent)
	local s=Instance.new("UIScale")
	s.Parent=parent
	return s
end

local modes={
	{"Story","Five rooms. Retry from your last door."},
	{"Professional","Remixed rooms. One team wipe resets the route."},
	{"Endless","Survive escalating waves and set a record."},
	{"Daily","Three rooms on today's shared route."},
}

function Interface.new(player, activate)
	local root=gui(player.PlayerGui,"Run interface",Enum.ScreenInsets.CoreUISafeInsets,8)
	local glass=gui(player.PlayerGui,"Sight glass",Enum.ScreenInsets.None,7)
	local self=setmetatable({root=root,glass=glass,modes={},actions={},touch=false},Interface)
	local h=box(root,"Field",coal,1)
	h.Size=UDim2.fromScale(1,1)
	self.field=h
	local vitals=box(h,"Mission",coal,.10)
	edge(vitals)
	vitals.Position=xy(12,9)
	vitals.Size=xy(249,79)
	self.leftScale=autoScale(vitals)
	self.missionPanel=vitals
	self.daily=put(label(vitals,"Daily goal","",normal,12,moss),13,76,224,26)
	self.daily.TextWrapped=true
	self.stage=put(label(vitals,"Room","",heavy,19,paper),13,23,222,25)
	self.stage.Font=heavy;self.stage.TextSize=19
	self.stage.TextTruncate=Enum.TextTruncate.AtEnd
	self.run=put(label(vitals,"Route","",mono,13,moss),13,5,220,18)
	self.flow=put(label(vitals,"Clock","",mono,12,ash),13,51,105,17)
	local track=put(box(vitals,"Time scale",tile,0),118,58,110,4)
	self.level=box(track,"Flow",moss)
	self.level.Size=UDim2.fromScale(0,1)

	local targets=box(h,"Room status",coal,.10)
	targets.AnchorPoint=Vector2.new(1,0)
	targets.Position=UDim2.new(1,-12,0,9);targets.Size=xy(125,61);edge(targets)
	self.rightScale=autoScale(targets)
	self.enemyCount=put(label(targets,"Count","",heavy,19,paper),10,6,108,24)
	self.tally=put(label(targets,"Kills","",mono,12,ash),10,33,108,17)

	local item=box(h,"Inventory",coal,.10)
	item.AnchorPoint=Vector2.new(0,1)
	item.Size=xy(253,64);edge(item)
	self.inventory=item;self.itemScale=autoScale(item)
	self.equip=put(label(item,"Equipped","",heavy,18,paper),13,7,167,25)
	self.ammo=put(label(item,"Ammunition","",mono,19,moss),167,7,71,25)
	self.ammo.TextXAlignment=Enum.TextXAlignment.Right
	self.commands=put(label(item,"Bindings","",mono,12,ash),13,36,230,18)

	local hint=box(h,"Mission briefing",coal,.07)
	hint.AnchorPoint=Vector2.new(.5,0);hint.Position=UDim2.fromScale(.5,.23)
	hint.Size=xy(360,68);edge(hint)
	self.hint=hint;self.hintScale=autoScale(hint)
	self.hintTitle=put(label(hint,"Objective","",heavy,17,moss),12,5,336,22)
	self.hintText=put(label(hint,"Information","",normal,13,paper),12,27,336,35)
	self.hintText.TextWrapped=true

	local sight=box(glass,"Reticle",paper,1)
	sight.Position=UDim2.fromScale(.5,.5);sight.Size=xy(0,0)
	self.sight=sight;self.bars={}
	for i=1,4 do
		local bar=box(sight,"Sight mark",paper)
		bar.AnchorPoint=Vector2.new(.5,.5)
		bar.Size=if i<=2 then xy(6,2) else xy(2,6)
		local outline=Instance.new("UIStroke");outline.Color=coal;outline.Transparency=.3;outline.Thickness=1;outline.Parent=bar
		table.insert(self.bars,bar)
	end
	self.pick=label(glass,"Interact","",heavy,15,paper);self.pick.Font=heavy;self.pick.TextSize=15
	self.pick.AnchorPoint=Vector2.new(.5,0);self.pick.Position=UDim2.new(.5,0,.5,25);self.pick.Size=xy(300,23)
	self.pick.TextXAlignment=Enum.TextXAlignment.Center;self.pick.TextStrokeTransparency=.18;self.pick.TextStrokeColor3=coal
	self.exit=label(glass,"Door indicator","",mono,15,moss)
	self.exit.Size=xy(164,26);self.exit.AnchorPoint=Vector2.new(.5,.5);self.exit.TextXAlignment=Enum.TextXAlignment.Center
	self.exit.BackgroundTransparency=.13;self.exit.BackgroundColor3=coal
	self.pick.Visible=false;self.exit.Visible=false

	local panel=box(root,"Run desk",coal,.025)
	panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5)
	edge(panel);self.panel=panel;self.panelScale=autoScale(panel)
	local accent=box(panel,"Edge",moss);accent.Size=UDim2.new(1,0,0,4)
	self.cap=put(label(panel,"Menu title","RUN SELECTION",mono,13,moss),20,13,420,21)
	self.title=put(label(panel,"Title","ANTE MOTUM",heavy,42,paper),18,36,466,55)
	self.desc=put(label(panel,"Brief","",normal,15,ash),20,91,466,44);self.desc.TextWrapped=true
	for i,mode in modes do
		local b=button(panel,mode[1])
		b.Modal=true;edge(b)
		local n=label(b,"Shortcut","",mono,13,moss)
		local title=label(b,"Mode",mode[1],heavy,19,paper)
		local body=label(b,"Rules",mode[2],normal,12,ash)
		if i == 1 then
			b.BackgroundColor3=moss
			title.Text="Play Story"
			title.TextColor3=coal
			n.TextColor3=coal
			body.TextColor3=tile
		end
		body.TextWrapped=true
		self.modes[i]={button=b,key=n,title=title,body=body}
		b.Activated:Connect(function()activate("Select",mode[1])end)
	end
	local function navButton(name,caption,action)
		local b=button(panel,name)
		b.Modal=true;edge(b)
		local l=label(b,"Caption",caption,heavy,14,paper)
		l.Size=UDim2.fromScale(1,1);l.TextXAlignment=Enum.TextXAlignment.Center
		b.Activated:Connect(function()activate(action)end)
		return b,l
	end
	self.retry,self.retryText=navButton("Replay","Retry","Retry")
	self.menu,self.menuText=navButton("Run selection","Choose mode","Menu")
	self.locker,self.lockerText=navButton("Locker","Locker","Locker")
	self.footer=label(panel,"Footer","",mono,12,ash)
	self.footer.TextWrapped=true
	local primaryTouch=nil
	for _,action in {"Primary","Grab","Throw","Slide"} do
		local b=button(h,"Touch "..action)
		b.BackgroundColor3=if action=="Primary" then moss else coal
		b.BackgroundTransparency=if action=="Primary" then .10 else .2
		edge(b)
		local text=label(b,"Action","",heavy,15,if action=="Primary" then coal else paper)
		text.Size=UDim2.fromScale(1,1);text.TextXAlignment=Enum.TextXAlignment.Center
		self.actions[action]={button=b,label=text}
		b.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.Touch then
				if action=="Primary" then primaryTouch=input end
				activate(action,nil,true)
			end
		end)
		b.InputEnded:Connect(function(input)
			if action=="Primary" and input==primaryTouch then primaryTouch=nil;activate("Release") end
		end)
	end
	Input.TouchEnded:Connect(function(input)
		if input==primaryTouch then primaryTouch=nil;activate("Release") end
	end)
	return self
end

function Interface:layout(size,touch)
	self.touch=touch
	local portrait=size.X<510 and size.Y>size.X
	local width=if portrait then 354 else 514
	local height=if portrait then 430 else 357
	local scale=math.clamp(math.min((size.X-22)/width,((self.field.AbsoluteSize.Y>0 and self.field.AbsoluteSize.Y or size.Y)-14)/height),.48,1.15)
	self.panel.Size=xy(width,height);self.panelScale.Scale=scale
	self.desc.Size=xy(width-40,44)
	self.title.Size=xy(width-36,55)
	for i,t in self.modes do
		local w=if portrait then width-40 else (width-48)/2
		local h=if portrait then 56 else 76
		local x=if portrait then 20 else 20+((i-1)%2)*(w+8)
		local y=if portrait then 142+(i-1)*(h+6) else 142+math.floor((i-1)/2)*(h+8)
		put(t.button,x,y,w,h)
		put(t.key,8,5,34,18)
		put(t.title,if portrait then 42 else 34,4,w-49,25)
		put(t.body,if portrait then 42 else 10,if portrait then 27 else 29,w-(if portrait then 50 else 19),if portrait then 23 else 39)
	end
	local footY=height-44
	put(self.locker,20,footY,98,32)
	put(self.footer,130,footY,width-148,32)
	put(self.retry,20,146,width-40,53)
	put(self.menu,20,207,width-40,49)
	local hs=math.clamp(math.min(size.X/600,size.Y/490),.68,1)
	self.leftScale.Scale=hs;self.rightScale.Scale=hs;self.hintScale.Scale=hs;self.itemScale.Scale=hs
	self.inventory.Position=if touch then UDim2.new(.5,-80*hs,1,-3) else UDim2.new(0,12,1,-13)
	local rowY=if size.Y<480 then 87 else 128
	local bw=if size.X<500 then 59 else 70
	for i,name in {"Primary","Grab","Throw","Slide"} do
		local b=self.actions[name].button
		b.AnchorPoint=Vector2.new(1,1)
		b.Size=xy(bw,44)
		b.Position=UDim2.new(1,-12-((i-1)%2)*(bw+7),1,-rowY-math.floor((i-1)/2)*50)
	end
end

function Interface:update(state)
	local menu=state.phase=="Menu" or state.phase=="Victory" or state.phase=="Defeat"
	self.panel.Visible=menu and not state.locker
	self.field.Visible=not menu and not state.locker
	self.sight.Visible=not menu and state.alive and state.phase=="Playing"
	self.pick.Visible=not menu and state.alive and state.prompt~=""
	self.pick.Text=state.prompt
	self.pick.TextColor3=if state.feedback then orange else paper
	if menu then
		local entry=state.phase=="Menu"
		self.cap.Text=if entry then "RUN SELECTION" else string.upper(state.mode).."  /  RESULTS"
		self.title.Text=if entry then "ANTE MOTUM" elseif state.phase=="Victory" then "Route cleared." else "Run interrupted."
		self.desc.Text=if entry then "Time follows your movement. Stop to line up a punch, take a weapon, or catch your next opening." else string.format("%s   ·   %d eliminations   ·   Endless best %d",state.stage,state.kills,state.best)
		local key=state.input
		local pad={"←","↑","→","↓"}
		for i,t in self.modes do
			t.button.Visible=entry
			t.key.Text=if key=="touch" then "›" elseif key=="pad" then pad[i] else tostring(i)
			t.button.Active=state.leader
			t.button.AutoButtonColor=state.leader
		end
		self.retry.Visible=not entry and state.leader
		self.menu.Visible=not entry and state.leader
		self.retryText.Text=if key=="pad" then "A     Retry" elseif key=="keys" then "R     Retry" else "Retry"
		self.menuText.Text=if key=="pad" then "Y     Choose mode" elseif key=="keys" then "M     Choose mode" else "Choose mode"
		self.lockerText.Text=if key=="keys" then "L   Locker" elseif key=="pad" then "X   Locker" else "Locker"
		self.footer.Text=if not state.leader then "Waiting for the team leader to choose." elseif entry and key=="keys" then "Enter starts Story. 1–4 select a run." elseif entry and key=="pad" then "A starts Story. D-pad selects a run." elseif entry then "Tap a run to begin." else ""
	end
	self.run.Text=if state.mode=="Endless" then string.format("ENDLESS  /  WAVE %02d",state.wave) else string.upper(state.mode)..string.format("   %02d / %02d",state.index,state.count)
	self.stage.Text=state.stage
	self.flow.Text=if state.time<.015 then "TIME HELD" else string.format("TIME   %02d%%",math.round(state.time*100))
	self.level.Size=UDim2.fromScale(math.clamp(state.time,0,1),1)
	self.enemyCount.Text=if state.phase=="Exit" then "Exit open" else string.format("%d %s",state.remaining,if state.remaining==1 then "rival" else "rivals")
	self.tally.Text=string.format("ELIMS  %02d",state.kills)
	self.equip.Text=if state.weapon=="Fists" then "Bare hands" elseif state.weapon=="Prop" then "Throwable" else state.weapon
	self.ammo.Text=if state.weapon=="Fists" then "MELEE" elseif state.weapon=="Prop" then "1" else tostring(state.ammo)
	self.commands.Text=if state.input=="touch" then "Move to advance time" elseif state.input=="pad" then "RT act  X grab  LT throw  B slide" else "Click act  E grab  RMB throw  C slide"
	self.hint.Visible=not menu and state.hint~=""
	local bonus=if state.mode=="Daily" and state.dailyTarget>0 then string.format("%s  %d/%d",state.dailyGoal,state.dailyProgress,state.dailyTarget) else ""
	self.missionPanel.Size=xy(249,if bonus~="" then 109 else 79)
	self.daily.Text=bonus
	self.daily.Visible=bonus~=""
	if menu and state.phase~="Menu" and bonus~="" then self.desc.Text ..= "\n" .. bonus end
	self.hintTitle.Text=state.hintTitle
	self.hintText.Text=state.hint
	local fighting=state.phase=="Playing" and state.alive
	for name,action in self.actions do
		action.button.Visible=state.input=="touch" and state.alive and (fighting or (state.phase=="Exit" and name=="Slide"))
		action.label.Text=if name=="Primary" then (if state.weapon=="Fists" then "PUNCH" elseif state.weapon=="Prop" then "SWING" else "FIRE") elseif name=="Grab" then "TAKE" else string.upper(name)
	end
end

function Interface:aim(spread,confirmed)
	for i,bar in self.bars do
		bar.Position=if i==1 then xy(-spread,0) elseif i==2 then xy(spread,0) elseif i==3 then xy(0,-spread) else xy(0,spread)
		bar.BackgroundColor3=if confirmed then orange else paper
	end
end

return Interface

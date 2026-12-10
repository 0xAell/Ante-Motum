local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Input=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Run=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local StarterGui=game:GetService("StarterGui")
local TextChatService=game:GetService("TextChatService")

local Hands=require(script.Parent:WaitForChild("Hands"))
local Interface=require(script.Parent:WaitForChild("Interface"))
local Soundscape=require(script.Parent:WaitForChild("Soundscape"))
local player=Players.LocalPlayer
player:WaitForChild("PlayerGui")
local net=RS:WaitForChild("Ante")
local command=net:WaitForChild("Input")
local report=net:WaitForChild("Feedback")
-- Collapse chat once on join. Keep Roblox's own toggle, input bar, and
-- channels enabled so teammates can open chat at any time.
task.spawn(function()
	for _=1,25 do
		if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end) then return end
		task.wait(0.15)
	end
end)

local function collapseInitialChat()
	-- Request the initial state once. Roblox may restore a saved preference;
	-- the reserved chat position keeps either state clear of the game HUD.
	pcall(function() StarterGui:SetCore("ChatActive",false) end)
end

local function placeChat()
	local chat=TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if not chat then return end
	local touch=Input.PreferredInput==Enum.PreferredInput.Touch
	-- Reserve the desktop lower-right for chat. Touch actions occupy that
	-- corner, so mobile chat opens along the left side instead.
	chat.HorizontalAlignment=if touch then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
	chat.VerticalAlignment=if touch then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Bottom
	chat.WidthScale=0.78
	chat.HeightScale=0.7
end
placeChat()
TextChatService.ChildAdded:Connect(function(child)
	if child:IsA("ChatWindowConfiguration") then placeChat() end
end)
Input:GetPropertyChangedSignal("PreferredInput"):Connect(placeChat)

local hands=Hands.new()
local held=false
local autoAt=0
local notice,noticeEnd="",0
local confirmEnd,kick=0,0
local briefEnd=0
local menuRequestAt=0
local roomSerial
local pendingLook=true
local lastBody
local lastStage, previousPhase
local viewport,previousInput
local lastSlideFrame,rawFrame,appliedCamera
local slideLean=0
local watched,oldZoom,oldFov
local localAction={}
local function phase() return workspace:GetAttribute("Phase") or "Menu" end
local function menuPhase(name) return name=="Menu" or name=="Defeat" or name=="Victory" end
local function leader() return workspace:GetAttribute("LeaderId")==player.UserId end
local function inputName()
	local kind=Input.PreferredInput
	return if kind==Enum.PreferredInput.Touch then "touch" elseif kind==Enum.PreferredInput.Gamepad then "pad" else "keys"
end
local function blocked() return GuiService.MenuIsOpen or Input:GetFocusedTextBox()~=nil end
local function handle(action,selection,pressed)
	if action=="Release" then held=false;return end
	local current=phase()
	if blocked() or player:GetAttribute("LockerOpen") then return end
	if menuPhase(current) then
		if action=="Locker" then player:SetAttribute("LockerOpen",true);held=false;return end
		if not leader() or os.clock()<menuRequestAt then return end
		if current=="Menu" and action=="Select" then
			menuRequestAt=os.clock()+.24
			command:FireServer("Select",selection or "Story")
		elseif current~="Menu" and (action=="Menu" or action=="Retry") then
			menuRequestAt=os.clock()+.24
			command:FireServer(action)
		end
		return
	end
	if not player:GetAttribute("Alive") or (current~="Playing" and (current~="Exit" or action~="Slide")) then return end
	local cam=workspace.CurrentCamera
	if not cam then return end
	local dir=cam.CFrame.LookVector
	if action=="Slide" then
		local char=player.Character
		local human=char and char:FindFirstChildOfClass("Humanoid")
		if human and human.MoveDirection.Magnitude>.08 then dir=human.MoveDirection end
		local flat=Vector3.new(dir.X,0,dir.Z)
		if flat.Magnitude<.02 then return end
		dir=flat.Unit
	end
	if action=="Primary" and pressed then held=true end
	if action~="Primary" and action~="Grab" and action~="Throw" and action~="Slide" then return end
	local now=os.clock()
	if now < (localAction[action] or 0) then return end
	localAction[action]=now+.055
	if action=="Primary" then autoAt=now+.136 end
	command:FireServer(action,dir)
end

local hud=Interface.new(player,handle)
collapseInitialChat()
local bindings={
	Primary={Enum.UserInputType.MouseButton1,Enum.KeyCode.ButtonR2},
	Throw={Enum.UserInputType.MouseButton2,Enum.KeyCode.Q,Enum.KeyCode.ButtonL2},
	Grab={Enum.KeyCode.E,Enum.KeyCode.F,Enum.KeyCode.ButtonX},
	Slide={Enum.KeyCode.C,Enum.KeyCode.LeftControl,Enum.KeyCode.ButtonB},
}
for action,keys in bindings do
	CAS:BindActionAtPriority("Ante field "..action,function(_,state)
		if action=="Primary" and state~=Enum.UserInputState.Begin then
			if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then held=false end
		end
		if menuPhase(phase()) or player:GetAttribute("LockerOpen") or blocked() then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then handle(action,nil,true) end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+2,table.unpack(keys))
end
local menuKeys={
	{Enum.KeyCode.One,Enum.KeyCode.DPadLeft,"Select","Story"},
	{Enum.KeyCode.Two,Enum.KeyCode.DPadUp,"Select","Professional"},
	{Enum.KeyCode.Three,Enum.KeyCode.DPadRight,"Select","Endless"},
	{Enum.KeyCode.Four,Enum.KeyCode.DPadDown,"Select","Daily"},
	{Enum.KeyCode.Return,Enum.KeyCode.ButtonA,"Default"},
	{Enum.KeyCode.M,Enum.KeyCode.ButtonY,"Menu"},
	{Enum.KeyCode.L,Enum.KeyCode.ButtonX,"Locker"},
	{Enum.KeyCode.R,nil,"Retry"},
}
for i,keys in menuKeys do
	local function activate(_,state)
		if not menuPhase(phase()) or blocked() or player:GetAttribute("LockerOpen") then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then
			local action=keys[3]
			if action=="Default" then action=if phase()=="Menu" then "Select" else "Retry" end
			handle(action,keys[4])
		end
		return Enum.ContextActionResult.Sink
	end
	if keys[2] then CAS:BindActionAtPriority("Ante menu "..i,activate,false,Enum.ContextActionPriority.High.Value+3,keys[1],keys[2])
	else CAS:BindActionAtPriority("Ante menu "..i,activate,false,Enum.ContextActionPriority.High.Value+3,keys[1]) end
end
Input.WindowFocusReleased:Connect(function()held=false end)
GuiService.MenuOpened:Connect(function()held=false end)
player:GetAttributeChangedSignal("FinishColor"):Connect(function()hands:finish(player:GetAttribute("FinishColor"))end)
hands:finish(player:GetAttribute("FinishColor"))

local function focusUI()
	local free=menuPhase(phase()) or player:GetAttribute("LockerOpen")==true
	Input.MouseIconEnabled=free
	player.CameraMode=if free then Enum.CameraMode.Classic else Enum.CameraMode.LockFirstPerson
	if free then held=false;Input.MouseBehavior=Enum.MouseBehavior.Default end
end
player:GetAttributeChangedSignal("LockerOpen"):Connect(focusUI)
workspace:GetAttributeChangedSignal("Phase"):Connect(focusUI)
focusUI()

local function watchTeammate(camera,down)
	if down then
		local other=watched
		if not other or other.Parent~=Players or not other:GetAttribute("Alive") or not other.Character then
			other=nil
			for _,candidate in Players:GetPlayers() do
				if candidate~=player and candidate:GetAttribute("Alive") and candidate.Character and candidate.Character:FindFirstChildOfClass("Humanoid") then
					other=candidate
					break
				end
			end
		end
		local subject=other and other.Character and other.Character:FindFirstChildOfClass("Humanoid")
		if subject then
			if oldZoom==nil then oldZoom,oldFov=player.CameraMinZoomDistance,camera.FieldOfView end
			watched=other
			player.CameraMode=Enum.CameraMode.Classic
			player.CameraMinZoomDistance=math.min(8,player.CameraMaxZoomDistance)
			camera.CameraType=Enum.CameraType.Custom
			camera.CameraSubject=subject
			return other.DisplayName
		end
	end
	if oldZoom~=nil then
		player.CameraMinZoomDistance=oldZoom
		camera.FieldOfView=oldFov
		local mine=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if mine then camera.CameraSubject=mine end
		watched,oldZoom,oldFov=nil,nil,nil
		focusUI()
	end
	return nil
end

local function grabPrompt(camera,stage)
	local encounter=workspace:FindFirstChild("AnteFight")
	local holds=encounter and encounter:FindFirstChild("Pickups")
	if not holds then return "" end
	local char=player.Character
	local head=char and char:FindFirstChild("Head")
	local origin=if head then head.Position else camera.CFrame.Position
	local forward=camera.CFrame.LookVector
	local room=workspace:FindFirstChild(stage)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances=if room then {room} else {}
	local closest,metric=nil,math.huge
	for _,unit in holds:GetChildren() do
		if not unit:IsA("Model") or not unit.PrimaryPart then continue end
		local delta=unit:GetPivot().Position-origin
		local length=delta.Magnitude
		local reach=if unit:GetAttribute("Airborne") then 10 else 7.5
		if length>reach then continue end
		local alignment=if length<.05 then 1 else delta.Unit:Dot(forward)
		local weight=length+2*(1-alignment)
		if alignment<-.3 or weight>=metric then continue end
		if room and length>.1 and workspace:Raycast(origin,delta.Unit*(length-.08),params) then continue end
		closest,metric=unit,weight
	end
	if not closest then return "" end
	local button=if inputName()=="touch" then "TAKE" elseif inputName()=="pad" then "X" else "E"
	local verb=if closest:GetAttribute("Airborne") then "Catch " else "Take "
	local gear=closest:GetAttribute("Weapon") or "item"
	return button.."   "..verb..(if gear=="Prop" then "throwable" else gear)
end

local feedbackText={
	Grab="EQUIPPED",Catch="CAUGHT",Dry="EMPTY  ·  THROW IT",Stagger="STAGGERED",
	Disarm="DISARMED",Shatter="CLEAR HIT",Intercept="INTERCEPTED",Down="DOWN",Clear="ROOM CLEAR",
}
report.OnClientEvent:Connect(function(kind,position,detail,subject)
	local mine=subject==player
	if mine then
		hands:act(kind)
		if kind=="Shot" or kind=="Punch" then kick=1 end
		if kind=="Stagger" or kind=="Shatter" or kind=="Disarm" or kind=="Intercept" then confirmEnd=os.clock()+.2 end
	end
	if (mine or kind=="Clear") and feedbackText[kind] then
		notice=feedbackText[kind];noticeEnd=os.clock()+.55
	end
	Soundscape.play(kind,position,mine or kind=="Clear",detail)
end)

local function nav(camera,dest)
	local marker=hud.exit
	local view,seen=camera:WorldToViewportPoint(dest)
	local size=camera.ViewportSize
	local delta=dest-camera.CFrame.Position
	if delta.Magnitude<.2 then marker.Visible=false;return end
	local edgeX,edgeY=math.min(92,size.X*.23),math.min(86,size.Y*.24)
	local x,y
	if seen then
		x=math.clamp(view.X,edgeX,size.X-edgeX);y=math.clamp(view.Y,edgeY,size.Y-edgeY)
	else
		local relative=camera.CFrame:VectorToObjectSpace(delta.Unit)
		local dx,dy=relative.X,-relative.Y
		if math.abs(dx)+math.abs(dy)<.05 then dx=1 end
		local norm=math.max(math.abs(dx),math.abs(dy),.01)
		x=size.X*.5+(size.X*.5-edgeX)*dx/norm
		y=size.Y*.5+(size.Y*.5-edgeY)*dy/norm
	end
	marker.Position=UDim2.fromOffset(x,y)
	marker.Text=string.format("EXIT   %d studs",math.floor(delta.Magnitude+.5))
	marker.Visible=true
end
local function refresh(camera)
	local p=phase()
	local input=inputName()
	if camera.ViewportSize~=viewport or input~=previousInput then
		viewport,previousInput=camera.ViewportSize,input
		hud:layout(viewport,input=="touch")
	end
	local title=workspace:GetAttribute("StageTitle") or ""
	local serial=workspace:GetAttribute("RoomSerial")
	if serial~=roomSerial or title~=lastStage or player.Character~=lastBody or (p=="Playing" and previousPhase~="Playing") then
		pendingLook=true;held=false;briefEnd=os.clock()+4
		roomSerial,lastStage,lastBody=serial,title,player.Character
	end
	previousPhase=p
	local alive=player:GetAttribute("Alive")==true
	local watching=watchTeammate(camera,not alive and (p=="Playing" or p=="Exit"))
	local hintTitle,hint="",""
	if not alive and (p=="Playing" or p=="Exit") then
		hintTitle=if watching then "Watching " .. watching else "You’re down"
		hint=if player:GetAttribute("SquadSeat")==0 then "You join when a squad slot opens." else "You rejoin the squad in the next room."
	elseif p=="Exit" then hintTitle="Door open";hint="Follow the exit marker to continue."
	elseif p=="Playing" and os.clock()<briefEnd then
		hintTitle=title
		hint=workspace:GetAttribute("Brief") or ""
		if (workspace:GetAttribute("StageIndex") or 1)==1 then
			hint=if input=="touch" then "Drag to aim. PUNCH at close range. TAKE a dropped weapon." elseif input=="pad" then "Right stick aims. RT punches up close. X takes a dropped weapon." else "WASD moves. Click to punch up close. E takes a dropped weapon."
		end
	end
	local fresh=os.clock()<noticeEnd
	local prompt=if fresh then notice elseif p=="Playing" and alive then grabPrompt(camera,title) else ""
	hud:update({
		phase=p,mode=workspace:GetAttribute("Mode") or "Story",stage=title,alive=alive,leader=leader(),input=input,
		locker=player:GetAttribute("LockerOpen")==true,index=workspace:GetAttribute("StageIndex") or 1,count=workspace:GetAttribute("StageCount") or 5,
		wave=workspace:GetAttribute("Wave") or 1,time=workspace:GetAttribute("TimeScale") or 0,remaining=workspace:GetAttribute("Remaining") or 0,
		dailyGoal=workspace:GetAttribute("DailyGoal") or "",dailyProgress=workspace:GetAttribute("DailyProgress") or 0,
		dailyTarget=workspace:GetAttribute("DailyTarget") or 0,kills=player:GetAttribute("Kills") or 0,best=player:GetAttribute("Best") or 0,weapon=player:GetAttribute("Weapon") or "Fists",
		ammo=player:GetAttribute("Ammo") or 0,prompt=prompt,feedback=fresh,hint=hint,hintTitle=hintTitle,
	})
end

Run:BindToRenderStep("Restore Ante camera",Enum.RenderPriority.Camera.Value-1,function()
	if appliedCamera and appliedCamera==workspace.CurrentCamera and appliedCamera.CFrame==lastSlideFrame then appliedCamera.CFrame=rawFrame end
	appliedCamera=nil
end)
local refreshIn=0
Run:BindToRenderStep("Ante field",Enum.RenderPriority.Camera.Value+2,function(dt)
	local cam=workspace.CurrentCamera
	if not cam then return end
	refreshIn-=dt
	if refreshIn<=0 then refreshIn=.09;refresh(cam) end
	local p=phase()
	local active=not menuPhase(p) and player:GetAttribute("Alive")==true and not player:GetAttribute("LockerOpen")
	local char=player.Character
	local human=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if active and pendingLook and human and root then
		local look=workspace:GetAttribute("EntryLook")
		if typeof(look)=="Vector3" and look.Magnitude>.1 then
			local flat=Vector3.new(look.X,0,look.Z)
			if flat.Magnitude>.05 then
				local eye=cam.CFrame.Position
				cam.CFrame=CFrame.lookAt(eye,eye+flat.Unit)
				pendingLook=false
			end
		end
	end
	slideLean+=((if active and player:GetAttribute("Sliding")==true then 1 else 0)-slideLean)*(1-math.exp(-dt*16))
	if active and slideLean>.002 and cam.CameraType==Enum.CameraType.Custom then
		appliedCamera,rawFrame=cam,cam.CFrame
		lastSlideFrame=rawFrame*CFrame.new(0,-.42*slideLean,0)*CFrame.Angles(0,0,math.rad(-3.8)*slideLean)
		cam.CFrame=lastSlideFrame
	end
	local weapon=player:GetAttribute("Weapon") or "Fists"
	if active and held and weapon=="Auto" and (player:GetAttribute("Ammo") or 0)>0 and os.clock()>=autoAt then handle("Primary") end
	kick*=math.exp(-dt*14)
	hud:aim(7+kick*8,os.clock()<confirmEnd)
	local dest=workspace:GetAttribute("ExitPosition")
	if active and p=="Exit" and typeof(dest)=="Vector3" then nav(cam,dest) else hud.exit.Visible=false end
	hands:update(cam,dt,active,if human then human.MoveDirection.Magnitude else 0,player:GetAttribute("Sliding")==true,weapon)
end)

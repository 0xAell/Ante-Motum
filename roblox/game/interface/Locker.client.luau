local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("Ante")
local finishes = require(net:WaitForChild("Finishes"))
local kits = require(net:WaitForChild("Kits"))

local ink = Color3.fromRGB(19, 23, 28)
local panel = Color3.fromRGB(34, 41, 47)
local tile = Color3.fromRGB(47, 56, 61)
local paper = Color3.fromRGB(232, 235, 229)
local dim = Color3.fromRGB(181, 192, 190)
local mint = Color3.fromRGB(100, 215, 208)

local gui = Instance.new("ScreenGui")
gui.Name = "FinishLocker"
gui.DisplayOrder = 75
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className, name, parent, size, position, color)
	local item = Instance.new(className)
	item.Name, item.Size, item.Position = name, size, position
	item.BackgroundColor3 = color or ink
	item.BackgroundTransparency = if color then 0 else 1
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

local function caption(parent, name, message, size, position, fontSize, tint, bold)
	local label = make("TextLabel", name, parent, size, position)
	label.Text = message
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	label.TextSize, label.TextColor3 = fontSize, tint
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local callbacks = {}
local function button(parent, name, message, size, position, clicked)
	local b = make("TextButton", name, parent, size, position, tile)
	b.Text, b.Font, b.TextSize, b.TextColor3 = message, Enum.Font.GothamBold, 15, paper
	b.Activated:Connect(clicked)
	callbacks[b] = clicked
	return b
end

local shade = make("Frame", "Backdrop", gui, UDim2.fromScale(1,1), UDim2.new(), ink)
shade.BackgroundTransparency = 0.13
shade.Active = true
local card = make("Frame", "Locker", shade, UDim2.new(1,-20,1,-16), UDim2.fromScale(0.5,0.5), panel)
card.AnchorPoint = Vector2.new(0.5,0.5)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(460, 507)
limit.Parent = card
make("Frame", "Rule", card, UDim2.new(1,0,0,3), UDim2.new(), mint)
caption(card, "Heading", "LOCKER", UDim2.new(0.46,0,0,41), UDim2.fromOffset(14,7), 25, paper, true)
local balance = caption(card, "Balance", "", UDim2.new(0.49,-10,0,38), UDim2.new(0.51,-4,0,8), 15, mint, true)
balance.TextXAlignment = Enum.TextXAlignment.Right

local scroller = make("ScrollingFrame","Items",card,UDim2.new(1,-28,1,-162),UDim2.fromOffset(14,103))
scroller.ScrollBarThickness = 4
scroller.ScrollBarImageColor3 = mint
scroller.ScrollingDirection = Enum.ScrollingDirection.Y
scroller.CanvasSize = UDim2.new()
local function leave() player:SetAttribute("LockerOpen", false) end
local back = button(card,"Back","BACK",UDim2.new(1,-28,0,44),UDim2.new(0,14,1,-51),leave)

local pages, tabs, lengths, lists = {}, {}, {}, {}
local active, order, openedAt = "Finishes", {}, 0
local chooseTab
for i, name in {"Finishes", "Kits"} do
	local x = (i - 1) * 0.5
	tabs[name] = button(card,name.."Tab",string.upper(name),UDim2.new(0.5,-16,0,44),
		UDim2.new(x,i == 1 and 14 or 2,0,50),function() chooseTab(name) end)
	local page = make("Frame",name,scroller,UDim2.new(1,-7,0,1),UDim2.new())
	pages[name], lists[name] = page, {}
end

local function paneHeight(name, height)
	lengths[name] = height
	pages[name].Size = UDim2.new(1,-7,0,height)
end

local function row(page, id, y, height, onClick)
	local b = button(pages[page],id,"",UDim2.new(1,0,0,height),UDim2.fromOffset(0,y),onClick)
	table.insert(lists[page], b)
	return b
end

local finishRows, kitStates = {}, {}
for i, item in finishes do
	local b=row("Finishes",item.id,(i-1)*49,45,function()
		net.Locker:FireServer("Finish",item.id)
	end)
	make("Frame","Swatch",b,UDim2.fromOffset(10,45),UDim2.new(),item.color)
	finishRows[i]=b
end
local caseY=#finishes*49
local case=row("Finishes","Case",caseY,45,function() net.Locker:FireServer("Case") end)
caption(pages.Finishes,"CaseDescription","Cases award one unowned finish.",UDim2.new(1,0,0,26),
	UDim2.fromOffset(2,caseY+47),13,dim,false)
local grant=row("Finishes","DailyReward",caseY+80,45,function() net.Locker:FireServer("DailyReward") end)
paneHeight("Finishes",caseY+130)

for i, item in kits do
	local b=row("Kits",item.id,(i-1)*77,72,function()
		net.Locker:FireServer("Kit",item.id)
	end)
	caption(b,"Name",item.id,UDim2.new(0.55,-10,0,24),UDim2.fromOffset(12,5),17,paper,true)
	local state=caption(b,"Status","",UDim2.new(0.45,-10,0,24),UDim2.new(0.55,-2,0,5),13,mint,true)
	state.TextXAlignment=Enum.TextXAlignment.Right
	kitStates[i]=state
	local description=caption(b,"Ability",item.description,UDim2.new(1,-24,0,34),UDim2.fromOffset(12,30),14,dim,false)
	description.TextWrapped=true
	description.TextYAlignment=Enum.TextYAlignment.Top
end
paneHeight("Kits",#kits*77)

local function itemState(equipped, owned, item)
	if equipped == item.id then return "EQUIPPED" end
	if owned or item.price == 0 then return "EQUIP" end
	return string.format("%d CREDITS",item.price)
end

local function draw()
	local credits=player:GetAttribute("Credits") or 0
	balance.Text=string.format("%d CREDITS",credits)
	local today=math.floor(workspace:GetServerTimeNow()/86400)
	grant.Text=if (player:GetAttribute("LastClaimDay") or -1)>=today then "DAILY REWARD CLAIMED" else "CLAIM DAILY REWARD  /  +3 CREDITS"
	local allOwned=true
	for i, item in finishes do
		local owned=player:GetAttribute("Owns"..item.id) or item.price == 0
		local state=itemState(player:GetAttribute("Finish") or "Paper",owned,item)
		finishRows[i].Text=string.upper(item.id).."   /   "..state
		allOwned=allOwned and owned
	end
	case.Text=if allOwned then "COLLECTION COMPLETE" else "OPEN CASE  /  3 CREDITS"
	for i, item in kits do
		local owned=player:GetAttribute("OwnsKit"..item.id)
		kitStates[i].Text=itemState(player:GetAttribute("Kit") or "Striker",owned,item)
		kitStates[i].TextColor3=if owned or credits >= item.price then mint else dim
	end
end

chooseTab=function(name)
	active=name
	for page, frame in pages do
		frame.Visible=page==name
		tabs[page].BackgroundColor3=if page==name then mint else tile
		tabs[page].TextColor3=if page==name then ink else paper
	end
	scroller.CanvasSize=UDim2.fromOffset(0,lengths[name])
	scroller.CanvasPosition=Vector2.zero
	order={tabs[name],table.unpack(lists[name])}
	table.insert(order,back)
	for i, b in order do
		b.NextSelectionUp=order[math.max(1,i-1)]
		b.NextSelectionDown=order[math.min(#order,i+1)]
	end
	for _, b in tabs do
		b.NextSelectionLeft=tabs.Finishes
		b.NextSelectionRight=tabs.Kits
		b.NextSelectionDown=lists[name][1]
	end
	if gui.Enabled and Input.PreferredInput ~= Enum.PreferredInput.Touch then
		GuiService.SelectedObject=tabs[name]
	end
end

local function navigate(_, state, input)
	if not gui.Enabled or Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
	local key=input.KeyCode
	local selected=GuiService.SelectedObject
	if key==Enum.KeyCode.Q or key==Enum.KeyCode.ButtonL1 then chooseTab("Finishes")
	elseif key==Enum.KeyCode.E or key==Enum.KeyCode.ButtonR1 then chooseTab("Kits")
	elseif key==Enum.KeyCode.Left or key==Enum.KeyCode.DPadLeft then chooseTab("Finishes")
	elseif key==Enum.KeyCode.Right or key==Enum.KeyCode.DPadRight then chooseTab("Kits")
	elseif key==Enum.KeyCode.Up or key==Enum.KeyCode.Down or key==Enum.KeyCode.DPadUp or key==Enum.KeyCode.DPadDown then
		local index=table.find(order, selected) or 1
		local step=if key==Enum.KeyCode.Up or key==Enum.KeyCode.DPadUp then -1 else 1
		index=math.clamp(index+step,1,#order)
		GuiService.SelectedObject=order[index]
	elseif (key==Enum.KeyCode.Return or key==Enum.KeyCode.ButtonA) and callbacks[selected] then callbacks[selected]()
	elseif key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Backspace or key==Enum.KeyCode.L then
		if key~=Enum.KeyCode.L or os.clock()-openedAt>0.2 then leave() end
	end
	return Enum.ContextActionResult.Sink
end

GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local selected=GuiService.SelectedObject
	if not gui.Enabled or not selected or not selected:IsDescendantOf(scroller) then return end
	local top=selected.AbsolutePosition.Y-scroller.AbsolutePosition.Y
	local bottom=top+selected.AbsoluteSize.Y-scroller.AbsoluteSize.Y
	if top<0 or bottom>0 then
		scroller.CanvasPosition=Vector2.new(0,math.max(0,scroller.CanvasPosition.Y+(if top<0 then top else bottom)))
	end
end)

local function show()
	gui.Enabled=player:GetAttribute("LockerOpen")==true
	Actions:UnbindAction("AnteLockerNavigation")
	if gui.Enabled then
		openedAt=os.clock()
		draw()
		chooseTab(active)
		Actions:BindActionAtPriority("AnteLockerNavigation",navigate,false,3100,
			Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.Up,Enum.KeyCode.Down,
			Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadRight,Enum.KeyCode.DPadUp,Enum.KeyCode.DPadDown,
			Enum.KeyCode.Return,Enum.KeyCode.ButtonA,Enum.KeyCode.L,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1,Enum.KeyCode.ButtonB,Enum.KeyCode.Backspace)
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(card) then
		GuiService.SelectedObject=nil
	end
end
player.AttributeChanged:Connect(function(key)
	if key=="LockerOpen" then show() elseif gui.Enabled then draw() end
end)
workspace:GetAttributeChangedSignal("Phase"):Connect(function()
	if workspace:GetAttribute("Phase")=="Playing" then leave() end
end)
show()

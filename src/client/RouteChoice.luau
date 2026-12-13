-- The route signs compare the next two floors. They are labels, so touches
-- still reach the camera and the movement stick while a player reads them.
local RouteChoice = {}
local at = UDim2.fromOffset
local paper = Color3.fromRGB(246,245,239)
local blue = Color3.fromRGB(142,230,255)
local amber = Color3.fromRGB(255,171,54)
local mint = Color3.fromRGB(111,255,213)
local violet = Color3.fromRGB(208,159,255)

-- The lintel has the contract name. Explain its effect at the decision.
local effects = {
	relay="CHAIN HITS", rush="FASTER VOLLEYS", glass="EXTRA GLASS",
	dry="ARMORED COPIES", split="TRIPLE SHOTS", swift="WAVES OVERLAP",
}

local function bounds(size,touch)
	if not touch or (size.Y>=760 and size.X<880) then
		return math.min(210,math.floor((size.X-32)/2)), 0, if touch then 240 else 20, 4
	end
	-- The movement pad ends at x=119 and Jump starts 213 px from the
	-- right. Leave the whole strip between them for the two signs.
	if size.X>=540 then
		return math.min(210,math.floor((size.X-350)/2)), -47, 14, 4
	end
	-- On short screens the Aim button sits beside the right sign.
	-- Leave a channel for the reticle on the smallest landscape layout.
	if size.Y<540 and size.X>=400 then
		return math.floor(size.X/2-96), -34, 165, 54
	end
	return math.floor((size.X-92)/2), -32, 165, 4
end

local function row(label,w,y,h,text,limit)
	local chars=utf8.len(text) or #text
	local split=text:find("\n",1,true)
	if split then chars=math.max(utf8.len(text,1,split-1) or 0,utf8.len(text,split+1) or 0) end
	label.Size,label.Position=at(w,h),at(0,y)
	label.TextSize=math.clamp(math.floor((w-7)*1.6/chars),10,limit)
	label.Text=text
end

local function describe(panel,gate,loot,width,short,vault)
	local compact=width<182
	local route=if gate.risk then "2× POINTS" else "SAFER"
	local effect=effects[gate.rule] or string.upper(gate.label)
	local rule=route..(if compact then "\n" else " / ")..effect
	local top=if short and width<152 then 19 elseif short then 22 elseif compact then 25 else 29
	local line=if short and width<152 then 13 elseif short then 15 elseif compact then 17 else 21
	local y=top+(if compact then line*2 else line)
	row(panel.rule,width,top,y-top,rule,if compact then 12 else 14)
	panel.rule.TextColor3=if gate.risk then amber else blue
	panel.item.Visible=loot~=nil
	panel.rarity.Visible=gate.job~=nil
	if loot then
		local gain,forecast,upgrade=vault:forecast(loot)
		local marks=if width<118 then " MK" elseif loot.grade==1 then " MARK" else " MARKS"
		local text=loot.name.." +"..gain..marks.."\n"..forecast
		panel.item.TextColor3=if upgrade then mint elseif loot.grade==1 then blue elseif loot.grade==2 then violet else amber
		panel.item.Font=if compact then Enum.Font.Code else Enum.Font.GothamBold
		row(panel.item,width,y,line*2,text,if compact then 12 else 14)
		y+=line*2
	end
	local job=gate.job
	if job then
		-- A fan of two is one achievement. Asking for it twice would
		-- misstate the actual bestFan threshold.
		local goal=if job.target==1 or job.stat=="bestFan" then job.label else job.target.." "..job.label
		if width<110 and job.stat=="criticals" then goal=job.target.." PRECISION" end
		local text=if width<152 then goal else "STAMP / "..goal
		row(panel.rarity,width,y,line,text,if compact then 12 else 13)
		panel.rarity.TextColor3=paper
		y+=line
	end
	panel.frame.Size=at(width,y+4)
end

function RouteChoice.show(hud,size,run,device)
	local sim,level=run.sim,run.level
	local selected=if sim.gateShot then sim.gateShot.door else hud.gate
	local width,offset,bottom,gap=bounds(size,device=="touch")
	local short=size.Y<600
	for i,gate in level.gates do
		local panel=hud.routes[i]
		local locked=selected==i
		local power=locked and (if sim.gateShot then sim.gateShot.power else hud.gateCenter and level.gatePower)
		local color=if power then mint elseif gate.risk then amber else blue
		local loot=level.offers and level.offers.doors[i]
		local marks=if loot then run.vault.marks[loot.id] else nil
		if panel.marks~=marks or panel.gate~=gate or panel.loot~=loot or panel.viewport~=size or panel.device~=device then
			panel.gate,panel.loot,panel.viewport,panel.device=gate,loot,size,device
			panel.frame.Position=UDim2.new(.5,offset+(if i==1 then -gap else gap),1,-bottom)
			panel.marks=marks
			describe(panel,gate,loot,width,short,run.vault)
			panel.locked=nil
		end
		if panel.selected~=selected or panel.tint~=color or panel.locked==nil then
			panel.selected,panel.tint,panel.locked=selected,color,locked
			panel.rail.BackgroundColor3=color
			panel.frame.BackgroundTransparency=if selected and not locked then .32 else .06
			panel.rail.Size=UDim2.new(1,0,0,if locked then 5 else 3)
			panel.title.TextColor3=if locked then color else paper
			local name=string.upper(gate.title)
			local title=if locked then "‹ "..name.." ›" elseif i==1 then "‹ "..name else name.." ›"
			row(panel.title,width,5,panel.rule.Position.Y.Offset-5,title,if width<152 then 12 elseif width<192 then 14 else 16)
		end
	end
	if size.X<880 then hud.score.Visible,hud.fold.Visible,hud.ammo.Visible=false,false,false end
end

return RouteChoice

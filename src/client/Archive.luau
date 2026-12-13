-- Personnel keeps the original card. Pinning one takes a copy into
-- the next Night Shift room. Everything here shares one paper surface.
local Card = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local Archive = {}
Archive.__index = Archive

local rgb,at=Color3.fromRGB,UDim2.fromOffset
local ink,office,jade=rgb(15,18,23),rgb(9,46,49),rgb(31,77,75)
local paper,rule,grey=rgb(245,242,229),rgb(203,211,198),rgb(164,182,182)
local mint,brass,slate=rgb(120,245,201),rgb(255,193,73),rgb(34,43,49)
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local bold,heavy=Enum.Font.GothamBold,Enum.Font.GothamBlack

-- Luggage labels from the eight desks. Merge adjacent bits into strips
-- and reuse them when a new file slides into view.
local labels={
	{"..######..",".##....##.",".########.",".#......#.",".#......#.",".########.",".##.##.##.",".########.",".##....##.",".........."},
	{"....##....","..######..",".#..##..#.",".#..##..#.",".########.",".##.##.##.","..######..","..#....#..",".########.","#........#"},
	{".#..#..#..","..........",".#..#..#..","#########.","#..#..#.#.","#########.","#.......#.","#########.","..........","##########"},
	{"..###.....",".#...#....","#..#..#...","#.....#...","#.....##..",".#...####.","..###..###",".....##.##","......##.#",".......##."},
	{"..#..#....",".#..#.....","..#..#....","..........","#########.","#######..#","#######..#",".########.","..####....","#########."},
	{"..........","##########","#.#.##.#.#","##########","#...##...#","#...##...#","##########","#.#.##.#.#","##########",".........."},
	{"........#.","......##..","....##....","..##......","##########","#.....#..#","##########","#.#.#.####","#.#.#.#..#","##########"},
	{"..#####...",".#....##..",".#.##..##.",".#......#.",".#.####.#.",".#......#.",".#.####.#.",".#......#.",".#.##.#.#.",".########."},
}

local function printLabel(self,id,color)
	local n=0
	for row,line in labels[id] do
		for first,run in line:gmatch("()(#+)") do
			n+=1
			local p=self.strips[n]
			if not p then
				p=self.block(self.tile,"Print",0,0,0,0,color)
				self.strips[n]=p
			end
			p.Visible,p.BackgroundColor3=true,color
			p.Position,p.Size=at(18+(first-1)*8,18+(row-1)*8),at(#run*8,8)
		end
	end
	for i=n+1,#self.strips do self.strips[i].Visible=false end
end

function Archive.new(veil,send,block,text,button)
	local root=block(veil,"Personnel",0,0,960,508)
	root.AnchorPoint,root.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
	local self=setmetatable({root=root,block=block,strips={},holes={},tabs={}},Archive)
	self.scale=Instance.new("UIScale")
	self.scale.Parent=root

	for i=0,1 do block(root,"Hour",5+14*i,6,8,26,paper,17.5) end
	block(root,"Period",32,24,8,8,brass)
	text(root,"Heading",55,0,340,40,32,paper,"TIMECARDS",nil,heavy)
	self.status=text(root,"Status",354,0,194,40,15,grey,nil,right)
	local card=block(root,"Stock",0,60,548,448,paper)
	self.card=card
	self.band=block(card,"Header",0,0,548,48,mint)
	text(card,"Office",23,0,314,48,16,ink,"OFFICE OF HOURS     /     17:59",nil,bold)
	self.number=text(card,"Serial",337,0,188,48,17,ink,nil,right)
	self.tile=block(card,"Label",23,72,116,116,office)
	self.desk=text(card,"Desk",160,72,366,23,17,jade)
	self.name=text(card,"Name",158,98,368,48,39,ink,nil,nil,heavy)
	self.note=text(card,"Note",160,150,370,35,16,office)
	for i=0,33 do block(card,"Perforation",7+i*16,211,7,2,rule) end
	for _,x in {-8,540} do block(card,"Notch",x,204,16,16,ink,45) end
	text(card,"Rule",23,225,344,32,15,jade,"NIGHT SHIFT    /    FLOOR STAMPS")
	self.stamps=text(card,"Stamped",368,225,157,32,15,office,nil,right)
	for i=1,Card.length do
		local tab=block(card,"Stub",23+(i-1)*102,266,94,102,rule)
		local num=text(tab,"Floor",0,7,94,30,20,jade,string.format("%02d",i),center,bold)
		local mark=block(tab,"Punch",37,55,20,20,paper,45)
		self.holes[i]={root=tab,num=num,mark=mark}
	end
	self.foot=text(card,"Foot",23,387,504,42,16,office)
	-- The drawer moves below the card on a narrow display.
	local drawer=block(root,"Drawer",582,0,378,508)
	self.drawer=drawer
	self.back=button(drawer,send,"To Gear",0,0,185,40,"",paper,slate,14,"cards")
	self.close=button(drawer,send,"Close files",193,0,185,40,"",paper,slate,14,"vault")
	self.progress=text(drawer,"Collection",0,60,250,28,16,grey)
	self.arrows=text(drawer,"Browse",252,60,126,28,15,mint,nil,right)
	for i=1,Card.size do
		local x,y=(i-1)%4*96,96+math.floor((i-1)/4)*58
		local tab=button(drawer,send,"file:"..i,x,y,90,52,string.format("%02d",i),paper,slate,19)
		local line=block(tab,"Index",0,48,90,4,mint)
		local pin=block(tab,"Pin",71,9,9,9,brass,45)
		self.tabs[i]={root=tab,line=line,pin=pin}
	end
	self.title=text(drawer,"Benefit",0,226,380,42,31,paper,nil,nil,heavy)
	self.grant=text(drawer,"Trigger",0,272,380,28,16,mint)
	self.description=text(drawer,"Explanation",0,308,378,64,17,paper)
	self.description.TextWrapped=true
	self.revisit=button(drawer,send,"revisit",0,379,378,50,"",paper,jade,15)
	self.hint=text(drawer,"Policy",0,379,378,50,15,grey)
	self.equip=button(drawer,send,"Pin card",0,442,378,66,"",ink,mint,18,"equip")
	return self
end

local function wrap(line)
	local rows,part={},""
	for word in line:gmatch("%S+") do
		if #part+#word+1>36 then
			table.insert(rows,part)
			part=""
		end
		part=if part=="" then word else part.." "..word
	end
	table.insert(rows,part)
	return table.concat(rows,"\n")
end

function Archive:update(v,run,size,device)
	local id,time=v.file,run.catalogueTime or 0
	local mask=v.cards[id]
	if self.id~=id or not self.root.Visible then self.since=time end
	local slide=math.max(0,1-(time-self.since)/.18)
	if self.slide~=slide then
		self.card.Position=at(0,60+math.floor(13*slide^3))
		self.slide=slide
	end
	self.root.Visible=true
	if self.id==id and self.size==size and self.device==device and self.revision==v.revision
		and self.status.Text==v.status and self.mode==run.mode and self.records==v.records then return end
	self.id,self.size,self.device,self.revision,self.mode,self.records=id,size,device,v.revision,run.mode,v.records
	local portrait=size.X/size.Y<1.05
	local w,h=if portrait then 548 else 960,if portrait then 1044 else 508
	self.root.Size=at(w,h)
	self.drawer.Position=if portrait then at(85,536) else at(582,0)
	self.scale.Scale=math.min(1.56,(size.X-30)/w,(size.Y-44)/h)
	local pad,touch=device=="gamepad",device=="touch"
	local file=Card.file(id)
	local gold,pinned,owned=mask==Card.full,id==v.pinned,mask~=nil
	local accent=if gold then brass elseif owned then mint else rule
	self.band.BackgroundColor3=accent
	self.status.Text=v.status
	self.number.Text=string.format("FILE    %02d / %02d",id,Card.size)
	self.desk.Text="DESK "..file.desk.."    /    "..(if pinned then "PINNED" elseif gold then "GOLD" elseif owned then "ISSUED" else "ON SHIFT")
	self.name.Text=file.name
	self.note.Text=if owned then file.home else file.notes[1]
	printLabel(self,id,accent)
	local count=0
	for i,hole in self.holes do
		local punched=Card.has(mask or 0,i)
		if punched then count+=1 end
		hole.root.BackgroundColor3=if punched then office else rule
		hole.mark.BackgroundColor3=if punched then accent else paper
		hole.num.TextColor3=if punched then paper else jade
	end
	self.stamps.Text=string.format("%d / 5    %s",count,if gold then "GOLD" else "FILED")
	self.foot.Text=if gold then "GOLD   /   Two uses per floor, once per wave."
		elseif owned then "One use per floor. Collect all five for two."
		else "Clock out to file this card, even with zero stamps."
	self.progress.Text=string.format("FILED    %02d / %02d",v:collected(),Card.size)
	self.arrows.Text=if touch then "" elseif pad then "D-PAD   ‹ ›" else "‹  BROWSE  ›"
	for n,tab in self.tabs do
		local selected=n==id
		tab.root.BackgroundColor3=if selected then accent elseif v.cards[n] then jade else slate
		tab.root.TextColor3=if selected then ink elseif v.cards[n] then paper else grey
		tab.line.Visible=not selected and v.cards[n]~=nil
		tab.line.BackgroundColor3=if v.cards[n]==Card.full then brass else mint
		tab.pin.Visible=n==v.pinned
		tab.pin.BackgroundColor3=if selected then ink else brass
	end
	self.back.Text=if touch then "GEAR" elseif pad then "LB    GEAR" else "V    GEAR"
	self.close.Text=if touch then "CLOSE" elseif pad then "B    CLOSE" else "G    CLOSE"
	self.title.Text=file.pass.title
	self.grant.Text=string.upper(file.pass.action.."    /    "..file.pass.grant)
	self.grant.TextColor3=accent
	self.description.Text=wrap(file.pass.description)
	self.revisit.Visible=owned and run.mode=="title"
	self.revisit.Text=(if touch then "" elseif pad then "Y    " else "R    ").."REVISIT    /    VIEW CODE"
	self.hint.Visible=not self.revisit.Visible
	self.hint.Text=if owned then "Revisit this file from the title screen."
		else "Finish this employee’s five floors."
	self.equip.BackgroundColor3=if owned then accent else slate
	self.equip.TextColor3=if owned then ink else grey
	self.equip.Text=if owned then (if touch then "" elseif pad then "A    " else "ENTER    ")
		..(if pinned then "UNPIN CARD" else "PIN FOR NEXT FLOOR")
		else string.format("LOCKED    /    SHIFT %02d",id)
end

return Archive

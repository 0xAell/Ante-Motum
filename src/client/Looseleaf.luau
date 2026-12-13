-- Four loose time sheets per file. A hinge across each page gives the
-- leading edge its own angle, including when sampled backwards.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Paper=require(shared:WaitForChild("Paper"))
local Trace=require(shared:WaitForChild("Trace"))
local Looseleaf={}
Looseleaf.__index=Looseleaf
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local rgb=Color3.fromRGB
local stock={rgb(255,253,236),rgb(186,221,222),rgb(250,243,223),rgb(247,196,115)}
local ink,gold=rgb(19,62,67),rgb(255,165,51)
local ember=rgb(255,83,42)
local first=C(0,0,-.223)
local second=C(0,0,.223)
local header=C(-.19,0,-.341)
local index=C(.421,0,-.322)
local mark=C(-.291,0,.28)*A(0,-.16,0)
local baseOpacity={0,0,0,0,.07}

local function bind(parent,part,desk,i)
	local pose=C(desk.x,desk.y+.058+.019*(Paper.count-i),desk.z)*A(0,desk.yaw,0)
	local function make(name,size,offset,color)
		local sheet=part(parent,name,size,pose*offset,color)
		sheet.CastShadow=false
		return sheet
	end
	local sheet={pose=pose,atRest=pose,fade=0,visible=true}
	sheet.pieces={
		make("Top half",V(1.184,.011,.448),first,stock[i]),
		make("Return slip",V(1.184,.011,.448),second,stock[i]),
		make("Letterhead",V(.645,.013,.073),header,ink),
		make("Date",V(.168,.013,.118),index,if i==4 then ink else gold),
		make("Signature",V(.325,.013,.027),mark,ink),
	}
	sheet.pieces[5].Transparency=baseOpacity[5]
	return sheet
end

function Looseleaf.new(level,parent,part)
	local self=setmetatable({level=level,desks={},moving={},frames={}},Looseleaf)
	local folder=Instance.new("Folder")
	folder.Name,folder.Parent="Loose forms",parent
	for i,p in Paper.layout(level) do
		local desk={root=p,sheets={}}
		self.desks[i]=desk
		part(folder,"Folder",V(1.34,.042,1.02),C(p.x,p.y+.022,p.z)*A(0,p.yaw-.11,0),rgb(211,155,74))
		for j=1,Paper.count do desk.sheets[j]=bind(folder,part,p,j) end
	end
	return self
end

local function pose(self,page,frame,curl)
	local top=frame*A(curl,0,0)
	local bottom=frame*A(-curl,0,0)
	local k=#self.moving
	for i,p in page.pieces do self.moving[k+i]=p end
	local frames=self.frames
	frames[k+1],frames[k+2]=top*first,bottom*second
	frames[k+3],frames[k+4],frames[k+5]=top*header,top*index,bottom*mark
	page.pose=frame
end

local function fade(page,alpha)
	if page.fade==alpha then return end
	page.fade=alpha
	for i,p in page.pieces do
		p.Transparency=alpha+baseOpacity[i]*(1-alpha)
	end
end

function Looseleaf:render(sim,eye,lean,aim)
	local t=sim.renderTime or sim.worldTime
	local states=sim.papers
	if self.state==states and self.lean==lean and self.drafts==sim.drafts then
		if not states or not next(states) then return end
		if self.time==t and self.eye==eye and self.aim==aim then return end
	end
	local changed=self.time~=t or self.state~=states or self.lean~=lean or self.drafts~=sim.drafts
	self.drafts=sim.drafts
	self.time,self.state,self.eye,self.lean,self.aim=t,states,eye,lean,aim
	for i,desk in self.desks do
		local release=states and states[i]
		local new=release~=desk.release
		if new then desk.release=release end
		for j,page in desk.sheets do
			local hidden=lean and (j==2 or j==4)
			local display=not hidden
			local refresh=page.visible~=display or new
			page.visible=display
			if hidden then
				fade(page,1)
				continue
			end
			if not release then
				if refresh then
					pose(self,page,page.atRest,0)
					page.path,page.age,page.gust=nil,nil,nil
					fade(page,0)
				end
				continue
			end
			if refresh or not page.path then
				page.path=Paper.path(self.level,desk.root,release,j)
				page.age=nil
			end
			local path=page.path
			if changed or refresh then
				local age=math.clamp(t-path.delay,0,path.duration)
				local draft=sim.drafts and sim.drafts[(i-1)*Paper.count+j]
				local gust=if draft and t>draft.time and t<draft.time+draft.span then t-draft.time else nil
				if page.age~=age or page.gust~=gust or page.draft~=draft then
					page.age,page.gust,page.draft=age,gust,draft
					local x,y,z,pitch,yaw,roll,curl=Paper.sample(desk.root,path,t,draft)
					pose(self,page,C(x,y,z)*A(0,yaw,0)*A(pitch,0,roll),curl)
				end
			end
			-- Never mask the sight with a frozen page close to the eye.
			local delta=page.pose.Position-eye
			local distance=delta:Dot(delta)
			local alpha=if distance>=7.84 then 0 else math.clamp((2.8-math.sqrt(distance))/.99,0,1)
			if aim and page.age~=0 then
				local depth=aim:Dot(delta)
				if depth>0 then
					local offAxis=distance-depth*depth
					alpha=math.max(alpha,.87*math.clamp((.94-offAxis)/.57,0,1))
				end
			end
			fade(page,alpha)
		end
	end
	if #self.moving>0 then
		workspace:BulkMoveTo(self.moving,self.frames,Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(self.frames)
		table.clear(self.moving)
	end
end

-- Light catches each side of a folded page at a different angle.
-- Only the nearest red flight can tint the paper.
function Looseleaf:light(shot)
	local point=if shot and not shot.evaded then shot.tip.Position else nil
	if self.source==point and (not point or self.shadedAt==self.time) then return end
	self.source,self.shadedAt=point,self.time
	for _,desk in self.desks do
		for j,page in desk.sheets do
			local level=0
			if point and page.visible then
				local delta=point-page.pose.Position
				local distance=delta:Dot(delta)
				if distance<14 and Trace.clearView(self,point,page.pose.Position) then
					level=.64*(1-distance/14)^2
				end
			end
			if level>0 or page.lit then
				for i=1,2 do
					local half=page.pieces[i]
					local power=0
					if level>0 then
						local offset=point-half.CFrame.Position
						local face=math.abs(half.CFrame.UpVector:Dot(offset))/math.max(.12,offset.Magnitude)
						power=level*(.39+.61*face)
					end
					half.Color=stock[j]:Lerp(ember,power)
				end
				page.lit=level>0
			end
		end
	end
end

return Looseleaf

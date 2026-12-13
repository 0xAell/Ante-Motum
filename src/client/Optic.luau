-- The projection stays centered while the housing moves underneath.
-- Each outline has a clear middle, two mirrored halves and at most
-- four strokes per half. Distances are in pixels at 720p.
local Optic={}
Optic.__index=Optic
local at=UDim2.fromOffset
local rgb=Color3.fromRGB
local ink=rgb(20,23,33)
local ice,gold,mint=rgb(113,222,255),rgb(255,196,71),rgb(110,255,206)

-- x, y, length, angle in the right half of the sight.
local forms={
	[0]={{10,-5,6,56},{11.5,0,5,90},{10,5,6,-56},{19,0,6,0}},
	{{10,0,7,-64},{15,0,6,-64},{20,0,4,-64}},
	{{10,-5,8,45},{10,5,8,-45},{20,0,7,0},{25,0,2,90}},
	{{13,-3,10,-21},{12,3,7,-21},{22,-7,3,-21}},
	{{8,-8,6,45},{11,-2,6,76},{10,5,6,-60},{17,-1,5,82}},
	{{10,-2,6,-30},{16,-6,6,-30},{20,-10,3,-60}},
	{{9,3,7,-34},{15,6,5,-34},{21,9,3,-34},{12,-6,5,45}},
}
local tones={[0]=rgb(255,170,231),mint,gold,rgb(211,158,255),rgb(255,127,73),gold,rgb(118,232,255)}

function Optic.new(parent,mark)
	local group=mark(parent,"Projection",ink,0,0,0,0,0)
	group.BackgroundTransparency=1
	group.Visible=false
	local slots={}
	for i=1,8 do
		local rim=mark(group,"Shade",ink,0,0,1,1,0)
		local light=mark(group,"Index",ice,0,0,1,1,0)
		slots[i]={rim=rim,light=light}
	end
	local corners={}
	local pinch=mark(parent,"Intercept",ink,0,0,0,0,0)
	pinch.Visible,pinch.BackgroundTransparency=false,1
	for side=-1,1,2 do
		for vertical=-1,1,2 do
			local angle=side*vertical*42
			local edge=mark(pinch,"Edge",ink,side*10,vertical*2.65,11,4.2,angle)
			local notch=mark(pinch,"Notch",ice,side*10,vertical*2.65,8.5,2,angle)
			table.insert(corners,{edge=edge,notch=notch,side=side,y=vertical*2.65})
		end
	end
	local edges={}
	for side=-1,1,2 do
		local p=mark(parent,if side<0 then "Left ray" else "Right ray",ink,0,0,0,0,0)
		p.Visible,p.BackgroundTransparency=false,1
		local rim=mark(p,"Outline",ink,0,0,7,7,45)
		local light=mark(p,"Light",tones[3],0,0,4,4,45)
		edges[side]={group=p,light=light,rim=rim,ray={}}
	end
	return setmetatable({group=group,slots=slots,edges=edges,pinch=pinch,corners=corners},Optic)
end

local contacts={intercept=ice,crown=rgb(255,238,158),precision=gold,halo=ice,body=rgb(255,94,63)}

-- The two diamonds follow the actual fan. Apply the same
-- view transform as the central mark, even during a turn or recoil.
function Optic:fan(sim,aim,camera,scale,x,y,obscured,targetId)
	local show=sim.weapon=="prism"
		and sim.phase=="play" and not sim.marks and not obscured and sim.ammo>0 and sim.draw==0
	if not show then
		if self.fanVisible then
			self.edges[-1].group.Visible,self.edges[1].group.Visible=false,false
			self.fanVisible=false
		end
		return 0
	end
	local distinct = if targetId then 1 else 0
	local gems=0
	local prior
	self.fanVisible=true
	for side,edge in self.edges do
		local ray,p=edge.ray,edge.group
		sim:fanRay(aim,side,ray)
		local v=camera.CFrame:VectorToObjectSpace(Vector3.new(ray.x,ray.y,ray.z))
		local k=-scale/v.Z
		local dx,dy=math.round(k*v.X)-x,math.round(-k*v.Y)-y
		local clear=math.abs(dx)>13
		if p.Visible~=clear then p.Visible=clear end
		if not clear then continue end
		if edge.x~=dx or edge.y~=dy then
			p.Position=at(dx,dy)
			edge.x,edge.y=dx,dy
		end
		local _,contact,id=sim:alignment(ray)
		if sim:interception(ray) then
			contact="intercept"
			if not sim.corona then id=nil end
		end
		if id and id~=targetId and id~=prior then
			distinct+=1
			if contact=="crown" then gems+=1 end
			prior=id
		end
		local tint=contacts[contact] or tones[3]
		if edge.tint~=tint then
			edge.light.BackgroundColor3=tint
			edge.light.BackgroundTransparency=if contact then 0 else .14
			edge.rim.BackgroundTransparency=if contact then .04 else .43
			edge.tint=tint
		end
	end
	return distinct,gems
end

function Optic:show(sim,size,raised,obscured,hit,contact,beat,span)
	local noon=sim.weapon=="noon"
	local empty=not noon and sim.ammo==0 and not (sim.weapon=="pulse" and sim.chord==3)
	local lined=contact=="intercept" and not obscured and not empty
	self.pinch.Visible=lined
	if lined then
		-- Keep both inward chevrons clear of the approaching tip.
		local radius=math.round(math.max(10,(span or 0)*.76+8))
		if self.pinchRadius~=radius then
			self.pinchRadius=radius
			for _,p in self.corners do
				local pos=at(p.side*radius,p.y)
				p.edge.Position,p.notch.Position=pos,pos
			end
		end
	end
	local visible=raised and not obscured and not empty and not lined and (sim.draw or 0)==0
	if self.group.Visible~=visible then self.group.Visible=visible end
	if not visible then return end
	local frame=if noon then 5 elseif sim.item then sim.item.frame else 0
	local hue=if contacts[contact] then contacts[contact] elseif noon and sim.zenith and sim.zenith%2==1 then ice
		elseif noon or sim.weapon=="bank" then gold
		elseif sim.weapon=="prism" then tones[3]
		elseif sim.overprint then (if sim.counterReady then gold else mint)
		elseif sim.chord==3 then gold else tones[frame]
	-- The last fraction of recovery closes the marks around the
	-- center point. Room time may be stationary for this entire beat.
	local recovery=math.clamp(sim.recovery*7,0,1)
	local lift=math.clamp((1-sim.zoom)/.26,0,1)
	local open=math.floor(math.max(recovery,lift)*16+.5)/16
	local fade=math.max(open,math.clamp(math.round(hit*100)/10,0,1))
	local scale=math.clamp(math.min(size.X/.88,size.Y)/720,.8,1.5)
	if frame~=6 or sim.weapon~="pulse" then beat=nil end
	if frame==self.frame and hue==self.hue and open==self.open and fade==self.fade and scale==self.scale and beat==self.beat then return end
	self.beat=beat
	self.frame,self.hue,self.open,self.fade,self.scale=frame,hue,open,fade,scale
	local shape=forms[frame]
	local width=if scale>1.2 then 3 else 2
	for i,slot in self.slots do
		local spec=shape[math.ceil(i/2)]
		local rim,light=slot.rim,slot.light
		light.Visible,rim.Visible=spec~=nil,spec~=nil
		if not spec then continue end
		local side=if i%2==0 then 1 else -1
		local x=(spec[1]+7*open)*side
		local y=spec[2]*(1+.31*open)
		local pos=at(math.round(x*scale),math.round(y*scale))
		-- Light one mirrored pair with each pulse. The hit color at the
		-- exact center is independent of the rhythm of the burst.
		local active=beat==math.ceil(i/2)
		local len=math.round((spec[3]+(if active then 3 else 0))*scale)
		rim.Size,light.Size=at(len+2,width+2),at(len,width)
		rim.Position,light.Position=pos,pos
		rim.Rotation,light.Rotation=spec[4]*side,spec[4]*side
		rim.BackgroundTransparency=if active then .08 else .32+.51*fade
		light.BackgroundColor3=if active then (if beat==3 then gold else ice) else hue
		light.BackgroundTransparency=if active then 0 else .06+.65*fade
	end
end

return Optic

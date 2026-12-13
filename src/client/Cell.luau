-- The palm and the core share one contact frame. All transforms are
-- sampled on the hand clock, including at a seek or an interrupted refill.
local Cell = {}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles

local function ease(t,a,b)
	local u=math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end

function Cell.new(id,group,style,add,place)
	local rifle=id==0
	local bars={}
	for i=1,3 do
		local cf=style.window*C(0,(i-2)*.029,0)
		local size=if rifle then V(.18,.013,.319) else V(.144,.012,.183)
		local bar=add(group,"Cell trace "..i,size,cf,Color3.fromRGB(231,231,231))
		bar.Material=Enum.Material.Neon
		bar.Transparency=1
		bars[i]=bar
	end

	local function trace(t)
		for i,bar in bars do
			local on=.335+.061*(i-1)
			local light=ease(t,on,on+.071)*(1-ease(t,.64,.772))
			local opacity=1-light*.94
			if bar.Transparency~=opacity then bar.Transparency=opacity end
		end
	end

	-- Leave a short beat after the empty shot. Tip the case up to meet
	-- the palm, hold it off-axis, then let the returning weight carry
	-- the wrist past its rest angle. Keep the full gesture in portrait.
	return function(rig,view,root,rest,t,width)
		if t>=1 or t<=0 then
			if rig.reach>0 then trace(0) end
			rig.reach,rig.grasp,rig.cellPoint=0,0,nil
			place(group,root*style.seat)
			return root,root*rest
		end
		local raise=ease(t,.038,.306)*(1-ease(t,.676,.992))
		local reach=ease(t,.036,.264)*(1-ease(t,.79,.974))
		local grasp=ease(t,.155,.271)*(1-ease(t,.769,.857))
		local free=ease(t,.257,.481)*(1-ease(t,.536,.766))
		local roll=ease(t,.342,.562)*(1-ease(t,.584,.74))
		local tap=math.sin(math.pi*ease(t,.737,.846))
		local settle=math.sin(math.pi*ease(t,.811,.982))
		local spread=.32+.68*width
		local lifted
		if rifle then
			lifted=C(.94*width,.031+.048*free,-1.697-.033*free)
				*A(.074+.046*free,.311*spread,(-.71-.116*free)*spread)
		else
			lifted=C(.735*width,.106+.074*free,-1.431-.035*free)
				*A(.134+.047*free,.46*spread,(-.728-.164*free)*spread)
		end
		root=root:Lerp(view*lifted,raise)
			*C(0,.046*tap-.023*settle,.022*tap)
			*A(.032*tap-.019*settle,0,-.042*tap+.028*settle)

		local seat=root*style.seat
		local depth=if rifle then .497 else .392
		local moving=seat*C(0,-depth*free,0)
		local swing=if rifle then .25 else .285
		moving=(moving+view:VectorToWorldSpace(V(-width*swing*roll,.064*roll,(if rifle then .324 else .055)*free)))
			*A(.276*roll,.704*roll,-.087*roll)
		rig.cellPoint=moving.Position
		place(group,moving)
		trace(t)

		local palm=moving*C(if rifle then -.151 else -.124,if rifle then .119 else .095,if rifle then -.024 else .003)*A(.032,-.087,1.544)
		local arc=4*reach*(1-reach)
		local left=palm
		if reach<1 then
			left=(root*rest):Lerp(palm,reach)+view:VectorToWorldSpace(V(-.168*width*arc,-.132*arc,.039*arc))
		end
		rig.reach,rig.grasp=reach,grasp
		return root,left
	end
end

return Cell

-- Move the arms together around a point between the wrists. The camera,
-- projected dot and flight direction keep their own frame of reference.
local Shoulder={}
local C,A=CFrame.new,CFrame.Angles

-- A shorter inhale and a longer release. The wrists move together,
-- below the lens, without translating the camera or the sight ray.
function Shoulder.breath(seconds,weight,width)
	local phase=seconds*(2*math.pi/4.7)
	local lift=math.sin(phase)+.14*math.sin(2*phase)
	local drift=math.sin(phase-.43)+.18*math.sin(phase*2+.4)
	return C(.0046*drift*weight*width,.0125*lift*weight,-.004*lift*weight)
		*A(.0016*lift*weight,0,-.002*drift*weight)
end

function Shoulder.pose(h,focus,power,width,noon,rise,lift,dip,steady)
	local hip=1-focus
	-- Limit the remaining travel in screen space through stronger lenses.
	local weight=(hip+.108*focus/power)*(if steady then .30 else 1)
	local turn,tilt=h.turn*weight,h.tilt*weight
	local side,brake=h.side*weight,h.brake*weight
	local bank=h.bank*weight
	local stride=h.gait*weight
	local swing,bob=math.sin(h.phase)*stride,math.cos(2*h.phase)*stride
	local pad=C(.58*width*hip,-.25*hip,-1.24)
	local shift=C((.034*swing-turn-.043*side)*width,
		-.022*bob-tilt-.034*brake-(.085*rise+.075*dip)*weight,
		.055*lift*weight-.105*brake)
	local wrist=A(.016*stride*math.sin(2*h.phase)-.46*tilt-.04*rise*weight-.044*brake,
		.56*turn+.032*side,bank-.031*swing-.068*side-.053*lift*weight)
	-- The lead elbow tucks in as the player drops. A sideways slide
	-- carries the weight across the screen in the direction of travel.
	local slide=h.slide*hip*hip
	if slide>0 then
		local drift=math.clamp(h.side,-1,1)
		shift*=C((-.26+.10*drift)*width*slide,-.44*slide,.046*slide)
		wrist*=A(-.19*slide,.32*width*slide,(.62-.17*drift)*slide)
	end
	local carry=h.cruise*hip*(1-slide)
	if carry>0 then
		local step=math.sin(h.phase+.74)*(if steady then .21 else 1)
		local lead=h.lead*hip*(1-slide)
		if noon then
			shift*=C(.072*step*carry*width,(-.117+.056*step*step)*carry,.082*carry)
			wrist*=A(.93*lead,-.074*lead*width,(.083*step-.37)*carry)
		else
			-- Swing the sight below the target, across the body. Keep the
			-- back of the case in frame when the screen is narrow.
			local reach=lead*width
			shift*=C((-.707+.215*step)*(.67*lead+.33*carry)*width,(-.454+.137*step*step)*(.43*lead+.57*carry),.018*carry)
			wrist*=A((-.159+.089*step)*lead,(.682+.122*step)*reach,
				(.64+.16*step)*carry)
		end
	end
	-- Keep the hands coupled as the front elbow takes the impact.
	-- The raised sight, including the projected dot, stays on axis.
	local brace=h.brace*hip*hip*(if steady then .4 else 1)
	if brace~=0 then
		local a=brace*(1-.36*slide)
		shift*=C(-.038*width*a,.086*a,.153*a)
		wrist*=A((if noon then -.093 else .178)*a,.111*width*a,-.196*a)
	end
	return shift*pad*wrist*pad:Inverse()
end

-- Tuck the departing case to the right, then lift the new one from
-- below the left elbow. The transfer point is out of sight. All three
-- curves have a zero derivative at rest, including the small overshoot.
local weight={[0]=1,.79,1.24,.91,1.14,.72,1.03}
Shoulder.pass=.39
Shoulder.quickPass=.35
local function ease(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

function Shoulder.exchange(draw,width,power,prior,frame)
	local phase=1-draw
	if phase<Shoulder.pass then
		local u=phase/Shoulder.pass
		local leave=u*u*(1.65-.65*u)
		local twist=ease(u*1.37)
		local heavy=weight[prior]
		local sweep=.19*math.sin(math.pi*twist)*heavy
		local drop=C(width*(.22*leave+sweep)/power,-.79*leave/power,.068*leave)
		return drop*A(-.51*leave/power,.20*leave/power,-.43*twist*heavy),true,ease(u*1.4)
	end
	local u=(phase-Shoulder.pass)/(1-Shoulder.pass)
	local heavy=weight[frame]
	local tuck=math.max(0,1-u/.78)^2
	local check=math.sin(math.pi*ease((u-.48)/.52))*heavy
	local tip=1-ease(u/.92)
	local lift=C(width*(-.46*tuck+.052*check)/power,(-1.08*tuck+.042*check)/power,.12*tuck-.028*check)
	local roll=.48*tip*heavy-.071*check
	return lift*A((-.46*tuck+.021*check)/power,.23*width*tip/power,roll),false,1-ease((u-.16)/.51)
end

-- The seven-tick drop and thirteen-tick lift have no angular step
-- at either end. The spare hand lets go before the case leaves view.
function Shoulder.quick(draw,width)
	if 1-draw<Shoulder.quickPass then
		local u=(1-draw)/Shoulder.quickPass
		local t=u*u
		return C(.124*width*t,-1.22*t,.15*t)*A(-.57*t,.16*t,-.36*ease(u)),ease(u*1.2)
	end
	local u=draw/(1-Shoulder.quickPass)
	local t=u*u
	local crest=math.sin(math.pi*ease(u))
	return C(.163*width*t,-1.22*t+.087*crest,.18*t)*A(-.43*t+.057*crest,.2*t,-.47*ease(u)),ease((u-.24)/.62)
end

return Shoulder

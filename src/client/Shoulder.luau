-- Move the arms together around a point between the wrists. The camera,
-- projected dot and flight direction keep their own frame of reference.
local Shoulder={}
local C,A=CFrame.new,CFrame.Angles

function Shoulder.pose(h,focus,power,width,noon,rise,lift,dip)
	local hip=1-focus
	-- Limit the remaining travel in screen space through stronger lenses.
	local weight=hip+.108*focus/power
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
		local step=math.sin(h.phase+.74)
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
	return shift*pad*wrist*pad:Inverse()
end

return Shoulder

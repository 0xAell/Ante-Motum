local Eyes = require("../src/shared/Glance")
local Book = require("../src/shared/Voicebook")

assert(Eyes.onset("AAAB") == nil and Eyes.onset("") == nil)
assert(Eyes.onset("AAAGP") == .12)
local function at(age,role,copy)
    return Eyes.sample(age,1.9,.24,role,copy)
end
local x,y,n = at(.11,"copy",false)
assert(x==0 and y==0 and n==0)
local glance,_,nod = at(.44,"copy",false)
local mirror = at(.44,"clerk",true)
assert(glance>0 and mirror<0 and nod>0)
local _,up = at(.44,"wire",true)
assert(up>0)
local _,_,selfNod = at(.44,"clerk",false)
assert(selfNod==0)
assert(at(1.91,"wire",true)==0)
assert(at(.44,"copy",false)==glance)
local lines, silent, poses = 0, 0, 0
for _,take in Book.lines do
    lines+=1
    local start = Eyes.onset(take.mouth)
    if start==nil then silent+=1 end
    local duration=take.ms/1000
    for _,copy in {false,true} do
        for i=0,math.ceil(take.ms/20) do
            local dx,dy,tilt=Eyes.sample(i*.02,duration,start,take.path,copy)
            assert(math.abs(dx)<=.023 and math.abs(dy)<=.014 and tilt>=0 and tilt<=.035)
            if i*.02>=duration or start==nil then assert(dx==0 and dy==0 and tilt==0) end
            poses+=1
        end
    end
end
assert(lines>50)
print(string.format("Eye lines | %d recorded cues, %d silent, %d bounded poses",lines,silent,poses))

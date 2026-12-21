local Eyes=require("../../src/shared/Glance")
local Book=require("../../src/shared/Voicebook")
local lines={}
for _,take in Book.lines do table.insert(lines,take) end
table.sort(lines,function(a,b) return a.at<b.at end)

for _,take in lines do
    local start=Eyes.onset(take.mouth)
    local ms=if start then math.round(start*1000) else -1
    local out={take.path,tostring(take.ms),take.mouth,tostring(ms)}
    for _,copy in {false,true} do
        for _,at in {-1,0,ms-32,ms+70,ms+170,ms+302,ms+530,take.ms-21,take.ms,take.ms+1} do
            local x,y,nod=Eyes.sample(at/1000,take.ms/1000,start,take.path,copy)
            for _,v in {x,y,nod} do table.insert(out,tostring(math.floor(v*1e6+.5))) end
        end
    end
    print(table.concat(out," "))
end

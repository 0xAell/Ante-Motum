-- Bake the native listener channels for a portable inspection print.
local Eyes=require("../../src/shared/Glance")
local Book=require("../../src/shared/Voicebook")
local Card=require("../../src/shared/Timecard")
local lines={}
for caption,take in Book.lines do table.insert(lines,{caption=caption,take=take}) end
table.sort(lines,function(a,b) return a.take.at<b.take.at end)
for _,row in lines do
    local take=row.take
    local start=Eyes.onset(take.mouth)
    local actor=if take.actor<=8 then Card.file(take.actor).name else "NARRATOR"
    local out={tostring(take.at),tostring(take.ms),actor,take.path,take.mouth,row.caption}
    assert(not string.find(row.caption,"[\r\n\t]"))
    for ms=0,take.ms+19,20 do
        for _,copy in {false,true} do
            local x,y,tilt=Eyes.sample(ms/1000,take.ms/1000,start,take.path,copy)
            table.insert(out,string.format("%d,%d,%d",math.round(x*1e6),math.round(y*1e6),math.round(tilt*1e6)))
        end
    end
    print(table.concat(out,"\t"))
end

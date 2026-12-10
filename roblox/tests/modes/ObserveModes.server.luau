local tests=game:GetService("StudioTestService")
local qa=game.ReplicatedStorage.QA
local fixture=require(game.ServerScriptService.Game.Fight)
local player
qa.OnServerEvent:Connect(function(p,op) if op=="ready" then player=p end end)
local function attr(k) return workspace:GetAttribute(k) end
local function waitFor(label, fn, timeout)
    local endAt=os.clock()+(timeout or 6)
    repeat if fn() then return end task.wait(.025) until os.clock()>endAt
    error(label.." phase="..tostring(attr("Phase")).." wave="..tostring(attr("Wave")).." mode="..tostring(attr("Mode")))
end
local function go(action, arg)
    task.wait(.09)
    qa:FireClient(player,action,arg)
end
local function checkRoom(mode,room)
    waitFor(mode.." room "..room,function()
        return attr("Mode")==mode and attr("Phase")=="Playing" and attr("StageIndex")==room and player:GetAttribute("Alive")
    end)
end
local function selectMode(mode)
    waitFor("lobby", function() return attr("Phase")=="Menu" end)
    go("Select",mode)
    checkRoom(mode,1)
end
local function relocate(pos)
    local root=player.Character.HumanoidRootPart
    root:SetNetworkOwner(nil)
    player.Character:PivotTo(CFrame.new(pos))
    root.AssemblyLinearVelocity=Vector3.zero
end
local function clear()
    local encounter=fixture.current
    -- Test fixture accelerates enemies already covered by combat tests. Rewards,
    -- exits, mode changes, real characters, player input and match ticks are untouched.
    while #encounter.enemies>0 do
        encounter:shatter(encounter.enemies[#encounter.enemies],player,Vector3.zAxis,"Test")
    end
    waitFor("exit opens",function()return attr("Phase")=="Exit" end)
    local gate=encounter.stage.exit
    assert(gate.Transparency<1,"exit not rendered")
    relocate(gate.Position+Vector3.new(0,-1,1.3))
end
local function wipe()
    relocate(fixture.current.stage.spawn.Position-Vector3.yAxis*24)
    waitFor("wipe",function()return attr("Phase")=="Defeat" and not player:GetAttribute("Alive") end)
end
local function menu()
    go("Menu")
    waitFor("return to menu",function()return attr("Phase")=="Menu" end)
end
local function credits() return player:GetAttribute("Credits") end
local function play()
    waitFor("driver",function()return player and player.Character and player.Character:FindFirstChild("Head") and attr("Phase")=="Menu" end,60)
    local initial=credits()
    selectMode("Professional")
    local firstRun=attr("RunId")
    clear()
    checkRoom("Professional",2)
    assert(credits()==initial+3)
    wipe()
    go("Retry")
    checkRoom("Professional",1)
    assert(attr("RunId")==firstRun+1 and player:GetAttribute("Kills")==0 and credits()==initial+3)
    print("MODE_PRO_OK",firstRun,attr("RunId"),attr("StageIndex"),credits()-initial)
    wipe()
    menu()
    selectMode("Endless")
    local titles,counts={},{}
    initial=credits()
    for wave=1,6 do
        checkRoom("Endless",wave)
        local title,remaining=attr("StageTitle"),attr("Remaining")
        assert(attr("Wave")==wave and remaining>0)
        table.insert(titles,title)
        table.insert(counts,tostring(remaining))
        clear()
        checkRoom("Endless",wave+1)
        assert(player:GetAttribute("Best")==wave)
    end
    assert(titles[1]==titles[6] and tonumber(counts[6])>tonumber(counts[1]))
    assert(attr("StageTitle")==titles[2] and credits()==initial+6)
    print("MODE_ENDLESS_OK",table.concat(titles,"/"),table.concat(counts,"/"),attr("Wave"),player:GetAttribute("Best"),credits()-initial)
    wipe()
    menu()
    selectMode("Daily")
    assert(attr("StageCount")==3 and attr("DailyTarget")==3 and attr("DailyGoal")=="Shatter three with a slide",attr("DailyGoal"))
    local route={}
    initial=credits()
    for i=1,3 do
        checkRoom("Daily",i)
        table.insert(route,attr("StageTitle"))
        clear()
    end
    waitFor("daily baseline victory",function()return attr("Phase")=="Victory" end)
    assert(attr("DailyProgress")==0 and credits()==initial+7)
    print("MODE_DAILY_BASELINE",table.concat(route,"/"),credits()-initial)
    menu()
    selectMode("Daily")
    initial=credits()
    assert(attr("DailyProgress")==0)
    for i=1,3 do
        checkRoom("Daily",i)
        assert(attr("StageTitle")==route[i])
        -- Use the real client Slide input on a live enemy, with the test player
        -- placed in its unobstructed approach lane to avoid timing-dependent travel.
        local encounter=fixture.current
        local foe=encounter.enemies[1]
        local pos=foe.at+Vector3.new(0,3.2,3.7)
        relocate(pos)
        task.wait(.10)
        go("Slide",Vector3.new(0,0,-1))
        waitFor("confirmed real slide objective "..i,function()return attr("DailyProgress")==i end)
        waitFor("slide finished",function()return not player:GetAttribute("Sliding") end)
        clear()
    end
    waitFor("daily goal victory",function()return attr("Phase")=="Victory" end)
    assert(attr("DailyProgress")==3 and credits()==initial+10,"wrong goal bonus "..tostring(credits()-initial))
    print("MODE_DAILY_BONUS",table.concat(route,"/"),attr("DailyGoal"),attr("DailyProgress"),credits()-initial)
end
local ok,err=xpcall(play,debug.traceback)
print("MODE_RUN_RESULT",ok,err)
tests:EndTest(if ok then "Passed" else err)

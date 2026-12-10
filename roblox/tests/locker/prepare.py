import json
from pathlib import Path
src=Path(__file__).resolve().parents[2]/'game'
w=Path.cwd()
test=(src/'interface/Locker.client.luau').read_text()+"""
task.spawn(function()
  local function run()
    player:SetAttribute("LockerOpen",true)
    task.wait(0.3)
    local function key(code)
      navigate(nil, Enum.UserInputState.Begin, {KeyCode=code})
      task.wait()
    end
    assert(gui.Enabled and pages.Finishes.Visible and not pages.Kits.Visible)
    key(Enum.KeyCode.E)
    assert(pages.Kits.Visible and GuiService.SelectedObject==tabs.Kits)
    key(Enum.KeyCode.Down)
    assert(GuiService.SelectedObject==lists.Kits[1])
    key(Enum.KeyCode.Down)
    assert(GuiService.SelectedObject==lists.Kits[2])
    key(Enum.KeyCode.Return)
    task.wait(0.3)
    assert(player:GetAttribute("OwnsKitSkater")==true and player:GetAttribute("Kit")=="Skater")
    assert(kitStates[2].Text=="EQUIPPED")
    for _,size in {Vector2.new(1280,800),Vector2.new(342,580),Vector2.new(640,280)} do
      shade.Size=UDim2.fromOffset(size.X,size.Y)
      task.wait(0.1)
      assert(card.AbsoluteSize.X<=size.X-15 and card.AbsoluteSize.Y<=size.Y-14)
      assert(back.AbsoluteSize.Y>=44 and tabs.Kits.AbsoluteSize.Y>=44)
      assert(back.AbsolutePosition.Y+back.AbsoluteSize.Y <= shade.AbsolutePosition.Y+size.Y)
      for i,kit in kits do
        local row=lists.Kits[i]
        local ability=row.Ability
        assert(ability.TextFits,"ability clipped: "..kit.id)
        assert(kitStates[i].TextFits,"kit price clipped")
        assert(row.NextSelectionUp~=nil and row.NextSelectionDown~=nil)
      end
      assert(scroller.AbsoluteSize.Y>0 and lengths.Kits>=4*72)
      print("LOCKER_SIZE_OK",size.X,size.Y,card.AbsoluteSize,scroller.AbsoluteSize)
    end
    key(Enum.KeyCode.ButtonL1)
    assert(pages.Finishes.Visible and GuiService.SelectedObject==tabs.Finishes)
    key(Enum.KeyCode.ButtonR1)
    assert(pages.Kits.Visible and GuiService.SelectedObject==tabs.Kits)
    key(Enum.KeyCode.DPadDown)
    assert(GuiService.SelectedObject==lists.Kits[1])
    key(Enum.KeyCode.ButtonA)
    task.wait(0.25)
    assert(player:GetAttribute("Kit")=="Striker")
    key(Enum.KeyCode.ButtonB)
    assert(not gui.Enabled)
    player:SetAttribute("LockerOpen",true)
    task.wait(0.1)
    key(Enum.KeyCode.Backspace)
    assert(not gui.Enabled)
    print("LOCKER_INPUT_OK")
  end
  local ok,err=pcall(run)
  net.Probe:FireServer(ok, tostring(err))
end)
"""
(w/'CheckedLocker.client.luau').write_text(test)
(w/'Receipt.server.luau').write_text("""
local net=game.ReplicatedStorage.Ante
net.Locker.OnServerEvent:Connect(function(player,action,id)
 if action=="Kit" then player:SetAttribute("OwnsKit"..id,true);player:SetAttribute("Kit",id) end
end)
net.Probe.OnServerEvent:Connect(function(player,ok,err)
 print("LOCKER_VERIFY",ok,err)
 game:GetService("StudioTestService"):EndTest(if ok then "Passed" else err)
end)
""")
config={"name":"Locker QA","tree":{"$className":"DataModel",
"ReplicatedStorage":{"Ante":{"$className":"Folder","Locker":{"$className":"RemoteEvent"},"Probe":{"$className":"RemoteEvent"},
**{n:{"$path":str(src/'shared'/(n+'.luau'))} for n in ['Finishes','Kits']}}},
"ServerScriptService":{"Receipt":{"$path":str(w/'Receipt.server.luau')}},
"StarterPlayer":{"StarterPlayerScripts":{"Locker":{"$path":str(w/'CheckedLocker.client.luau')}}}}}
(w/'locker.project.json').write_text(json.dumps(config))
(w/'run.luau').write_text('local result=game:GetService("StudioTestService"):ExecutePlayModeAsync("LockerQA")\nprint("LOCKER_PLAYRESULT",result)\nif result==nil then task.wait(28) end\n')

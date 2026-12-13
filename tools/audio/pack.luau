-- Called by audition.py. The published build never includes these pages.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Book = require("../../src/shared/Voicebook")
local directory = assert(process.args[1])
local path = "dist/Ante-Motum-Audition.rbxl"
local model = roblox.deserializePlace(fs.readFile("dist/Ante-Motum.rbxl"))
local storage = model:GetService("ReplicatedStorage")
assert(not storage:FindFirstChild("OfficeRecordings"))
local pack = roblox.Instance.new("Folder")
pack.Name, pack.Parent = "OfficeRecordings", storage
local total = 0
for name, channels in {Room=2, Motion=2, Pressure=2, Window=1, Materials=1, Air=1, Lobby=1, Transit=1, Voices=1} do
	local track = roblox.Instance.new("Folder")
	track.Name, track.Parent = name, pack
	local data = fs.readFile(directory.."/"..name)
	-- 24,000 frames of signed 16-bit PCM per page, encoded in base64.
	local size = 64000*channels
	assert(#data%size == 0)
	for i=0,#data/size-1 do
		local value = roblox.Instance.new("StringValue")
		value.Name = tostring(i)
		value.Value = data:sub(i*size+1,(i+1)*size)
		value.Parent = track
		total += 1
	end
end
local binary = roblox.serializePlace(model)
local copy = roblox.deserializePlace(binary):GetService("ReplicatedStorage").OfficeRecordings
assert(total==2492+2*Book.seconds and #copy:GetDescendants()==total+#pack:GetChildren())
for _,track in pack:GetChildren() do
	for _,page in track:GetChildren() do
		assert(copy[track.Name][page.Name].Value==page.Value)
	end
end
fs.writeFile(path,binary)
print(path, #binary, "bytes,", total, "verified pages")

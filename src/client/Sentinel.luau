-- One set of rigid shells is shared by the whole local encounter. Only the
-- initial bake yields. No mesh creation, vertex edits or downloads in a pose.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local data = require(script.Parent:WaitForChild("SentinelData"))

local Sentinel = { ready = false }
local cache

local function build(set, name, encoded)
	local mesh = assert(AssetService:CreateEditableMesh(), "mesh budget exhausted")
	local record = { mesh = mesh }
	set[name] = record

	-- u16 vertex count, signed xyz in 1/10000 stud, then three zero-based
	-- u16 indices and a u8 palette entry per face. Never assume Roblox IDs.
	local bytes = EncodingService:Base64Decode(buffer.fromstring(encoded))
	local n = buffer.readu16(bytes, 0)
	local position = table.create(n)
	local low, high = Vector3.one, -Vector3.one
	local offset = 2
	for i = 1, n do
		local p = Vector3.new(buffer.readi16(bytes, offset), buffer.readi16(bytes, offset + 2),
			buffer.readi16(bytes, offset + 4)) / 10000
		offset += 6
		low, high = low:Min(p), high:Max(p)
		position[i] = p
	end
	local center = (low + high) / 2
	record.offset = CFrame.new(center)
	local vertices, palette = table.create(n), {}
	for i, p in position do vertices[i] = mesh:AddVertex(p - center) end
	for i, tint in data.palette do palette[i] = mesh:AddColor(tint, 1) end
	while offset < buffer.len(bytes) do
		local i = buffer.readu16(bytes, offset) + 1
		local j = buffer.readu16(bytes, offset + 2) + 1
		local k = buffer.readu16(bytes, offset + 4) + 1
		local tint = palette[buffer.readu8(bytes, offset + 6) + 1]
		offset += 7
		local face = mesh:AddTriangle(vertices[i], vertices[j], vertices[k])
		local normal = mesh:AddNormal((position[j] - position[i]):Cross(position[k] - position[i]).Unit)
		mesh:SetFaceNormals(face, {normal, normal, normal})
		mesh:SetFaceColors(face, {tint, tint, tint})
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	record.part = part
	part.Name = name
	part.Size = high - low
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
end

local function release(set)
	for _, record in set do
		if record.part then record.part:Destroy() end
		record.mesh:Destroy()
	end
end

-- Publish the entire rig together. Permission errors and small device budgets
-- leave the same animated, breakable low-detail shell available immediately.
function Sentinel.prepare()
	if cache then return end
	local set = {}
	cache = set
	local ok, problem = pcall(function()
		for name, encoded in data.meshes do
			build(set, name, encoded)
			if cache ~= set then return end
		end
	end)
	if ok and cache == set then
		Sentinel.ready = true
	else
		release(set)
		if cache == set then
			cache = nil
			warn("Crimson Sentinel using the lightweight shell: " .. tostring(problem))
		end
	end
end

function Sentinel.clear()
	-- An in-flight bake releases its own temporary objects when it resumes.
	if Sentinel.ready then release(cache) end
	Sentinel.ready, cache = false, nil
end

function Sentinel.attach(groups, bind)
	for name, record in cache do
		bind(groups[name], record.part:Clone(), record.offset)
	end
end

function Sentinel.shell(name, emit)
	local shell = data.shell[name]
	local p = shell.points
	for _, f in shell.faces do
		emit(p[f[1]], p[f[2]], p[f[3]], data.palette[f[4]])
	end
end

return Sentinel

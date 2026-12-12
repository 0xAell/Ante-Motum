-- Lune has no renderer. Inspect exactly what goes into the mesh API and
-- return clonable MeshParts. Sparse handles catch code that assumes dense IDs.
local roblox = require("@lune/roblox")
local Geometry = { live = 0, faces = 0, builds = 0, shapes = {} }
local Mesh = {}
Mesh.__index = Mesh

local digits = {}
for i = 1, 64 do digits[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i-1 end
function Geometry:Base64Decode(encoded)
	local text = buffer.tostring(encoded)
	local bytes = {}
	local bits, carry = 0, 0
	for i = 1, #text do
		local byte = string.byte(text, i)
		if byte == 61 then break end
		carry = carry * 64 + assert(digits[byte])
		bits += 6
		if bits >= 8 then
			bits -= 8
			table.insert(bytes, string.char(bit32.rshift(carry, bits)))
			carry = bit32.band(carry, 2^bits - 1)
		end
	end
	return buffer.fromstring(table.concat(bytes))
end

function Geometry:CreateEditableMesh()
	if self.live == self.limit then return nil end
	self.live += 1
	return setmetatable({serial = 37, v = {}, t = {}, color = {}, normal = {}}, Mesh)
end

local function record(self, target, value)
	self.serial += 3
	target[self.serial] = value
	return self.serial
end

function Mesh:AddVertex(p) return record(self, self.v, p) end
function Mesh:AddNormal(n) return record(self, self.normal, n) end
function Mesh:AddColor(c, a)
	assert(a == 1)
	return record(self, self.color, c)
end
function Mesh:AddTriangle(a, b, c)
	return record(self, self.t, {a, b, c})
end
function Mesh:SetFaceColors(face, ids)
	assert(ids[1] == ids[2] and ids[2] == ids[3])
	self.t[face].tint = assert(self.color[ids[1]])
end
function Mesh:SetFaceNormals(face, ids)
	assert(ids[1] == ids[2] and ids[2] == ids[3])
	self.t[face].normal = assert(self.normal[ids[1]])
end
function Mesh:Destroy()
	assert(not self.released)
	self.released = true
	Geometry.live -= 1
end

function Geometry:CreateMeshPartAsync(mesh, options)
	assert(not mesh.released and options.CollisionFidelity == roblox.Enum.CollisionFidelity.Box)
	local edges, volume = {}, 0
	local function visit(i, j)
		local key = i * 65536 + j
		assert(not edges[key])
		edges[key] = j * 65536 + i
	end
	for _, face in mesh.t do
		local a, b, c = mesh.v[face[1]], mesh.v[face[2]], mesh.v[face[3]]
		local normal = (b - a):Cross(c - a)
		assert(face.tint and normal.Magnitude > 1e-7 and normal.Unit:Dot(face.normal) > 0.9999)
		volume += normal:Dot(a)
		visit(face[1], face[2])
		visit(face[2], face[3])
		visit(face[3], face[1])
		self.faces += 1
	end
	for key, reverse in edges do assert(edges[reverse] == key, "unclosed section") end
	assert(volume > 0)
	self.builds += 1
	local part = roblox.Instance.new("MeshPart")
	part:SetAttribute("Template", self.builds)
	self.shapes[self.builds] = mesh
	if self.pauseAt == self.builds then coroutine.yield() end
	return part
end

function Geometry:shape(part)
	return self.shapes[part:GetAttribute("Template")]
end
return Geometry

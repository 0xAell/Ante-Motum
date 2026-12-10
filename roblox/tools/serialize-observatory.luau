local model = require(game.ServerScriptService.AnteMotum.World).build().model
local bytes = game:GetService("SerializationService"):SerializeInstancesAsync({model})
local count = buffer.len(bytes)
print("MERIDIAN_LENGTH:" .. count)
for offset = 0, count - 1, 160 do
    local digits = {}
    for j = offset, math.min(count - 1, offset + 159) do
        table.insert(digits, string.format("%02x", buffer.readu8(bytes, j)))
    end
    print("MERIDIAN_BYTES:" .. offset .. ":" .. table.concat(digits))
end

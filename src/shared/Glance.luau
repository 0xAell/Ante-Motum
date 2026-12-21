--!strict
-- The other side of the counter hears the same recording. Stage one glance
-- at the first clear syllable, never a head movement for every phoneme.
local Glance = {}

function Glance.onset(shape: string): number?
    -- Voicebook stores one A..P amplitude every 40 ms. G is 6/15.
    local index = string.find(shape, "[G-P]")
    return if index then (index-1)/25 else nil
end

local function ease(value: number): number
    local t = math.clamp(value, 0, 1)
    return t*t*(3-2*t)
end

function Glance.sample(age: number, duration: number, onset: number?, role: string, copy: boolean): (number, number, number)
    if not onset or age < 0 or age >= duration then return 0,0,0 end
    local side = if copy then -1 else 1
    local speaking = role == (if copy then "copy" else "clerk")
    local t = age-onset
    local release = ease((duration-age)/.17)
    -- Speakers pick up their partner before the first sound. Listeners
    -- respond afterwards, with the duplicate a fraction of a beat behind.
    if speaking then
        local pick = ease((t+.062)/.09)*ease((.66-t)/.31)*release
        return side*.012*pick, -.004*pick, 0
    end
    t -= if copy then .092 else .057
    local eyes = ease(t/.082)*ease((.91-t)/.44)*release
    local nod = ease((t-.077)/.128)*ease((.484-t)/.253)*release
    if role=="wire" then return side*.009*eyes,.014*eyes,.018*nod end
    return side*.023*eyes,.003*eyes,.035*nod
end

return Glance

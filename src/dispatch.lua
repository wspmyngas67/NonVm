-- src/dispatch.lua
-- Builds the binary-search dispatch tree over VIndex.
-- Port of Generator.GetStr.

local M = {}

local function insertOrdered(list, v)
    list[#list + 1] = v
    table.sort(list, function(a, b) return a < b end)
end

local function recurse(virtuals, opcodes, rng)
    if #opcodes == 1 then
        return virtuals[opcodes[1] + 1]:GetObfuscated()
    end

    if #opcodes == 2 then
        local a = virtuals[opcodes[1] + 1]
        local b = virtuals[opcodes[2] + 1]
        if (rng() % 2) == 0 then
            return "if Enum > " .. a.VIndex .. " then "
                .. b:GetObfuscated()
                .. " else " .. a:GetObfuscated() .. " end;"
        else
            return "if Enum == " .. a.VIndex .. " then "
                .. a:GetObfuscated()
                .. " else " .. b:GetObfuscated() .. " end;"
        end
    end

    local ordered = {}
    for _, v in ipairs(opcodes) do insertOrdered(ordered, v) end

    local mid = math.floor(#ordered / 2)
    local left, right = {}, {}
    for i = 1, mid do left[#left + 1] = ordered[i] end
    for i = mid + 1, #ordered do right[#right + 1] = ordered[i] end

    return "if Enum <= " .. ordered[mid] .. " then "
        .. recurse(virtuals, left, rng)
        .. " else "
        .. recurse(virtuals, right, rng)
end

function M.GetStr(virtuals, rng)
    local opcodes = {}
    for i = 0, #virtuals - 1 do opcodes[i + 1] = i end
    return recurse(virtuals, opcodes, rng)
end

return M

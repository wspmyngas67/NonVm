-- src/compress.lua
-- LZW compression with base36 encoding
-- Compress / ToBase36 / CompressedToString

local M = {}

local BASE36 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

function M.ToBase36(value)
    if value == 0 then return "0" end
    local out = {}
    while value > 0 do
        local d = value % 36
        table.insert(out, 1, BASE36:sub(d + 1, d + 1))
        value = math.floor(value / 36)
    end
    return table.concat(out)
end

function M.Compress(uncompressed)
    local dict = {}
    local nextCode = 0
    for i = 0, 255 do
        dict[string.char(i)] = i
        nextCode = nextCode + 1
    end

    local w = ""
    local out = {}

    for i = 1, #uncompressed do
        local c = uncompressed:sub(i, i)
        local wc = w .. c
        if dict[wc] ~= nil then
            w = wc
        else
            out[#out + 1] = dict[w]
            dict[wc] = nextCode
            nextCode = nextCode + 1
            w = c
        end
    end

    if w ~= "" then out[#out + 1] = dict[w] end
    return out
end

function M.CompressedToString(compressed)
    local parts = {}
    for _, n in ipairs(compressed) do
        local s = M.ToBase36(n)
        parts[#parts + 1] = M.ToBase36(#s)
        parts[#parts + 1] = s
    end
    return table.concat(parts)
end

return M

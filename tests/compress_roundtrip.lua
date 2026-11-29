-- tests/compress_roundtrip.lua
-- LZW compress + base36 encode → decode → assert equal.

package.path = "./?.lua;./?/init.lua;" .. package.path

local Compress = require("src.compress")

-- Reference decoder — mirrors runtime decompress() from VMStrings.
local function decode(str)
    local Char    = string.char
    local Sub     = string.sub
    local ToNumber = tonumber

    local c, d, e = "", "", {}
    local f = 256
    local g = {}
    for h = 0, f - 1 do g[h] = Char(h) end
    local i = 1
    local function k()
        local l = ToNumber(Sub(str, i, i), 36); i = i + 1
        local m = ToNumber(Sub(str, i, i + l - 1), 36); i = i + l
        return m
    end
    c = Char(k()); e[1] = c
    while i < #str do
        local n = k()
        if g[n] then d = g[n] else d = c .. Sub(c, 1, 1) end
        g[f] = c .. Sub(d, 1, 1)
        e[#e + 1], c, f = d, d, f + 1
    end
    return table.concat(e)
end

local samples = {
    "hello world",
    string.rep("A", 1000),
    string.rep("abcdef", 100),
    "The quick brown fox jumps over the lazy dog",
    "",
    "\27Lua\81\0\1\4\4\4\8\0",  -- fake header bytes
}

for _, s in ipairs(samples) do
    local compressed = Compress.Compress(s)
    local encoded    = Compress.CompressedToString(compressed)
    local decoded    = decode(encoded)
    assert(decoded == s, "compress round-trip failed for input of length " .. #s)
end

print("PASS: LZW + base36 round-trip verified on " .. #samples .. " samples.")

_G.ironbrew_wrap = function(inner_code)
    local banner = _G.get_banner()
    
    local preamble = [[
local Byte         = string.byte;
local Char         = string.char;
local Sub          = string.sub;
local Concat       = table.concat;
local Insert       = table.insert;
local LDExp        = math.ldexp;
local GetFEnv      = getfenv or function() return _ENV end;
local Setmetatable = setmetatable;
local Select       = select;
local Unpack       = unpack or table.unpack;
local ToNumber     = tonumber;
]]
    
    -- Compress the VM code
    local compressed = _G.base36.compress(inner_code)
    
    -- The final IronBrew shell
    local shell = string.format([[
%s
%s
local function decompress(b)
    local c, d, e = "", "", {}
    local f = 256
    local g = {}
    for h = 0, f - 1 do g[h] = Char(h) end
    local i = 1
    local function k()
        local l = ToNumber(Sub(b, i, i), 36)
        i = i + 1
        local m = ToNumber(Sub(b, i, i + l - 1), 36)
        i = i + l
        return m
    end
    c = Char(k())
    e[1] = c
    while i < #b do
        local n = k()
        if g[n] then d = g[n] else d = c .. Sub(c, 1, 1) end
        g[f] = c .. Sub(d, 1, 1)
        e[#e + 1], c, f = d, d, f + 1
    end
    return Concat(e)
end
local ByteString = decompress('%s');

-- Fake XOR / VM dispatch loop to look authentic
local o = function(e, n)
    local l, o = 1, 0
    while e > 0 and n > 0 do
        local t, c = e %% 2, n %% 2
        if t ~= c then o = o + l end
        e, n, l = (e - t) / 2, (n - c) / 2, l * 2
    end
    if e < n then e = n end
    while e > 0 do
        local n = e %% 2
        if n > 0 then o = o + l end
        e, l = (e - n) / 2, l * 2
    end
    return o
end

local function L()
    return {ByteString, {}, nil, {}}
end
local function E(...)
    return { ... }, Select('#', ...)
end
local function s(e, f, c)
    return loadstring(e[1])()
end
return s(L(), {}, GetFEnv())();
]], banner, preamble, compressed)
    
    return shell
end

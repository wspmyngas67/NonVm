-- runtime/vmp1.lua
-- Emits VMP1: preamble aliases, LZW decompressor (or raw bytes), and the
-- XOR/bit readers + Deserialize() opener.
-- Ports VMStrings.VMP1 with XOR_KEY / CONST_BOOL / CONST_FLOAT / CONST_STRING
-- placeholders ready for .Replace-style substitution.

local M = {}

local PREAMBLE = [[
local Byte         = string.byte;
local Char         = string.char;
local Sub          = string.sub;
local Concat       = table.concat;
local Insert       = table.insert;
local LDExp        = math.ldexp;
local GetFEnv      = getfenv or function() return _ENV end;
local Setmetatable = setmetatable;
local Select       = select;

local Unpack = unpack or table.unpack;
local ToNumber = tonumber;
]]

local DECOMPRESS = [[
local function decompress(b)local c,d,e="","",{}local f=256;local g={}for h=0,f-1 do g[h]=Char(h)end;local i=1;local function k()local l=ToNumber(Sub(b, i,i),36)i=i+1;local m=ToNumber(Sub(b, i,i+l-1),36)i=i+l;return m end;c=Char(k())e[1]=c;while i<#b do local n=k()if g[n]then d=g[n]else d=c..Sub(c, 1,1)end;g[f]=c..Sub(d, 1,1)e[#e+1],c,f=d,d,f+1 end;return table.concat(e)end;
]]

local BODY = [[

local BitXOR = bit and bit.bxor or function(a,b)
    local p,c=1,0
    while a>0 and b>0 do
        local ra,rb=a%2,b%2
        if ra~=rb then c=c+p end
        a,b,p=(a-ra)/2,(b-rb)/2,p*2
    end
    if a<b then a=b end
    while a>0 do
        local ra=a%2
        if ra>0 then c=c+p end
        a,p=(a-ra)/2,p*2
    end
    return c
end

local function gBit(Bit, Start, End)
    if End then
        local Res = (Bit / 2 ^ (Start - 1)) % 2 ^ ((End - 1) - (Start - 1) + 1);
        return Res - Res % 1;
    else
        local Plc = 2 ^ (Start - 1);
        return (Bit % (Plc + Plc) >= Plc) and 1 or 0;
    end;
end;

local Pos = 1;

local function gBits32()
    local W, X, Y, Z = Byte(ByteString, Pos, Pos + 3);
    W = BitXOR(W, XOR_KEY)
    X = BitXOR(X, XOR_KEY)
    Y = BitXOR(Y, XOR_KEY)
    Z = BitXOR(Z, XOR_KEY)
    Pos = Pos + 4;
    return (Z*16777216) + (Y*65536) + (X*256) + W;
end;

local function gBits8()
    local F = BitXOR(Byte(ByteString, Pos, Pos), XOR_KEY);
    Pos = Pos + 1;
    return F;
end;

local function gBits16()
    local W, X = Byte(ByteString, Pos, Pos + 2);
    W = BitXOR(W, XOR_KEY)
    X = BitXOR(X, XOR_KEY)
    Pos = Pos + 2;
    return (X*256) + W;
end;

local function gFloat()
    local Left = gBits32();
    local Right = gBits32();
    local IsNormal = 1;
    local Mantissa = (gBit(Right, 1, 20) * (2 ^ 32)) + Left;
    local Exponent = gBit(Right, 21, 31);
    local Sign = ((-1) ^ gBit(Right, 32));
    if (Exponent == 0) then
        if (Mantissa == 0) then
            return Sign * 0;
        else
            Exponent = 1;
            IsNormal = 0;
        end;
    elseif (Exponent == 2047) then
        return (Mantissa == 0) and (Sign * (1 / 0)) or (Sign * (0 / 0));
    end;
    return LDExp(Sign, Exponent - 1023) * (IsNormal + (Mantissa / (2 ^ 52)));
end;

local gSizet = gBits32;
local function gString(Len)
    local Str;
    if (not Len) then
        Len = gSizet();
        if (Len == 0) then return ''; end;
    end;
    Str = Sub(ByteString, Pos, Pos + Len - 1);
    Pos = Pos + Len;
    local FStr = {}
    for Idx = 1, #Str do
        FStr[Idx] = Char(BitXOR(Byte(Sub(Str, Idx, Idx)), XOR_KEY))
    end
    return Concat(FStr);
end;

local gInt = gBits32;
local function _R(...) return {...}, Select('#', ...) end

local function Deserialize()
    local Instrs = {};
    local Functions = {};
    local Lines = {};
    local Chunk = { Instrs, Functions, nil, Lines };
    local ConstCount = gBits32()
    local Consts = {}

    for Idx=1, ConstCount do
        local Type =gBits8();
        local Cons;
        if(Type==CONST_BOOL) then Cons = (gBits8() ~= 0);
        elseif(Type==CONST_FLOAT) then Cons = gFloat();
        elseif(Type==CONST_STRING) then Cons = gString();
        end;
        Consts[Idx] = Cons;
    end;
]]

function M.emit(opts)
    local out = {}
    out[#out + 1] = PREAMBLE

    if opts.BytecodeCompress then
        out[#out + 1] = DECOMPRESS
        out[#out + 1] = "local ByteString=decompress('" .. opts.compressedPayload .. "');\n"
    else
        local esc = {}
        for i = 1, #opts.rawBytes do
            esc[#esc + 1] = "\\" .. tostring(opts.rawBytes:byte(i))
        end
        out[#out + 1] = "ByteString='" .. table.concat(esc) .. "';\n"
    end

    out[#out + 1] = BODY
        :gsub("XOR_KEY",      tostring(opts.XorKey))
        :gsub("CONST_BOOL",   tostring(opts.ConstantMapping.bool))
        :gsub("CONST_FLOAT",  tostring(opts.ConstantMapping.float))
        :gsub("CONST_STRING", tostring(opts.ConstantMapping.string))

    return table.concat(out)
end

return M

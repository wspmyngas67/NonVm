-- src/vanillaserialize.lua
-- Inverse of deserialize.lua: emits standard Lua 5.1 .luac bytes.

local OpNumber = require("src.deserialize").OpcodeNumber

local Serializer = {}
Serializer.__index = Serializer

function Serializer.new()
    return setmetatable({ _out = {} }, Serializer)
end

local function pushByte(self, b) self._out[#self._out + 1] = string.char(b % 256) end

local function int32LE(self, n)
    n = n % 4294967296
    pushByte(self,  n % 256)
    pushByte(self, math.floor(n / 256) % 256)
    pushByte(self, math.floor(n / 65536) % 256)
    pushByte(self, math.floor(n / 16777216) % 256)
end

local function doubleLE(self, d)
    if d ~= d then
        for _ = 1, 7 do pushByte(self, 0) end
        pushByte(self, 0xF8); return
    end
    local sign = 0
    if d < 0 or (d == 0 and 1/d < 0) then sign = 1; d = -d end
    if d == math.huge then
        for _ = 1, 6 do pushByte(self, 0) end
        pushByte(self, 0xF0); pushByte(self, 0x7F); return
    end
    local exp, mant
    if d == 0 then
        exp, mant = 0, 0
    else
        exp = math.floor(math.log(d, 2))
        mant = d / 2^exp - 1
        exp = exp + 1023
        if exp <= 0 then
            mant = d / 2^(-1022); exp = 0
        end
    end
    local m = mant * 2^52
    local b = {}
    for i = 1, 6 do
        b[i] = m % 256
        m = math.floor(m / 256)
    end
    b[7] = m % 16 + (exp % 16) * 16
    b[8] = math.floor(exp / 16) + sign * 128
    for i = 1, 8 do pushByte(self, b[i]) end
end

function Serializer:_WriteString(s)
    if s == nil or s == "" then int32LE(self, 0); return end
    int32LE(self, #s + 1)
    self._out[#self._out + 1] = s
    pushByte(self, 0)
end

function Serializer:_WriteConstant(k)
    if k.Type == "Nil" then
        pushByte(self, 0)
    elseif k.Type == "Boolean" then
        pushByte(self, 1); pushByte(self, k.Data and 1 or 0)
    elseif k.Type == "Number" then
        pushByte(self, 3); doubleLE(self, k.Data)
    elseif k.Type == "String" then
        pushByte(self, 4); self:_WriteString(k.Data)
    else
        error("Unknown constant type: " .. tostring(k.Type))
    end
end

function Serializer:_WriteInstruction(ins)
    if ins.InstructionType == "Data" then
        int32LE(self, ins.Data)
        return
    end
    local opcodeNum = OpNumber[ins.OpCode]
    if not opcodeNum then error("Unknown opcode " .. tostring(ins.OpCode)) end

    local word = opcodeNum
    word = word + (ins.A % 256) * 64
    local B, C = ins.B, ins.C
    local t = ins.InstructionType
    if t == "ABC" then
        word = word + (C % 512) * 2^14
        word = word + (B % 512) * 2^23
    elseif t == "ABx" then
        word = word + (B % 262144) * 2^14
    elseif t == "AsBx" then
        word = word + ((B + 131071) % 262144) * 2^14
    end
    if word >= 2147483648 then word = word - 4294967296 end
    int32LE(self, word)
end

function Serializer:_WriteChunk(c)
    self:_WriteString(c.Name)
    int32LE(self, c.Line)
    int32LE(self, c.LastLine)
    pushByte(self, c.UpvalueCount)
    pushByte(self, c.ParameterCount)
    pushByte(self, c.VarargFlag)
    pushByte(self, c.StackSize)

    int32LE(self, #c.Instructions)
    for _, ins in ipairs(c.Instructions) do self:_WriteInstruction(ins) end

    int32LE(self, #c.Constants)
    for _, k in ipairs(c.Constants) do self:_WriteConstant(k) end

    int32LE(self, #c.Functions)
    for _, sub in ipairs(c.Functions) do self:_WriteChunk(sub) end

    int32LE(self, #c.Instructions)
    for _, ins in ipairs(c.Instructions) do int32LE(self, ins.Line or 0) end

    int32LE(self, 0)

    int32LE(self, #c.Upvalues)
    for _, name in ipairs(c.Upvalues) do self:_WriteString(name) end
end

function Serializer:SerializeFile(rootChunk)
    pushByte(self, 0x1B); pushByte(self, 0x4C)
    pushByte(self, 0x75); pushByte(self, 0x61)
    pushByte(self, 0x51)
    pushByte(self, 0)
    pushByte(self, 1)
    pushByte(self, 4)
    pushByte(self, 4)
    pushByte(self, 4)
    pushByte(self, 8)
    pushByte(self, 0)
    self:_WriteChunk(rootChunk)
    return table.concat(self._out)
end

return { Serializer = Serializer }

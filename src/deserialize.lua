-- src/deserialize.lua
-- this is luac reader
local IR = require("src.chunk")

local OpcodeNumber = {
    Move=0, LoadConst=1, LoadBool=2, LoadNil=3, GetUpval=4, GetGlobal=5,
    GetTable=6, SetGlobal=7, SetUpval=8, SetTable=9, NewTable=10, Self=11,
    Add=12, Sub=13, Mul=14, Div=15, Mod=16, Pow=17, Unm=18, Not=19, Len=20,
    Concat=21, Jmp=22, Eq=23, Lt=24, Le=25, Test=26, TestSet=27,
    Call=28, TailCall=29, Return=30, ForLoop=31, ForPrep=32, TForLoop=33,
    SetList=34, Close=35, Closure=36, VarArg=37,
    SetTop=38, PushStack=39, NewStack=40, SetFenv=41,
}
local OpcodeName = {}
for name, num in pairs(OpcodeNumber) do OpcodeName[num] = name end

local function bytesToInt32(bytes)
    local n = bytes[1] + bytes[2]*256 + bytes[3]*65536 + bytes[4]*16777216
    if n >= 2147483648 then n = n - 4294967296 end
    return n
end
local function bytesToInt64(bytes)
    local n = 0
    for i = 8, 1, -1 do n = n * 256 + bytes[i] end
    return n
end
local function bytesToDouble(bytes)
    local sign = (bytes[8] >= 128) and -1 or 1
    local exp  = (bytes[8] % 128) * 16 + math.floor(bytes[7] / 16)
    local mant = (bytes[7] % 16) * 2^48 + bytes[6]*2^40 + bytes[5]*2^32
               + bytes[4]*2^24 + bytes[3]*2^16 + bytes[2]*2^8 + bytes[1]
    if exp == 0 then
        if mant == 0 then return sign * 0 end
        return sign * mant * 2^(-1074)
    elseif exp == 2047 then
        return mant == 0 and (sign * math.huge) or (0/0)
    end
    return sign * (1 + mant * 2^(-52)) * 2^(exp - 1023)
end

local Deserializer = {}
Deserializer.__index = Deserializer

function Deserializer.new(input)
    return setmetatable({
        _data    = input,
        _pos     = 1,
        _bigEndian    = false,
        _sizeNumber   = 8,
        _sizeSizeT    = 4,
        _expectingSetlistData = false,
    }, Deserializer)
end

local HOST_IS_LITTLE = true

function Deserializer:_Read(size, factor)
    if factor == nil then factor = true end
    local start = self._pos
    local bytes = {}
    for i = 0, size - 1 do
        local b = self._data:byte(start + i)
        if not b then error("Unexpected EOF at byte " .. (start + i)) end
        bytes[i + 1] = b
    end
    self._pos = start + size
    if factor and (self._bigEndian == HOST_IS_LITTLE) then
        local rev = {}
        for i = #bytes, 1, -1 do rev[#rev + 1] = bytes[i] end
        bytes = rev
    end
    return bytes
end

function Deserializer:_ReadInt32(factor) return bytesToInt32(self:_Read(4, factor)) end
function Deserializer:_ReadInt64()          return bytesToInt64(self:_Read(8)) end
function Deserializer:_ReadDouble()         return bytesToDouble(self:_Read(self._sizeNumber)) end
function Deserializer:_ReadByte()           return self:_Read(1)[1] end
function Deserializer:_ReadSizeT()
    if self._sizeSizeT == 4 then return self:_ReadInt32() else return self:_ReadInt64() end
end

function Deserializer:_ReadString()
    local count = self:_ReadSizeT()
    if count == 0 then return "" end
    local bytes = self:_Read(count, false)
    local chars = {}
    for i = 1, count - 1 do chars[i] = string.char(bytes[i]) end
    return table.concat(chars)
end

function Deserializer:_DecodeInstruction(chunk)
    local code = self:_ReadInt32()
    local opcodeNum = code % 64
    if opcodeNum < 0 then opcodeNum = opcodeNum + 64 end
    local opcode = OpcodeName[opcodeNum] or "Unknown"

    local ins = IR.Instruction.new(chunk, opcode)
    ins.Data = code

    if self._expectingSetlistData then
        self._expectingSetlistData = false
        ins.InstructionType = "Data"
        return ins
    end

    local ucode = code >= 0 and code or (code + 4294967296)
    ins.A = math.floor(ucode / 64) % 256

    local t = ins.InstructionType
    if t == "ABC" then
        ins.B = math.floor(ucode / 2^23) % 512
        ins.C = math.floor(ucode / 2^14) % 512
    elseif t == "ABx" then
        ins.B = math.floor(ucode / 2^14) % 262144
        ins.C = -1
    elseif t == "AsBx" then
        ins.B = math.floor(ucode / 2^14) % 262144 - 131071
        ins.C = -1
    end

    if opcode == "SetList" and ins.C == 0 then
        self._expectingSetlistData = true
    end
    return ins
end

function Deserializer:_DecodeInstructions(chunk)
    local list  = {}
    local count = self:_ReadInt32()
    for i = 1, count do list[i] = self:_DecodeInstruction(chunk) end
    return list
end

function Deserializer:_DecodeConstant()
    local c = IR.Constant.new()
    local t = self:_ReadByte()
    if t == 0 then
        c.Type, c.Data = "Nil", nil
    elseif t == 1 then
        c.Type, c.Data = "Boolean", self:_ReadByte() ~= 0
    elseif t == 3 then
        c.Type, c.Data = "Number", self:_ReadDouble()
    elseif t == 4 then
        c.Type, c.Data = "String", self:_ReadString()
    else
        error("Unknown constant type tag: " .. tostring(t))
    end
    return c
end

function Deserializer:_DecodeConstants()
    local list  = {}
    local count = self:_ReadInt32()
    for i = 1, count do list[i] = self:_DecodeConstant() end
    return list
end

function Deserializer:_DecodeChunks()
    local list  = {}
    local count = self:_ReadInt32()
    for i = 1, count do list[i] = self:_DecodeChunk() end
    return list
end

function Deserializer:_DecodeChunk()
    local c = IR.Chunk.new()
    c.Name           = self:_ReadString()
    c.Line           = self:_ReadInt32()
    c.LastLine       = self:_ReadInt32()
    c.UpvalueCount   = self:_ReadByte()
    c.ParameterCount = self:_ReadByte()
    c.VarargFlag     = self:_ReadByte()
    c.StackSize      = self:_ReadByte()

    c.Instructions = self:_DecodeInstructions(c)
    c.Constants    = self:_DecodeConstants()
    c.Functions    = self:_DecodeChunks()

    c:UpdateMappings()
    for _, ins in ipairs(c.Instructions) do ins:SetupRefs() end

    local count = self:_ReadInt32()
    for i = 1, count do
        c.Instructions[i].Line = self:_ReadInt32()
    end

    count = self:_ReadInt32()
    for _ = 1, count do
        self:_ReadString()
        self:_ReadInt32()
        self:_ReadInt32()
    end

    count = self:_ReadInt32()
    for i = 1, count do c.Upvalues[i] = self:_ReadString() end

    return c
end

function Deserializer:DecodeFile()
    local header = self:_ReadInt32()
    if header ~= 0x61754C1B and header ~= 0x1B4C7561 then
        error("Invalid luac file (bad signature).")
    end

    local ver = self:_ReadByte()
    if ver ~= 0x51 then
        error(string.format("Only Lua 5.1 is supported; got 0x%02X", ver))
    end

    self:_ReadByte()
    self._bigEndian = (self:_ReadByte() == 0)
    self:_ReadByte()
    self._sizeSizeT = self:_ReadByte()
    self:_ReadByte()
    self._sizeNumber = self:_ReadByte()
    if self._sizeNumber ~= 8 then
        error("Only 8-byte lua_Number supported; got " .. self._sizeNumber)
    end
    self:_ReadByte()

    return self:_DecodeChunk()
end

return {
    Deserializer = Deserializer,
    OpcodeNumber = OpcodeNumber,
    OpcodeName   = OpcodeName,
}

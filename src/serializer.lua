-- src/serializer.lua
-- SerializeLChunk: emits the obfuscated byte stream consumed by the VM.
-- Wire format matches VMStrings gBits8/16/32 + ChunkStep.Instructions emit.
--
-- Per instruction:
--   gBits8(descriptor)  — bit0 = 0 (real inst), bits1-2 = Type, bits3-5 = Mask
--   gBits16(VIndex)     — virtual opcode index
--   gBits16(A)          — operand A (post-mutate)
--   gBits16(B)          — operand B (short form; Type-dependent extension follows)
--   Type 0: gBits16(C)
--   Type 1: gBits32(B) overwrite  — ABx
--   Type 2: gBits32(B) overwrite  — AsBx
--   Type 3: gBits32(B) + gBits16(C) — AsBx+aux

local M = {}

local Serializer = {}
Serializer.__index = Serializer

function Serializer.new(context, settings)
    return setmetatable({
        ctx      = context,
        settings = settings,
        out      = {},
        xorKey   = context.PrimaryXorKey,
    }, Serializer)
end

local function xorByte(key, b)
    local r, p = 0, 1
    local a, k = b, key
    while a > 0 or k > 0 do
        local ra, rk = a % 2, k % 2
        if ra ~= rk then r = r + p end
        a = math.floor(a / 2)
        k = math.floor(k / 2)
        p = p * 2
    end
    return r
end

function Serializer:_pushByte(v)
    self.out[#self.out + 1] = string.char(xorByte(self.xorKey, v % 256))
end

function Serializer:_gBits8(v)
    self:_pushByte(v)
end

function Serializer:_gBits16(v)
    v = v % 65536
    self:_pushByte(v % 256)
    self:_pushByte(math.floor(v / 256) % 256)
end

function Serializer:_gBits32(v)
    v = v % 4294967296
    if v < 0 then v = v + 4294967296 end
    self:_pushByte(v % 256)
    self:_pushByte(math.floor(v / 256) % 256)
    self:_pushByte(math.floor(v / 65536) % 256)
    self:_pushByte(math.floor(v / 16777216) % 256)
end

function Serializer:_gFloat(d)
    if d ~= d then
        self:_gBits32(0); self:_gBits32(0x7FF80000); return
    end
    local sign = (d < 0 or (d == 0 and 1/d < 0)) and 1 or 0
    d = math.abs(d)
    if d == math.huge then
        self:_gBits32(0); self:_gBits32(0x7FF00000 + sign * 0x80000000); return
    end
    local exp, mant
    if d == 0 then
        exp, mant = 0, 0
    else
        exp = math.floor(math.log(d, 2))
        mant = d / 2^exp - 1
        exp = exp + 1023
        if exp <= 0 then
            mant = d / 2^(-1022)
            exp = 0
        end
    end
    local mantInt = math.floor(mant * 2^52)
    local left = mantInt % 4294967296
    local top = math.floor(mantInt / 4294967296)
    local right = (exp % 2048) * 1048576 + top + sign * 2147483648
    self:_gBits32(left)
    self:_gBits32(right)
end

function Serializer:_gString(s)
    self:_gBits32(#s)
    for i = 1, #s do self:_pushByte(s:byte(i)) end
end

function Serializer:_writeInstruction(ins)
    local custom = ins.CustomData
    if not custom or not custom.Opcode then
        error("Instruction has no CustomData.Opcode — run IsUsed first")
    end
    local v = custom.Opcode
    local vIndex = v.VIndex
    local A, B, C = ins.A, ins.B, ins.C

    local wireType = 0
    if ins.InstructionType == "ABx" then wireType = 1
    elseif ins.InstructionType == "AsBx" then wireType = 2
    elseif ins.InstructionType == "Data" then wireType = 0
    end

    -- Constant mask: mutators may have set ins.ConstantMask during
    -- vopcode.Mutate. Pull from that if present.
    local mask = ins.ConstantMask or 0
    if mask < 0 or mask > 7 then mask = 0 end

    local descriptor = (wireType % 4) * 2 + (mask % 8) * 8
    self:_gBits8(descriptor)

    self:_gBits16(vIndex)
    self:_gBits16(A % 65536)

    if wireType == 0 then
        self:_gBits16(B % 65536)
        self:_gBits16((C or 0) % 65536)
    elseif wireType == 1 then
        self:_gBits16(B % 65536)
        self:_gBits32(B)
    elseif wireType == 2 then
        self:_gBits16(B % 65536)
        self:_gBits32(B + 65536)
    else
        self:_gBits16(B % 65536)
        self:_gBits16((C or 0) % 65536)
    end
end

function Serializer:_emitConstants(consts)
    self:_gBits32(#consts)
    local cm = self.ctx.ConstantMapping
    for _, k in ipairs(consts) do
        if k.Type == "Boolean" then
            self:_gBits8(cm.bool)
            self:_gBits8(k.Data and 1 or 0)
        elseif k.Type == "Number" then
            self:_gBits8(cm.float)
            self:_gFloat(k.Data)
        elseif k.Type == "String" then
            self:_gBits8(cm.string)
            self:_gString(k.Data)
        else
            error("Unsupported constant type: " .. tostring(k.Type))
        end
    end
end

function Serializer:_emitChunk(chunk)
    self:_emitConstants(chunk.Constants)

    for _, step in ipairs(self.ctx.ChunkSteps) do
        if step == self.ctx.ChunkStep.ParameterCount then
            self:_gBits8(chunk.ParameterCount)
        elseif step == self.ctx.ChunkStep.Instructions then
            self:_gBits32(#chunk.Instructions)
            for _, ins in ipairs(chunk.Instructions) do
                self:_writeInstruction(ins)
            end
        elseif step == self.ctx.ChunkStep.Functions then
            self:_gBits32(#chunk.Functions)
            for _, f in ipairs(chunk.Functions) do
                self:_emitChunk(f)
            end
        elseif step == self.ctx.ChunkStep.LineInfo then
            if self.settings.PreserveLineInfo then
                self:_gBits32(#chunk.Instructions)
                for _, ins in ipairs(chunk.Instructions) do
                    self:_gBits32(ins.Line or 0)
                end
            end
        end
    end
end

function M.SerializeLChunk(context, settings, headChunk)
    local s = Serializer.new(context, settings)
    s:_emitChunk(headChunk)
    return table.concat(s.out)
end

return M

-- tests/serializer_roundtrip.lua
-- Build a tiny chunk, assign dummy VIndex to a stub vopcode, serialize,
-- decode with a reference reader, assert wire format matches.

package.path = "./?.lua;./?/init.lua;" .. package.path

local IR        = require("src.chunk")
local Settings  = require("src.settings")
local Context   = require("src.context")
local Serialize = require("src.serializer")

local root = IR.Chunk.new()
root.Name = "@test"
root.Line = 0
root.LastLine = 0
root.UpvalueCount, root.ParameterCount, root.VarargFlag, root.StackSize = 0, 0, 2, 2
root.Upvalues = {}

local ret = IR.Instruction.new(root, "Return")
ret.A, ret.B, ret.C = 0, 1, 0
ret.Line = 1

root.Instructions = { ret }
root.Constants    = {}
root.Functions    = {}
root:UpdateMappings()
ret:SetupRefs()

-- Stub vopcode with VIndex
local stubVOpcode = { VIndex = 3 }
ret.CustomData = { Opcode = stubVOpcode }

local settings = Settings.new({ BytecodeCompress = true, Seed = 1 })
local ctx      = Context.new(root, settings)
local bytes    = Serialize.SerializeLChunk(ctx, settings, root)

print(string.format("#serialized = %d bytes", #bytes))

-- Reference decoder — mirrors VMStrings gBits8/16/32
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

local pos = 1
local function gBits8()
    local b = xorByte(ctx.PrimaryXorKey, bytes:byte(pos))
    pos = pos + 1
    return b
end
local function gBits16()
    local w = xorByte(ctx.PrimaryXorKey, bytes:byte(pos))
    local x = xorByte(ctx.PrimaryXorKey, bytes:byte(pos + 1))
    pos = pos + 2
    return x * 256 + w
end
local function gBits32()
    local w = xorByte(ctx.PrimaryXorKey, bytes:byte(pos))
    local x = xorByte(ctx.PrimaryXorKey, bytes:byte(pos + 1))
    local y = xorByte(ctx.PrimaryXorKey, bytes:byte(pos + 2))
    local z = xorByte(ctx.PrimaryXorKey, bytes:byte(pos + 3))
    pos = pos + 4
    return z * 16777216 + y * 65536 + x * 256 + w
end

-- Constants (empty)
local constCount = gBits32()
assert(constCount == 0, "expected 0 constants, got " .. constCount)

-- Read each step in ctx.ChunkSteps order
local instrCount, paramCount
local ctxStep = ctx.ChunkStep
for _, step in ipairs(ctx.ChunkSteps) do
    if step == ctxStep.ParameterCount then
        paramCount = gBits8()
    elseif step == ctxStep.Instructions then
        instrCount = gBits32()
        assert(instrCount == 1, "expected 1 instruction, got " .. instrCount)
        local descriptor = gBits8()
        local vIndex     = gBits16()
        local A          = gBits16()
        local B0         = gBits16()
        local wireType   = math.floor(descriptor / 2) % 4
        assert(vIndex == 3,     "expected VIndex 3, got " .. vIndex)
        assert(A == 0,          "expected A 0, got " .. A)
        if wireType == 0 then
            local C = gBits16()
            assert(C == 0, "expected C 0, got " .. C)
        end
    elseif step == ctxStep.Functions then
        local funcCount = gBits32()
        assert(funcCount == 0, "expected 0 functions, got " .. funcCount)
    elseif step == ctxStep.LineInfo then
        -- skipped (PreserveLineInfo false)
    end
end

assert(paramCount == 0, "expected ParameterCount 0, got " .. tostring(paramCount))

print("PASS: obfuscated wire format verified (VIndex, A, C round-trip).")

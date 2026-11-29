-- src/generate_vm.lua
-- The assembler. Ports Generator.GenerateVM.
-- Takes a context + settings + head chunk, produces the obfuscated Lua source.

local Compress         = require("src.compress")
local Serialize        = require("src.serializer")
local Dispatch         = require("src.dispatch")
local IsUsed           = require("src.is_used")
local Mutations        = require("src.mutations")
local SuperOps         = require("src.superops")
local Vmp1             = require("runtime.vmp1")
local Vmp2             = require("runtime.vmp2")
local Vmp3             = require("runtime.vmp3")
local Registry         = require("vopcodes.init")

-- Trigger registration of all vopcode files
require("vopcodes.arithmetic")
require("vopcodes.unary")
require("vopcodes.compare")
require("vopcodes.load")
require("vopcodes.table")
require("vopcodes.flow")
require("vopcodes.call")

local M = {}

local function shuffle(tbl, rng)
    for i = #tbl, 2, -1 do
        local j = (rng() % i) + 1
        tbl[i], tbl[j] = tbl[j], tbl[i]
    end
end

function M.GenerateVM(context, settings)
    local rng = context._rng
    local headChunk = context.HeadChunk

    -- 1. Collect + filter vopcodes by IsUsed
    local virtuals = {}
    for _, cls in ipairs(Registry.GetAll()) do
        if IsUsed.IsUsed(headChunk, cls, context) then
            virtuals[#virtuals + 1] = cls
        end
    end

    -- 2. Mutations (only if enabled — off by default in milestone 2a)
    if settings.Mutate then
        local muts = Mutations.GenerateMutations(virtuals, rng)
        -- Cap at MaxMutations
        while #muts > settings.MaxMutations do table.remove(muts) end

        local used = {}
        Mutations.FoldMutations(muts, used, headChunk)

        for mut in pairs(used) do
            virtuals[#virtuals + 1] = mut
        end
    end

    -- 3. SuperOperators (skipped for milestone 2a — enable after OpSuperOperator.cs)
    if settings.SuperOperators then
        -- Placeholder: super-op path requires OpSuperOperator.IsInstruction,
        -- which needs a full comparison across sub-opcode arrays. Left as a
        -- no-op for now; enable when OpSuperOperator.cs is ported.
    end

    -- 4. Shuffle + assign VIndex
    shuffle(virtuals, rng)
    for i = 1, #virtuals do virtuals[i].VIndex = i - 1 end

    -- 5. Serialize to bytes
    local bytes = Serialize.SerializeLChunk(context, settings, headChunk)

    -- 6. Compress (or raw) the byte stream
    local compressedPayload, rawBytes
    if settings.BytecodeCompress then
        compressedPayload = Compress.CompressedToString(Compress.Compress(bytes))
    else
        rawBytes = bytes
    end

    -- 7. Emit VM source
    local vm = {}

    vm[#vm + 1] = Vmp1.emit({
        BytecodeCompress = settings.BytecodeCompress,
        compressedPayload = compressedPayload,
        rawBytes          = rawBytes,
        XorKey            = context.PrimaryXorKey,
        ConstantMapping   = context.ConstantMapping,
    })

    vm[#vm + 1] = Vmp2.emit()
    vm[#vm + 1] = Dispatch.GetStr(virtuals, rng)
    vm[#vm + 1] = Vmp3.emit()

    local out = table.concat(vm)

    -- 8. Substitute OP_* placeholders
    out = out:gsub("OP_ENUM", "1")
             :gsub("OP_A",    "2")
             :gsub("OP_B",    "3")
             :gsub("OP_C",    "4")

    return out
end

return M

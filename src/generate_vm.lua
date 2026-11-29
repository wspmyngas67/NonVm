-- src/generate_vm.lua (updated)

local Compress         = require("src.compress")
local Serialize        = require("src.serializer")
local Dispatch         = require("src.dispatch")
local IsUsed           = require("src.is_used")
local Mutations        = require("src.mutations")
local SuperOps         = require("src.superops")
local Vmp1             = require("runtime.vmp1")
local Vmp2             = require("runtime.vmp2")
local Vmp3             = require("runtime.vmp3")
local DeserializeBody  = require("runtime.deserialize_body")
local Registry         = require("vopcodes.init")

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

    local virtuals = {}
    for _, cls in ipairs(Registry.GetAll()) do
        if IsUsed.IsUsed(headChunk, cls, context) then
            virtuals[#virtuals + 1] = cls
        end
    end

    if settings.Mutate then
        local muts = Mutations.GenerateMutations(virtuals, rng)
        while #muts > settings.MaxMutations do table.remove(muts) end
        local used = {}
        Mutations.FoldMutations(muts, used, headChunk)
        for mut in pairs(used) do
            virtuals[#virtuals + 1] = mut
        end
    end

    if settings.SuperOperators then
        -- no-op for milestone 2a
    end

    shuffle(virtuals, rng)
    for i = 1, #virtuals do virtuals[i].VIndex = i - 1 end

    local bytes = Serialize.SerializeLChunk(context, settings, headChunk)

    local compressedPayload, rawBytes
    if settings.BytecodeCompress then
        compressedPayload = Compress.CompressedToString(Compress.Compress(bytes))
    else
        rawBytes = bytes
    end

    local vm = {}

    vm[#vm + 1] = Vmp1.emit({
        BytecodeCompress = settings.BytecodeCompress,
        compressedPayload = compressedPayload,
        rawBytes          = rawBytes,
        XorKey            = context.PrimaryXorKey,
        ConstantMapping   = context.ConstantMapping,
    })

    -- NEW: shuffled ChunkSteps body
    vm[#vm + 1] = DeserializeBody.emit(context, settings)

    vm[#vm + 1] = Vmp2.emit()
    vm[#vm + 1] = Dispatch.GetStr(virtuals, rng)
    vm[#vm + 1] = Vmp3.emit()

    local out = table.concat(vm)

    out = out:gsub("OP_ENUM", "1")
             :gsub("OP_A",    "2")
             :gsub("OP_B",    "3")
             :gsub("OP_C",    "4")

    return out
end

return M

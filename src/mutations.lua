-- src/mutations.lua
-- GenerateMutations + FoldMutations. Ports Generator.GenerateMutations and
-- Generator.FoldMutations.

local M = {}

local function shuffle(tbl, rng)
    for i = #tbl, 2, -1 do
        local j = (rng() % i) + 1
        tbl[i], tbl[j] = tbl[j], tbl[i]
    end
end

-- Each OpMutated = { Registers = {r1, r2, r3}, Mutated = baseVOpcode, VIndex = -1 }
function M.GenerateMutations(virtuals, rng)
    local mutated = {}

    for _, opc in ipairs(virtuals) do
        if opc.Name ~= "OpSuperOperator" then
            local count = (rng() % 15) + 35  -- 35..49
            for _ = 1, count do
                local regs = { 0, 1, 2 }
                shuffle(regs, rng)

                mutated[#mutated + 1] = {
                    Registers = regs,
                    Mutated   = opc,
                    VIndex    = -1,
                    IsMutation = true,
                }
            end
        end
    end

    shuffle(mutated, rng)
    return mutated
end

-- Walk each chunk. For every instruction, swap ins.CustomData.Opcode to
-- a matching OpMutated variant if available.
function M.FoldMutations(mutations, used, chunk)
    local skip = {}
    for i = 0, #chunk.Instructions - 1 do
        local opc = chunk.Instructions[i + 1]
        if opc.OpCode == "Closure" then
            local ref = opc.RefOperands[1]
            if ref and ref.UpvalueCount then
                for j = 1, ref.UpvalueCount do skip[i + j] = true end
            end
        end
    end

    for i = 0, #chunk.Instructions - 1 do
        if not skip[i] then
            local opc  = chunk.Instructions[i + 1]
            local data = opc.CustomData
            if data and data.Opcode then
                for _, mut in ipairs(mutations) do
                    if data.Opcode == mut.Mutated and data.WrittenOpcode == nil then
                        used[mut] = true
                        data.Opcode = mut
                        break
                    end
                end
            end
        end
    end

    for _, sub in ipairs(chunk.Functions) do
        M.FoldMutations(mutations, used, sub)
    end
end

return M

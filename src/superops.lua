-- src/superops.lua
-- GenerateSuperOperators + FoldAdditionalSuperOperators.
-- Ports Generator.GenerateSuperOperators and FoldAdditionalSuperOperators.

local M = {}

local function isSkipBoundary(opc)
    local op = opc.OpCode
    return op == "Eq" or op == "Lt" or op == "Le"
        or op == "Test" or op == "TestSet" or op == "TForLoop"
        or op == "SetList"
        or (op == "LoadBool" and opc.C ~= 0)
        or op == "ForLoop" or op == "ForPrep" or op == "Jmp"
end

-- Build a list of OpSuperOperator candidates from contiguous runs.
function M.GenerateSuperOperators(chunk, maxSize, minSize, results)
    minSize = minSize or 5
    results = results or {}

    local skip = {}
    for i = 0, #chunk.Instructions - 1 do
        local opc = chunk.Instructions[i + 1]

        if opc.OpCode == "Closure" then
            skip[i] = true
            local ref = opc.RefOperands[1]
            if ref and ref.UpvalueCount then
                for j = 0, ref.UpvalueCount - 1 do skip[i + j + 1] = true end
            end
        elseif isSkipBoundary(opc) then
            skip[i + 1] = true
        end
    end

    local c = 0
    while c < #chunk.Instructions do
        local targetCount = maxSize
        local super = { SubOpcodes = {}, IsSuperOperator = true, VIndex = -1 }
        local d = true
        local cutoff = targetCount
        local skipThis = false

        for j = 0, targetCount - 1 do
            if (c + j > #chunk.Instructions - 1) or skip[c + j] then
                cutoff = j
                d = false
                break
            end
        end

        if not d then
            if cutoff < minSize then
                c = c + cutoff + 1
                skipThis = true
            else
                targetCount = cutoff
                super.SubOpcodes = {}
            end
        end

        if not skipThis then
            for j = 0, targetCount - 1 do
                local ins = chunk.Instructions[c + j + 1]
                if ins.CustomData and ins.CustomData.Opcode then
                    super.SubOpcodes[#super.SubOpcodes + 1] = ins.CustomData.Opcode
                end
            end
            if #super.SubOpcodes > 0 then
                results[#results + 1] = super
            end
            c = c + targetCount + 1
        end
    end

    for _, sub in ipairs(chunk.Functions) do
        M.GenerateSuperOperators(sub, maxSize, minSize, results)
    end

    return results
end

-- Walk chunk, mark instructions consumed by matching super-ops.
function M.FoldAdditionalSuperOperators(chunk, operators, counter)
    counter.folded = counter.folded or 0

    local skip = {}
    for i = 0, #chunk.Instructions - 1 do
        local opc = chunk.Instructions[i + 1]

        if opc.OpCode == "Closure" then
            skip[i] = true
            local ref = opc.RefOperands[1]
            if ref and ref.UpvalueCount then
                for j = 0, ref.UpvalueCount - 1 do skip[i + j + 1] = true end
            end
        elseif isSkipBoundary(opc) then
            skip[i + 1] = true
        end

        if opc.CustomData and opc.CustomData.WrittenOpcode
           and opc.CustomData.WrittenOpcode.SubOpcodes then
            local sub = opc.CustomData.WrittenOpcode
            for j = 0, #sub.SubOpcodes - 1 do skip[i + j] = true end
        end
    end

    local c = 0
    while c < #chunk.Instructions do
        if skip[c] then
            c = c + 1
        else
            local used = false
            for _, op in ipairs(operators) do
                local targetCount = #op.SubOpcodes
                local cu = true
                for j = 0, targetCount - 1 do
                    if (c + j > #chunk.Instructions - 1) or skip[c + j] then
                        cu = false
                        break
                    end
                end
                if cu then
                    local taken = {}
                    for j = 0, targetCount - 1 do
                        taken[j + 1] = chunk.Instructions[c + j + 1]
                    end
                    if op.IsInstruction and op:IsInstruction(taken) then
                        for j = 0, targetCount - 1 do
                            skip[c + j] = true
                            chunk.Instructions[c + j + 1].CustomData.WrittenOpcode =
                                { IsSuperOperator = true, VIndex = 0 }
                        end
                        chunk.Instructions[c + 1].CustomData.WrittenOpcode = op
                        used = true
                        break
                    end
                end
            end
            if not used then
                c = c + 1
            else
                counter.folded = counter.folded + 1
            end
        end
    end

    for _, sub in ipairs(chunk.Functions) do
        M.FoldAdditionalSuperOperators(sub, operators, counter)
    end
end

return M

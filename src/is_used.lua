-- src/is_used.lua
-- Recursive reachability: which VOpcode subclasses are needed by any chunk?
-- Also assigns ins.CustomData.Opcode for each matching instruction.

local M = {}

function M.IsUsed(chunk, vopcode, context)
    local isUsed = false

    for _, ins in ipairs(chunk.Instructions) do
        if vopcode:IsInstruction(ins) then
            if not context.InstructionMapping[ins.OpCode] then
                context.InstructionMapping[ins.OpCode] = vopcode
            end
            ins.CustomData = { Opcode = vopcode, WrittenOpcode = nil }
            isUsed = true
        end
    end

    for _, sub in ipairs(chunk.Functions) do
        if M.IsUsed(sub, vopcode, context) then isUsed = true end
    end

    return isUsed
end

return M

-- runtime/deserialize_body.lua
-- Emits the shuffled ChunkStep loop that fills Chunk[1..4] from the byte stream.
-- Matches Generator.cs's "for i in 0..StepCount" loop.

local M = {}

local SNIPPETS = {
    ParameterCount = "Chunk[3] = gBits8();\n",

    Instructions = [[
for Idx=1,gBits32() do
    local Descriptor = gBits8();
    if (gBit(Descriptor, 1, 1) == 0) then
        local Type = gBit(Descriptor, 2, 3);
        local Mask = gBit(Descriptor, 4, 6);
        local Inst = { gBits16(), gBits16(), nil, nil };
        if (Type == 0) then
            Inst[OP_B] = gBits16();
            Inst[OP_C] = gBits16();
        elseif(Type==1) then
            Inst[OP_B] = gBits32();
        elseif(Type==2) then
            Inst[OP_B] = gBits32() - (2 ^ 16)
        elseif(Type==3) then
            Inst[OP_B] = gBits32() - (2 ^ 16)
            Inst[OP_C] = gBits16();
        end;
        if (gBit(Mask, 1, 1) == 1) then Inst[OP_A] = Consts[Inst[OP_A]] end
        if (gBit(Mask, 2, 2) == 1) then Inst[OP_B] = Consts[Inst[OP_B]] end
        if (gBit(Mask, 3, 3) == 1) then Inst[OP_C] = Consts[Inst[OP_C]] end
        Instrs[Idx] = Inst;
    end
end;
]],

    Functions = "for Idx=1,gBits32() do Functions[Idx-1]=Deserialize();end;\n",

    LineInfo = "if true then for Idx=1,gBits32() do Lines[Idx]=gBits32();end;end;\n",
}

-- When PreserveLineInfo is false, LineInfo is emitted as a no-op so
-- the byte count matches.
local LINEINFO_DISABLED = ""

function M.emit(context, settings)
    local out = {}
    for _, step in ipairs(context.ChunkSteps) do
        if step == context.ChunkStep.ParameterCount then
            out[#out + 1] = SNIPPETS.ParameterCount
        elseif step == context.ChunkStep.Instructions then
            out[#out + 1] = SNIPPETS.Instructions
        elseif step == context.ChunkStep.Functions then
            out[#out + 1] = SNIPPETS.Functions
        elseif step == context.ChunkStep.LineInfo then
            if settings.PreserveLineInfo then
                out[#out + 1] = SNIPPETS.LineInfo
            else
                out[#out + 1] = LINEINFO_DISABLED
            end
        end
    end
    return table.concat(out)
end

return M

-- runtime/vmp2.lua
-- Emits VMP2: closes Deserialize(), then opens Wrap() with the exec loop header.

local M = {}

local BODY = [[
return Chunk;end;

local function Wrap(Chunk, Upvalues, Env)
    local Instr  = Chunk[1];
    local Proto  = Chunk[2];
    local Params = Chunk[3];

    return function(...)
        local Instr  = Instr;
        local Proto  = Proto;
        local Params = Params;

        local _R = _R
        local InstrPoint = 1;
        local Top = -1;

        local Vararg = {};
        local Args    = {...};

        local PCount = Select('#', ...) - 1;

        local Lupvals    = {};
        local Stk        = {};

        for Idx = 0, PCount do
            if (Idx >= Params) then
                Vararg[Idx - Params] = Args[Idx + 1];
            else
                Stk[Idx] = Args[Idx + 1];
            end;
        end;

        local Varargsz = PCount - Params + 1

        local Inst;
        local Enum;

        while true do
            Inst        = Instr[InstrPoint];
            Enum        = Inst[OP_ENUM];
]]

function M.emit()
    return BODY
end

return M

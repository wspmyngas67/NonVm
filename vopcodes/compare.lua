-- vopcodes/compare.lua
-- Eq / Lt / Le — 2 variants each (B constant or register). Test / TestSet.

local Registry = require("vopcodes.init")

local function emit2(name, cmpop, skipOnTrue)
    Registry.register({
        Name = name,
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B <= 255
        end,
        GetObfuscated = function()
            return string.format(
                "if (Stk[Inst[OP_A]] %s Stk[Inst[OP_B]]) ~= (Inst[OP_C] == 0) then InstrPoint=InstrPoint+1 end;",
                cmpop)
        end,
        Mutate = function(self, ins) end,
    })

    Registry.register({
        Name = name .. "K",
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B > 255
        end,
        GetObfuscated = function()
            return string.format(
                "if (Stk[Inst[OP_A]] %s Inst[OP_B]) ~= (Inst[OP_C] == 0) then InstrPoint=InstrPoint+1 end;",
                cmpop)
        end,
        Mutate = function(self, ins)
            ins.B = ins.B - 255
            ins.ConstantMask = ins.ConstantMask + 2
        end,
    })
end

emit2("Eq", "==", true)
emit2("Lt", "<",  true)
emit2("Le", "<=", true)

Registry.register({
    Name = "Test",
    IsInstruction = function(self, ins) return ins.OpCode == "Test" end,
    GetObfuscated = function()
        return "if (Stk[Inst[OP_A]] ~= Inst[OP_C]) then InstrPoint=InstrPoint+1 end;"
    end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "TestSet",
    IsInstruction = function(self, ins) return ins.OpCode == "TestSet" end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]];if (Stk[Inst[OP_A]] ~= Inst[OP_C]) then InstrPoint=InstrPoint+1 end;"
    end,
    Mutate = function(self, ins) end,
})

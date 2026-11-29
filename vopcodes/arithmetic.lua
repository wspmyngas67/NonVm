-- vopcodes/arithmetic.lua
-- Add / Sub / Mul / Div / Mod / Pow — 4 variants each (B/C constant or register).

local Registry = require("vopcodes.init")

local function emit4(name, op, sym)
    -- Variant 1: B and C are registers
    Registry.register({
        Name  = name,
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B <= 255 and ins.C <= 255
        end,
        GetObfuscated = function(self, ctx)
            return string.format("Stk[Inst[OP_A]]=Stk[Inst[OP_B]]%sStk[Inst[OP_C]];", sym)
        end,
        Mutate = function(self, ins) end,
    })

    -- Variant 2: B is constant
    Registry.register({
        Name  = name .. "B",
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B > 255 and ins.C <= 255
        end,
        GetObfuscated = function(self, ctx)
            return string.format("Stk[Inst[OP_A]] = Inst[OP_B] %s Stk[Inst[OP_C]];", sym)
        end,
        Mutate = function(self, ins)
            ins.B = ins.B - 255
            ins.ConstantMask = ins.ConstantMask + 2
        end,
    })

    -- Variant 3: C is constant
    Registry.register({
        Name  = name .. "C",
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B <= 255 and ins.C > 255
        end,
        GetObfuscated = function(self, ctx)
            return string.format("Stk[Inst[OP_A]] = Stk[Inst[OP_B]] %s Inst[OP_C];", sym)
        end,
        Mutate = function(self, ins)
            ins.C = ins.C - 255
            ins.ConstantMask = ins.ConstantMask + 4
        end,
    })

    -- Variant 4: both constant
    Registry.register({
        Name  = name .. "BC",
        IsInstruction = function(self, ins)
            return ins.OpCode == name and ins.B > 255 and ins.C > 255
        end,
        GetObfuscated = function(self, ctx)
            return string.format("Stk[Inst[OP_A]] = Inst[OP_B] %s Inst[OP_C];", sym)
        end,
        Mutate = function(self, ins)
            ins.B = ins.B - 255
            ins.C = ins.C - 255
            ins.ConstantMask = ins.ConstantMask + 6
        end,
    })
end

emit4("Add",  "Add",  "+")
emit4("Sub",  "Sub",  "-")
emit4("Mul",  "Mul",  "*")
emit4("Div",  "Div",  "/")
emit4("Mod",  "Mod",  "%")
emit4("Pow",  "Pow",  "^")

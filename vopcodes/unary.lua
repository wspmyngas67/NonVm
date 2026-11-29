-- vopcodes/unary.lua
-- Unm / Not / Len / Concat / Move.

local Registry = require("vopcodes.init")

Registry.register({
    Name = "Unm",
    IsInstruction = function(self, ins) return ins.OpCode == "Unm" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=-Stk[Inst[OP_B]];" end,
    Mutate = function() end,
})

Registry.register({
    Name = "Not",
    IsInstruction = function(self, ins) return ins.OpCode == "Not" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=not Stk[Inst[OP_B]];" end,
    Mutate = function() end,
})

Registry.register({
    Name = "Len",
    IsInstruction = function(self, ins) return ins.OpCode == "Len" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=#Stk[Inst[OP_B]];" end,
    Mutate = function() end,
})

Registry.register({
    Name = "Concat",
    IsInstruction = function(self, ins) return ins.OpCode == "Concat" end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]]..Stk[Inst[OP_C]];"
    end,
    Mutate = function() end,
})

Registry.register({
    Name = "Move",
    IsInstruction = function(self, ins) return ins.OpCode == "Move" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]];" end,
    Mutate = function() end,
})

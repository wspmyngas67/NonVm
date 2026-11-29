-- vopcodes/load.lua
-- LoadConst / LoadBool / LoadNil / GetUpval / SetUpval / GetGlobal / SetGlobal / VarArg.

local Registry = require("vopcodes.init")

Registry.register({
    Name = "LoadConst",
    IsInstruction = function(self, ins) return ins.OpCode == "LoadConst" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=Inst[OP_B];" end,
    Mutate = function(ins)
        ins.B = ins.B + 1   -- 0-based ConstantMap → 1-based Consts
        ins.ConstantMask = ins.ConstantMask + 2
    end,
})

Registry.register({
    Name = "LoadBool",
    IsInstruction = function(self, ins) return ins.OpCode == "LoadBool" end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=(Inst[OP_B]~=0);if Inst[OP_C]~=0 then InstrPoint=InstrPoint+1 end;"
    end,
    Mutate = function() end,
})

Registry.register({
    Name = "LoadNil",
    IsInstruction = function(self, ins) return ins.OpCode == "LoadNil" end,
    GetObfuscated = function()
        return "for Idx=Inst[OP_A],Inst[OP_B] do Stk[Idx]=nil end;"
    end,
    Mutate = function() end,
})

Registry.register({
    Name = "GetUpval",
    IsInstruction = function(self, ins) return ins.OpCode == "GetUpval" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=Lupvals[Inst[OP_B]];" end,
    Mutate = function() end,
})

Registry.register({
    Name = "SetUpval",
    IsInstruction = function(self, ins) return ins.OpCode == "SetUpval" end,
    GetObfuscated = function() return "Lupvals[Inst[OP_B]]=Stk[Inst[OP_A]];" end,
    Mutate = function() end,
})

Registry.register({
    Name = "GetGlobal",
    IsInstruction = function(self, ins) return ins.OpCode == "GetGlobal" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]=Env[Inst[OP_B]];" end,
    Mutate = function(ins)
        ins.B = ins.B + 1
        ins.ConstantMask = ins.ConstantMask + 2
    end,
})

Registry.register({
    Name = "SetGlobal",
    IsInstruction = function(self, ins) return ins.OpCode == "SetGlobal" end,
    GetObfuscated = function() return "Env[Inst[OP_B]]=Stk[Inst[OP_A]];" end,
    Mutate = function(ins)
        ins.B = ins.B + 1
        ins.ConstantMask = ins.ConstantMask + 2
    end,
})

Registry.register({
    Name = "VarArg",
    IsInstruction = function(self, ins) return ins.OpCode == "VarArg" end,
    GetObfuscated = function()
        return "if Inst[OP_B]~=0 then for Idx=Inst[OP_A],Inst[OP_A]+Inst[OP_B]-1 do Stk[Idx]=Vararg[Idx-Inst[OP_A]] end end;"
    end,
    Mutate = function() end,
})

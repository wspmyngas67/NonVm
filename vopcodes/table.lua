-- vopcodes/table.lua
-- GetTable / SetTable / NewTable / SetList / Self.

local Registry = require("vopcodes.init")

-- GetTable: register C
Registry.register({
    Name = "GetTable",
    IsInstruction = function(self, ins)
        return ins.OpCode == "GetTable" and ins.C <= 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]][Stk[Inst[OP_C]]];"
    end,
    Mutate = function(self, ins) end,
})

-- GetTable: constant C
Registry.register({
    Name = "GetTableK",
    IsInstruction = function(self, ins)
        return ins.OpCode == "GetTable" and ins.C > 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]][Inst[OP_C]];"
    end,
    Mutate = function(self, ins)
        ins.C = ins.C - 255
        ins.ConstantMask = ins.ConstantMask + 4
    end,
})

-- SetTable: register B, register C
Registry.register({
    Name = "SetTable",
    IsInstruction = function(self, ins)
        return ins.OpCode == "SetTable" and ins.B <= 255 and ins.C <= 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]][Stk[Inst[OP_B]]]=Stk[Inst[OP_C]];"
    end,
    Mutate = function(self, ins) end,
})

-- SetTable: constant B
Registry.register({
    Name = "SetTableBK",
    IsInstruction = function(self, ins)
        return ins.OpCode == "SetTable" and ins.B > 255 and ins.C <= 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]][Inst[OP_B]]=Stk[Inst[OP_C]];"
    end,
    Mutate = function(self, ins)
        ins.B = ins.B - 255
        ins.ConstantMask = ins.ConstantMask + 2
    end,
})

-- SetTable: constant C
Registry.register({
    Name = "SetTableCK",
    IsInstruction = function(self, ins)
        return ins.OpCode == "SetTable" and ins.B <= 255 and ins.C > 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]][Stk[Inst[OP_B]]]=Inst[OP_C];"
    end,
    Mutate = function(self, ins)
        ins.C = ins.C - 255
        ins.ConstantMask = ins.ConstantMask + 4
    end,
})

Registry.register({
    Name = "NewTable",
    IsInstruction = function(self, ins) return ins.OpCode == "NewTable" end,
    GetObfuscated = function() return "Stk[Inst[OP_A]]={};" end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "SetList",
    IsInstruction = function(self, ins) return ins.OpCode == "SetList" end,
    GetObfuscated = function()
        return "local Idx=1;while Inst[OP_C]>0 and Stk[Inst[OP_B]][Idx]~=nil do Stk[Inst[OP_A]][Idx]=Stk[Inst[OP_B]][Idx];Idx=Idx+1 end;"
    end,
    Mutate = function(self, ins) end,
})

-- Self: register C
Registry.register({
    Name = "Self",
    IsInstruction = function(self, ins)
        return ins.OpCode == "Self" and ins.C <= 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]][Stk[Inst[OP_C]]];Stk[Inst[OP_A]+1]=Stk[Inst[OP_B]];"
    end,
    Mutate = function(self, ins) end,
})

-- Self: constant C
Registry.register({
    Name = "SelfK",
    IsInstruction = function(self, ins)
        return ins.OpCode == "Self" and ins.C > 255
    end,
    GetObfuscated = function()
        return "Stk[Inst[OP_A]]=Stk[Inst[OP_B]][Inst[OP_C]];Stk[Inst[OP_A]+1]=Stk[Inst[OP_B]];"
    end,
    Mutate = function(self, ins)
        ins.C = ins.C - 255
        ins.ConstantMask = ins.ConstantMask + 4
    end,
})

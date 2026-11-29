-- vopcodes/flow.lua
-- Jmp / ForLoop / ForPrep / TForLoop / Close.

local Registry = require("vopcodes.init")

Registry.register({
    Name = "Jmp",
    IsInstruction = function(self, ins) return ins.OpCode == "Jmp" end,
    GetObfuscated = function() return "InstrPoint=Inst[OP_B];" end,
    Mutate = function(self, ins)
        ins.B = ins.B + ins.PC + 1
    end,
})

Registry.register({
    Name = "ForLoop",
    IsInstruction = function(self, ins) return ins.OpCode == "ForLoop" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];local Step=Stk[A+2];local Idx=Stk[A]+Step;Stk[A]=Idx;if (Step>0 and Idx<=Stk[A+1]) or (Step<=0 and Idx>=Stk[A+1]) then InstrPoint=Inst[OP_B];else InstrPoint=InstrPoint+1;end;"
    end,
    Mutate = function(self, ins)
        ins.B = ins.B + ins.PC + 1
    end,
})

Registry.register({
    Name = "ForPrep",
    IsInstruction = function(self, ins) return ins.OpCode == "ForPrep" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];local Step=Stk[A+2];if Step>0 then Stk[A+1]=math.floor((Stk[A+1]-Stk[A])/Step);else Stk[A+1]=math.floor((Stk[A]-Stk[A+1])/-Step);end;Stk[A]=Stk[A]+Step;InstrPoint=InstrPoint+1;"
    end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "TForLoop",
    IsInstruction = function(self, ins) return ins.OpCode == "TForLoop" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];if Stk[A+1]~=nil then Stk[A]=Stk[A+1];else InstrPoint=Inst[OP_B];end;"
    end,
    Mutate = function(self, ins)
        ins.B = ins.B + ins.PC + 1
    end,
})

Registry.register({
    Name = "Close",
    IsInstruction = function(self, ins) return ins.OpCode == "Close" end,
    GetObfuscated = function() return "for Idx=Inst[OP_A],-1,-1 do Stk[Idx]=nil end;" end,
    Mutate = function(self, ins) end,
})

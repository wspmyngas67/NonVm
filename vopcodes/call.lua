-- vopcodes/call.lua
-- Call / TailCall / Return / Closure.

local Registry = require("vopcodes.init")

Registry.register({
    Name = "Call",
    IsInstruction = function(self, ins) return ins.OpCode == "Call" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];local Results,B=_R(pcall(Stk[A],Unpack(Stk,A+1,Inst[OP_C])))if B then for Idx=1,Results-1 do Stk[A+Idx-1]=nil end;A,Results=Inst[OP_A],Results-1;else error(A[2]) end;for Idx=1,Results do Stk[A+Idx-1]=_R()[Idx]end;InstrPoint=InstrPoint+1;"
    end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "TailCall",
    IsInstruction = function(self, ins) return ins.OpCode == "TailCall" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];return Stk[A](Unpack(Stk,A+1,Inst[OP_C]))"
    end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "Return",
    IsInstruction = function(self, ins) return ins.OpCode == "Return" end,
    GetObfuscated = function()
        return "do return Unpack(Stk,Inst[OP_A],Inst[OP_B]) end;"
    end,
    Mutate = function(self, ins) end,
})

Registry.register({
    Name = "Closure",
    IsInstruction = function(self, ins) return ins.OpCode == "Closure" end,
    GetObfuscated = function()
        return "local A=Inst[OP_A];local Proto=Proto[Inst[OP_B]];local Upvals={};for Idx=1,Proto[4] do local Inst=Instr[InstrPoint+Idx];Upvals[Idx]=Stk[Inst[OP_B]]end;InstrPoint=InstrPoint+Proto[4];Stk[A]=Wrap(Proto,Upvals,Env);"
    end,
    Mutate = function(self, ins) end,
})

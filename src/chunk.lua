-- src/chunk.lua

local IR = {}

local Constant = {}
Constant.__index = Constant

function Constant.new(typ, data)
    return setmetatable({
        Type           = typ or nil,
        Data           = data,
        BackReferences = {},
    }, Constant)
end

IR.Constant = Constant

local Instruction = {}
Instruction.__index = Instruction

Instruction.ABC  = "ABC"
Instruction.ABx  = "ABx"
Instruction.AsBx = "AsBx"
Instruction.Data = "Data"

Instruction.RA = 1
Instruction.RB = 2
Instruction.RC = 4

Instruction.Mappings = {
    Move = "ABC", LoadConst = "ABx", LoadBool = "ABC", LoadNil = "ABC",
    GetUpval = "ABC", GetGlobal = "ABx", GetTable = "ABC",
    SetGlobal = "ABx", SetUpval = "ABC", SetTable = "ABC",
    NewTable = "ABC", Self = "ABC",
    Add = "ABC", Sub = "ABC", Mul = "ABC", Div = "ABC",
    Mod = "ABC", Pow = "ABC", Unm = "ABC", Not = "ABC",
    Len = "ABC", Concat = "ABC",
    Jmp = "AsBx", Eq = "ABC", Lt = "ABC", Le = "ABC",
    Test = "ABC", TestSet = "ABC",
    Call = "ABC", TailCall = "ABC", Return = "ABC",
    ForLoop = "AsBx", ForPrep = "AsBx", TForLoop = "ABC",
    SetList = "ABC", Close = "ABC", Closure = "ABx", VarArg = "ABC",
    SetTop = "ABC", PushStack = "ABC", NewStack = "ABC", SetFenv = "ABC",
}

function Instruction.new(chunk, opcode)
    return setmetatable({
        Chunk           = chunk,
        OpCode          = opcode,
        InstructionType = Instruction.Mappings[opcode] or Instruction.ABC,
        A = 0, B = 0, C = 0,
        Data = 0,
        PC   = 0,
        Line = 0,
        RefOperands    = { nil, nil, nil },
        BackReferences = {},
        CustomData     = nil,
        ConstantMask   = 0,
    }, Instruction)
end

function Instruction:SetupRefs()
    self.RefOperands = { nil, nil, nil }
    local c  = self.Chunk
    local op = self.OpCode

    if op == "LoadConst" or op == "GetGlobal" or op == "SetGlobal" then
        local k = c.Constants[self.B + 1]
        self.RefOperands[1] = k
        if k then table.insert(k.BackReferences, self) end

    elseif op == "Jmp" or op == "ForLoop" or op == "ForPrep" then
        local pc  = c.InstructionMap[self]
        local tgt = c.Instructions[pc + self.B + 2]
        self.RefOperands[1] = tgt
        if tgt then table.insert(tgt.BackReferences, self) end

    elseif op == "Closure" then
        self.RefOperands[1] = c.Functions[self.B + 1]

    elseif op == "GetTable" or op == "SetTable"
        or op == "Add"  or op == "Sub"  or op == "Mul"
        or op == "Div"  or op == "Mod"  or op == "Pow"
        or op == "Eq"   or op == "Lt"   or op == "Le"
        or op == "Self" then
        if self.B > 255 then
            self.RefOperands[1] = c.Constants[self.B - 256 + 1]
        end
        if self.C > 255 then
            self.RefOperands[2] = c.Constants[self.C - 256 + 1]
        end
    end
end

function Instruction:UpdateRegisters()
    if self.InstructionType == "Data" then return end
    local c = self.Chunk
    self.PC = c.InstructionMap[self]

    local op = self.OpCode
    if op == "LoadConst" or op == "GetGlobal" or op == "SetGlobal" then
        self.B = c.ConstantMap[self.RefOperands[1]]

    elseif op == "Jmp" or op == "ForLoop" or op == "ForPrep" then
        self.B = c.InstructionMap[self.RefOperands[1]] - self.PC - 1

    elseif op == "Closure" then
        self.B = c.FunctionMap[self.RefOperands[1]]

    elseif op == "GetTable" or op == "SetTable"
        or op == "Add"  or op == "Sub"  or op == "Mul"
        or op == "Div"  or op == "Mod"  or op == "Pow"
        or op == "Eq"   or op == "Lt"   or op == "Le"
        or op == "Self" then
        local ro1, ro2 = self.RefOperands[1], self.RefOperands[2]
        if ro1 ~= nil and type(ro1) == "table" and ro1.Type ~= nil then
            self.B = c.ConstantMap[ro1] + 256
        end
        if ro2 ~= nil and type(ro2) == "table" and ro2.Type ~= nil then
            self.C = c.ConstantMap[ro2] + 256
        end
    end
end

IR.Instruction = Instruction

------------------------------------------------------------------
-- Chunk
------------------------------------------------------------------
local Chunk = {}
Chunk.__index = Chunk

function Chunk.new()
    return setmetatable({
        Name           = "",
        Line           = 0,
        LastLine       = 0,
        UpvalueCount   = 0,
        ParameterCount = 0,
        VarargFlag     = 0,
        StackSize      = 0,
        CurrentOffset      = 0,
        CurrentParamOffset = 0,
        Instructions   = {},
        InstructionMap = {},
        Constants      = {},
        ConstantMap    = {},
        Functions      = {},
        FunctionMap    = {},
        Upvalues       = {},
    }, Chunk)
end

function Chunk:UpdateMappings()
    self.InstructionMap = {}
    self.ConstantMap    = {}
    self.FunctionMap    = {}
    for i = 1, #self.Instructions do
        self.InstructionMap[self.Instructions[i]] = i - 1
    end
    for i = 1, #self.Constants do
        self.ConstantMap[self.Constants[i]] = i - 1
    end
    for i = 1, #self.Functions do
        self.FunctionMap[self.Functions[i]] = i - 1
    end
end

IR.Chunk = Chunk

return IR

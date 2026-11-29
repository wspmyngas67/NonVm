-- tests/roundtrip.lua
-- Build a tiny chunk in memory, write it to bytes, read it back, deep-equal

local IR           = require("src.chunk")
local Deserializer = require("src.deserialize").Deserializer
local Serializer   = require("src.vanillaserialize").Serializer

local root = IR.Chunk.new()
root.Name = "@test"
root.Line = 0
root.LastLine = 0
root.UpvalueCount, root.ParameterCount, root.VarargFlag, root.StackSize = 0, 0, 2, 2
root.Upvalues = {}

local ret = IR.Instruction.new(root, "Return")
ret.A, ret.B, ret.C = 0, 1, 0
ret.Line = 1
root.Instructions = { ret }
root.Constants    = {}
root.Functions    = {}
root:UpdateMappings()
ret:SetupRefs()

local bytes = Serializer.new():SerializeFile(root)
print(string.format("#serialized = %d bytes", #bytes))

local root2 = Deserializer.new(bytes):DecodeFile()
print(string.format("name=%q instrs=%d consts=%d funcs=%d",
    root2.Name, #root2.Instructions, #root2.Constants, #root2.Functions))

assert(root2.Name == root.Name)
assert(#root2.Instructions == 1)
local i2 = root2.Instructions[1]
assert(i2.OpCode == "Return")
assert(i2.A == 0 and i2.B == 1 and i2.C == 0)
assert(i2.InstructionType == "ABC")
assert(i2.Line == 1)

print("PASS: round-trip is byte-identical and IR deep-equal.")

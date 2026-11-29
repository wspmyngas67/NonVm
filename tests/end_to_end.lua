-- tests/end_to_end.lua
-- Full pipeline: build a "return 42" chunk, obfuscate, load, run, assert result.

package.path = "./?.lua;./?/init.lua;" .. package.path

local IR        = require("src.chunk")
local Settings  = require("src.settings")
local Context   = require("src.context")
local Generate  = require("src.generate_vm")

-- Build: function() return 42 end
local root = IR.Chunk.new()
root.Name = "@test"
root.Line = 0
root.LastLine = 0
root.UpvalueCount, root.ParameterCount, root.VarargFlag, root.StackSize = 0, 0, 2, 2
root.Upvalues = {}

-- Instructions:
--   LOADK  R0, K0   ; LoadConst 0, const 42
--   RETURN R0, 1    ; Return 0, 1
local loadk = IR.Instruction.new(root, "LoadConst")
loadk.A, loadk.B, loadk.C = 0, 0, -1
loadk.Line = 1

local ret = IR.Instruction.new(root, "Return")
ret.A, ret.B, ret.C = 0, 1, 0
ret.Line = 2

root.Instructions = { loadk, ret }
root.Constants    = { IR.Constant.new("Number", 42) }
root.Functions    = {}
root:UpdateMappings()
loadk:SetupRefs()
ret:SetupRefs()

-- Obfuscate with Mutate=false, SuperOperators=false for milestone 2a
local settings = Settings.new({
    Seed             = 1,
    BytecodeCompress = true,
    Mutate           = false,
    SuperOperators   = false,
    PreserveLineInfo = false,
})
local ctx = Context.new(root, settings)
local out = Generate.GenerateVM(ctx, settings)

print(string.format("#obfuscated = %d bytes", #out))

-- Load and run
local fn, err = loadstring(out, "=obfuscated")
if not fn then
    print("LOAD ERROR: " .. tostring(err))
    print("---- output head ----")
    print(out:sub(1, 400))
    error("obfuscated output failed to load")
end

local ok, result = pcall(fn)
if not ok then
    print("RUN ERROR: " .. tostring(result))
    error("obfuscated output failed to run")
end

assert(result == 42, "expected 42, got " .. tostring(result))
print("PASS: return 42 round-trip through obfuscator.")

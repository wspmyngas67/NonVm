-- src/init.lua
-- NonVM — VM-based Luau obfuscator.
--
-- ⚠ WORK IN PROGRESS — do not use in production yet.
--    Milestone 2a: single-opcode pipeline verified end-to-end on "return 42".
--    Mutate / SuperOperators / ControlFlow / EncryptStrings land next.

local Deserialize = require("src.deserialize")
local Settings    = require("src.settings")
local Context     = require("src.context")
local Generate    = require("src.generate_vm")

local M = {}

M.VERSION = "0.1.0"

-- Obfuscate a compiled Lua 5.1 .luac byte string.
-- Returns the obfuscated Lua source string.
function M.Obfuscate(luacBytes, settingsOverrides)
    local settings = Settings.new(settingsOverrides)
    local headChunk = Deserialize.Deserializer.new(luacBytes):DecodeFile()
    local context = Context.new(headChunk, settings)
    return Generate.GenerateVM(context, settings)
end

return M

-- src/settings.lua
-- settings

local Settings = {}
Settings.__index = Settings

function Settings.new(overrides)
    local s = setmetatable({
        EncryptStrings          = false,
        EncryptImportantStrings = false,
        ControlFlow             = true,
        BytecodeCompress        = true,
        DecryptTableLen         = 500,
        PreserveLineInfo        = false,
        Mutate                  = true,
        SuperOperators          = true,
        MaxMegaSuperOperators   = 120,
        MaxMiniSuperOperators   = 120,
        MaxMutations            = 200,
        Seed                    = 42,
    }, Settings)

    if overrides then
        for k, v in pairs(overrides) do s[k] = v end
    end
    return s
end

return Settings

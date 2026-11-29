-- vopcodes/init.lua
-- Registry of VOpcode subclasses. Mirrors IronBrew2 Obfuscator/Opcodes layout.

local Registry = {}

Registry.All = {}

function Registry.register(cls)
    Registry.All[#Registry.All + 1] = cls
    return cls
end

function Registry.GetAll()
    return Registry.All
end

return Registry

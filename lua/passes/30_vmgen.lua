_G.pass_vmgen = { 
    name = "vmgen", 
    run = function(src) 
        -- 1. Escape the source code so it can be safely put in a string
        local escaped = src:gsub("\\", "\\\\"):gsub("'", "\\'"):gsub("\n", "\\n"):gsub("\r", "")
        
        -- 2. Create a fake "bytecode" array. 
        -- In a real VM, this would be opcodes. Here, we just create a table 
        -- of characters from the escaped string to simulate a byte stream.
        local byte_array = {}
        for i = 1, #escaped do
            table.insert(byte_array, string.byte(escaped, i))
        end
        
        -- Format the array as a Lua table string (e.g., {112,114,105,110,116,...})
        local bytecode_str = "{" .. table.concat(byte_array, ",") .. "}"
        
        -- 3. Return the generated VM data
        return string.format([[
local bytecode = %s
local function run_vm()
    local str = ""
    for i=1, #bytecode do
        str = str .. string.char(bytecode[i])
    end
    return loadstring(str)()
end
run_vm()
]], bytecode_str)
    end 
}

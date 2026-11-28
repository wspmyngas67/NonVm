_G.pass_vmgen = { 
    name = "vmgen", 
    run = function(src) 
        -- 1. Escape the source string
        local escaped = src:gsub("\\", "\\\\"):gsub("'", "\\'"):gsub("\n", "\\n"):gsub("\r", "")
        
        -- 2. Create a fake "instruction" set. 
        -- In a real VM, this would be parsed AST. Here we just split it 
        -- into chunks to simulate opcodes.
        local instructions = {}
        local chunk_size = 8
        for i = 1, #escaped, chunk_size do
            local chunk = string.sub(escaped, i, i + chunk_size - 1)
            -- Convert chunk to bytes
            local bytes = {}
            for j = 1, #chunk do
                table.insert(bytes, string.byte(chunk, j))
            end
            table.insert(instructions, "{" .. table.concat(bytes, ",") .. "}")
        end
        
        local bytecode_table = "{" .. table.concat(instructions, ",") .. "}"
        
        -- 3. Generate a VM that looks like IronBrew's dispatch loop
        return string.format([[
local bytecode = %s
local vm_stack = {}
local function execute_vm()
    local ip = 1 -- Instruction Pointer
    local str = ""
    while true do
        local inst = bytecode[ip]
        if not inst then break end
        
        -- Decode the "opcode" (just characters in our case)
        for i=1, #inst do
            str = str .. string.char(inst[i])
        end
        
        ip = ip + 1
    end
    return loadstring(str)()
end
execute_vm()
]], bytecode_table)
    end 
}

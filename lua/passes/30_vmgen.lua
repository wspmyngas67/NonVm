_G.pass_vmgen = { 
    name = "vmgen", 
    run = function(src) 
        if _G.prometheus_obfuscate then
            local success, result = pcall(_G.prometheus_obfuscate, src)
            if success then
                return result
            else
                return "-- NonVm Error: VM generation failed.\n-- Reason: " .. tostring(result) .. "\n\n" .. src
            end
        else
            return "-- NonVm Warning: VM engine not loaded.\n" .. src
        end
    end 
}

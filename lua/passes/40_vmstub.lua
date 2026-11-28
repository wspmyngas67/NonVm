_G.pass_vmstub = { 
    name = "vmstub", 
    run = function(src) 
        -- The actual VM stub (the execution loop) is generated 
        -- inside 30_vmgen.lua. This step just passes it along.
        return src 
    end 
}

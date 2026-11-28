_G.pass_constants = { 
    name = "constants", 
    run = function(src) 
        -- In a full obfuscator, this step would extract strings and numbers 
        -- into a global table and encrypt them.
        -- Currently, we pass the source to the next step.
        return src 
    end 
}

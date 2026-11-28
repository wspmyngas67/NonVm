_G.pass_parse = { 
    name = "parse", 
    run = function(src) 
        -- In the future, this is where a lexer/parser would convert 
        -- the raw string into an Abstract Syntax Tree (AST).
        -- For our custom bytecode VM, we just pass the raw source
        -- directly to the next step.
        return src 
    end 
}

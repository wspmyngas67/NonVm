function obfuscate(src)
    local current_code = src
    current_code = _G.pass_parse.run(current_code)
    current_code = _G.pass_controlflow.run(current_code)
    current_code = _G.pass_constants.run(current_code)
    current_code = _G.pass_vmgen.run(current_code)
    current_code = _G.pass_vmstub.run(current_code)
    current_code = _G.pass_minify.run(current_code)
    current_code = _G.ironbrew_wrap(current_code)
    return current_code
end

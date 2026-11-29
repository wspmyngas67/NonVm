-- tests/run_all.lua
-- Runs every test file in tests/. Lua 5.1 / LuaJIT / Luau.

package.path = "./?.lua;./?/init.lua;" .. package.path

local FILES = {
    "tests/roundtrip.lua",
    "tests/compress_roundtrip.lua",
    "tests/serializer_roundtrip.lua",
    "tests/end_to_end.lua",
}

local failed = 0
for _, file in ipairs(FILES) do
    io.write("Running " .. file .. "... ")
    local ok, err = pcall(dofile, file)
    if ok then
        print("OK")
    else
        failed = failed + 1
        print("FAIL")
        print("  " .. tostring(err))
    end
end

if failed > 0 then
    error(failed .. " test(s) failed")
else
    print("\nAll tests passed.")
end

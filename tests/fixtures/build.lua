-- tests/fixtures/build.lua
-- Compiles .lua fixtures to .luac using system luac.
-- Run once: lua tests/fixtures/build.lua
-- Requires `luac` on PATH (Lua 5.1).

local names = { "return0", "hello" }
for _, name in ipairs(names) do
    local src = "tests/fixtures/" .. name .. ".lua"
    local out = "tests/fixtures/" .. name .. ".luac"
    local ok = os.execute("luac -o " .. out .. " " .. src)
    print(name, ok and "ok" or "FAILED")
end

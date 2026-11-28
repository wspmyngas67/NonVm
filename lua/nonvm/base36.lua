_G.base36 = {
    decompress = function(b)
        local c, d, e = "", "", {}
        local f = 256
        local g = {}
        for h = 0, f - 1 do g[h] = string.char(h) end
        local i = 1
        local function k()
            local l = tonumber(string.sub(b, i, i), 36)
            i = i + 1
            local m = tonumber(string.sub(b, i, i + l - 1), 36)
            i = i + l
            return m
        end
        c = string.char(k())
        e[1] = c
        while i < #b do
            local n = k()
            if g[n] then d = g[n] else d = c .. string.sub(c, 1, 1) end
            g[f] = c .. string.sub(d, 1, 1)
            e[#e + 1], c, f = d, d, f + 1
        end
        return table.concat(e)
    end,
    compress = function(str)
        local dict = {}
        for i = 0, 255 do dict[string.char(i)] = i end
        local next_code = 256
        local current = ""
        local out = {}
        
        for i = 1, #str do
            local char = string.sub(str, i, i)
            local combined = current .. char
            if dict[combined] then
                current = combined
            else
                table.insert(out, dict[current])
                dict[combined] = next_code
                next_code = next_code + 1
                current = char
            end
        end
        if current ~= "" then table.insert(out, dict[current]) end
        
        -- Convert array of numbers to base36 string with length prefixes
        local res = ""
        for _, v in ipairs(out) do
            local b36 = ""
            local num = v
            repeat
                local rem = num % 36
                local char = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
                b36 = string.sub(char, rem + 1, rem + 1) .. b36
                num = math.floor(num / 36)
            until num == 0
            
            local len36 = ""
            local l = #b36
            repeat
                local rem = l % 36
                local char = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
                len36 = string.sub(char, rem + 1, rem + 1) .. len36
                l = math.floor(l / 36)
            until l == 0
            
            res = res .. len36 .. b36
        end
        return res
    end
}

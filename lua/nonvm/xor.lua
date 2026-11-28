_G.xor = function(l, n)
    -- If the Lua environment has the bit library, use it (Lua 5.1 with bitop)
    local bit = bit or {}
    if bit.bxor then return bit.bxor(l, n) end
    
    -- xor
    local e, o = 1, 0 
    while l > 0 and n > 0 do 
        local a, c = l % 2, n % 2 
        if a ~= c then o = o + e end 
        l, n, e = (l - a) / 2, (n - c) / 2, e * 2 
    end 
    if l < n then l = n end 
    while l > 0 do 
        local n = l % 2 
        if n > 0 then o = o + e end 
        l, e = (l - n) / 2, e * 2 
    end 
    return o 
end

_G.base36 = {
    decode = function(d)
        local f=tonumber;local t=string.sub;local C=table.concat;local h=string.char;
        local l,n,c="","",{}local o=256;local i={}for e=0,o-1 do i[e]=h(e)end;
        local e=1;local function a()local l=f(t(d,e,e),36)e=e+1;local n=f(t(d,e,e+l-1),36)e=e+l;return n end;
        l=h(a())c[1]=l;while e<#d do local e=a()if i[e]then n=i[e]else n=l..t(l,1,1)end;i[o]=l..t(n,1,1)c[#c+1],l,o=n,n,o+1 end;return C(c)
    end,
    -- Simple base36 encoder for our mimicry
    encode = function(str)
        local chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        local res = ""
        for i = 1, #str do
            local byte = string.byte(str, i)
            -- Just a simple byte-to-base36 mapping for the lookalike
            local b1 = math.floor(byte / 36)
            local b2 = byte % 36
            res = res .. string.sub(chars, b1 + 1, b1 + 1) .. string.sub(chars, b2 + 1, b2 + 1)
        end
        return res
    end
}

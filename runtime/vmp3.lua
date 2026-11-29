-- runtime/vmp3.lua
-- Emits VMP3: closes the exec loop, closes Wrap, and boots.

local M = {}

local BODY = [[
            InstrPoint  = InstrPoint + 1;
        end;
    end;
end;
return Wrap(Deserialize(), {}, GetFEnv())();
]]

function M.emit()
    return BODY
end

return M

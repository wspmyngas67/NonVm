-- src/context.lua
-- ObfuscationContext — holds the XOR key, constant tag mapping
-- and shuffled ChunkSteps order

local Context = {}
Context.__index = Context

local ChunkStep = {
    ParameterCount = 1,
    Instructions   = 2,
    Functions      = 3,
    LineInfo       = 4,
}

local function rngFromSeed(seed)
    local state = math.floor(seed or 42) % 4294967296
    if state == 0 then state = 2654435769 end
    return function()
        state = (state * 1664525 + 1013904223) % 4294967296
        return state
    end
end

local function shuffle(tbl, rng)
    for i = #tbl, 2, -1 do
        local j = (rng() % i) + 1
        tbl[i], tbl[j] = tbl[j], tbl[i]
    end
end

function Context.new(headChunk, settings)
    local rng = rngFromSeed(settings.Seed)

    local ctx = setmetatable({
        HeadChunk          = headChunk,
        Settings           = settings,
        PrimaryXorKey      = (rng() % 255) + 1,
        ConstantMapping    = {},
        ChunkSteps         = nil,
        InstructionMapping = {},
        ChunkStep          = ChunkStep,
        _rng               = rng,
    }, Context)

    local tags = { 1, 2, 3 }
    shuffle(tags, rng)
    ctx.ConstantMapping.bool   = tags[1]
    ctx.ConstantMapping.float  = tags[2]
    ctx.ConstantMapping.string = tags[3]

    local steps = {
        ChunkStep.ParameterCount,
        ChunkStep.Instructions,
        ChunkStep.Functions,
        ChunkStep.LineInfo,
    }
    shuffle(steps, rng)
    ctx.ChunkSteps = steps

    return ctx
end

function Context:random() return self._rng() end

return Context

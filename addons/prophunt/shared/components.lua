local ecs = lib.ecs
local config = require('addons.prophunt.config.shared')

local Phase = ecs.phases('prophunt.Phase', { 'waiting', 'hiding', 'seeking', 'intermission' }, {
    waiting = { 'hiding', 'intermission' },
    hiding = { 'seeking', 'intermission' },
    seeking = { 'intermission' },
    intermission = { 'hiding' },
})

---@class ProphuntScoreStore : EcsStore
---@field wins integer[]

---@class ProphuntDisguiseStore : EcsStore
---@field model integer[]
---@field variation integer[]
---@field placed boolean[]
---@field heading number[]
---@field nextCallAt integer[]
---@field readyAt integer[]
---@field charges integer[]

---@class ProphuntDecoyStore : EcsStore
---@field round integer[]
---@field model integer[]
---@field variation integer[]
---@field heading number[]
---@field x number[]
---@field y number[]
---@field z number[]
---@field sound integer[]
---@field callAt integer[]
---@field expiresAt integer[]

---@class ProphuntCooldownsStore : EcsStore
---@field pickedAt integer[]
---@field placedAt integer[]
---@field shotAt integer[]
---@field tauntSound integer[]

---@class ProphuntRound
---@field number integer
---@field rounds integer
---@field phase integer
---@field hideEndsAt integer
---@field endsAt integer
---@field allFound boolean
---@field startedAt integer
---@field autoReadyAt integer

return {
    Phase = Phase,

    Score = ecs.component('prophunt.Score', { wins = { 'integer', 0 } }, { replicate = true }),
    Disguise = ecs.component('prophunt.Disguise', {
        model = 'integer',
        variation = 'integer',
        placed = { 'boolean', false },
        heading = { 'number', 0.0 },
        nextCallAt = { 'time', 0 },
        readyAt = { 'time', 0 },
        charges = { 'integer', config.Prophunt.decoyLimit },
    }, { replicate = true }),
    Decoy = ecs.component('prophunt.Decoy', {
        round = 'integer',
        model = 'integer',
        variation = 'integer',
        heading = 'number',
        x = 'number',
        y = 'number',
        z = 'number',
        sound = 'integer',
        callAt = 'time',
        expiresAt = 'time',
    }, { replicate = true }),
    Cooldowns = ecs.component('prophunt.Cooldowns', {
        pickedAt = { 'integer', 0 },
        placedAt = { 'integer', 0 },
        shotAt = { 'integer', 0 },
        tauntSound = { 'integer', 0 },
    }),

    Found = ecs.tag('prophunt.Found', { replicate = true }),

    Round = ecs.resource('prophunt.Round', {
        number = { 'integer', 0 },
        rounds = { 'integer', 0 },
        phase = Phase,
        hideEndsAt = { 'time', 0 },
        endsAt = { 'time', 0 },
        allFound = { 'boolean', false },
        startedAt = { 'integer', 0 },
        autoReadyAt = { 'integer', 0 },
    }, { replicate = { 'number', 'rounds', 'phase', 'hideEndsAt', 'endsAt' } }),

    PropPickRequested = ecs.event('prophunt.PropPickRequested', { { 'player', 'entity' }, { 'index', 'integer' }, { 'variation', 'integer' } }),
    PropPlacementRequested = ecs.event('prophunt.PropPlacementRequested', { { 'player', 'entity' }, { 'placed', 'boolean' }, { 'heading', 'number' } }),
    TauntRequested = ecs.event('prophunt.TauntRequested', { { 'player', 'entity' }, { 'sound', 'integer' }, { 'round', 'integer' } }),
    DecoyRequested = ecs.event('prophunt.DecoyRequested', { { 'player', 'entity' }, { 'sound', 'integer' }, { 'round', 'integer' } }),
    ShotRequested = ecs.event('prophunt.ShotRequested', { { 'hunter', 'entity' }, { 'target', 'integer' } }),
    PropShot = ecs.event('prophunt.PropShot', { { 'hunter', 'entity' }, { 'prop', 'entity' } }),
    PropTaunted = ecs.event('prophunt.PropTaunted', { { 'prop', 'entity' }, { 'sound', 'integer' }, { 'x', 'number' }, { 'y', 'number' }, { 'z', 'number' } }),
    PropFound = ecs.event('prophunt.PropFound', { { 'prop', 'entity' } }),
    HideEnded = ecs.event('prophunt.HideEnded', { { 'round', 'integer' } }),
    RoundEndDue = ecs.event('prophunt.RoundEndDue', { { 'round', 'integer' } }),
    RespawnDue = ecs.event('prophunt.RespawnDue', { { 'player', 'entity' }, { 'round', 'integer' } }),
}

--- The server API addons and external resources build on, published on `lib`. Addons use these
--- instead of requiring core modules, so core can change its internals without breaking them.

local games = require('core.server.gamemodes.games')
local modes = require('core.server.gamemodes.modes')
local functions = require('core.server.database.functions')

--- Running games: players, teams, roles, zones, ticks, state, vehicles, ending rounds and games.
lib.game = games

--- Registering modes, joining and leaving them, and looking them up.
lib.gamemode = modes

--- Resource KVP helpers shared by everything that persists player data.
lib.db = {
    scheduleFlush = functions.scheduleFlush,
    iterateKvp = functions.iterateKvp,
    getPermanentId = functions.GetPermanentId,
    getSourceFromPermanentId = functions.GetSourceFromPermanentId,
}

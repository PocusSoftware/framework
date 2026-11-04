
local games = require('core.server.gamemodes.games')
local modes = require('core.server.gamemodes.modes')
local functions = require('core.server.database.functions')

core.game = games

core.gamemode = modes

core.db = {
    scheduleFlush = functions.scheduleFlush,
    iterateKvp = functions.iterateKvp,
    getPermanentId = functions.GetPermanentId,
    getSourceFromPermanentId = functions.GetSourceFromPermanentId,
}

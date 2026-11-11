local store = require('addons.crews.server.store')
require('addons.crews.server.commands')
local db = core.db

local crews, crewOfPid, findCrewByName = store.crews, store.crewOfPid, store.findCrewByName

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= lib.resourceName then return end

    store.loadCrews()
end)

core.crews = {
    ---@param source integer
    ---@return Crew?
    ofPlayer = function(source)
        local pid = db.getPermanentId(source)
        return pid and crews[crewOfPid[pid]] or nil
    end,
    ---@param name string
    ---@return Crew?
    findByName = function(name)
        local id = findCrewByName(name)
        return id and crews[id] or nil
    end,
    ---@param id integer
    ---@return Crew?
    get = function(id)
        return crews[id]
    end,
    onlineSources = store.onlineSources,
}

exports('getPlayerCrew', core.crews.ofPlayer)
exports('findCrewByName', core.crews.findByName)
exports('getCrew', core.crews.get)
exports('getCrewOnlineSources', core.crews.onlineSources)

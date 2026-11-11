local GetPlayerFromServerId = GetPlayerFromServerId
local GetPlayerName = GetPlayerName

local lib = _G.lib

---@param serverId integer
---@return string
function lib.playerName(serverId)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return lib.locale('ui.unknown_player', serverId) end
    return GetPlayerName(player)
end


---@class ServerEventNames
---@field CLIENT_ERROR 'pocus_framework:server:clientError'
---@field GAMEMODE_LEFT 'pocus_framework:server:gamemodeLeft'
---@field GAMEMODE_PICKED 'pocus_framework:server:gamemodePicked'
---@field PLAYER_SPAWNED 'pocus_framework:server:playerSpawned'
---@field RECOIL_TOGGLED 'pocus_framework:server:recoilToggled'
---@field SAVE_APPEARANCE 'pocus_framework:server:saveAppearance'
---@field SET_CUSTOM_BUCKET 'pocus_framework:server:setCustomBucket'

---@diagnostic disable-next-line: missing-fields
lib.SERVER_EVENT = {
    CLIENT_ERROR = 'pocus_framework:server:clientError',
    GAMEMODE_LEFT = 'pocus_framework:server:gamemodeLeft',
    GAMEMODE_PICKED = 'pocus_framework:server:gamemodePicked',
    PLAYER_SPAWNED = 'pocus_framework:server:playerSpawned',
    RECOIL_TOGGLED = 'pocus_framework:server:recoilToggled',
    SAVE_APPEARANCE = 'pocus_framework:server:saveAppearance',
    SET_CUSTOM_BUCKET = 'pocus_framework:server:setCustomBucket',
} --[[@as ServerEventNames]]

---@class ClientEventNames
---@field DAMAGE_DEALT 'pocus_framework:client:damageDealt'
---@field DAMAGE_TAKEN 'pocus_framework:client:damageTaken'
---@field GAME_LOBBY 'pocus_framework:client:gameLobby'
---@field GAME_QUEUE 'pocus_framework:client:gameQueue'
---@field GAME_RESULT 'pocus_framework:client:gameResult'
---@field GAME_ROLE_ASSIGNED 'pocus_framework:client:gameRoleAssigned'
---@field GAME_ROLE_REVEALED 'pocus_framework:client:gameRoleRevealed'
---@field GAME_ROUND 'pocus_framework:client:gameRound'
---@field GAME_STATE 'pocus_framework:client:gameState'
---@field KILL_CONFIRMED 'pocus_framework:client:killConfirmed'
---@field LOADOUT_SET 'pocus_framework:client:loadoutSet'
---@field PLAYER_IDENTIFIED 'pocus_framework:client:playerIdentified'
---@field PLAYER_REMOVED 'pocus_framework:client:playerRemoved'
---@field SPAWN 'pocus_framework:client:spawn'
---@field VEHICLE_REPLACED 'pocus_framework:client:vehicleReplaced'
---@field ZONE_ENTERED 'pocus_framework:client:zoneEntered'
---@field ZONE_EXITED 'pocus_framework:client:zoneExited'

---@diagnostic disable-next-line: missing-fields
lib.CLIENT_EVENT = {
    DAMAGE_DEALT = 'pocus_framework:client:damageDealt',
    DAMAGE_TAKEN = 'pocus_framework:client:damageTaken',
    GAME_LOBBY = 'pocus_framework:client:gameLobby',
    GAME_QUEUE = 'pocus_framework:client:gameQueue',
    GAME_RESULT = 'pocus_framework:client:gameResult',
    GAME_ROLE_ASSIGNED = 'pocus_framework:client:gameRoleAssigned',
    GAME_ROLE_REVEALED = 'pocus_framework:client:gameRoleRevealed',
    GAME_ROUND = 'pocus_framework:client:gameRound',
    GAME_STATE = 'pocus_framework:client:gameState',
    KILL_CONFIRMED = 'pocus_framework:client:killConfirmed',
    LOADOUT_SET = 'pocus_framework:client:loadoutSet',
    PLAYER_IDENTIFIED = 'pocus_framework:client:playerIdentified',
    PLAYER_REMOVED = 'pocus_framework:client:playerRemoved',
    SPAWN = 'pocus_framework:client:spawn',
    VEHICLE_REPLACED = 'pocus_framework:client:vehicleReplaced',
    ZONE_ENTERED = 'pocus_framework:client:zoneEntered',
    ZONE_EXITED = 'pocus_framework:client:zoneExited',
} --[[@as ClientEventNames]]

---@class CallbackNames
---@field GET_APPEARANCE 'pocus_framework:server:getAppearance'
---@field GET_GAMEMODES 'pocus_framework:server:getGamemodes'
---@field GET_PLAYERS 'pocus_framework:server:GetPlayers'
---@field GET_SCOREBOARD 'pocus_framework:server:getScoreboard'

---@diagnostic disable-next-line: missing-fields
lib.CALLBACK = {
    GET_APPEARANCE = 'pocus_framework:server:getAppearance',
    GET_GAMEMODES = 'pocus_framework:server:getGamemodes',
    GET_PLAYERS = 'pocus_framework:server:GetPlayers',
    GET_SCOREBOARD = 'pocus_framework:server:getScoreboard',
} --[[@as CallbackNames]]

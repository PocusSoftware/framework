---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field CLIENT_ERROR 'pocus_framework:server:clientError'
---@field GAMEMODE_LEFT 'pocus_framework:server:gamemodeLeft'
---@field GAMEMODE_PICKED 'pocus_framework:server:gamemodePicked'
---@field PLAYER_SPAWNED 'pocus_framework:server:playerSpawned'
---@field RECOIL_TOGGLED 'pocus_framework:server:recoilToggled'
---@field SAVE_APPEARANCE 'pocus_framework:server:saveAppearance'
---@field SET_CUSTOM_BUCKET 'pocus_framework:server:setCustomBucket'

---@class ClientEventNames
---@field DAMAGE_DEALT 'pocus_framework:client:damageDealt'
---@field DAMAGE_TAKEN 'pocus_framework:client:damageTaken'
---@field ECS_SYNC 'pocus_framework:client:ecsSync'
---@field GAME_LOBBY 'pocus_framework:client:gameLobby'
---@field GAME_QUEUE 'pocus_framework:client:gameQueue'
---@field GAME_RESULT 'pocus_framework:client:gameResult'
---@field GAME_ROLE_ASSIGNED 'pocus_framework:client:gameRoleAssigned'
---@field GAME_ROLE_REVEALED 'pocus_framework:client:gameRoleRevealed'
---@field GAME_ROUND 'pocus_framework:client:gameRound'
---@field GAME_STATE 'pocus_framework:client:gameState'
---@field KILL_CONFIRMED 'pocus_framework:client:killConfirmed'
---@field LOADOUT_SET 'pocus_framework:client:loadoutSet'
---@field PICKUP_COLLECTED 'pocus_framework:client:pickupCollected'
---@field PLAYER_IDENTIFIED 'pocus_framework:client:playerIdentified'
---@field PLAYER_REMOVED 'pocus_framework:client:playerRemoved'
---@field SPAWN 'pocus_framework:client:spawn'
---@field VEHICLE_REPLACED 'pocus_framework:client:vehicleReplaced'
---@field ZONE_ENTERED 'pocus_framework:client:zoneEntered'
---@field ZONE_EXITED 'pocus_framework:client:zoneExited'

---@class CallbackNames
---@field GET_APPEARANCE 'pocus_framework:server:getAppearance'
---@field GET_GAMEMODES 'pocus_framework:server:getGamemodes'
---@field GET_PLAYERS 'pocus_framework:server:GetPlayers'
---@field GET_SCOREBOARD 'pocus_framework:server:getScoreboard'

---@class ServerPayload.ClientError
---@field resource string
---@field trace string

---@class ServerPayload.GamemodeLeft

---@class ServerPayload.GamemodePicked
---@field id string

---@class ServerPayload.PlayerSpawned

---@class ServerPayload.RecoilToggled
---@field enabled boolean

---@class ServerPayload.SaveAppearance
---@field appearance table

---@class ServerPayload.SetCustomBucket
---@field bucket number

---@class ClientPayload.DamageDealt
---@field damage number
---@field hitCoords vector3
---@field hitType string

---@class ClientPayload.DamageTaken
---@field damage integer

---@class ClientPayload.EcsSync
---@field batch table
---@field mode string
---@field snapshot? boolean

---@class ClientPayload.GameLobby
---@field label? string
---@field timeLeft? number

---@class ClientPayload.GameQueue
---@field label? string
---@field queued? integer
---@field required? integer

---@class ClientPayload.GameResult
---@field extensions? table
---@field label string
---@field outcome string
---@field position? integer

---@class ClientPayload.GameRoleAssigned
---@field role? string

---@class ClientPayload.GameRoleRevealed
---@field player integer
---@field role string

---@class ClientPayload.GameRound
---@field round integer
---@field rounds integer

---@class ClientPayload.GameState
---@field damageMultiplier? number
---@field data? table
---@field firstPerson? boolean
---@field friendlyFire? boolean
---@field group? string
---@field hud? boolean
---@field label? string
---@field mode? string
---@field noWeaponDamage? boolean
---@field options? table
---@field round? integer
---@field rounds? integer
---@field scoreLimit? integer
---@field state? string
---@field team? string
---@field teams? table
---@field timeLeft? number

---@class ClientPayload.KillConfirmed
---@field victim string

---@class ClientPayload.LoadoutSet
---@field loadout table

---@class ClientPayload.PickupCollected
---@field id integer
---@field kind string
---@field weapon? string

---@class ClientPayload.PlayerIdentified
---@field permanentId integer
---@field serverId integer

---@class ClientPayload.PlayerRemoved
---@field serverId integer

---@class ClientPayload.Spawn
---@field armour? integer
---@field coords vector3|vector4
---@field frozen? boolean
---@field health? integer
---@field invincible? boolean
---@field loadout? table
---@field model? string
---@field noCrits? boolean
---@field showCountdown? boolean
---@field vehicle? integer

---@class ClientPayload.VehicleReplaced
---@field vehicle integer

---@class ClientPayload.ZoneEntered

---@class ClientPayload.ZoneExited

---@overload fun(name: 'pocus_framework:server:clientError', handler: fun(src: integer, payload: ServerPayload.ClientError))
---@overload fun(name: 'pocus_framework:server:gamemodeLeft', handler: fun(src: integer, payload: ServerPayload.GamemodeLeft))
---@overload fun(name: 'pocus_framework:server:gamemodePicked', handler: fun(src: integer, payload: ServerPayload.GamemodePicked))
---@overload fun(name: 'pocus_framework:server:playerSpawned', handler: fun(src: integer, payload: ServerPayload.PlayerSpawned))
---@overload fun(name: 'pocus_framework:server:recoilToggled', handler: fun(src: integer, payload: ServerPayload.RecoilToggled))
---@overload fun(name: 'pocus_framework:server:saveAppearance', handler: fun(src: integer, payload: ServerPayload.SaveAppearance))
---@overload fun(name: 'pocus_framework:server:setCustomBucket', handler: fun(src: integer, payload: ServerPayload.SetCustomBucket))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:clientError', payload: ServerPayload.ClientError)
---@overload fun(name: 'pocus_framework:server:gamemodeLeft', payload: ServerPayload.GamemodeLeft)
---@overload fun(name: 'pocus_framework:server:gamemodePicked', payload: ServerPayload.GamemodePicked)
---@overload fun(name: 'pocus_framework:server:playerSpawned', payload: ServerPayload.PlayerSpawned)
---@overload fun(name: 'pocus_framework:server:recoilToggled', payload: ServerPayload.RecoilToggled)
---@overload fun(name: 'pocus_framework:server:saveAppearance', payload: ServerPayload.SaveAppearance)
---@overload fun(name: 'pocus_framework:server:setCustomBucket', payload: ServerPayload.SetCustomBucket)
---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:damageDealt', handler: fun(payload: ClientPayload.DamageDealt))
---@overload fun(name: 'pocus_framework:client:damageTaken', handler: fun(payload: ClientPayload.DamageTaken))
---@overload fun(name: 'pocus_framework:client:ecsSync', handler: fun(payload: ClientPayload.EcsSync))
---@overload fun(name: 'pocus_framework:client:gameLobby', handler: fun(payload: ClientPayload.GameLobby))
---@overload fun(name: 'pocus_framework:client:gameQueue', handler: fun(payload: ClientPayload.GameQueue))
---@overload fun(name: 'pocus_framework:client:gameResult', handler: fun(payload: ClientPayload.GameResult))
---@overload fun(name: 'pocus_framework:client:gameRoleAssigned', handler: fun(payload: ClientPayload.GameRoleAssigned))
---@overload fun(name: 'pocus_framework:client:gameRoleRevealed', handler: fun(payload: ClientPayload.GameRoleRevealed))
---@overload fun(name: 'pocus_framework:client:gameRound', handler: fun(payload: ClientPayload.GameRound))
---@overload fun(name: 'pocus_framework:client:gameState', handler: fun(payload: ClientPayload.GameState))
---@overload fun(name: 'pocus_framework:client:killConfirmed', handler: fun(payload: ClientPayload.KillConfirmed))
---@overload fun(name: 'pocus_framework:client:loadoutSet', handler: fun(payload: ClientPayload.LoadoutSet))
---@overload fun(name: 'pocus_framework:client:pickupCollected', handler: fun(payload: ClientPayload.PickupCollected))
---@overload fun(name: 'pocus_framework:client:playerIdentified', handler: fun(payload: ClientPayload.PlayerIdentified))
---@overload fun(name: 'pocus_framework:client:playerRemoved', handler: fun(payload: ClientPayload.PlayerRemoved))
---@overload fun(name: 'pocus_framework:client:spawn', handler: fun(payload: ClientPayload.Spawn))
---@overload fun(name: 'pocus_framework:client:vehicleReplaced', handler: fun(payload: ClientPayload.VehicleReplaced))
---@overload fun(name: 'pocus_framework:client:zoneEntered', handler: fun(payload: ClientPayload.ZoneEntered))
---@overload fun(name: 'pocus_framework:client:zoneExited', handler: fun(payload: ClientPayload.ZoneExited))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:damageDealt', payload: ClientPayload.DamageDealt)
---@overload fun(target: integer|string, name: 'pocus_framework:client:damageTaken', payload: ClientPayload.DamageTaken)
---@overload fun(target: integer|string, name: 'pocus_framework:client:ecsSync', payload: ClientPayload.EcsSync)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameLobby', payload: ClientPayload.GameLobby)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameQueue', payload: ClientPayload.GameQueue)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameResult', payload: ClientPayload.GameResult)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameRoleAssigned', payload: ClientPayload.GameRoleAssigned)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameRoleRevealed', payload: ClientPayload.GameRoleRevealed)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameRound', payload: ClientPayload.GameRound)
---@overload fun(target: integer|string, name: 'pocus_framework:client:gameState', payload: ClientPayload.GameState)
---@overload fun(target: integer|string, name: 'pocus_framework:client:killConfirmed', payload: ClientPayload.KillConfirmed)
---@overload fun(target: integer|string, name: 'pocus_framework:client:loadoutSet', payload: ClientPayload.LoadoutSet)
---@overload fun(target: integer|string, name: 'pocus_framework:client:pickupCollected', payload: ClientPayload.PickupCollected)
---@overload fun(target: integer|string, name: 'pocus_framework:client:playerIdentified', payload: ClientPayload.PlayerIdentified)
---@overload fun(target: integer|string, name: 'pocus_framework:client:playerRemoved', payload: ClientPayload.PlayerRemoved)
---@overload fun(target: integer|string, name: 'pocus_framework:client:spawn', payload: ClientPayload.Spawn)
---@overload fun(target: integer|string, name: 'pocus_framework:client:vehicleReplaced', payload: ClientPayload.VehicleReplaced)
---@overload fun(target: integer|string, name: 'pocus_framework:client:zoneEntered', payload: ClientPayload.ZoneEntered)
---@overload fun(target: integer|string, name: 'pocus_framework:client:zoneExited', payload: ClientPayload.ZoneExited)
---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@class lib.callback
lib.callback = {}

---@overload fun(name: 'pocus_framework:server:getAppearance', cb: fun(source: integer): AppearanceData|false)
---@overload fun(name: 'pocus_framework:server:getGamemodes', cb: fun(source: integer): { modes: GameModeListing[], current: string? })
---@overload fun(name: 'pocus_framework:server:GetPlayers', cb: fun(source: integer): table<string, integer?>)
---@overload fun(name: 'pocus_framework:server:getScoreboard', cb: fun(source: integer, page?: integer): ScoreboardData)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:server:getAppearance'): AppearanceData|false
---@overload fun(name: 'pocus_framework:server:getGamemodes'): { modes: GameModeListing[], current: string? }
---@overload fun(name: 'pocus_framework:server:GetPlayers'): table<string, integer?>
---@overload fun(name: 'pocus_framework:server:getScoreboard', page?: integer): ScoreboardData
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:server:getAppearance', cb: fun(result: AppearanceData|false))
---@overload fun(name: 'pocus_framework:server:getGamemodes', cb: fun(result: { modes: GameModeListing[], current: string? }))
---@overload fun(name: 'pocus_framework:server:GetPlayers', cb: fun(result: table<string, integer?>))
---@overload fun(name: 'pocus_framework:server:getScoreboard', cb: fun(result: ScoreboardData), page?: integer)
---@param name never
function lib.callback.trigger(name, ...) end

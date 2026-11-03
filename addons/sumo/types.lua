---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field SUMO_ROUND_ENDED 'pocus_framework:client:sumoRoundEnded'
---@field SUMO_STATE 'pocus_framework:client:sumoState'

---@class CallbackNames

---@class ClientPayload.SumoRoundEnded
---@field winner? integer

---@class ClientPayload.SumoState
---@field alive? table
---@field players? table
---@field round? integer
---@field rounds? integer
---@field running? boolean
---@field timeLeft? number
---@field wins? table
---@field zoneElapsed? number

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:sumoRoundEnded', handler: fun(payload: ClientPayload.SumoRoundEnded))
---@overload fun(name: 'pocus_framework:client:sumoState', handler: fun(payload: ClientPayload.SumoState))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:sumoRoundEnded', payload: ClientPayload.SumoRoundEnded)
---@overload fun(target: integer|string, name: 'pocus_framework:client:sumoState', payload: ClientPayload.SumoState)
---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@param name never
function lib.callback.await(name, ...) end

---@param name never
function lib.callback.trigger(name, ...) end

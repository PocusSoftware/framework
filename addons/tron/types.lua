---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field TRON_CRASHED 'pocus_framework:client:tronCrashed'
---@field TRON_POWERUP 'pocus_framework:client:tronPowerup'
---@field TRON_STATE 'pocus_framework:client:tronState'

---@class CallbackNames

---@class ClientPayload.TronCrashed

---@class ClientPayload.TronPowerup
---@field kind string

---@class ClientPayload.TronState
---@field lives? table
---@field pickups? table
---@field ready? table
---@field riders? table
---@field running? boolean
---@field timeLeft? number
---@field zoneElapsed? number

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:tronCrashed', handler: fun(payload: ClientPayload.TronCrashed))
---@overload fun(name: 'pocus_framework:client:tronPowerup', handler: fun(payload: ClientPayload.TronPowerup))
---@overload fun(name: 'pocus_framework:client:tronState', handler: fun(payload: ClientPayload.TronState))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:tronCrashed', payload: ClientPayload.TronCrashed)
---@overload fun(target: integer|string, name: 'pocus_framework:client:tronPowerup', payload: ClientPayload.TronPowerup)
---@overload fun(target: integer|string, name: 'pocus_framework:client:tronState', payload: ClientPayload.TronState)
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

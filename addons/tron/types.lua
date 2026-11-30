---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field TRON_APPLY_POWERUP 'pocus_framework:client:tronApplyPowerup'
---@field TRON_KILL_RIDER 'pocus_framework:client:tronKillRider'

---@class CallbackNames

---@class ClientPayload.TronApplyPowerup
---@field kind string

---@class ClientPayload.TronKillRider

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:tronApplyPowerup', handler: fun(payload: ClientPayload.TronApplyPowerup))
---@overload fun(name: 'pocus_framework:client:tronKillRider', handler: fun(payload: ClientPayload.TronKillRider))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:tronApplyPowerup', payload: ClientPayload.TronApplyPowerup)
---@overload fun(target: integer|string, name: 'pocus_framework:client:tronKillRider', payload: ClientPayload.TronKillRider)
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

---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field SUMO_SHOW_ROUND_RESULT 'pocus_framework:client:sumoShowRoundResult'

---@class CallbackNames

---@class ClientPayload.SumoShowRoundResult
---@field winner? integer

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:sumoShowRoundResult', handler: fun(payload: ClientPayload.SumoShowRoundResult))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:sumoShowRoundResult', payload: ClientPayload.SumoShowRoundResult)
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

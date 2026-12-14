---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field SUMO_PICK_VEHICLE 'pocus_framework:server:sumoPickVehicle'

---@class ClientEventNames
---@field SUMO_SHOW_ROUND_RESULT 'pocus_framework:client:sumoShowRoundResult'

---@class CallbackNames

---@class ServerPayload.SumoPickVehicle
---@field step integer

---@class ClientPayload.SumoShowRoundResult
---@field winner? integer

---@overload fun(name: 'pocus_framework:server:sumoPickVehicle', handler: fun(src: integer, payload: ServerPayload.SumoPickVehicle))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:sumoPickVehicle', payload: ServerPayload.SumoPickVehicle)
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

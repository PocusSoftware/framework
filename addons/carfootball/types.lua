---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field ROCKET_VEHICLE_PICKED 'pocus_framework:server:rocketVehiclePicked'

---@class ClientEventNames
---@field ROCKET_CELEBRATE_GOAL 'pocus_framework:client:rocketCelebrateGoal'

---@class CallbackNames

---@class ServerPayload.RocketVehiclePicked
---@field index integer

---@class ClientPayload.RocketCelebrateGoal
---@field coords vector3
---@field team string

---@overload fun(name: 'pocus_framework:server:rocketVehiclePicked', handler: fun(src: integer, payload: ServerPayload.RocketVehiclePicked))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:rocketVehiclePicked', payload: ServerPayload.RocketVehiclePicked)
---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:rocketCelebrateGoal', handler: fun(payload: ClientPayload.RocketCelebrateGoal))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:rocketCelebrateGoal', payload: ClientPayload.RocketCelebrateGoal)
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

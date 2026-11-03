---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field ROCKET_VEHICLE_PICKED 'pocus_framework:server:rocketVehiclePicked'

---@class ClientEventNames
---@field ROCKET_GOAL_SCORED 'pocus_framework:client:rocketGoalScored'
---@field ROCKET_OVERTIME_STARTED 'pocus_framework:client:rocketOvertimeStarted'
---@field ROCKET_STATE 'pocus_framework:client:rocketState'

---@class CallbackNames

---@class ServerPayload.RocketVehiclePicked
---@field index integer

---@class ClientPayload.RocketGoalScored
---@field coords? vector3
---@field team string

---@class ClientPayload.RocketOvertimeStarted

---@class ClientPayload.RocketState
---@field ball? integer
---@field overtime? boolean
---@field running? boolean
---@field scores? table
---@field timeLeft? number
---@field vehicle? integer

---@overload fun(name: 'pocus_framework:server:rocketVehiclePicked', handler: fun(src: integer, payload: ServerPayload.RocketVehiclePicked))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:rocketVehiclePicked', payload: ServerPayload.RocketVehiclePicked)
---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:rocketGoalScored', handler: fun(payload: ClientPayload.RocketGoalScored))
---@overload fun(name: 'pocus_framework:client:rocketOvertimeStarted', handler: fun(payload: ClientPayload.RocketOvertimeStarted))
---@overload fun(name: 'pocus_framework:client:rocketState', handler: fun(payload: ClientPayload.RocketState))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:rocketGoalScored', payload: ClientPayload.RocketGoalScored)
---@overload fun(target: integer|string, name: 'pocus_framework:client:rocketOvertimeStarted', payload: ClientPayload.RocketOvertimeStarted)
---@overload fun(target: integer|string, name: 'pocus_framework:client:rocketState', payload: ClientPayload.RocketState)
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

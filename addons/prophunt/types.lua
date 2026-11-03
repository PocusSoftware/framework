---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field PROPHUNT_PLACED 'pocus_framework:server:prophuntPlaced'
---@field PROPHUNT_PROP_PICKED 'pocus_framework:server:prophuntPropPicked'
---@field PROPHUNT_SHOT 'pocus_framework:server:prophuntShot'
---@field PROPHUNT_TAUNT 'pocus_framework:server:prophuntTaunt'

---@class ClientEventNames
---@field PROPHUNT_HIT 'pocus_framework:client:prophuntHit'
---@field PROPHUNT_STATE 'pocus_framework:client:prophuntState'
---@field PROPHUNT_TAUNTED 'pocus_framework:client:prophuntTaunted'

---@class CallbackNames

---@class ServerPayload.ProphuntPlaced
---@field heading number
---@field placed boolean

---@class ServerPayload.ProphuntPropPicked
---@field index integer
---@field variation integer

---@class ServerPayload.ProphuntShot
---@field target integer

---@class ServerPayload.ProphuntTaunt
---@field sound integer

---@class ClientPayload.ProphuntHit
---@field hunter integer
---@field target integer

---@class ClientPayload.ProphuntState
---@field found? table
---@field hideLeft? number
---@field hiding? boolean
---@field props? table
---@field round? integer
---@field rounds? integer
---@field running? boolean
---@field sides? table
---@field timeLeft? number
---@field wins? table

---@class ClientPayload.ProphuntTaunted
---@field player integer
---@field sound integer

---@overload fun(name: 'pocus_framework:server:prophuntPlaced', handler: fun(src: integer, payload: ServerPayload.ProphuntPlaced))
---@overload fun(name: 'pocus_framework:server:prophuntPropPicked', handler: fun(src: integer, payload: ServerPayload.ProphuntPropPicked))
---@overload fun(name: 'pocus_framework:server:prophuntShot', handler: fun(src: integer, payload: ServerPayload.ProphuntShot))
---@overload fun(name: 'pocus_framework:server:prophuntTaunt', handler: fun(src: integer, payload: ServerPayload.ProphuntTaunt))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:prophuntPlaced', payload: ServerPayload.ProphuntPlaced)
---@overload fun(name: 'pocus_framework:server:prophuntPropPicked', payload: ServerPayload.ProphuntPropPicked)
---@overload fun(name: 'pocus_framework:server:prophuntShot', payload: ServerPayload.ProphuntShot)
---@overload fun(name: 'pocus_framework:server:prophuntTaunt', payload: ServerPayload.ProphuntTaunt)
---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:prophuntHit', handler: fun(payload: ClientPayload.ProphuntHit))
---@overload fun(name: 'pocus_framework:client:prophuntState', handler: fun(payload: ClientPayload.ProphuntState))
---@overload fun(name: 'pocus_framework:client:prophuntTaunted', handler: fun(payload: ClientPayload.ProphuntTaunted))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:prophuntHit', payload: ClientPayload.ProphuntHit)
---@overload fun(target: integer|string, name: 'pocus_framework:client:prophuntState', payload: ClientPayload.ProphuntState)
---@overload fun(target: integer|string, name: 'pocus_framework:client:prophuntTaunted', payload: ClientPayload.ProphuntTaunted)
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

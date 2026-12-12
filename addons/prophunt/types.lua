---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames
---@field PROPHUNT_DECOY 'pocus_framework:server:prophuntDecoy'
---@field PROPHUNT_PLACED 'pocus_framework:server:prophuntPlaced'
---@field PROPHUNT_PROP_PICKED 'pocus_framework:server:prophuntPropPicked'
---@field PROPHUNT_SHOT 'pocus_framework:server:prophuntShot'
---@field PROPHUNT_TAUNT 'pocus_framework:server:prophuntTaunt'

---@class ClientEventNames
---@field PROPHUNT_PLAY_TAUNT 'pocus_framework:client:prophuntPlayTaunt'
---@field PROPHUNT_SHOW_HIT 'pocus_framework:client:prophuntShowHit'

---@class CallbackNames

---@class ServerPayload.ProphuntDecoy
---@field round integer
---@field sound integer

---@class ServerPayload.ProphuntPlaced
---@field heading number
---@field placed boolean

---@class ServerPayload.ProphuntPropPicked
---@field index integer
---@field variation integer

---@class ServerPayload.ProphuntShot
---@field target integer

---@class ServerPayload.ProphuntTaunt
---@field round integer
---@field sound integer

---@class ClientPayload.ProphuntPlayTaunt
---@field round integer
---@field sound integer
---@field x number
---@field y number
---@field z number

---@class ClientPayload.ProphuntShowHit
---@field hunter integer
---@field target integer

---@overload fun(name: 'pocus_framework:server:prophuntDecoy', handler: fun(src: integer, payload: ServerPayload.ProphuntDecoy))
---@overload fun(name: 'pocus_framework:server:prophuntPlaced', handler: fun(src: integer, payload: ServerPayload.ProphuntPlaced))
---@overload fun(name: 'pocus_framework:server:prophuntPropPicked', handler: fun(src: integer, payload: ServerPayload.ProphuntPropPicked))
---@overload fun(name: 'pocus_framework:server:prophuntShot', handler: fun(src: integer, payload: ServerPayload.ProphuntShot))
---@overload fun(name: 'pocus_framework:server:prophuntTaunt', handler: fun(src: integer, payload: ServerPayload.ProphuntTaunt))
---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@overload fun(name: 'pocus_framework:server:prophuntDecoy', payload: ServerPayload.ProphuntDecoy)
---@overload fun(name: 'pocus_framework:server:prophuntPlaced', payload: ServerPayload.ProphuntPlaced)
---@overload fun(name: 'pocus_framework:server:prophuntPropPicked', payload: ServerPayload.ProphuntPropPicked)
---@overload fun(name: 'pocus_framework:server:prophuntShot', payload: ServerPayload.ProphuntShot)
---@overload fun(name: 'pocus_framework:server:prophuntTaunt', payload: ServerPayload.ProphuntTaunt)
---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:prophuntPlayTaunt', handler: fun(payload: ClientPayload.ProphuntPlayTaunt))
---@overload fun(name: 'pocus_framework:client:prophuntShowHit', handler: fun(payload: ClientPayload.ProphuntShowHit))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:prophuntPlayTaunt', payload: ClientPayload.ProphuntPlayTaunt)
---@overload fun(target: integer|string, name: 'pocus_framework:client:prophuntShowHit', payload: ClientPayload.ProphuntShowHit)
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

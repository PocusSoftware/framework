---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field GUNGAME_ADVANCED 'pocus_framework:client:gungameAdvanced'

---@class CallbackNames

---@class ClientPayload.GungameAdvanced

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:gungameAdvanced', handler: fun(payload: ClientPayload.GungameAdvanced))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:gungameAdvanced', payload: ClientPayload.GungameAdvanced)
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

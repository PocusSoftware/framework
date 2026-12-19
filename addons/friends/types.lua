---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames

---@class CallbackNames
---@field GET_FRIENDS 'pocus_framework:server:GetFriends'

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@overload fun(name: 'pocus_framework:server:GetFriends', cb: fun(source: integer): table?)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:server:GetFriends'): table?
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:server:GetFriends', cb: fun(result: table?))
---@param name never
function lib.callback.trigger(name, ...) end

---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames

---@class CallbackNames
---@field USE_QUICK_ACTION 'pocus_framework:server:useQuickAction'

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

---@overload fun(name: 'pocus_framework:server:useQuickAction', cb: fun(source: integer, action: string): boolean)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:server:useQuickAction', action: string): boolean
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:server:useQuickAction', cb: fun(result: boolean), action: string)
---@param name never
function lib.callback.trigger(name, ...) end

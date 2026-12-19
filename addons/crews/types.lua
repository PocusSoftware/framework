---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field CREW_UPDATED 'pocus_framework:client:crewUpdated'

---@class CallbackNames
---@field GET_FACTION_MENU 'pocus_framework:server:GetFactionMenu'
---@field GET_MY_CREW 'pocus_framework:server:GetMyCrew'

---@class ClientPayload.CrewUpdated
---@field crew? table

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:crewUpdated', handler: fun(payload: ClientPayload.CrewUpdated))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:crewUpdated', payload: ClientPayload.CrewUpdated)
---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@overload fun(name: 'pocus_framework:server:GetFactionMenu', cb: fun(source: integer): table?)
---@overload fun(name: 'pocus_framework:server:GetMyCrew', cb: fun(source: integer): { name: string, public: boolean, members: integer[] }?)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:server:GetFactionMenu'): table?
---@overload fun(name: 'pocus_framework:server:GetMyCrew'): { name: string, public: boolean, members: integer[] }?
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:server:GetFactionMenu', cb: fun(result: table?))
---@overload fun(name: 'pocus_framework:server:GetMyCrew', cb: fun(result: { name: string, public: boolean, members: integer[] }?))
---@param name never
function lib.callback.trigger(name, ...) end

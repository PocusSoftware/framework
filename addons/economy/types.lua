---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field MONEY_UPDATED 'pocus_framework:client:moneyUpdated'
---@field WALLET_CHANGED 'pocus_framework:client:walletChanged'
---@field XP_UPDATED 'pocus_framework:client:xpUpdated'

---@class CallbackNames
---@field GET_PLAYER_MONEY 'pocus_framework:server:getPlayerMoney'

---@class ClientPayload.MoneyUpdated
---@field money number
---@field wallet string

---@class ClientPayload.WalletChanged
---@field money? number
---@field wallet? string

---@class ClientPayload.XpUpdated
---@field level integer
---@field levelXp number
---@field nextLevelXp number
---@field xp number

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:moneyUpdated', handler: fun(payload: ClientPayload.MoneyUpdated))
---@overload fun(name: 'pocus_framework:client:walletChanged', handler: fun(payload: ClientPayload.WalletChanged))
---@overload fun(name: 'pocus_framework:client:xpUpdated', handler: fun(payload: ClientPayload.XpUpdated))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:moneyUpdated', payload: ClientPayload.MoneyUpdated)
---@overload fun(target: integer|string, name: 'pocus_framework:client:walletChanged', payload: ClientPayload.WalletChanged)
---@overload fun(target: integer|string, name: 'pocus_framework:client:xpUpdated', payload: ClientPayload.XpUpdated)
---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@overload fun(name: 'pocus_framework:server:getPlayerMoney', cb: fun(source: integer, wallet: string): number?)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:server:getPlayerMoney', wallet: string): number?
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:server:getPlayerMoney', cb: fun(result: number?), wallet: string)
---@param name never
function lib.callback.trigger(name, ...) end

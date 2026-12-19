local FIVE_MINUTES <const> = 5 * 60 * 1000
local REQUEST_EVENT <const> = '__pocus_framework:callbackRequest:%s'
local RESPONSE_EVENT <const> = '__pocus_framework:callbackResponse'

local xpcall = xpcall
local math_random = math.random
local SetTimeout = SetTimeout
local ClearTimeout = ClearTimeout
local Await = Citizen.Await

---@class PendingCallback
---@field timeout integer
---@field target? string|integer
---@field cb fun(success: boolean, result: any, ...)

---@type table<string, PendingCallback>
local pending = {}

---@param nonce string
---@param success boolean
---@param result any
---@param ... any
local function runPending(nonce, success, result, ...)
    local current = pending[nonce]

    if current == nil then
        return
    end

    pending[nonce] = nil
    ClearTimeout(current.timeout)
    current.cb(success, result, ...)
end

if lib.isServer then
    RegisterNetEvent(RESPONSE_EVENT, function(nonce, ...)
        if type(nonce) ~= 'string' or type((...)) ~= 'boolean' then return end
        local current = pending[nonce]

        if current == nil or tostring(current.target) ~= tostring(source) then
            return
        end

        runPending(nonce, ...)
    end)

    AddEventHandler('playerDropped', function()
        local dropped = tostring(source)
        ---@type string[], integer
        local nonces, count = {}, 0

        for nonce, current in pairs(pending) do
            if tostring(current.target) == dropped then
                count = count + 1
                nonces[count] = nonce
            end
        end

        for i = 1, count do
            runPending(nonces[i], false, 'player dropped')
        end
    end)
else
    RegisterNetEvent(RESPONSE_EVENT, runPending)
end

---@param callbackName string
---@return string
local function getCallbackNonce(callbackName)
    ---@type string
    local nonce

    while true do
        nonce = ('%s:%s'):format(callbackName, math_random())

        if pending[nonce] == nil then
            return nonce
        end
    end
end

---@param callbackName string
---@return string
local function getRequestEvent(callbackName)
    return REQUEST_EVENT:format(callbackName)
end

---@param name string
---@param message string
local function logError(name, message)
    Citizen.Trace(("^1Error in callback '%s': %s^7\n"):format(name, message))
end

local callback = {}

if lib.isServer then
    ---@param name string
    ---@return fun(name: string): string
    local function createErrorHandler(name)
        ---@param err string
        ---@return string
        return function(err)
            logError(name, err)
            return 'internal error in server callback'
        end
    end

    ---@param name string
    ---@param cb fun(source: integer, ...: any): ...
    function callback.register(name, cb)
        local errorHandler = createErrorHandler(name)
        local validateArgs = lib.callbackValidator(name)
        local accept = lib.requestBudget(24)
        RegisterNetEvent(getRequestEvent(name), function(nonce, ...)
            local source = source

            if GetInvokingResource() or type(nonce) ~= 'string' or #nonce == 0 or #nonce > #name + 64 then return end
            if not accept(source) then
                TriggerClientEvent(RESPONSE_EVENT, source, nonce, false, 'rate limited')
                return
            end
            local ok, reason = validateArgs(...)
            if not ok then
                Citizen.Trace(('^3[callback] rejected %s from %s: %s^7\n'):format(name, source, reason))
                TriggerClientEvent(RESPONSE_EVENT, source, nonce, false, 'invalid arguments')
                return
            end

            TriggerClientEvent(
                RESPONSE_EVENT,
                source,
                nonce,
                xpcall(cb, errorHandler, source, ...)
            )
        end)
    end

    ---@param name string
    ---@param playerId string
    ---@param cb fun(success: true, result: any, ...: any)
    ---@param ... any
    function callback.pcall(name, playerId, cb, ...)
        ---@type string
        local nonce = getCallbackNonce(name)
        local timeout = SetTimeout(FIVE_MINUTES, function()
            runPending(nonce, false, 'timed out')
        end) --[[@as integer]]

        pending[nonce] = {
            timeout = timeout,
            cb = cb,
            target = playerId,
        }

        if not DoesPlayerExist(playerId) then
            Citizen.CreateThreadNow(function()
                runPending(nonce, false, ("player with id '%s' does not exist"):format(playerId))
            end)

            return
        end

        TriggerClientEvent(getRequestEvent(name), playerId --[[@as integer]], nonce, ...)
    end

    ---@param name string
    ---@param playerId string
    ---@param cb fun(...: any)
    ---@param ... any
    function callback.trigger(name, playerId, cb, ...)
        callback.pcall(name, playerId, function(success, result, ...)
            if not success then
                error(result, 2)
            end

            cb(result, ...)
        end, ...)
    end

    ---@param name string
    ---@param playerId string
    ---@param ... any
    ---@return promise
    function callback.promise(name, playerId, ...)
        local p = promise.new()

        callback.pcall(name, playerId, function(success, result, ...)
            if not success then
                p:reject(result)
                return
            end

            p:resolve({ result, ... })
        end, ...)

        return p
    end

    ---@param name string
    ---@param playerId string
    ---@param ... any
    ---@return ...
    function callback.await(name, playerId, ...)
        local p = callback.promise(name, playerId, ...)
        ---@type any[]
        local result = Await(p)

        return table.unpack(result)
    end
else
    ---@param name string
    ---@return fun(name: string): string
    local function createErrorHandler(name)
        ---@param err string
        ---@return string
        return function(err)
            logError(name, err)
            return ('internal error in client callback: %s'):format(err)
        end
    end

    ---@param name string
    ---@param cb fun(...: any): unknown
    function callback.register(name, cb)
        local errorHandler = createErrorHandler(name)
        RegisterNetEvent(getRequestEvent(name), function(nonce, ...)
            TriggerServerEvent(
                RESPONSE_EVENT,
                nonce,
                xpcall(cb, errorHandler, ...)
            )
        end)
    end

    ---@param name string
    ---@param cb fun(success: true, result: any, ...: any)
    ---@param ... any
    function callback.pcall(name, cb, ...)
        ---@type string
        local nonce = getCallbackNonce(name)
        local timeout = SetTimeout(FIVE_MINUTES, function()
            runPending(nonce, false, 'timed out')
        end) --[[@as integer]]

        pending[nonce] = {
            timeout = timeout,
            cb = cb,
        }

        TriggerServerEvent(getRequestEvent(name), nonce, ...)
    end

    ---@param name string
    ---@param cb fun(...: any)
    ---@param ... any
    function callback.trigger(name, cb, ...)
        callback.pcall(name, function(success, result, ...)
            if not success then
                error(result, 2)
            end

            cb(result, ...)
        end, ...)
    end

    ---@param name string
    ---@param ... any
    ---@return promise
    function callback.promise(name, ...)
        local p = promise.new()

        callback.pcall(name, function(success, result, ...)
            if not success then
                p:reject(result)
                return
            end

            p:resolve({ result, ... })
        end, ...)

        return p
    end

    ---@param name string
    ---@param ... any
    ---@return ...
    function callback.await(name, ...)
        local p = callback.promise(name, ...)
        ---@type any[]
        local result = Await(p)

        return table.unpack(result)
    end
end

lib.callback = setmetatable(callback, {
    __call = function(_, ...)
        return callback.trigger(...)
    end,
})

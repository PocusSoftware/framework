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
---@field cb fun(success: boolean, result: unknown, ...)
---@field name string

---@type table<string, PendingCallback>
local pending = {}

---@param nonce string
---@param success boolean
---@param result unknown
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

RegisterNetEvent(RESPONSE_EVENT, runPending)

---@param callbackName string
---@return string
local function getCallbackNonce(callbackName)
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

---@param message string
local function logError(message)
    print(('^1Error in callback: %s^7'):format(message))
end

local callback = {}

if elib.isServer then
    ---@param err string
    ---@return string
    local function errorHandler(err)
        logError(err)
        return 'internal error in server callback'
    end

    ---@param name string
    ---@param cb fun(source: unknown, ...: any): ...
    function callback.register(name, cb)
        RegisterNetEvent(getRequestEvent(name), function(nonce, ...)
            local src = source
            print(('[callback] ' .. name .. ' received, source=' .. tostring(src)))
            TriggerClientEvent(
                RESPONSE_EVENT,
                src,
                nonce,
                xpcall(cb, errorHandler, src, ...)
            )
        end)
    end

    ---@param name string
    ---@param playerId string
    ---@param cb fun(success: true, result: unknown, ...: any)
    ---@param ... any
    function callback.pcall(name, playerId, cb, ...)
        local nonce = getCallbackNonce(name)
        local timeout = SetTimeout(FIVE_MINUTES, function()
            logError(("callback '%s' timed out (server -> %s)"):format(name, playerId))
            runPending(nonce, false, 'timed out')
        end) --[[@as integer]]

        pending[nonce] = {
            timeout = timeout,
            cb = cb,
            name = name,
        }

        if not DoesPlayerExist(playerId) then
            -- prevent throwing an error in the caller thread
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
                error(result)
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
        local result = Await(p)

        return table.unpack(result)
    end
else
    ---@param err string
    ---@return string
    local function errorHandler(err)
        logError(err)
        return ('internal error in client callback: %s'):format(err)
    end

    ---@param name string
    ---@param cb fun(...: any): unknown
    function callback.register(name, cb)
        RegisterNetEvent(getRequestEvent(name), function(nonce, ...)
            TriggerServerEvent(
                RESPONSE_EVENT,
                nonce,
                xpcall(cb, errorHandler, ...)
            )
        end)
    end

    ---@param name string
    ---@param cb fun(success: true, result: unknown, ...: any)
    ---@param ... any
    function callback.pcall(name, cb, ...)
        local nonce = getCallbackNonce(name)
        local timeout = SetTimeout(FIVE_MINUTES, function()
            logError(("callback '%s' timed out (client -> server)"):format(name))
            runPending(nonce, false, 'timed out')
        end) --[[@as integer]]

        pending[nonce] = {
            timeout = timeout,
            cb = cb,
            name = name,
        }

        TriggerServerEvent(getRequestEvent(name), nonce, ...)
    end

    ---@param name string
    ---@param cb fun(...: any)
    ---@param ... any
    function callback.trigger(name, cb, ...)
        callback.pcall(name, function(success, result, ...)
            if not success then
                error(result)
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
        local result = Await(p)

        return table.unpack(result)
    end
end

elib.callback = setmetatable(callback, {
    __call = function(_, ...)
        return callback.trigger(...)
    end,
})

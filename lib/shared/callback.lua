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

---@param name string
---@param message string
local function logError(name, message)
    print(("^1Error in callback '%s': %s^7"):format(name, message))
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

    --- Arguments are checked against shared/netevents.lua (lib/shared/netevent.lua);
    --- a callback without a schema fails here, at registration.
    ---@param name string
    ---@param cb fun(source: unknown, ...: any): ...
    function callback.register(name, cb)
        local errorHandler = createErrorHandler(name)
        local validateArgs = lib.callbackValidator(name)
        RegisterNetEvent(getRequestEvent(name), function(nonce, ...)
            local source = source

            local ok, reason = validateArgs(...)
            if not ok then
                print(('^3[callback] rejected %s from %s: %s^7'):format(name, source, reason))
                -- Still answer, or the caller waits for the full timeout.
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
    ---@param cb fun(success: true, result: unknown, ...: any)
    ---@param ... any
    function callback.pcall(name, playerId, cb, ...)
        local nonce = getCallbackNonce(name)
        local timeout = SetTimeout(FIVE_MINUTES, function()
            runPending(nonce, false, 'timed out')
        end) --[[@as integer]]

        pending[nonce] = {
            timeout = timeout,
            cb = cb,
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
    ---@param cb fun(success: true, result: unknown, ...: any)
    ---@param ... any
    function callback.pcall(name, cb, ...)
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
        local result = Await(p)

        return table.unpack(result)
    end
end

lib.callback = setmetatable(callback, {
    __call = function(_, ...)
        return callback.trigger(...)
    end,
})

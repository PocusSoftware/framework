local RegisterCommand = RegisterCommand
local type = type

if elib.isServer then
    local IsPlayerAceAllowed = IsPlayerAceAllowed
    local DoesPlayerExist = DoesPlayerExist
    local tonumber = tonumber
    local table_concat = table.concat

    ---@class CommandParam
    ---@field name string
    ---@field help? string
    ---@field type? 'number'|'playerId'|'string'|'longString'
    ---@field optional? boolean

    ---@class CommandProperties
    ---@field help? string
    ---@field restricted? boolean|string|string[]
    ---@field params? CommandParam[]

    ---@param source integer
    ---@param restricted boolean|string|string[]|nil
    ---@return boolean
    local function isAllowed(source, restricted)
        -- boolean true is enforced natively by RegisterCommand; false/nil = open to all
        if not restricted or type(restricted) == 'boolean' then return true end
        -- console always bypasses manual ACE checks
        if source == 0 then return true end

        if type(restricted) == 'string' then
            return IsPlayerAceAllowed(tostring(source), restricted)
        end

        for i = 1, #restricted do
            if IsPlayerAceAllowed(tostring(source), restricted[i]) then
                return true
            end
        end

        return false
    end

    ---@param params CommandParam[]
    ---@param rawArgs string[]
    ---@return boolean, table|string
    local function parseParams(params, rawArgs)
        local args = {}

        for i = 1, #params do
            local param = params[i]
            local raw = rawArgs[i]

            if raw == nil or raw == '' then
                if not param.optional then
                    return false, ('missing required argument: %s'):format(param.name)
                end
            elseif param.type == 'number' then
                local n = tonumber(raw)
                if not n then
                    return false, ('argument "%s" must be a number'):format(param.name)
                end
                args[param.name] = n
            elseif param.type == 'playerId' then
                local id = tonumber(raw)
                if not id then
                    return false, ('argument "%s" must be a player id'):format(param.name)
                end
                if not DoesPlayerExist(tostring(id)) then
                    return false, ('no player found with id %d'):format(id)
                end
                args[param.name] = id
            elseif param.type == 'longString' then
                args[param.name] = table_concat(rawArgs, ' ', i)
                break
            else
                args[param.name] = raw
            end
        end

        return true, args
    end

    ---Registers a server-side command. `commandName` may be a single name or a list of aliases.
    ---@param commandName string|string[]
    ---@param properties CommandProperties|false|fun(source: integer, args: table, raw: string)
    ---@param cb? fun(source: integer, args: table, raw: string)
    function elib.addCommand(commandName, properties, cb)
        if type(properties) == 'function' then
            cb = properties
            properties = {}
        elseif not properties then
            properties = {}
        end

        assert(type(cb) == 'function', ('addCommand: missing callback for command "%s"'):format(
            type(commandName) == 'string' and commandName or commandName[1]
        ))

        local restricted = properties.restricted
        local params = properties.params
        local nativeRestricted = type(restricted) == 'boolean' and restricted or false

        local function handler(source, args, raw)
            if not isAllowed(source, restricted) then return end

            if params and #params > 0 then
                local ok, parsed = parseParams(params, args)
                if not ok then
                    print(('^1[commands] %s^7'):format(parsed))
                    return
                end
                cb(source, parsed --[[@as table]], raw)
            else
                cb(source, args, raw)
            end
        end

        if type(commandName) == 'table' then
            for i = 1, #commandName do
                RegisterCommand(commandName[i], handler, nativeRestricted)
            end
        else
            RegisterCommand(commandName, handler, nativeRestricted)
        end
    end
else
    ---Registers a client-side command (intended for use with keybinds).
    ---@param commandName string
    ---@param cb fun()
    function elib.addCommand(commandName, cb)
        assert(type(cb) == 'function', ('addCommand: missing callback for command "%s"'):format(commandName))
        RegisterCommand(commandName, cb, false)
    end
end

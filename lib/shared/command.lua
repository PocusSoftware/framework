local RegisterCommand = RegisterCommand
local type = type

if lib.isServer then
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

    ---@param params CommandParam[]
    ---@param rawArgs string[]
    ---@return boolean, table|string
    local function parseParams(params, rawArgs)
        ---@type table<string, string|number>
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
                if not n or not (n > -math.huge and n < math.huge) then
                    return false, ('argument "%s" must be a finite number'):format(param.name)
                end
                args[param.name] = n
            elseif param.type == 'playerId' then
                local id = math.tointeger(tonumber(raw))
                if not id then
                    return false, ('argument "%s" must be a player id'):format(param.name)
                end
                local target = lib.resolvePlayerId(id)
                if not target then
                    return false, ('no player found with id %d'):format(id)
                end
                args[param.name] = target
            elseif param.type == 'longString' then
                args[param.name] = table_concat(rawArgs, ' ', i)
                break
            else
                args[param.name] = raw
            end
        end

        return true, args
    end

    ---@param id integer
    ---@return integer?
    local function resolveServerId(id)
        if DoesPlayerExist(tostring(id)) then return id end
    end

    ---@type fun(id: integer): integer?
    local resolver = resolveServerId

    ---@param fn fun(id: integer): integer?
    function lib.setPlayerIdResolver(fn)
        resolver = fn
    end

    ---@param id integer
    ---@return integer?
    function lib.resolvePlayerId(id)
        return resolver(id)
    end

    ---@param commandName string|string[]
    ---@param properties CommandProperties|false|fun(source: integer, args: table, raw: string)
    ---@param cb? fun(source: integer, args: table, raw: string)
    function lib.addCommand(commandName, properties, cb)
        if type(properties) == 'function' then
            cb = properties
            properties = {}
        elseif not properties then
            properties = {}
        end

        assert(type(cb) == 'function', ('addCommand: missing callback for command "%s"'):format(
            type(commandName) == 'string' and commandName or commandName[1]
        ))

        local restricted, params = properties.restricted, properties.params

        local label = type(commandName) == 'string' and commandName or commandName[1]

        local function run(source, args, raw)
            local ok, err = xpcall(cb, debug.traceback, source, args, raw)
            if not ok then
                Citizen.Trace(('^1[commands] "%s" failed: %s^7'):format(label, err) .. '\n')
            end
        end

        local function handler(source, args, raw)
            if params and #params > 0 then
                local ok, parsed = parseParams(params, args)
                if not ok then
                    if source == 0 then
                        Citizen.Trace(('^1[commands] %s^7'):format(parsed) .. '\n')
                    else
                        lib.notify(source, { title = label, description = parsed --[[@as string]], type = 'error' })
                    end
                    return
                end
                run(source, parsed, raw)
            else
                run(source, args, raw)
            end
        end

        if type(commandName) == 'table' then
            for i = 1, #commandName do
                RegisterCommand(commandName[i], handler, restricted or false)
            end
        else
            RegisterCommand(commandName, handler, restricted or false)
        end
    end
else
    ---@param commandName string
    ---@param properties CommandProperties|false|fun()
    ---@param cb? fun()
    function lib.addCommand(commandName, properties, cb)
        if type(properties) == 'function' then
            cb = properties
        end
        assert(type(cb) == 'function', ('addCommand: missing callback for command "%s"'):format(commandName))
        RegisterCommand(commandName, cb, false)
    end
end

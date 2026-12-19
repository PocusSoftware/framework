local math_tointeger = math.tointeger

local lib = _G.lib
local Config = require('core.config.shared')

local maxFrequency <const> = Config.Voice.maxFrequency

lib.voice.setup({ localDistance = Config.Voice.localDistance })

lib.addCommand('radio', {
    help = lib.locale('commands.radio.help'),
    params = {
        { name = 'frequency', type = 'number', optional = true, help = lib.locale('commands.radio.frequency_help') },
    },
}, function(source, args)
    if not args.frequency then
        lib.voice.tuneOut(source)
        lib.notify(source, { description = lib.locale('voice.radio_off'), type = 'info' })
        return
    end

    local frequency = math_tointeger(args.frequency)
    if not frequency or frequency < 1 or frequency > maxFrequency then
        lib.notify(source, { description = lib.locale('voice.radio_invalid', maxFrequency), type = 'error' })
        return
    end

    lib.voice.tuneIn(source, frequency)
    lib.notify(source, { description = lib.locale('voice.radio_tuned', frequency), type = 'success' })
end)

lib.addCommand('mute', {
    help = lib.locale('commands.mute.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.mute.target_help') },
    },
}, function(source, args)
    ---@type integer
    local target = args.target
    local muted = not lib.voice.isMuted(target)

    lib.voice.setMuted(target, muted)

    lib.notify(source, {
        description = lib.locale(muted and 'voice.muted_admin' or 'voice.unmuted_admin', target),
        type = 'success',
    })
    lib.notify(target, {
        description = lib.locale(muted and 'voice.muted_target' or 'voice.unmuted_target'),
        type = muted and 'error' or 'info',
    })
end)

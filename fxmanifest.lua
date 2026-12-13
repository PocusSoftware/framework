fx_version 'cerulean'
game 'gta5enhanced'

name 'pocus_framework'
author 'enty@pocus.software'
version '1.0.0'
license 'Pocus Community License 1.0 or later'
repository 'https://github.com/PocusSoftware/framework'
description 'A modular framework for FiveM Enhanced, focused on performance and Developer Experience.'

shared_scripts {
    'lib/shared/telemetry.lua',
    'lib/shared/lib.lua',
    'lib/shared/tables.lua',
    'lib/shared/cooldown.lua',
    'lib/shared/tick.lua',
    'lib/shared/cache.lua',
    'lib/shared/callback.lua',
    'lib/shared/command.lua',
    'lib/shared/debug.lua',
    'lib/shared/locale.lua',
    'lib/shared/notify.lua',
    'lib/shared/require.lua',
    'lib/shared/netevent.lua',
    'lib/shared/hook.lua',
    'lib/shared/ecs.lua',
    'core/shared/main.lua',
    'addons/*/addon.lua',
}

files {
    'init.lua',
    'lib/shared/*.lua',
    'lib/shared/ecs/*.lua',
    'lib/client/*.lua',
    'core/client/**/*',
    'core/shared/**/*',
    'core/config/client.lua',
    'core/config/shared.lua',
    'locales/*.json',
    'addons/*/client/**/*',
    'addons/*/audio/**/*.awc',
    'addons/*/audio/*.dat54.rel',
    'addons/*/shared/**/*',
    'addons/*/netevents.lua',
    'addons/*/config/client.lua',
    'addons/*/config/shared.lua',
    'addons/*/locales/*.json',
}
data_file 'WEAPONINFO_FILE_PATCH' 'core/client/weapons.meta'
-- BEGIN generated audio mounts (tools/gen_audio.lua)
data_file 'AUDIO_WAVEPACK' 'addons/prophunt/audio/dlc_pocusph'
data_file 'AUDIO_SOUNDDATA' 'addons/prophunt/audio/pocusph_sounds.dat'
-- END generated audio mounts
data_file 'DLC_ITYP_REQUEST' 'stream_enhanced/**/*.ytyp'

server_scripts { 'lib/server/**/*.lua', 'core/server/main.lua' }
client_scripts { 'lib/client/**/*.lua', 'core/client/main.lua' }

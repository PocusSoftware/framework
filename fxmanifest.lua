fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
game 'gta5enhanced'

name 'pocus_framework'
author 'enty@pocus.software'
version '0.0.1'
license 'LGPL-3.0-or-later'
repository 'https://github.com/PocusSoftware/framework'
description 'A lightweight FiveM PvP Framework focused on performance and ease of use.'

shared_scripts {
    'lib/shared/lib.lua',
    'lib/shared/cache.lua',
    'lib/shared/callback.lua',
    'lib/shared/command.lua',
    'lib/shared/debug.lua',
    'lib/shared/locale.lua',
    'lib/shared/notify.lua',
    'lib/shared/require.lua',
    'lib/shared/netevent.lua',
    'lib/shared/netnames.lua',
    'lib/shared/hook.lua',
    'lib/shared/addon.lua',
    'core/shared/main.lua',
    -- Each addon.lua only declares its addon; lib.addon.boot() loads them after core.
    'addons/*/addon.lua',
}

-- Only client and shared code is sent to clients. Server code never goes in here.
files {
    'core/client/**/*',
    'core/shared/**/*',
    'ui/**/*',
    'locales/*.json',
    'addons/*/client/**/*',
    'addons/*/shared/**/*',
    'addons/*/locales/*.json',
}
data_file 'WEAPONINFO_FILE_PATCH' 'core/client/weapons.meta'
-- Streamed assets live in stream_enhanced/<addon>/, FiveM only streams from the resource root.
-- Archetypes of the rocket league arena's own models (grass, sponsor screens).
-- TEMP: an explicit path until a data_file glob is checked in game.
data_file 'DLC_ITYP_REQUEST' 'stream_enhanced/rocketleague/pocus_rocketleague.ytyp'

server_scripts { 'lib/server/**/*.lua', 'core/server/main.lua' }
client_scripts { 'lib/client/**/*.lua', 'core/client/main.lua' }

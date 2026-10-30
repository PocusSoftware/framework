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
    'shared/**/*.lua',
}

files { 'client/**/*', 'ui/**/*', 'locales/*.json' }
data_file 'WEAPONINFO_FILE_PATCH' 'client/weapons.meta'
-- Archetypes of the rocket league arena's own models (grass, sponsor screens).
data_file 'DLC_ITYP_REQUEST' 'stream_enhanced/pocus_rocketleague.ytyp'

server_scripts { 'lib/server/**/*.lua', 'server/**/*.lua' }
client_scripts { 'lib/client/**/*.lua', 'client/**/*.lua' }

fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
node_version '22'
game 'gta5'

name 'pocus_framework'
author 'enty@pocus.software'
version '0.0.1'
license 'LGPL-3.0-or-later'
repository 'https://github.com/PocusSoftware/framework'
description 'A lightweight FiveM PvP Framework focused on performance and ease of use.'

dependencies { '/server:7290', '/onesync', 'ox_lib' }

shared_scripts {
    'lib/lib.lua',
    'lib/require.lua',
    'lib/cache.lua',
    '@ox_lib/init.lua',
    'shared/**/*',
}

files { 'client/**/*' }

server_scripts { '@oxmysql/lib/MySQL.lua', 'lib/commands.lua', 'lib/ace.lua', 'server/**/*' }
client_scripts {
    'lib/commands.lua',
    'lib/keybinds.lua',
    'client/**/*',
}

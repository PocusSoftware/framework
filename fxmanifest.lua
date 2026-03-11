fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
node_version '22'
game 'gta5'

name 'enty_framework'
author 'Entytaiment25'
version '1.0.0'
license 'LGPL-3.0-or-later'
repository 'https://github.com/Entytaiment25/enty_framework'
description 'A lightweight FiveM PvP Framework focused on performance and ease of use.'

dependencies { '/server:7290', '/onesync', 'ox_lib' }

shared_scripts {
    'imports/lib.lua',
    '@ox_lib/init.lua',
    'shared/**/*',
}

files { 'client/**/*' }

server_scripts { '@oxmysql/lib/MySQL.lua', 'server/**/*' }
client_scripts { 'client/**/*' }

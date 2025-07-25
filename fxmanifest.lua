fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
node_version '22'
games { 'rdr3', 'gta5' }
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

name 'resource'
author 'Entytaiment25'
version '1.0.0'
license 'LGPL-3.0-or-later'
repository 'https://github.com/Entytaiment25/resource'
description 'description'

dependencies { '/server:7290', '/onesync', 'ox_lib' }

files { 'web/build/index.html', 'web/build/**/*' }
-- ui_page 'http://localhost:3000/' -- (for local dev)
ui_page 'web/build/index.html'

server_scripts { 'server/**/*', '@oxmysql/lib/MySQL.lua' }
shared_script { '@ox_lib/init.lua', 'shared/**/*' }
client_script { 'client/functions.lua', 'client/**/*' }

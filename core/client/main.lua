-- Entry script for the client side. The manifest runs only this file; every other core file is
-- a module loaded through require, so each one runs exactly once.

require('core.client.clothing.init')
require('core.client.clothing.outfitmenu')
require('core.client.clothing.skinmenu')
require('core.client.config')
require('core.client.damage')
require('core.client.game')
require('core.client.gamemodemenu')
require('core.client.idoverhead')
require('core.client.music')
require('core.client.quickactions')
require('core.client.settings')
require('core.client.spawn')
require('core.client.teams')
require('core.client.weapons')
require('core.client.world')
require('core.client.zone')

lib.addon.boot()

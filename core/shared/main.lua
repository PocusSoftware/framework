-- Entry script for the shared side. The manifest runs only this file; every other core file is
-- a module loaded through require, so each one runs exactly once.

require('core.shared.clothing')
require('core.shared.config')
--- HUD colour ids and their RGB, for modes and UI packs alike.
lib.hud = require('core.shared.hud')
require('core.shared.netevents')

-- Entry script for the shared side. The manifest runs only this file; every other core file is
-- a module loaded through require, so each one runs exactly once.

require('core.shared.clothing')
require('core.shared.config')
require('core.shared.hud')
require('core.shared.netevents')
require('core.shared.progression')
require('core.shared.rocketleague')

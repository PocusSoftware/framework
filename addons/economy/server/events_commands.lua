local events = require('addons.economy.server.events')

lib.addCommand('startdoubleevent', {
    help = lib.locale('commands.startdoubleevent.help'),
    restricted = true,
}, events.handleStartCommand)

lib.addCommand('stopdoubleevent', {
    help = lib.locale('commands.stopdoubleevent.help'),
    restricted = true,
}, events.handleStopCommand)

lib.addCommand('eventsstatus', {
    help = lib.locale('commands.eventsstatus.help'),
}, events.handleStatusCommand)

events.startDoubleEvent()
lib.cron.add('0 */2 * * *', events.startDoubleEvent)

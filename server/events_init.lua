local events = lib.require('server.events')

lib.addCommand('startdoubleevent', {
    help = lib.locale('commands.startdoubleevent.help'),
    restricted = 'group.admin',
}, events.handleStartCommand)

lib.addCommand('stopdoubleevent', {
    help = lib.locale('commands.stopdoubleevent.help'),
    restricted = 'group.admin',
}, events.handleStopCommand)

lib.addCommand('eventsstatus', {
    help = lib.locale('commands.eventsstatus.help'),
}, events.handleStatusCommand)

events.startDoubleEvent()
lib.cron.add('0 */2 * * *', events.startDoubleEvent)

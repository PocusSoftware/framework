local events = elib.require('server.events')

elib.addCommand('startdoubleevent', {
    help = elib.locale('commands.startdoubleevent.help'),
    restricted = 'group.admin',
}, events.handleStartCommand)

elib.addCommand('stopdoubleevent', {
    help = elib.locale('commands.stopdoubleevent.help'),
    restricted = 'group.admin',
}, events.handleStopCommand)

elib.addCommand('eventsstatus', {
    help = elib.locale('commands.eventsstatus.help'),
}, events.handleStatusCommand)

events.startDoubleEvent()
elib.cron.add('0 */2 * * *', events.startDoubleEvent)

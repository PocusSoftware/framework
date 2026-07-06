local events = elib.require('server.events')

elib.addCommand('startdoubleevent', {
    help = 'Start a double money/XP event for 20 minutes',
    restricted = 'group.admin',
}, events.handleStartCommand)

elib.addCommand('stopdoubleevent', {
    help = 'Stop the current double money/XP event',
    restricted = 'group.admin',
}, events.handleStopCommand)

elib.addCommand('eventsstatus', {
    help = 'Check the status of current events',
}, events.handleStatusCommand)

events.startDoubleEvent()
elib.cron.add('0 */2 * * *', events.startDoubleEvent)

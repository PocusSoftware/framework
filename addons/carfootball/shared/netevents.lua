return {
    server = {
        ROCKET_VEHICLE_PICKED = {
            name = 'pocus_framework:server:rocketVehiclePicked',
            payload = { index = 'integer' },
        },
    },

    client = {
        ROCKET_STATE = {
            name = 'pocus_framework:client:rocketState',
            payload = { running = 'boolean?', overtime = 'boolean?', timeLeft = 'number?', ball = 'integer?', scores = 'table?', vehicle = 'integer?' },
        },
        ROCKET_GOAL_SCORED = {
            name = 'pocus_framework:client:rocketGoalScored',
            payload = { team = 'string', coords = 'vector3?' },
        },
        ROCKET_OVERTIME_STARTED = {
            name = 'pocus_framework:client:rocketOvertimeStarted',
            payload = {},
        },
    },
}

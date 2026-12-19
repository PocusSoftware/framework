return {
    client = {
        CREW_UPDATED = {
            name = 'pocus_framework:client:crewUpdated',
            payload = { crew = 'table?' },
        },
    },

    callbacks = {
        GET_FACTION_MENU = {
            name = 'pocus_framework:server:GetFactionMenu',
            args = {},
            returns = 'table?',
        },
        GET_MY_CREW = {
            name = 'pocus_framework:server:GetMyCrew',
            args = {},
            returns = '{ name: string, public: boolean, members: integer[] }?',
        },
    },
}

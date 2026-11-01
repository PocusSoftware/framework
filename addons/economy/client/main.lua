--- The player's synced level, XP and wallet, in the cache for everything that shows or uses
--- them (`progression` and `wallet`), so a UI pack never needs this addon's events.

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    lib.cache.set('progression', payload)
end)

lib.onClient(lib.CLIENT_EVENT.WALLET_CHANGED, function(payload)
    lib.cache.set('wallet', { wallet = payload.wallet, money = payload.money or 0 })
end)

lib.onClient(lib.CLIENT_EVENT.MONEY_UPDATED, function(payload)
    local current = lib.cache.wallet
    if not current or payload.wallet ~= current.wallet then return end
    lib.cache.set('wallet', { wallet = payload.wallet, money = payload.money })
end)

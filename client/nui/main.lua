-- The UI posts `loaded` once mounted and expects a JSON body back.
RegisterNUICallback('loaded', function(_, cb)
    cb(true)
end)

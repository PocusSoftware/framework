local audio = {}
---@type integer?
local browser

function audio.open()
    if browser then return end
    local url = ('https://cfx-nui-%s/addons/prophunt/client/audio.html'):format(lib.cache.resource)
    browser = CreateDui(url, 1, 1)
end

function audio.close()
    if not browser then return end
    DestroyDui(browser)
    browser = nil
end

---@param voice string
---@param pan number
---@param gain number
function audio.play(voice, pan, gain)
    if browser and IsDuiAvailable(browser) then
        SendDuiMessage(browser, json.encode({ voice = voice, pan = pan, gain = gain }))
    else
        lib.sounds.play('pickup')
    end
end

return audio

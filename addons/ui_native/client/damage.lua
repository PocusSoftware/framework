--- Floating damage numbers where the player's hits landed.

local ClientConfig = require('addons.ui_native.client.config')

local DAMAGE_DISPLAY_MS <const> = ClientConfig.Damage.displayDuration
local TEXT_SCALE <const> = ClientConfig.Damage.textScale
local TEXT_FONT <const> = ClientConfig.Damage.textFont
local HIT_COLORS <const> = ClientConfig.Damage.hitColors

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function displayDamageText(damage, hitType, hitCoords)
    local startTime = GetGameTimer()
    local color = HIT_COLORS[hitType]
    local damageStr = tostring(damage)

    while GetGameTimer() - startTime < DAMAGE_DISPLAY_MS do
        SetDrawOrigin(hitCoords.x, hitCoords.y, hitCoords.z)
        SetTextScale(TEXT_SCALE, TEXT_SCALE)
        SetTextFont(TEXT_FONT)
        SetTextColour(color.r, color.g, color.b, color.a)
        SetTextOutline()
        SetTextCentre(true)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(damageStr)
        EndTextCommandDisplayText(0.0, 0.0)
        ClearDrawOrigin()
        Wait(0)
    end
end

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function damageNumber(damage, hitType, hitCoords)
    CreateThread(function()
        displayDamageText(damage, hitType, hitCoords)
    end)
end

return damageNumber

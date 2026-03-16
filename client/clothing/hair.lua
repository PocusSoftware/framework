---@return table
local function hairStylesMenu()
    local hairstyle = {}
    for i = 1, Clothing.GetDrawableCount(Clothing.Components.HAIR), 1 do
        table.insert(hairstyle, {
            label = i,
            value = i,
        })
    end
    local hairColors = {}
    for t = 0, GetNumHairColors() - 1 do
        table.insert(hairColors, {
            label = 'Color ' .. t,
            value = t,
        })
    end
    local data = {
        id = 'hair_menu',
        title = 'Hair Styling',
        position = 'top-left',

        onSelected = function(selected)
            print(('Hair menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex)
            local currentHair = Clothing.GetCurrentComponent(Clothing.Components
                .HAIR)

            if selected == 2 then
                SetPedComponentVariation(PlayerPedId(), Clothing.Components.HAIR,
                    scrollIndex, math.floor(currentHair.texture), math.floor(currentHair.palette))
            elseif selected == 3 then
                SetPedHeadBlendData(PlayerPedId(), 0, 0, 0, 0, 0, 0, 0, 0, 0,
                    e)
                SetPedHairColor(PlayerPedId(),
                    hairColors[scrollIndex or 1].value,
                    GetPedHairHighlightColor(ped))
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Hair Style',
                values = hairstyle,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .HAIR).drawable,
            },
            {
                label = 'Hair Color',
                values = hairColors,
                defaultIndex = GetPedHairColor(cache.ped) > 0 or 1,
            },
        },
    }
    return data
end

return hairStylesMenu

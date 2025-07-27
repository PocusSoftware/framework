local function undershirtClothingMenu()
    local undershirtOptions = {}
    for i = 0, Clothing.GetDrawableCount(Clothing.Components.UNDERSHIRT) - 1, 1 do
        table.insert(undershirtOptions, {
            label = i,
            value = i,
        })
    end

    local data = {
        id = 'undershirt_clothing_menu',
        title = 'Undershirt',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Undershirt menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local currentComponent = Clothing.GetCurrentComponent(Clothing
                .Components.UNDERSHIRT)
            SetPedComponentVariation(PlayerPedId(),
                Clothing.Components.UNDERSHIRT,
                scrollIndex, currentComponent.texture, currentComponent.palette)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Undershirt',
                values = undershirtOptions,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .UNDERSHIRT).drawable,
            },
        },
    }
    return data
end

return undershirtClothingMenu

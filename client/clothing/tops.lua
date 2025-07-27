local function topsClothingMenu()
    local topsOptions = {}
    for i = 0, Clothing.GetDrawableCount(Clothing.Components.TOPS) - 1, 1 do
        table.insert(topsOptions, {
            label = i,
            value = i,
        })
    end

    local data = {
        id = 'tops_clothing_menu',
        title = 'Tops',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Tops menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local currentComponent = Clothing.GetCurrentComponent(Clothing
                .Components.TOPS)
            SetPedComponentVariation(PlayerPedId(), Clothing.Components.TOPS,
                scrollIndex, currentComponent.texture, currentComponent.palette)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Tops',
                values = topsOptions,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .TOPS).drawable,
            },
        },
    }
    return data
end

return topsClothingMenu

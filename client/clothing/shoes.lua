local function shoesClothingMenu()
    local shoesOptions = {}
    for i = 0, Clothing.GetDrawableCount(Clothing.Components.SHOES) - 1, 1 do
        table.insert(shoesOptions, {
            label = i,
            value = i,
        })
    end

    local data = {
        id = 'shoes_clothing_menu',
        title = 'Shoes',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Shoes menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local currentComponent = Clothing.GetCurrentComponent(Clothing
                .Components.SHOES)
            SetPedComponentVariation(PlayerPedId(), Clothing.Components.SHOES,
                scrollIndex, currentComponent.texture, currentComponent.palette)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Shoes',
                values = shoesOptions,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .SHOES).drawable,
            },
        },
    }
    return data
end

return shoesClothingMenu

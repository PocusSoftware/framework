local function glassesClothingMenu()
    local glassesOptions = {}
    for i = -1, Clothing.GetPropDrawableCount(Clothing.Props.GLASSES) - 1, 1 do
        if i == -1 then
            table.insert(glassesOptions, {
                label = 'No Glasses',
                value = -1,
            })
        else
            table.insert(glassesOptions, {
                label = i,
                value = i,
            })
        end
    end

    local data = {
        id = 'glasses_clothing_menu',
        title = 'Glasses',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Glasses menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local selectedValue = glassesOptions[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(PlayerPedId(), Clothing.Props.GLASSES,
                    selectedValue, 0, true)
            else
                ClearPedProp(PlayerPedId(), Clothing.Props.GLASSES)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Glasses',
                values = glassesOptions,
                defaultIndex = Clothing.GetCurrentProp(Clothing.Props.GLASSES)
                    .drawable,
            },
        },
    }
    return data
end

return glassesClothingMenu

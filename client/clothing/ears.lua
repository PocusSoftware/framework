local function earsClothingMenu()
    local earsOptions = {}
    for i = -1, Clothing.GetPropDrawableCount(Clothing.Props.EARS) - 1, 1 do
        if i == -1 then
            table.insert(earsOptions, {
                label = 'No Ears',
                value = -1,
            })
        else
            table.insert(earsOptions, {
                label = i,
                value = i,
            })
        end
    end

    local data = {
        id = 'ears_clothing_menu',
        title = 'Ears',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Ears menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local selectedValue = earsOptions[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(PlayerPedId(), Clothing.Props.EARS, selectedValue,
                    0, true)
            else
                ClearPedProp(PlayerPedId(), Clothing.Props.EARS)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Ears',
                values = earsOptions,
                defaultIndex = Clothing.GetCurrentProp(Clothing.Props.EARS)
                    .drawable,
            },
        },
    }
    return data
end

return earsClothingMenu

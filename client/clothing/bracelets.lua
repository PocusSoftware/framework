local function braceletsClothingMenu()
    local braceletsOptions = {}
    for i = -1, Clothing.GetPropDrawableCount(Clothing.Props.BRACELETS) - 1, 1 do
        if i == -1 then
            table.insert(braceletsOptions, {
                label = 'No Bracelet',
                value = -1,
            })
        else
            table.insert(braceletsOptions, {
                label = i,
                value = i,
            })
        end
    end

    local data = {
        id = 'bracelets_clothing_menu',
        title = 'Bracelets',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Bracelets menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local selectedValue = braceletsOptions[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(PlayerPedId(), Clothing.Props.BRACELETS,
                    selectedValue, 0, true)
            else
                ClearPedProp(PlayerPedId(), Clothing.Props.BRACELETS)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Bracelets',
                values = braceletsOptions,
                defaultIndex = Clothing.GetCurrentProp(Clothing.Props.BRACELETS)
                    .drawable,
            },
        },
    }
    return data
end

return braceletsClothingMenu

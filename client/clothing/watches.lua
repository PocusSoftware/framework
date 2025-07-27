local function watchesClothingMenu()
    local watchesOptions = {}
    for i = -1, Clothing.GetPropDrawableCount(Clothing.Props.WATCHES) - 1, 1 do
        if i == -1 then
            table.insert(watchesOptions, {
                label = 'No Watch',
                value = -1,
            })
        else
            table.insert(watchesOptions, {
                label = i,
                value = i,
            })
        end
    end

    local data = {
        id = 'watches_clothing_menu',
        title = 'Watches',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Watches menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local selectedValue = watchesOptions[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(PlayerPedId(), Clothing.Props.WATCHES,
                    selectedValue, 0, true)
            else
                ClearPedProp(PlayerPedId(), Clothing.Props.WATCHES)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Watches',
                values = watchesOptions,
                defaultIndex = Clothing.GetCurrentProp(Clothing.Props.WATCHES)
                    .drawable,
            },
        },
    }
    return data
end

return watchesClothingMenu

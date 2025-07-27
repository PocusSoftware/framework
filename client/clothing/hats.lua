local function hatsClothingMenu()
    local hatsOptions = {}
    for i = -1, Clothing.GetPropDrawableCount(Clothing.Props.HATS) - 1, 1 do
        if i == -1 then
            table.insert(hatsOptions, {
                label = 'No Hat',
                value = -1,
            })
        else
            table.insert(hatsOptions, {
                label = i,
                value = i,
            })
        end
    end

    local data = {
        id = 'hats_clothing_menu',
        title = 'Hats',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Hats menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local selectedValue = hatsOptions[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(PlayerPedId(), Clothing.Props.HATS, selectedValue,
                    0, true)
            else
                ClearPedProp(PlayerPedId(), Clothing.Props.HATS)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Hats',
                values = hatsOptions,
                defaultIndex = Clothing.GetCurrentProp(Clothing.Props.HATS)
                    .drawable,
            },
        },
    }
    return data
end

return hatsClothingMenu

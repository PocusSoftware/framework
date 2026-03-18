---@class HairColorMenuValueOption
---@field label integer|string
---@field value integer

---@class HairMenuBackOption
---@field label string
---@field description string

---@class HairStyleMenuScrollOption
---@field label string
---@field values ClothingComponentOption[]
---@field defaultIndex integer

---@class HairColorMenuScrollOption
---@field label string
---@field values HairColorMenuValueOption[]
---@field defaultIndex integer

---@alias HairMenuOption HairMenuBackOption|HairStyleMenuScrollOption|HairColorMenuScrollOption

---@class HairMenuData
---@field id string
---@field title string
---@field position string
---@field onSelected fun(selected: integer)
---@field onSideScroll fun(selected: integer, scrollIndex: integer)
---@field options HairMenuOption[]

---@return HairMenuData
local function hairStylesMenu()
    ---@type ClothingComponentOption[]
    local hairstyle = Clothing.BuildComponentOptions(Clothing.Components.HAIR, PlayerPedId())

    ---@type HairColorMenuValueOption[]
    local hairColors = {}
    for t = 0, GetNumHairColors() - 1 do
        table.insert(hairColors, {
            label = 'Color ' .. t,
            value = t,
        })
    end

    ---@type HairMenuData
    local data = {
        id = 'hair_menu',
        title = 'Hair Styling',
        position = 'top-left',

        onSelected = function(selected)
            print(('Hair menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex)
            local currentHair = Clothing.GetCurrentComponent(Clothing.Components.HAIR, PlayerPedId())

            if selected == 2 then
                local selectedOption = hairstyle[scrollIndex + 1]
                if not selectedOption then return end
                local selectedValue = selectedOption.value

                Clothing.ApplyComponent(PlayerPedId(), Clothing.Components.HAIR, {
                    collection = selectedValue.collection,
                    drawable = selectedValue.drawable,
                    texture = math.floor(currentHair.texture),
                    palette = math.floor(currentHair.palette),
                })
            elseif selected == 3 then
                local colorOption = hairColors[(scrollIndex or 0) + 1]
                if not colorOption then return end
                local colorValue = math.floor(tonumber(colorOption.value) or 0)

                SetPedHeadBlendData(PlayerPedId(), 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
                SetPedHairColor(
                    PlayerPedId(),
                    colorValue,
                    GetPedHairHighlightColor(PlayerPedId())
                )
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
                defaultIndex = Clothing.FindOptionIndex(hairstyle,
                    Clothing.GetCurrentComponent(Clothing.Components.HAIR, PlayerPedId())),
            },
            {
                label = 'Hair Color',
                values = hairColors,
                defaultIndex = math.floor(math.max(GetPedHairColor(cache.ped) + 1, 1)),
            },
        },
    }

    return data
end

return hairStylesMenu

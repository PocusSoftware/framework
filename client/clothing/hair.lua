---@class HairMenuValueOption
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
---@field values HairMenuValueOption[]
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
    local hairstyle = Clothing.BuildComponentOptions(Clothing.Components.HAIR, lib.cache.ped)

    ---@type HairMenuValueOption[]
    local hairColors = {}
    local hairColorCount = 0
    for t = 0, GetNumHairColors() - 1 do
        hairColorCount += 1
        hairColors[hairColorCount] = {
            label = 'Color ' .. t,
            value = t,
        }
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
            local currentHair = Clothing.GetCurrentComponent(Clothing.Components.HAIR, lib.cache.ped)

            if selected == 2 then
                local selectedOption = hairstyle[scrollIndex + 1]
                if not selectedOption then return end
                local selectedValue = selectedOption.value

                Clothing.ApplyComponent(lib.cache.ped, Clothing.Components.HAIR, {
                    collection = selectedValue.collection,
                    drawable = selectedValue.drawable,
                    texture = math.floor(currentHair.texture),
                    palette = math.floor(currentHair.palette),
                })
            elseif selected == 3 then
                SetPedHeadBlendData(lib.cache.ped, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
                SetPedHairColor(
                    lib.cache.ped,
                    hairColors[scrollIndex or 1].value,
                    GetPedHairHighlightColor(lib.cache.ped)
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
                    Clothing.GetCurrentComponent(Clothing.Components.HAIR, lib.cache.ped)),
            },
            {
                label = 'Hair Color',
                values = hairColors,
                defaultIndex = math.floor(math.max(GetPedHairColor(lib.cache.ped) + 1, 1)),
            },
        },
    }

    return data
end

return hairStylesMenu

---@class HairMenuValueOption
---@field label integer|string
---@field value integer

---@class HairMenuBackOption
---@field label string
---@field description string

---@class HairMenuScrollOption
---@field label string
---@field values HairMenuValueOption[]
---@field defaultIndex integer

---@alias HairMenuOption HairMenuBackOption|HairMenuScrollOption

---@class HairMenuData
---@field id string
---@field title string
---@field position string
---@field onSelected fun(selected: integer)
---@field onSideScroll fun(selected: integer, scrollIndex: integer)
---@field options HairMenuOption[]

---@return HairMenuData
local function hairStylesMenu()
    ---@type HairMenuValueOption[]
    local hairstyle = {}
    for i = 1, Clothing.GetDrawableCount(Clothing.Components.HAIR), 1 do
        table.insert(hairstyle, {
            label = i,
            value = i,
        })
    end

    ---@type HairMenuValueOption[]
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
            local currentHair = Clothing.GetCurrentComponent(Clothing.Components.HAIR)

            if selected == 2 then
                SetPedComponentVariation(
                    elib.cache.ped,
                    Clothing.Components.HAIR,
                    scrollIndex,
                    math.floor(currentHair.texture),
                    math.floor(currentHair.palette)
                )
            elseif selected == 3 then
                SetPedHeadBlendData(elib.cache.ped, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
                SetPedHairColor(
                    elib.cache.ped,
                    hairColors[scrollIndex or 1].value,
                    GetPedHairHighlightColor(elib.cache.ped)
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
                defaultIndex = math.floor(Clothing.GetCurrentComponent(Clothing.Components.HAIR).drawable),
            },
            {
                label = 'Hair Color',
                values = hairColors,
                defaultIndex = math.floor(math.max(GetPedHairColor(elib.cache.ped) + 1, 1)),
            },
        },
    }

    return data
end

return hairStylesMenu

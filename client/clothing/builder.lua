local ClothingMenuBuilder = {}

---@alias OptionItem ClothingComponentOption|ClothingPropOption

---@class MenuOption
---@field label string
---@field description? string
---@field values? OptionItem[]
---@field defaultIndex? number

---@class PropConfig
---@field id string
---@field title string
---@field propId integer
---@field noLabel string

---@class ComponentConfig
---@field id string
---@field title string
---@field componentId integer
---@field label string

---@class Menu
---@field id string
---@field title string
---@field position string
---@field onSelected fun(selected: string)
---@field onSideScroll fun(direction: any, scrollIndex: number)
---@field options MenuOption[]

local PROP_CONFIGS = {
    hats = {
        id = 'hats_clothing_menu',
        title = 'Hats',
        propId = Clothing.Props.HATS,
        noLabel = 'No Hat',
    },
    glasses = {
        id = 'glasses_clothing_menu',
        title = 'Glasses',
        propId = Clothing.Props.GLASSES,
        noLabel = 'No Glasses',
    },
    ears = {
        id = 'ears_clothing_menu',
        title = 'Ears',
        propId = Clothing.Props.EARS,
        noLabel = 'No Ears',
    },
    watches = {
        id = 'watches_clothing_menu',
        title = 'Watches',
        propId = Clothing.Props.WATCHES,
        noLabel = 'No Watch',
    },
    bracelets = {
        id = 'bracelets_clothing_menu',
        title = 'Bracelets',
        propId = Clothing.Props.BRACELETS,
        noLabel = 'No Bracelet',
    },
}

local COMPONENT_CONFIGS = {
    torso = {
        id = 'torso_clothing_menu',
        title = 'Torso Clothing',
        componentId = Clothing.Components.TORSO,
        label = 'Torso',
    },
    legs = {
        id = 'legs_clothing_menu',
        title = 'Legs Clothing',
        componentId = Clothing.Components.LEGS,
        label = 'Legs',
    },
    shoes = {
        id = 'shoes_clothing_menu',
        title = 'Shoes',
        componentId = Clothing.Components.SHOES,
        label = 'Shoes',
    },
    tops = {
        id = 'tops_clothing_menu',
        title = 'Tops',
        componentId = Clothing.Components.TOPS,
        label = 'Tops',
    },
    undershirt = {
        id = 'undershirt_clothing_menu',
        title = 'Undershirt',
        componentId = Clothing.Components.UNDERSHIRT,
        label = 'Undershirt',
    },
}

---@param propId integer
---@param noLabel string
---@return ClothingPropOption[]
local function buildPropOptions(propId, noLabel)
    return Clothing.BuildPropOptions(propId, noLabel, PlayerPedId())
end

---@param componentId integer
---@return ClothingComponentOption[]
local function buildComponentOptions(componentId)
    return Clothing.BuildComponentOptions(componentId, PlayerPedId())
end

---@param config PropConfig
---@return Menu
local function createPropMenu(config)
    local options = buildPropOptions(config.propId, config.noLabel)
    local configId = config.id
    local configTitle = config.title
    local configPropId = config.propId

    return {
        id = configId,
        title = configTitle,
        position = 'top-left',
        onSelected = function(selected)
            print(('%s menu selected: %s'):format(configTitle, selected))
        end,
        onSideScroll = function(_, scrollIndex)
            local selectedOption = options[scrollIndex + 1]
            if not selectedOption then return end
            local selectedValue = selectedOption.value

            if selectedValue.drawable >= 0 then
                local currentProp = Clothing.GetCurrentProp(configPropId, PlayerPedId())
                Clothing.ApplyProp(PlayerPedId(), configPropId, {
                    collection = selectedValue.collection,
                    drawable = selectedValue.drawable,
                    texture = math.floor(currentProp.texture),
                })
                return
            end

            Clothing.ApplyProp(PlayerPedId(), configPropId, selectedValue)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = configTitle,
                values = options,
                defaultIndex = Clothing.FindOptionIndex(options, Clothing.GetCurrentProp(configPropId, PlayerPedId())),
            },
        },
    }
end

---@param config ComponentConfig
---@return Menu
local function createComponentMenu(config)
    local options = buildComponentOptions(config.componentId)
    local configId = config.id
    local configTitle = config.title
    local configLabel = config.label
    local configComponentId = config.componentId

    return {
        id = configId,
        title = configTitle,
        position = 'top-left',
        onSelected = function(selected)
            print(('%s menu selected: %s'):format(configTitle, selected))
        end,
        onSideScroll = function(_, scrollIndex)
            local selectedOption = options[scrollIndex + 1]
            if not selectedOption then return end
            local selectedValue = selectedOption.value

            local currentComponent = Clothing.GetCurrentComponent(configComponentId, PlayerPedId())
            Clothing.ApplyComponent(PlayerPedId(), configComponentId, {
                collection = selectedValue.collection,
                drawable = selectedValue.drawable,
                texture = math.floor(currentComponent.texture),
                palette = math.floor(currentComponent.palette),
            })
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = configLabel,
                values = options,
                defaultIndex = Clothing.FindOptionIndex(options, Clothing.GetCurrentComponent(configComponentId, PlayerPedId())),
            },
        },
    }
end

ClothingMenuBuilder.Props = {}
ClothingMenuBuilder.Components = {}

for name, config in pairs(PROP_CONFIGS) do
    ClothingMenuBuilder.Props[name] = function()
        return createPropMenu(config)
    end
end

for name, config in pairs(COMPONENT_CONFIGS) do
    ClothingMenuBuilder.Components[name] = function()
        return createComponentMenu(config)
    end
end

return ClothingMenuBuilder

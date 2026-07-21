local ClothingMenuBuilder = {}

---@class OptionItem
---@field label string|integer
---@field value integer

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
---@return OptionItem[]
local function buildPropOptions(propId, noLabel)
    local options = {}
    local optionsSize = 0
    local maxDrawables = Clothing.GetPropDrawableCount(propId) - 1

    for i = -1, maxDrawables do
        optionsSize = optionsSize + 1
        options[optionsSize] = {
            label = i == -1 and noLabel or i,
            value = i,
        }
    end

    return options
end

---@param componentId integer
---@return OptionItem[]
local function buildComponentOptions(componentId)
    local options = {}
    local optionsSize = 0
    local maxDrawables = Clothing.GetDrawableCount(componentId) - 1

    for i = 0, maxDrawables do
        optionsSize = optionsSize + 1
        options[optionsSize] = {
            label = i,
            value = i,
        }
    end

    return options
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
            local selectedValue = options[scrollIndex + 1].value
            if selectedValue >= 0 then
                SetPedPropIndex(elib.cache.ped, configPropId, selectedValue, 0, true)
            else
                ClearPedProp(elib.cache.ped, configPropId)
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = configTitle,
                values = options,
                defaultIndex = Clothing.GetCurrentProp(configPropId).drawable,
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
            local currentComponent = Clothing.GetCurrentComponent(configComponentId)
            SetPedComponentVariation(elib.cache.ped, configComponentId,
                scrollIndex, math.floor(currentComponent.texture), math.floor(currentComponent.palette))
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = configLabel,
                values = options,
                defaultIndex = Clothing.GetCurrentComponent(configComponentId).drawable,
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

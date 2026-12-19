local versions = require('core.shared.version')
local URL <const> = 'https://pocus.software/versions.json'
local INTERVAL <const> = 6 * 60 * 60 * 1000
local busy = false
local serial = 0

---@param message string
local function report(message)
    print('[Pocus updates] ' .. message)
end

---@param releases table<string, string>
---@param manual boolean
local function inspect(releases, manual)
    local checked, updates = 0, 0
    ---@param repo string
    ---@param installed string?
    local function inspectOne(repo, installed)
        local tag = releases[repo]
        if not installed or type(tag) ~= 'string' or #tag > 32 then return end
        local latest = versions.parse((tag:gsub('^v', '')))
        local current = versions.parse(installed)
        if not current or not latest then return end
        checked = checked + 1
        if versions.compare(current, latest) < 0 then
            updates = updates + 1
            report(('%s %s -> %s https://github.com/PocusSoftware/%s/releases/tag/%s'):format(repo, installed, tag, repo, tag))
        end
    end

    inspectOne('framework', GetResourceMetadata(lib.resourceName, 'version', 0))
    for _, entry in ipairs(core.addon.list()) do
        if entry.state == 'loaded' and entry.name:match('^[a-z0-9_-]+$') then
            local repo = 'addon-' .. entry.name:gsub('_', '-')
            if not entry.repository or entry.repository == 'https://github.com/PocusSoftware/' .. repo then
                inspectOne(repo, entry.version)
            end
        end
    end
    if manual then report(('%d published versions compared, %d updates available'):format(checked, updates)) end
end

---@param manual boolean
local function check(manual)
    if busy then return end
    busy = true
    serial = serial + 1
    local id = serial
    SetTimeout(15000, function()
        if not busy or id ~= serial then return end
        busy = false
        report('Version request timed out')
    end)
    PerformHttpRequest(URL, function(status, body)
        if not busy or id ~= serial then return end
        busy = false
        if status ~= 200 or not body or #body > 65536 then
            report(('Version list unavailable (HTTP %s)'):format(status))
            return
        end
        local ok, index = pcall(json.decode, body)
        if not ok or type(index) ~= 'table' or index.schema ~= 1 or type(index.releases) ~= 'table' then
            report('Invalid version list')
            return
        end
        inspect(index.releases, manual)
    end, 'GET', '', { Accept = 'application/json' }, { followLocation = false })
end

local function scheduled()
    check(false)
    SetTimeout(INTERVAL, scheduled)
end

if GetConvarInt('pocus:checkUpdates', 1) == 1 then
    SetTimeout(15000, scheduled)
    RegisterCommand('pocus_updates', function(src)
        if src == 0 then check(true) end
    end, true)
end

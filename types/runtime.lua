---@meta

---@type integer
source = nil

---@param value string
function fx_version(value) end

---@param value string
function game(value) end

---@param value string
function name(value) end

---@param value string
function author(value) end

---@param value string
function version(value) end

---@param value string
function license(value) end

---@param value string
function repository(value) end

---@param value string
function description(value) end

---@param paths string[]
function shared_scripts(paths) end

---@param paths string[]
function files(paths) end

---@param path string
function ui_page(path) end

---@param paths string[]
function server_scripts(paths) end

---@param paths string[]
function client_scripts(paths) end

---@param kind string
---@return fun(path: string)
function data_file(kind) end

---@param mode integer
---@param distance number
---@return integer
function CreateVoiceChannel(mode, distance) end

---@param channel integer
---@param player integer
function AddPlayerToVoiceChannel(channel, player) end

---@param channel integer
---@param player integer
function RemovePlayerFromVoiceChannel(channel, player) end

---@param channel integer
---@param player integer
---@param muted boolean
function SetPlayerMutedInVoiceChannel(channel, player, muted) end

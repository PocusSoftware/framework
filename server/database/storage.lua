---@return nil
local function setupSQL()
    while not MySQL do Wait(10) end
    MySQL.rawExecute([[
        CREATE TABLE IF NOT EXISTS users (
            license VARCHAR(255) PRIMARY KEY,
            permanent_id INT AUTO_INCREMENT UNIQUE
        )
    ]])
    MySQL.rawExecute([[
        CREATE TABLE IF NOT EXISTS `player_appearances` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `identifier` varchar(50) NOT NULL,
            `appearance_data` longtext NOT NULL,
            `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`),
            UNIQUE KEY `identifier` (`identifier`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

    ]])
    MySQL.rawExecute([[
        CREATE TABLE IF NOT EXISTS `stats` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `name` varchar(50) NOT NULL,
            `identifier` varchar(50) NOT NULL,
            `kills` int(11) NOT NULL DEFAULT 0,
            `deaths` int(11) NOT NULL DEFAULT 0,
            `money` int(11) NOT NULL DEFAULT 2000,
            `xp` int(20) NOT NULL DEFAULT 0,
            PRIMARY KEY (`id`),
            UNIQUE KEY `identifier` (`identifier`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    ]])
    MySQL.rawExecute([[
        CREATE TABLE IF NOT EXISTS `player_weapons` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `identifier` varchar(50) NOT NULL,
            `weapons_data` longtext NOT NULL,
            `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`),
            UNIQUE KEY `identifier` (`identifier`)
        ) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;
    ]])
end

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    setupSQL()
end)

---@class PocusLib
---@field ui LibUi
---@field locale fun(str: string, ...: string|number|nil): string
---@field sounds LibSounds
---@field hook PocusHooks
---@field state PocusState
---@field cron PocusCron
---@field points PocusPoints
---@field colshapes PocusColshapes
---@field ace PocusAce
---@field voice PocusVoice
---@field require fun(path: string): any
---@field progressBar fun(options: ProgressBarOptions): boolean
---@field playerName fun(serverId: integer): string
---@field getLocaleKey fun(): string
---@field setLocale fun(key?: string)
---@field checkLocale fun()
---@field addLocaleRoot fun(root: string)
---@field removeLocaleRoot fun(root: string)
---@field set fun<T>(values: T[]): table<T, true>
---@field indexBy fun<T>(rows: T[], field: string): table<any, T>
---@field readonly fun<T>(data: T, message?: string): T
---@field onCache fun(key: string, handler: function): function
---@field validate fun(value: any, schema: string|table, path?: string): boolean, string?
---@field defineNetEvents fun(defs: NetDefinitions)
---@field callbackValidator fun(name: string): fun(...): boolean, string?
---@field isInputBlocked fun(): boolean
---@field addKeybind fun(options: KeybindOptions): KeybindOptions
---@field cooldown fun(duration: integer): Cooldown
---@field requestBudget fun(limit: integer): fun(src: integer): boolean
---@field activeLoop fun(active: (fun(): any), tick: (fun(): integer?)|(fun()), onStop?: fun()): fun()
---@field cache PocusCache
---@field tick { add: fun(run: TickRun|(fun(now: integer)), interval?: integer, onStop?: fun(), delay?: integer): TickTask }
_G.lib = {
    resourceName = GetCurrentResourceName(),
    isServer = IsDuplicityVersion(),
}

if not lib.isServer and not IsGameEnhancedVersion() then
    error('pocus_framework requires FiveM Enhanced (Gen9)')
end

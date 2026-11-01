--- Loading and calling GTA's scaleform movies.

local LOAD_TIMEOUT <const> = 2000

--- Requests a movie and waits until it loaded. Must run inside a thread.
---@param name string
---@return integer? handle, nil when it did not load in time
local function request(name)
    local handle = RequestScaleformMovie(name)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformMovieLoaded(handle) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasScaleformMovieLoaded(handle) and handle or nil
end

---@param value any
local function pushParam(value)
    local kind = type(value)
    if kind == 'boolean' then
        ScaleformMovieMethodAddParamBool(value)
    elseif kind == 'number' then
        if math.type(value) == 'integer' then
            ScaleformMovieMethodAddParamInt(value)
        else
            ScaleformMovieMethodAddParamFloat(value)
        end
    else
        ScaleformMovieMethodAddParamTextureNameString(tostring(value))
    end
end

--- Calls a method on a movie. Integers, floats, booleans and strings are pushed as such.
---@param handle integer
---@param method string
---@param ... any
local function call(handle, method, ...)
    BeginScaleformMovieMethod(handle, method)
    for i = 1, select('#', ...) do
        pushParam(select(i, ...))
    end
    EndScaleformMovieMethod()
end

--- Calls a method and waits for its integer return value. Must run inside a thread.
---@param handle integer
---@param method string
---@param ... any
---@return integer?
local function callForInt(handle, method, ...)
    BeginScaleformMovieMethod(handle, method)
    for i = 1, select('#', ...) do
        pushParam(select(i, ...))
    end

    local ret = EndScaleformMovieMethodReturnValue()
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not IsScaleformMovieMethodReturnValueReady(ret) and GetGameTimer() < timeout do
        Wait(0)
    end

    return IsScaleformMovieMethodReturnValueReady(ret) and GetScaleformMovieMethodReturnValueInt(ret) or nil
end

return {
    request = request,
    call = call,
    callForInt = callForInt,
}

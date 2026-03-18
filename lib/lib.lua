local GetCurrentResourceName = GetCurrentResourceName

local frameworkElib = _G.elib or {}
_G.elib = frameworkElib

local frameworkState = frameworkElib.__framework
if frameworkState == nil then
    frameworkState = {}
    frameworkElib.__framework = frameworkState
end

frameworkState.resourceName = frameworkState.resourceName or GetCurrentResourceName()
frameworkState.moduleCache = frameworkState.moduleCache or {}
frameworkState.moduleState = frameworkState.moduleState or {}
frameworkState.registries = frameworkState.registries or {}
frameworkState.cacheListeners = frameworkState.cacheListeners or {}

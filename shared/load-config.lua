--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class GlobalCFG
GlobalCFG = GlobalCFG or {}

local configEnvInner = {
    -- base
    pairs = pairs,
    ipairs = ipairs,
    next = next,
    type = type,
    tonumber = tonumber,
    tostring = tostring,
    string = {
        format = string.format
    },
    table = {
        insert = table.insert,
        sort = table.sort
    },
    vec = vec,
    vec2 = vec2,
    vec3 = vec3,
    vec4 = vec4,
    vector = vector,
    vector2 = vector2,
    vector3 = vector3,
    vector4 = vector4,
    -- cfx functions
    GetHashKey = GetHashKey,
    ujoaat = ujoaat,
    joaat = joaat,
    -- seed
    IS_SERVER = IS_SERVER,
    VERSION = VERSION,
    PROD = PROD,
    DEV = DEV,
    DEV_RC = DEV_RC,
    GAMENAME = GAMENAME,
    FULL_GAMENAME = FULL_GAMENAME,
    PROJECT = PROJECT,
    MAP = MAP,
    SERVER_ID = SERVER_ID,
    SERVER_NAME = SERVER_NAME,
    LITTLE_BIRDS_MODE = LITTLE_BIRDS_MODE,
    eServerType = eServerType,
    CHECK_SERVER = CHECK_SERVER,
    CHECK_SERVER_ID = CHECK_SERVER_ID,
    MATCH_PROJECT = MATCH_PROJECT,
    HAS_PROJECT_ATTRIBUTE = HAS_PROJECT_ATTRIBUTE,
    IS_PROJECT_ATTRIBUTE = IS_PROJECT_ATTRIBUTE,
    GET_PROJECT_ATTRIBUTE = GET_PROJECT_ATTRIBUTE,
    HAS_ASSET = HAS_ASSET,
    -- seed enums
    E = Utils.Table.GetReadOnlyRef(E, true),
    rageE = Utils.Table.GetReadOnlyRef(rageE, true),
    -- i18n
    i18n = i18n,
    i18nU = i18nU
}

if not IS_SERVER then
    configEnvInner.GetConvar = GetConvar
    configEnvInner.GetConvarBool = GetConvarBool
    configEnvInner.GetConvarFloat = GetConvarFloat
    configEnvInner.GetConvarInt = GetConvarInt
    configEnvInner.GetCurrentGameName = GetCurrentGameName
end

function SEED.GetConfigEnv()
    return configEnvInner
end

function SEED.LoadConfig(fileName, addonConfigEnv)
    local configFile = LoadResourceFile(CURRENT_RESOURCE, fileName)
    if not configFile then
        IO.Warn(("Can't find config file %s"):format(fileName))
        return
    end

    local configEnv = table.clone(SEED.GetConfigEnv())

    if addonConfigEnv then
        for k, v in pairs(addonConfigEnv) do
            if type(v) == 'table' then
                v = Utils.Table.GetReadOnlyRef(v, true)
            end

            configEnv[k] = v
        end
    end

	setmetatable(configEnv, {
		__index = function(t, k)
            if GlobalCFG[k] then
                return GlobalCFG[k]
            end

            IO.Error(('Can\'t find variable %s in config file %s'):format(k, fileName))
		end,
        __newindex = function(t, k, v)
            GlobalCFG[k] = v
        end
	})

	local func, err = load(configFile, '@' .. fileName, 't', configEnv)
    if not func then
        IO.Error(('Can\'t load config file %s\nError: %s'):format(fileName, err))
        return
    end

    func()
end

SEED.LoadConfig('shared/config.lua')
if IS_SERVER then
    SEED.LoadConfig('server/config.lua')
else
    SEED.LoadConfig('client/config.lua')
end
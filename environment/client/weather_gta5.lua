--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---
--- Created by MRV.
--- DateTime: 03/03/2024 18:50
---
---@class CEnvironmentGTA5 : SHEnvironment
local m = iAm('environment')
---@type CFGEnvironmentGTA5
local CFG = m:CFG()

---@type CGovTerritories
local govTerritories = Modules.Get('gov-territories')

local cachedZonesWeathers = {}
local currentWeather = nil

local localEnvironmentConfig = {
    startTime = 0
}

--[[
    TODO:
    - /freezeweather et /setweather
]]

--[[ Weather ]]
m.snowOnGround = CFG.SnowOnGroundByDefault or false

function m.GetWeatherNameByHash(weatherHash)
    return CFG.WeathersHashmap[weatherHash]
end

function m.GetCurrentWeather()
    return currentWeather
end

function m.PauseAutoWeatherUpdate(state)
    localEnvironmentConfig.autoWeatherPaused = state
end

function m.SyncWeather()
    local weatherName = m.GetWeatherNameByHash(currentWeather)
    SetWeatherTypeOvertimePersist(weatherName, 0.0)
end

function m.PauseAutoClockTimeUpdate(value)
    localEnvironmentConfig.autoClockTimePaused = value

    if value then
        NetworkOverrideClockMillisecondsPerGameMinute(m.overridedMinuteDuration)
    else
        NetworkOverrideClockMillisecondsPerGameMinute(0)
        m.SyncClockTime(localEnvironmentConfig.clockTimeOffset)
    end
end

local function updateLocalWeather(weatherName, instant)
    SetWeatherTypeOvertimePersist(weatherName, instant and 0.0 or CFG.WeatherTransitionDuration)
    currentWeather = GetHashKey(weatherName)
end

local function getCurrentTerritoryWeather()
    local currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
    if currentTerritory == nil then
        while currentTerritory == nil do
            currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
            Wait(100)
        end
    end

    return cachedZonesWeathers[currentTerritory]
end

-- Sync local weather with server
AddStateBagChangeHandler('ZonesWeathers', 'global', function(bagName, key, value)
    cachedZonesWeathers = value

    local currentTerritoryWeather = getCurrentTerritoryWeather()
    if currentTerritoryWeather ~= currentWeather and not localEnvironmentConfig.autoWeatherPaused then
        updateLocalWeather(m.GetWeatherNameByHash(currentTerritoryWeather), false)
    end
end)

local function updateEnvironmentConfigState(newEnvironmentConfigState, updatedNow)
    if newEnvironmentConfigState.autoWeatherPaused then
        m.PauseAutoWeatherUpdate(true)
    else
        m.PauseAutoWeatherUpdate(false)
    end

    if newEnvironmentConfigState.weather then
        updateLocalWeather(m.GetWeatherNameByHash(newEnvironmentConfigState.weather), true)
    end

    if newEnvironmentConfigState.autoClockTimePaused then
        localEnvironmentConfig.autoClockTimePausedAt = newEnvironmentConfigState.autoClockTimePausedAt
        m.PauseAutoClockTimeUpdate(newEnvironmentConfigState.autoClockTimePaused)
    else
        m.PauseAutoClockTimeUpdate(nil)
    end

    if newEnvironmentConfigState.customDayDuration then
        localEnvironmentConfig.customDayDuration = newEnvironmentConfigState.customDayDuration
    end

    if newEnvironmentConfigState.clockTime then
        localEnvironmentConfig.clockTime = newEnvironmentConfigState.clockTime
        localEnvironmentConfig.clockTimeOffset = newEnvironmentConfigState.clockTimeOffset

        m.SyncClockTime(localEnvironmentConfig.clockTimeOffset)
    end

    if newEnvironmentConfigState.blackout then
        if not localEnvironmentConfig.blackout then
            SetArtificialLightsState(true)
            SetArtificialLightsStateAffectsVehicles(false)

            if updatedNow then
                SEED.PlaySoundFile('no_power.mp3', E.SoundTypes.EFFECT, 0.5)
            end
        end
    else
        if localEnvironmentConfig.blackout then
            SetArtificialLightsState(false)
            SetArtificialLightsStateAffectsVehicles(true)

            if updatedNow then
                SEED.PlaySoundFile('restored_power.mp3', E.SoundTypes.EFFECT, 0.5)
            end
        end
    end

    localEnvironmentConfig.blackout = newEnvironmentConfigState.blackout
end

AddStateBagChangeHandler('EnvironmentConfig', 'global', function(bagName, key, value)
    updateEnvironmentConfigState(value, true)
end)

m:Thread(function()
    SetWeatherOwnedByNetwork(false)

    -- Enable only during december
    if m.snowOnGround then
        ForceSnowPass(true)
    end

    -- Update weather when we move from a zone to another
    while true do
        local currentTerritoryWeather = getCurrentTerritoryWeather()

        if currentTerritoryWeather ~= currentWeather and not localEnvironmentConfig.autoWeatherPaused then
            updateLocalWeather(m.GetWeatherNameByHash(currentTerritoryWeather), false)
        end

        Wait(15000)
    end
end)

local function calculateTimeOffset(clockPausedAt)
    local startTime = localEnvironmentConfig.startTime

    local serverStartHour = math.floor((startTime % 86400) / 3600)
    local serverStartMinute = math.floor(((startTime % 86400) % 3600) / 60)

    local currentRealTime = clockPausedAt or SEED.GetSvTime()
    local elapsedRealSeconds = currentRealTime - startTime

    local dayDuration = localEnvironmentConfig.customDayDuration or CFG.DayDuration
    local dayDurationSeconds = dayDuration * 3600
    local gameTimeElapsedMinutes = (elapsedRealSeconds / dayDurationSeconds) * 1440

    local gameStartMinutes = serverStartHour * 60 + serverStartMinute
    local currentGameMinutes = (gameStartMinutes + gameTimeElapsedMinutes) % 1440

    local currentRealMinutes = math.floor((currentRealTime % 86400) / 60)

    local offset = currentGameMinutes - currentRealMinutes
    if offset > 720 then
        offset = offset - 1440
    elseif offset < -720 then
        offset = offset + 1440
    end

    return math.floor(offset)
end

function m.SyncClockTime(addonClockTimeOffset)
    local _, _, _, serverHour, serverMinute = GetUtcTime()
    addonClockTimeOffset = addonClockTimeOffset or 0

    local customDayDurationClockOffset = 0
    if localEnvironmentConfig.startTime then
        customDayDurationClockOffset = calculateTimeOffset(localEnvironmentConfig.autoClockTimePaused and localEnvironmentConfig.autoClockTimePausedAt)
    end

    if localEnvironmentConfig.autoClockTimePaused then
        serverHour = localEnvironmentConfig.autoClockTimePaused[1]
        serverMinute = localEnvironmentConfig.autoClockTimePaused[2]
    end

    local total = serverHour * 60 + serverMinute + addonClockTimeOffset + customDayDurationClockOffset
    total = (total + 1440) % 1440

    serverHour = math.floor(total / 60)
    serverMinute = math.floor(total % 60)

    NetworkOverrideClockTime(serverHour, serverMinute, 0)
end

local isOverridenClockTimeNextFrame = { 0, 0 }

function m.OverrideClockTimeNextFrame()
    isOverridenClockTimeNextFrame[1] = isOverridenClockTimeNextFrame[2]
    isOverridenClockTimeNextFrame[2] = GetFrameCount() + 1
end

m:Thread(function()
    while not GlobalState.EnvironmentConfig do
        Wait(0)
    end

    localEnvironmentConfig.startTime = GlobalState.EnvironmentConfig.startTime

    while true do
        local frameCount = GetFrameCount()

        if isOverridenClockTimeNextFrame[1] ~= frameCount and isOverridenClockTimeNextFrame[2] ~= frameCount then
            m.SyncClockTime(localEnvironmentConfig.clockTimeOffset)
        end

        Wait(1000)
    end
end)

-- Set zone's weather on player spawn
SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then return end

    cachedZonesWeathers = GlobalState.ZonesWeathers

    local zoneWeather = getCurrentTerritoryWeather()
    updateLocalWeather(m.GetWeatherNameByHash(zoneWeather), true)

    updateEnvironmentConfigState(GlobalState.EnvironmentConfig, false)
end)
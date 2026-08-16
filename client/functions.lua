--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@param fileName string
---@param soundType string
---@param volume number
function SEED.PlaySoundFile(fileName, soundType, volume)
    local normalizedVolume = SEED.NormalizeVolumeBySoundType(soundType, volume)
    SendNUIMessage({ action = 'play_sound', sound = './sounds/' .. fileName, volume = normalizedVolume })
end

---@param url string
function SEED.OpenUrl(url)
    SendNUIMessage({ action = 'open_url', url = url })
end

---@param text string
function SEED.CopyToClipboard(text)
    SendNUIMessage({ action = 'copy_to_clipboard', text = text })
end

---@param soundType string
---@param volume number
---@return number
function SEED.NormalizeVolumeBySoundType(soundType, volume)
    local soundTypeValue = SEED.Global.SoundsVolumePreferences[soundType]
    if not soundTypeValue then
        IO.Error("Invalid sound type: " .. tostring(soundType))
        return 0
    end

    return (volume or 1.0) * soundTypeValue
end

---@param soundType string
---@param volume number
function SEED.SetVolumePreference(soundType, volume)
    local soundTypes = E.SoundTypes
    if not Utils.Table.Has(Utils.Table.Values(soundTypes), soundType) then
        return
    end

    SEED.Global.SoundsVolumePreferences[soundType] = volume

    SetResourceKvp('gm_sounds_volume', json.encode(SEED.Global.SoundsVolumePreferences))
end

local uiRequests <const> = {}
local UiRequestIID = IID.NewFactory()

RegisterNuiCallback('nui:get_local_storage:response', function(data, cb)
    uiRequests[data.requestId](data.value)
    uiRequests[data.requestId] = nil
    cb('ok')
end)

---@param key string
---@param cb fun(value: string)
function SEED.GetLocalStorage(key, cb)
    local requestId = UiRequestIID:NextId()
    uiRequests[requestId] = cb
    SendNUIMessage({ action = 'get_local_storage', requestId = requestId, key = key })
end

---@param key string
---@param value string
function SEED.SetLocalStorage(key, value)
    SendNUIMessage({ action = 'set_local_storage', key = key, value = value })
end

RegisterNuiCallback('nui:img_to_base64:response', function(data, cb)
    uiRequests[data.requestId](data.error, data.base64)
    uiRequests[data.requestId] = nil
    cb('ok')
end)

---@param img string
---@param cb fun(error: string|nil, base64: string|nil)
---@param width? number
---@param height? number
---@param quality? number
---@param mime? string
---@param autoCenter? boolean
function SEED.ImageToBase64(img, cb, width, height, quality, mime, autoCenter)
    local requestId = UiRequestIID:NextId()
    uiRequests[requestId] = cb
    SendNUIMessage({
        action = 'img_to_base64',
        requestId = requestId,
        img = img,
        width = width,
        height = height,
        quality = quality,
        mime = mime,
        autoCenter = autoCenter
    })
end

--[[ FRAME MANAGER ]] --
---@return Frame[]
function SEED.GetFrames()
    return SEED.Frames.List
end

---@return Frame
function SEED.GetFrame(frameName)
    return SEED.Frames.List[frameName]
end

function SEED.UnfocusAllFrames()
    SEED.Frames.FocusOrder = {}
    SetNuiFocus(false, false)
end

--- @return Frame | nil
function SEED.AddFrame(name, url, visible)
    assert(type(name) == "string", "SEED.AddFrame expects 'name' as a 'string'")
    assert(type(url) == "string", "SEED.AddFrame expects 'url' as a 'string'")

    if SEED.GetFrame(name) then
        return nil
    end

    local frame = SEED.Classes.Frame(name, url, visible)

    frame:once('destroyed', function()
        SEED.Frames.List[name] = nil
    end)

    SEED.Frames.List[name] = frame

    return frame
end

---@param str string
function SEED.TryTranslateFromServer(str)
    if type(str) == 'table' then
        local localeKey = str[1]
        local args = str.args or {}

        -- Parse special args
        for i = 1, #args do
            local arg = args[i]

            if type(arg) ~= 'table' then
                goto skip
            end

            if arg[1] == 'i18n' then
                args[i] = i18n(arg[2])
            elseif arg[1] == 'i18nU' then
                args[i] = i18nU(arg[2])
            elseif arg[1] == 'localizedSeconds' then
                args[i] = SEED.SecondsToLocalizedString(arg[2])
            elseif arg[1] == 'localizedCurrency' then
                args[i] = SEED.LocalizeCurrency(arg[2], arg[3], arg[4])
            end

            ::skip::
        end

        str = i18n(localeKey, table.unpack(args))
    end

    return str
end

--[[ GAME EXTRA ]] --
if IS_GTA5 then
    function GTA5.RenderVehicleInfo(vehicle)
        local model = GetEntityModel(vehicle)
        local vehName = SEED.GetDisplayNameFromVehicleModel(model, true) or 'Inconnu'
        local licensePlate = GetVehicleNumberPlateText(vehicle)

        SetTextFont(0)
        SetTextScale(0.0, 0.55)
        SetTextColour(255, 255, 255, 255)
        SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextDropShadow()
        SetTextOutline()

        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(("Modèle: %s\nPlaque: %s"):format(vehName, licensePlate))
        EndTextCommandDisplayText(0.45, 0.9)
    end
end

if IS_GTA5 then
    function SEED.SpawnPlayer(model, coords, heading, cbInProgress, reviveSource)
        if not SEED.Global.IsFirstSpawn and not IsScreenFadedOut() then
            DoScreenFadeOut(0)
            while not IsScreenFadedOut() do
                Wait(0)
            end
        end

        SEED.FreezePlayer(true, SEED.Global.IsFirstSpawn)

        local spawnInfo = { model = model or 0, coords = coords, heading = heading }

        SEED.EmitSync('playerSpawning', spawnInfo, SEED.Global.IsFirstSpawn)

        if spawnInfo.model ~= 0 then
            CPlayer.SetModel(spawnInfo.model)
        end
        Wait(0)

        local PlayerPed = CPlayer().Ped
        SEED.Teleport(PlayerPed, spawnInfo.coords, { heading = spawnInfo.heading, noOffset = true })

        local pedArmour = GetPedArmour(PlayerPed)
        local gameplayCamHeading, gameplayCamPitch = GetGameplayCamRelativeHeading(), GetGameplayCamRelativePitch()

        NetworkResurrectLocalPlayer(spawnInfo.coords.x, spawnInfo.coords.y, spawnInfo.coords.z, spawnInfo.heading, 0, false)

        SetGameplayCamRelativeHeading(gameplayCamHeading)
        SetGameplayCamRelativePitch(gameplayCamPitch, 1.0)

        ClearPedTasksImmediately(PlayerPed)
        RemoveAllPedWeapons(PlayerPed, false)

        SetEntityHealth(PlayerPed, GetEntityMaxHealth(PlayerPed)) -- NetworkResurrectLocalPlayer set health to 200
        SetPedArmour(PlayerPed, pedArmour)

        if cbInProgress then
            cbInProgress()
        end

        if SEED.Global.IsFirstSpawn then
            SEED.Global.IsFirstSpawn = false

            SEED.FreezePlayer(false, true)

            SEED.Emit("playerSpawned", spawnInfo, true, nil)

            SEED.LoadingPromptHide()

            if SEED.Global.LoginCamHandle > 0 then
                if not GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, false, 0, false, false, 0)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            if not MATCH_PROJECT('rp:ninja') then -- Handle fade in ourselves on rp:ninja
                if not IsScreenFadedIn() then
                    DoScreenFadeIn(2000)
                    while not IsScreenFadedIn() do
                        Wait(0)
                    end
                end
            end

            if SEED.Global.LoginCamHandle > 0 then
                if GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, GlobalCFG.SwitchInOnSpawn, 5000, false, false, 0)
                    Wait(5000)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            SEED.Global.SwitchFinished = true
            SEED.Emit("switchFinished")
        else
            SEED.FreezePlayer(false, false)

            SEED.Emit("playerSpawned", spawnInfo, false, reviveSource)

            SEED.LoadingPromptHide()
            if not IsScreenFadedIn() then
                DoScreenFadeIn(500)
                while not IsScreenFadedIn() do
                    Wait(0)
                end
            end
        end
    end
elseif IS_RDR3 then
    function SEED.SpawnPlayer(model, coords, heading, cbInProgress)
        if not SEED.Global.IsFirstSpawn and not IsScreenFadedOut() then
            DoScreenFadeOut(0)
            while not IsScreenFadedOut() do
                Wait(0)
            end
        end

        SEED.FreezePlayer(true, SEED.Global.IsFirstSpawn)

        local spawnInfo = { model = model or 0, coords = coords, heading = heading }

        SEED.EmitSync('playerSpawning', spawnInfo, SEED.Global.IsFirstSpawn)

        if spawnInfo.model ~= 0 then
            CPlayer.SetModel(spawnInfo.model)
        end
        Wait(0)

        local PlayerPed = CPlayer().Ped
        SEED.Teleport(PlayerPed, spawnInfo.coords, { heading = spawnInfo.heading, noOffset = true })

        local gameplayCamHeading, gameplayCamPitch = GetGameplayCamRelativeHeading(), GetGameplayCamRelativePitch()

        NetworkResurrectLocalPlayer(spawnInfo.coords.x, spawnInfo.coords.y, spawnInfo.coords.z, spawnInfo.heading, 0, false, 0, true)

        SetGameplayCamRelativeHeading(gameplayCamHeading, 1.0)
        SetGameplayCamRelativePitch(gameplayCamPitch, 1.0)

        ClearPedTasksImmediately(PlayerPed, false, true)
        RemoveAllPedWeapons(PlayerPed, true, true)

        if cbInProgress then
            cbInProgress()
        end

        if SEED.Global.IsFirstSpawn then
            SEED.Global.IsFirstSpawn = false

            SEED.FreezePlayer(false, true)

            SEED.Emit("playerSpawned", spawnInfo, true)

            SEED.LoadingPromptHide()

            if SEED.Global.LoginCamHandle > 0 then
                if not GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, false, 0, false, false, 0)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            if not IsScreenFadedIn() then
                DoScreenFadeIn(2000)
                while not IsScreenFadedIn() do
                    Wait(0)
                end
            end

            if SEED.Global.LoginCamHandle > 0 then
                if GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, GlobalCFG.SwitchInOnSpawn, 5000, false, false, 0)
                    Wait(5000)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            SEED.Global.SwitchFinished = true
            SEED.Emit("switchFinished")
        else
            SEED.FreezePlayer(false, false)

            SEED.Emit("playerSpawned", spawnInfo, true)

            SEED.LoadingPromptHide()
            if not IsScreenFadedIn() then
                DoScreenFadeIn(500)
                while not IsScreenFadedIn() do
                    Wait(0)
                end
            end
        end
    end
end

---@param target vector3 | number
---@param isRadius? boolean
---@return Blip
function SEED.RegisterBlip(target, isRadius)
    local blip = SEED.Classes.Blip(target, isRadius)

    blip:on('legendGroupKeyChanged', function(legendGroupKey, oldLegendGroupKey)
        if oldLegendGroupKey then
            local oldBlipsGroup = SEED.BlipsByLegendGroup[oldLegendGroupKey]
            if oldBlipsGroup then
                local oldBlipsGroupLen = #oldBlipsGroup
                for i = 1, oldBlipsGroupLen do
                    if oldBlipsGroup[i] == blip then
                        table.remove(oldBlipsGroup, i)

                        if oldBlipsGroupLen == 1 then
                            SEED.BlipsByLegendGroup[oldLegendGroupKey] = nil
                        end

                        break
                    end
                end
            end
        end

        if legendGroupKey then
            local blipsGroup = SEED.BlipsByLegendGroup[legendGroupKey]
            if not blipsGroup then
                SEED.BlipsByLegendGroup[legendGroupKey] = { blip }
            else
                blipsGroup[#blipsGroup + 1] = blip
            end
        end
    end)

    blip:once('destroyed', function()
        for i = 1, #SEED.Blips do
            if SEED.Blips[i] == blip then
                table.remove(SEED.Blips, i)
                break
            end
        end
    end)

    SEED.Blips[#SEED.Blips + 1] = blip
    SEED.Emit('blipAdded', blip)
    return blip
end

AddEventHandler("SEED.RegisterBlip", function(data)
    local blip = SEED.RegisterBlip(data.Coords, data.IsRadius)
    if data.Display ~= nil then
        blip:SetDisplay(data.Display)
    end

    if data.Sprite ~= nil then
        blip:SetSprite(data.Sprite)
    end

    if data.Colour ~= nil then
        blip:SetColour(data.Colour)
    end

    if data.Scale ~= nil then
        blip:SetScale(data.Scale)
    end

    if data.AsShortRange ~= nil then
        blip:SetAsShortRange(data.AsShortRange)
    end

    if data.Name ~= nil then
        blip:SetName(data.Name)
    end

    blip:Init()
end)

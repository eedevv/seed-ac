--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CAudio : SHAudio
local m = iAm("audio")

---@type table<number, CSound>
m.soundsById = {}

m.SoundIID = IID.NewFactory(1, 0xFFFFFFFF)

m.REFRESH_DELAY_MS = 80

local function isSpatializedSoundBeingPlayed()
    for _, sound in pairs(m.soundsById) do
        if sound.playing and sound.spatial then
            return true
        end
    end

    return false
end

m:On('uiReady', function()
    local lastCoords = CPlayer().Coords
    local lastCamRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)

    local nuiPayload = { action = "info" }

    while true do
        local refreshDelayMs = isSpatializedSoundBeingPlayed() and 0 or m.REFRESH_DELAY_MS -- needs to be low when spatialization is enabled on a sound

        local coords = CPlayer().Coords
        local update = false

        if #(lastCoords - coords) >= 0.1 then
            lastCoords = coords
            nuiPayload.coords = { x = coords.x, y = coords.y, z = coords.z }
            update = true
        end

        local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)

        if #(lastCamRot - camRot) >= 0.2 then
            lastCamRot = camRot
            nuiPayload.rotation = { x = camRot.x, z = camRot.z }
            update = true
        end

        if update then
            m.frame:SendMessage(nuiPayload)
            nuiPayload.coords = nil
            nuiPayload.rotation = nil
        end

        Wait(refreshDelayMs)
    end
end)

m:Thread(function()
    while true do
        Wait(500)

        local playerCoords = CPlayer().Coords
        local playerRoutingBucket = CPlayer().RoutingBucket

        for _, sound in pairs(m.soundsById) do
            if not sound.coords then
                goto continue
            end

            if sound:IsRelevantForPlayer(playerCoords, playerRoutingBucket) then
                if not sound.nuiPlaying then
                    sound:PlayNui()
                end
            else
                if sound.nuiPlaying then
                    sound:StopNui()
                end
            end

            ::continue::
        end
    end
end)

---@param id? string
---@param url string
---@param type number
---@param coords? vector3
---@param options? SoundOptions
---@param timeElapsed? number time in seconds to start the sound from
---@return CSound
function m.PlaySound(id, url, type, coords, options, timeElapsed)
    options = options or {}
    options.persistent = false

    ---@type CSound
    local sound = m.CSound(id, url, type, options)
    sound:once('destroyed', function()
        m.soundsById[sound.id] = nil
    end)

    IO.Debug("Playing sound", id, url, type, coords, options, timeElapsed)
    sound:Play(coords, CPlayer().ServerID, nil, timeElapsed)

    m.soundsById[sound.id] = sound

    return sound
end

---@param id? string
---@param url string
---@param type number
---@param options? SoundOptions
---@return CSound
function m.CreateSound(id, url, type, options)
    ---@type CSound
    local sound = m.CSound(id, url, type, options)
    sound:once('destroyed', function()
        m.soundsById[sound.id] = nil
    end)

    m.soundsById[sound.id] = sound

    return sound
end

function m.UpdateVolumePreference()
    for _, sound in pairs(m.soundsById) do
        sound:UpdateVolumePreference()
    end
end
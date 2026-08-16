--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CAudio : SHAudio
local m = iAm("audio")

m.frame = nil

local function createSoundFromSvSound(soundId, svSound)
    ---@type CSound | nil
    local sound = m.CreateSound(svSound.id, svSound.url, svSound.type, {
        volume = svSound.volume,
        distance = svSound.distance,
        loop = svSound.loop,
        rate = svSound.rate,
        persistent = svSound.persistent,
        spatial = svSound.spatial
    })

    if not sound then
        return nil
    end

    if svSound.maxDuration then
        sound:SetMaxDuration(svSound.maxDuration)
    end

    if svSound.paused then
        sound.paused = true
    end

    if svSound.playing then
        sound:Play(svSound.coords, svSound.initiatorId, svSound.routingBucket, SEED.GetSvTime() - svSound.startTimestamp)
    end

    return sound
end

m:OnNet("stateSound", function(soundsQueue)
    for soundId, soundQueue in pairs(soundsQueue) do
        if soundQueue.type == m.QueueNetActions.CREATE then
            local sound = createSoundFromSvSound(soundId, soundQueue.data)
            if sound then
                m.soundsById[soundId] = sound
            end

            goto continue
        end

        local sound = m.soundsById[soundId]
        if not sound then
            goto continue
        end

        if soundQueue.type == m.QueueNetActions.DELETE then
            sound:Destroy()
            goto continue
        end

        local queueData = soundQueue.data

        if queueData then
            if queueData.volume then
                sound:SetVolume(queueData.volume)
            end

            if queueData.distance then
                sound:SetDistance(queueData.distance)
            end

            if queueData.rate then
                sound:SetRate(queueData.rate)
            end

            if queueData.coords then
                sound:SetCoords(queueData.coords)
            end
        end

        if soundQueue.type == m.QueueNetActions.RESUME then
            sound:Resume()
        elseif soundQueue.type == m.QueueNetActions.PAUSE then
            sound:Pause()
        end

        :: continue ::
    end
end)

m:OnNet("initSounds", function(soundsList)
    while not m.frame do
        Wait(0)
    end

    for i = 1, #soundsList do
        local svSound = soundsList[i]
        local sound = createSoundFromSvSound(svSound.id, svSound)
        if sound then
            m.soundsById[svSound.id] = sound
        end
    end
end)

function m.WaitForFrame()
    if not m.frame then
        local started = GetGameTimer()

        while not m.frame do
            Wait(0)

            if (GetGameTimer() - started) > 5000 then
                return false
            end
        end
    end

    return true
end

SEED.On('nui:ready', function()
    m.frame = SEED.AddFrame('audio', ("%s/html/index.html"):format(m:GetCfxNuiPath()), true)

    m.frame:once('load', function()
        m.frame:SendMessage({
            action = "info",
            refreshDelayMs = m.REFRESH_DELAY_MS,
            coords = CPlayer().Coords,
            rotation = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
        })

        m:Emit('uiReady')
    end)

    m.frame:on('message', function(data, cb)
        local id = data.id
        local action = data.action

        local sound = m.soundsById[id]
        if not sound then
            cb({})
            return
        end

        if action == "finished" then
            if sound.loop then
                sound.startTimestamp = SEED.GetSvTime()
                sound:SetMaxDuration(data.time)
                cb({})
                return
            end

            sound.playing = false

            if not sound.persistent then
                sound:Destroy()
            end

            cb({})
        elseif action == "maxDuration" then
            sound:SetMaxDuration(data.time)

            if sound.initiatorId == CPlayer().ServerID then
                m:EmitServer("soundPlayerInfo", sound.id, sound.maxDuration)
            end

            cb({})
        elseif action == "resetTimeStamp" then
            sound.startTimestamp = SEED.GetSvTime()
            sound:SetMaxDuration(data.time)
            sound.playing = true
            cb({})
        elseif action == "onPlay" then
            cb({})
        elseif action == "onLoading" then
            cb({})
        end
    end)
end)
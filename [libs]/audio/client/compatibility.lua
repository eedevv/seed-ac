--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CAudio : SHAudio
local m = iAm("audio")

---@deprecated
---@param id string
---@param url string
---@param _type number
---@param volume number
---@param coords? vector3
---@param loop? boolean
---@param rate? number
---@param distance? number
---@param sourceIdentifier? string
---@param initiatorId? number
---@param routingBucket? number
---@param options? table
---@param timestamp? number time in seconds to start the sound from
---@param spatial? boolean wether or not the sound is spatialized
---@return CSound | nil
function m.CPlayUrlPos(id, url, _type, volume, coords, loop, rate, distance, sourceIdentifier, initiatorId, routingBucket, options, timestamp, spatial)
    return m.PlaySound(id, url, _type, coords, {
        volume = volume,
        loop = loop,
        rate = rate,
        distance = distance,
        sourceIdentifier = sourceIdentifier,
        routingBucket = routingBucket,
        spatial = spatial,
    }, timestamp)
end

---@deprecated
---@param id string
function m.Destroy(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Destroy()
end

---@deprecated
---@param id string
function m.Pause(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Pause()
end

---@deprecated
---@param id string
function m.Resume(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Resume()
end

---@deprecated
---@param id string
---@param volume number
function m.SetVolume(id, volume)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:SetVolume(volume)
end

---@deprecated
---@param id string
---@param distance number
function m.Distance(id, distance)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:SetDistance(distance)
end

---@deprecated
---@param id string
---@return CSound | nil
function m.GetSoundById(id)
    return m.soundsById[id]
end
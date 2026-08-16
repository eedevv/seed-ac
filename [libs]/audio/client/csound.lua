--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CAudio : SHAudio
local m = iAm('audio')
---@type CFGAudio
local CFG = m:CFG()

--[[ CSound Class ]]--
---@class CSound : EventBase
---@field id string
---@field url string
---@field type number
---@field volume number
---@field distance number
---@field loop boolean
---@field rate number
---@field routingBucket number | nil
---@field coords vector3 | nil
---@field persistent boolean
---@field spatial boolean
---@field syncType number
---@field attachedTo number | nil
---@field netZone NetEvent | nil
---@field neverPlayed boolean
---@field initiatorId number | nil
---@field startTimestamp number | nil
---@field maxDuration number | nil --In seconds
---@field playing boolean
---@field paused boolean
---@field nuiPlaying boolean
local CSound = {}
local __instance = {
    __index = CSound,
    __type = "CSound"
} -- Metatable for instances

---@param id? string
---@param url string
---@param type number
---@param options? SoundOptions
---@return CSound
function CSound.New(id, url, type, options)
    local self = setmetatable(EventBase(), __instance)

    options = options or {}
    options.volume = options.volume and math.min(1.0, math.max(0.0, options.volume)) or 1.0

    self.id = id or m.SoundIID:NextId()
    self.url = url
    self.type = type
    self.volume = options.volume
    self.distance = options.distance or 10.0
    self.loop = options.loop == true
    self.rate = options.rate or 1.0
    self.persistent = options.persistent == true
    self.spatial = options.spatial == true
    self.syncType = m.SyncTypes.EVENT

    self.attachedTo = nil
    self.netZone = nil

    self.routingBucket = nil
    self.coords = nil

    self.initiatorId = nil
    self.neverPlayed = true
    self.startTimestamp = nil
    self.playing = false
    self.paused = false
    self.maxDuration = nil

    return self
end

---@param volume number @Volume in range 0.0 - 1.0
function CSound:SetVolume(volume)
    if self.destroyed then
        return
    end

    volume = math.min(1.0, math.max(0.0, volume))
    if volume == self.volume then
        return
    end

    local oldVolume = self.volume
    self.volume = volume

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "volume",
            id = self.id,
            volume = SEED.NormalizeVolumeBySoundType(self.type, volume)
        })
    end

    self:emit('volumeUpdated', volume, oldVolume)
end

function CSound:UpdateVolumePreference()
    if self.destroyed then
        return
    end

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "volume",
            id = self.id,
            volume = SEED.NormalizeVolumeBySoundType(self.type, self.volume)
        })
    end
end

---@param distance number
function CSound:SetDistance(distance)
    if self.destroyed then
        return
    end

    if distance == self.distance then
        return
    end

    local oldDistance = self.distance
    self.distance = distance

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "distance",
            id = self.id,
            distance = distance
        })
    end

    self:emit('distanceUpdated', distance, oldDistance)
end

---@param rate number
function CSound:SetRate(rate)
    if self.destroyed then
        return
    end

    if rate == self.rate then
        return
    end

    local oldRate = self.rate
    self.rate = rate
    self:emit('rateUpdated', rate, oldRate)
end

---@param coords vector3 | nil
function CSound:SetCoords(coords)
    if self.destroyed then
        return
    end

    if self.coords then
        if coords and #(coords - self.coords) <= 0.01 then
            return
        end
    else
        if not coords then
            return
        end
    end

    local oldCoords = self.coords
    self.coords = coords

    if not self:IsDynamic() and not self.nuiPlaying then
        self:PlayNui()
    end

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "coords",
            id = self.id,
            coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil
        })
    end

    self:emit('coordsUpdated', coords, oldCoords)
end

---@param maxDuration number
function CSound:SetMaxDuration(maxDuration)
    if self.destroyed then
        return
    end

    if maxDuration == self.maxDuration then
        return
    end

    local oldMaxDuration = self.maxDuration
    self.maxDuration = maxDuration
    self:emit('maxDurationUpdated', maxDuration, oldMaxDuration)
end

---@return number
function CSound:GetSyncType()
    return self.syncType
end

---@return number | nil
function CSound:GetInitiatorId()
    return self.initiatorId
end

---@return boolean
function CSound:IsPlaying()
    return self.playing
end

---@return boolean
function CSound:IsDynamic()
    return self.coords ~= nil
end

---@return number | nil
function CSound:GetAttachedTo()
    return self.attachedTo
end

---@param to number
function CSound:AttachTo(to)
    if self.destroyed then
        return
    end

    if self.attachedTo ~= nil then
        error('Sound is already attached to an entity, you cannot attach it to another entity.')
        return
    end

    if self.netZone ~= nil then
        error('Sound has a net zone, you cannot attach it to an entity.')
        return
    end

    if not self.neverPlayed then
        error('Sound has already been played, you cannot attach it to an entity.')
        return
    end

    self.attachedTo = to
    self.syncType = m.SyncTypes.STATEBAG
    self:emit('attachedToUpdated', to)
end

---@return NetEvent | nil
function CSound:GetNetZone()
    return self.netZone
end

---@param netZone NetEvent
function CSound:SetNetZone(netZone)
    if self.destroyed then
        return
    end

    if self.netZone ~= nil then
        error('Sound already has a net zone, you cannot set another net zone.')
        return
    end

    if self.attachedTo ~= nil then
        error('Sound is attached to an entity, you cannot set a net zone.')
        return
    end

    if not self.neverPlayed then
        error('Sound has already been played, you cannot set a net zone.')
        return
    end

    self.netZone = netZone
    self.syncType = m.SyncTypes.ZONE
    self:emit('netZoneUpdated', netZone)
end

---@param coords vector3 | nil
---@param initiatorId? number
---@param routingBucket? number
---@param timeElapsed? number
---@return boolean
function CSound:Play(coords, initiatorId, routingBucket, timeElapsed)
    if self.destroyed then
        return false
    end

    self.neverPlayed = false

    self.coords = coords
    self.initiatorId = initiatorId
    self.routingBucket = routingBucket

    self.playing = true
    self.paused = false
    self.startTimestamp = timeElapsed and SEED.GetSvTime() - timeElapsed or SEED.GetSvTime()

    if self:IsRelevantForPlayer(CPlayer().Coords, CPlayer().RoutingBucket) then
        self:PlayNui()
    end

    self:emit('played')
    return true
end

---@return boolean
function CSound:Pause()
    if self.destroyed or not self:IsPlaying() then
        return false
    end

    self.playing = false
    self.paused = true

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "pause",
            id = self.id
        })
    end

    self:emit('paused')
    return true
end

---@param timeElapsed? number
---@return boolean
function CSound:Resume(timeElapsed)
    if self.destroyed or self:IsPlaying() then
        return false
    end

    self.playing = true
    self.paused = false
    self.startTimestamp = timeElapsed and SEED.GetSvTime() - timeElapsed or SEED.GetSvTime()

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "resume",
            id = self.id
        })
    end

    self:emit('resumed')
    return true
end

---@return number
function CSound:GetTimeElapsed()
    return self.startTimestamp and SEED.GetSvTime() - self.startTimestamp or 0
end

local function prepareVolumeFade(volume, addVolume)
    local called = 0

    while true do
        volume = volume - addVolume

        if volume < 0 then
            volume = 0
            break
        end

        if volume == 0 then
            break
        end

        called += 1
    end

    return called
end

function CSound:FadeIn(time, volume_)
    if self.destroyed then
        return
    end

    self:SetVolume(0)

    local addVolume = (volume_ / time) * 100
    local volume = volume_

    local called = prepareVolumeFade(volume, addVolume)

    while true do
        Wait(time / called)
        volume = volume + addVolume

        if volume > volume_ then
            volume = volume_
            self:SetVolume(volume)
            break
        end

        self:SetVolume(volume)
    end
end

function CSound:FadeOut(time)
    if self.destroyed then
        return
    end

    local volume = self.volume
    local addVolume = (volume / time) * 100

    local called = prepareVolumeFade(volume, addVolume)

    while true do
        Wait(time / called)
        volume = volume - addVolume

        if volume < 0 then
            volume = 0
            self:SetVolume(volume)
            break
        end

        self:SetVolume(volume)
    end
end

function CSound:IsRelevantForPlayer(playerCoords, playerRoutingBucket)
    if self.destroyed or not self:IsPlaying() then
        return false
    end

    if not self.coords then
        return true
    end

    if #(self.coords - playerCoords) > (self.distance + CFG.SoundMinDistance) then
        return false
    end

    if self.routingBucket ~= nil and playerRoutingBucket ~= self.routingBucket then
        return false
    end

    return true
end

function CSound:PlayNui()
    if self.destroyed or self.nuiPlaying then
        return
    end

    self.nuiPlaying = true

    m.frame:SendMessage({
        action = "play",
        id = self.id,
        url = self.url,
        coords = self.coords and { x = self.coords.x, y = self.coords.y, z = self.coords.z } or nil,
        volume = SEED.NormalizeVolumeBySoundType(self.type, self.volume),
        loop = self.loop,
        rate = self.rate,
        distance = self.distance,
        timeElapsed = self:GetTimeElapsed(),
        spatial = self.spatial,
        refDistance = self.spatial and self.distance / 3 or nil
    })
end

function CSound:StopNui()
    if self.destroyed or not self.nuiPlaying then
        return
    end

    self.nuiPlaying = false

    m.frame:SendMessage({
        action = "delete",
        id = self.id
    })
end

function CSound:Destroy()
    if self.destroyed then
        return
    end

    self.destroyed = true

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "delete",
            id = self.id
        })
    end

    self:emit('destroyed')

    SEED.SetTimeout(10000, function()
        table.wipe(self)
    end)
end

setmetatable(CSound, {
    __index = EventBase,
    __call = function(self, ...)
        return CSound.New(...)
    end
})

m.CSound = CSound
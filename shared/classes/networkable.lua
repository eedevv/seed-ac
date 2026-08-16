--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Networkable Class ]]--
--- @class Networkable : EventBase
local Networkable = {}
local __instance = {
    __index = Networkable,
    __type = "Networkable"
} -- Metatable for instances

local subscribersToRemove = {}

--- Return a new instance of Networkable.
---
--- @return Networkable
function Networkable.New()
    ---@class Networkable : EventBase
    local self = setmetatable(EventBase(), __instance)

    self.subscribers = {}

    self.subscriberAddNet = nil
    self.subscriberRemoveNet = nil

    return self
end

function Networkable:netInfo(add, remove)
    self.subscriberAddNet = add
    self.subscriberRemoveNet = remove
    return self
end

function Networkable:findSubscriber(playerId)
    local subs = self.subscribers

    for i = 1, #subs do
        if subs[i].playerId == playerId then
            return i
        end
    end

    return -1
end

function Networkable:hasSubscriber(playerId)
    local subs = self.subscribers

    for i = 1, #subs do
        if subs[i].playerId == playerId then
            return true
        end
    end

    return false
end

function Networkable:getSubscriber(playerId)
    local subs = self.subscribers

    for i = 1, #subs do
        if subs[i].playerId == playerId then
            return subs[i]
        end
    end

    return nil
end

function Networkable:addSubscriber(playerId, shouldNet, filter)
    local subs = self.subscribers
    local subIdx = self:findSubscriber(playerId)

    if subIdx ~= -1 then
        return false
    end

    subs[#subs + 1] = {
        playerId = playerId,
        filter = filter
    }

    local subToRemove = subscribersToRemove[playerId]
    if subToRemove then
        subToRemove[#subToRemove + 1] = self
    else
        subscribersToRemove[playerId] = { self }
    end

    if shouldNet and self.subscriberAddNet then
        if type(shouldNet) == 'function' then
            self.subscriberAddNet(playerId, shouldNet)
        else
            self.subscriberAddNet(playerId, nil)
        end
    end

    return true
end

local function removeSubscriberGeneric(playerId, networkable)
    local subNets = subscribersToRemove[playerId]
    if not subNets then
        return
    end

    local subNetsLen = #subNets
    for i = 1, subNetsLen do
        if subNets[i] == networkable then
            table.remove(subNets, i)

            if subNetsLen == 1 then
                subscribersToRemove[playerId] = nil
            end

            break
        end
    end
end

function Networkable:removeSubscribers(shouldNet)
    local subs = self.subscribers

    if shouldNet and self.subscriberRemoveNet then
        if type(shouldNet) == 'function' then
            for i = 1, #subs do
                local sub = subs[i]
                removeSubscriberGeneric(sub.playerId, self)
                self.subscriberRemoveNet(sub.playerId, shouldNet)
            end
        else
            for i = 1, #subs do
                local sub = subs[i]
                removeSubscriberGeneric(sub.playerId, self)
                self.subscriberRemoveNet(sub.playerId, nil)
            end
        end
    end

    table.wipe(subs)
end

function Networkable:removeSubscriber(playerId, shouldNet, _cleanup)
    local subs = self.subscribers
    local subIdx = self:findSubscriber(playerId)

    if subIdx == -1 then
        return false
    end

    if not _cleanup then
        removeSubscriberGeneric(playerId, self)
    end

    table.remove(subs, subIdx)

    if shouldNet and self.subscriberRemoveNet then
        if type(shouldNet) == 'function' then
            self.subscriberRemoveNet(playerId, shouldNet)
        else
            self.subscriberRemoveNet(playerId, nil)
        end
    end

    return true
end

function Networkable:getSubscribersServerIds()
    local subs = self.subscribers
    local serverIds = {}

    for i = 1, #subs do
        serverIds[i] = subs[i].playerId
    end

    return serverIds
end

function Networkable:toAllSubscribers(fn)
    local subs = self.subscribers

    for i = 1, #subs do
        local sub = subs[i]
        fn(sub.playerId, sub.filter)
    end

    return self
end

setmetatable(Networkable, {
    __index = EventBase,
    __call = function(self, ...)
        return Networkable.New(...)
    end
})

SEED.Classes.Networkable = Networkable

---@class ClassesTableShared
---@field Networkable Networkable

AddEventHandler('playerDropped', function(r)
    local src = source
    local subNets = subscribersToRemove[src]
    if not subNets then
        return
    end

    for i = 1, #subNets do
        local net = subNets[i]
        -- Some classes have a :Destroy method that wipe the entire instance
        -- TODO: Add a proper way to listen to instance destruction
        if net.subscribers then
            net:removeSubscriber(src, false, true)
        end
    end

    subscribersToRemove[src] = nil
end)
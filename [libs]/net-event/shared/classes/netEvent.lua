--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---
--- Created by MRV.
--- DateTime: 15/09/2024 16:00
---
---@class SHNetEvent : Module
local m = iAm('net-event')
---@type CFGNetEvent
local CFG = m:CFG()

--- @class NetEvent : Networkable
local NetEvent = { List = {} }
local __instance = {
    __index = NetEvent,
    __type = 'NetEvent'
}

-- TODO: Remove state system and only keep event
-- TODO: Link events to net event class and not to module

--- Returns a new instance of NetEvent.
---@param id string
---@param coords vector3
---@param defaultState number
---@param defaultData table
---@param customSyncDistance number
---@param linkedToInterior boolean
---@return NetEvent
function NetEvent.New(id, coords, defaultState, defaultData, customSyncDistance, linkedToInterior)
    ---@class NetEvent : Networkable
    local self = IS_SERVER and setmetatable(SEED.Classes.Networkable(), __instance) or setmetatable(EventBase(), __instance)

    assert(type(coords) == 'vector3', 'NetEvent expects coords to be a vector3.')

    self.id = id
    self.coords = coords
    self.state = defaultState
    self.data = defaultData or {}
    self.syncDistance = customSyncDistance or CFG.DefaultNetEventSyncDistance
    self.linkedToInterior = linkedToInterior

    NetEvent.List[self.id] = self

    return self
end

---@return string
function NetEvent:GetId()
    return self.id
end

if IS_SERVER then
    ---@param eventName string
    ---@return boolean
    function NetEvent:SendEvent(eventName, ...)
        local playerIds = self:getSubscribersServerIds()
        if #playerIds == 0 then
            return false
        end

        m:EmitClients(eventName, playerIds, ...)
        return true
    end

    ---@param state number
    ---@deprecated Do not use, it will be removed soon
    function NetEvent:SetState(state, data)
        self.state = state

        if data then
            self.data = data
        end

        self:SendEvent('netEventStateUpdated', self.id, self.state, self.data)
    end

    ---@return NetEvent
    function NetEvent:Replicate()
        self.replicated = true
        m:EmitClient('replicateNetEvent', -1, self.id, self.coords, self.syncDistance, self.linkedToInterior)
        return self
    end

    function NetEvent:Destroy()
        if not self.replicated then
            return
        end

        local subscriberIds = self:getSubscribersServerIds()
        for i = 1, #subscriberIds do
            self:removeSubscriber(subscriberIds[i], false)
        end

        NetEvent.List[self.id] = nil

        self:emit('destroyed')
        m:EmitClient('destroyNetEvent', -1, self.id)
    end

    setmetatable(NetEvent, {
        __index = SEED.Classes.Networkable,
        __call = function(self, ...)
            return NetEvent.New(...)
        end
    })
else
    setmetatable(NetEvent, {
        __index = EventBase,
        __call = function(self, ...)
            return NetEvent.New(...)
        end
    })
end

m.NetEvent = NetEvent
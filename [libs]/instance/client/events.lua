--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInstance : Module
local m = iAm("instance")

m:OnNet('created', function(_instance, alreadyExists)
    m.createdInstances[_instance.id] = _instance
    m:Emit('created', _instance, alreadyExists)
end)

m:OnNet('entered', function(_instance)
    m.instance = _instance
    m:Emit('entered', _instance)
end)

m:OnNet('exited', function(instanceId)
    if not m.instance or m.instance.id ~= instanceId then return end

    local oldInstance <const> = m.instance
    m.instance = nil
    m:Emit('exited', oldInstance)
end)

m:OnNet('closed', function(instanceId)
    local _instance <const> = m.createdInstances[instanceId]
    m.createdInstances[instanceId] = nil
    m:Emit('closed', _instance)
    m.instance = nil
end)

m:OnNet('playerEntered', function(instanceId, playerId, playerName)
    if not m.instance or m.instance.id ~= instanceId then return end
    m:Emit('playerEntered', m.instance, playerId, playerName)
end)

m:OnNet('playerExited', function(instanceId, playerId, playerName)
    if not m.instance or m.instance.id ~= instanceId then return end
    m:Emit('playerExited', m.instance, playerId, playerName)
end)

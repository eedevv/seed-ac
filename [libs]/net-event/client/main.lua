--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---
--- Created by MRV.
--- DateTime: 15/09/2024 16:05
---
---@class CNetEvent : SHNetEvent
local m = iAm('net-event')

local NET_EVENT_CHECK_INTERVALS <const> = 1000
local subscribedNetEvents = {}
local debugMode = false

local function shouldBeSubcribedToNetEvent(playerCoords, playerInterior, netEvent)
    local distance = #(playerCoords - netEvent.coords)
    return distance <= netEvent.syncDistance and (not netEvent.linkedToInterior or GetInteriorAtCoords(netEvent.coords.x, netEvent.coords.y, netEvent.coords.z) == playerInterior)
end

local function checkForNetEvents()
    while true do
        local player = CPlayer()
        local playerCoords = player.Coords
        local playerInterior = GetInteriorFromEntity(player.Ped)

        for id, netEvent in pairs(m.NetEvent.List) do
            if not subscribedNetEvents[id] then
                if shouldBeSubcribedToNetEvent(playerCoords, playerInterior, netEvent) then
                    subscribedNetEvents[id] = true
                    m:EmitServer('subscribeToNetEvent', id)
                end
            else
                if not shouldBeSubcribedToNetEvent(playerCoords, playerInterior, netEvent) then
                    subscribedNetEvents[id] = nil
                    m:EmitServer('unsubscribeFromNetEvent', id)
                end
            end
        end

        Wait(NET_EVENT_CHECK_INTERVALS)
    end
end

local function startDebug()
    local color <const> = { 255, 255, 255, 255 }
    local xOffset <const> = 0.01
    local yOffset <const> = 0.05
    local fontSize <const> = 0.3
    local yOffsetPerText <const> = 0.02

    while debugMode do
        Wait(0)

        GAME.DrawText('net-event Debug', vec2(xOffset, yOffset), fontSize, 0, color, false)
        GAME.DrawText(('Subscribed to ~y~%d~s~ net event(s)'):format(Utils.Table.Length(subscribedNetEvents)), vec2(xOffset, yOffset + yOffsetPerText), fontSize, 0, color, false)

        local previousNetEventDataCount = 0
        local previousNetEventIndex = 1

        for netEventId in pairs(subscribedNetEvents) do
            local netEventData = m.NetEvent.List[netEventId]
            if not netEventData then
                goto skip
            end

            local netEventIdY = yOffset + yOffsetPerText + (yOffsetPerText * previousNetEventIndex)
            GAME.DrawText(('[~y~%s~s~] :'):format(netEventData.id), vec2(xOffset, netEventIdY + (yOffsetPerText * previousNetEventDataCount)), fontSize, 0, color, false)

            local dataIndex = 1
            for key, data in pairs(netEventData.data) do
                local valueStr = type(data) == 'table' and ('%d (table length)'):format(Utils.Table.Length(data)) or data
                local textY = netEventIdY + (yOffsetPerText * dataIndex)

                GAME.DrawText(('%s : ~y~%s~s~'):format(key, valueStr), vec2(xOffset + 0.005, textY), fontSize, 0, color, false)
                dataIndex += 1
                previousNetEventDataCount += 1
            end

            previousNetEventIndex += 1

            ::skip::
        end
    end
end

local function createNetEventReplicated(id, coords, syncDistance, linkedToInterior)
    if m.NetEvent.List[id] then
        return
    end

    local netEvent = m.NetEvent.New(id, coords, 0, {}, syncDistance, linkedToInterior)
    netEvent.replicated = true

    m:Emit('netEventReplicatedCreated', netEvent)
end

---@param netEventId string
---@return boolean
function m.IsSubscribedTo(netEventId)
    return subscribedNetEvents[netEventId] ~= nil
end

m:OnNet('playerSubscribed', function(netEventId, state, data)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    netEvent.state = state
    netEvent.data = data
    netEvent:emit('subscribed', state, data)

    IO.Debug(('Subscribed to net event (ID: ^3%s^0), data : %s'):format(netEventId, Utils.StringSerializer(data)))
end)

m:OnNet('playerUnsubscribed', function(netEventId)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    netEvent:emit('unsubscribed')
    IO.Debug(('Unsubscribed from net event (ID: ^3%s^0)'):format(netEventId))
end)

m:OnNet('netEventStateUpdated', function(netEventId, state, data)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    netEvent.state = state
    netEvent.data = data
    netEvent:emit('stateUpdated', state, data)
end)

m:OnNet('replicateNetEvent', function(id, coords, syncDistance, linkedToInterior)
    createNetEventReplicated(id, coords, syncDistance, linkedToInterior)
end)

m:OnNet('initNetEventReplicated', function(netEvents)
    for i = 1, #netEvents do
        local netEvent = netEvents[i]
        createNetEventReplicated(netEvent.id, netEvent.coords, netEvent.syncDistance, netEvent.linkedToInterior)
    end
end)

m:OnNet('destroyNetEvent', function(netEventId)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    subscribedNetEvents[netEventId] = nil

    netEvent:emit('destroyed')
    m:Emit('netEventReplicatedDestroyed', netEvent)
    m.NetEvent.List[netEventId] = nil
end)

m:OnStart(function()
    m:Thread(checkForNetEvents)

    if DEV then
        RegisterCommand('netevent_debug', function()
            debugMode = not debugMode

            if debugMode then
                m:Thread(startDebug)
            end
        end)

        RegisterCommand('netevent_unsubscribe', function(source, args)
            local id = args[1]
            subscribedNetEvents[id] = nil
            m:EmitServer('unsubscribeFromNetEvent', id)
        end)
    end
end)
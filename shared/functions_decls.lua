--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@param eventName string
---@param eventRoutine function
function SEED.OnNet(eventName, eventRoutine) end

if IS_SERVER then
    ---@param eventName string
    ---@param playerId number
    function SEED.EmitClient(eventName, playerId, ...) end

    ---@param eventName string
    ---@param playersId table
    function SEED.EmitClients(eventName, playersId, ...) end

    ---@param eventName string
    ---@param playersIdMap table<number, any>
    ---@param exceptId number|nil player id to skip, or nil to emit to every key
    function SEED.EmitClientsMap(eventName, playersIdMap, exceptId, ...) end

    ---@param eventName string
    ---@param playerId number
    ---@param bps number
    function SEED.EmitLatentClient(eventName, playerId, bps, ...) end

    ---@param eventName string
    ---@param playersId table
    ---@param bps number
    function SEED.EmitLatentClients(eventName, playersId, bps, ...) end

    ---@param eventName string
    ---@param eventRoutine fun(playerServerId: number, cb: function, ...)
    function SEED.OnNetCb(eventName, eventRoutine) end

    ---@param eventName string
    ---@param eventRoutine fun(playerServerId: number, cb: function, ...)
    ---@deprecated Do not use, it will be removed soon
    function SEED.RegisterServerCallback(eventName, eventRoutine) end
else
    ---@param eventName string
    function SEED.EmitServer(eventName, ...) end

    ---@param eventName string
    ---@param bps number
    function SEED.EmitLatentServer(eventName, bps, ...) end

    ---@param eventName string
    ---@param cb function
    function SEED.EmitServerCb(eventName, cb, ...) end

    ---@param eventName string
    ---@param cb function
    ---@deprecated Do not use, it will be removed soon
    function SEED.TriggerServerCallback(eventName, cb, ...) end

    ---@param eventName string
    ---@param cb function
    ---@param bps number
    function SEED.EmitLatentServerCb(eventName, cb, bps, ...) end
end
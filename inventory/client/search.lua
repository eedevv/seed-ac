--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')
---@type SHInventory
local CFG = m:CFG()

---@param playerServerId number
---@param searchingAs number
function m.SearchCharacterInventory(playerServerId, searchingAs)
    m:EmitServer('searchCharacterInventory', playerServerId, searchingAs)
end

if IS_RDR3 then
    -- SHIFT + LEFT ARROW
    GAME.RegisterControlHandler(0, `INPUT_DOCUMENT_PAGE_NEXT`, false, function()
        local _Player = CPlayer()
        if _Player.Dead or _Player.InVehicle then return end

        local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
        if not isShiftPressed then return end

        local closestPlayer, closestDistance = GAME.GetClosestPlayer()
        if closestDistance == -1 or closestDistance > 2.0 then
            GAME.Notification(('%sAucun joueur%s à proximité.'):format(RAGE_Color('Red'), RAGE_DefaultColor()))
            return
        end

        local playerServerId = GetPlayerServerId(closestPlayer)

        if not Player(playerServerId).state.hasHandsUp then
            GAME.Notification('Vous pouvez fouiller une personne que si elle lève les mains.')
            return
        end
        
        m.SearchCharacterInventory(playerServerId, m.SEARCHING_PLAYER_AS.CIVILIAN)
    end)
end

m:OnNet('openCharacterInventory', function(targetServerId, inventoryId, searchingAs)
    local searchAnim = CFG.SearchAnim
    local isPlayingSearchAnim = false
    
    if searchAnim and searchingAs ~= m.SEARCHING_PLAYER_AS.ADMIN then
        local freeAnimDict = GAME.RequestAnimDict(searchAnim.dict)
        local playerPed = CPlayer().Ped
        local targetPlayerPed = GetPlayerPed(GetPlayerFromServerId(targetServerId))
        
        GAME.StartPedSequenceTask(playerPed, function(sequenceId)
            TaskTurnPedToFaceEntity(sequenceId, targetPlayerPed, 1500)
            TaskPlayAnim(sequenceId, searchAnim.dict, searchAnim.anim, 8.0, -8.0, -1, rageE.AF.SECONDARY | rageE.AF.UPPERBODY | rageE.AF.LOOPING)
            isPlayingSearchAnim = true
        end)
        
        freeAnimDict()
        
        Wait(1500)
    end
    
    m.OpenInventory({
        target = {
            id = inventoryId,
            name = 'Inventaire de la cible'
        },
        hooks = {
            ['removeTargetItem'] = function(data, cb)
                m:EmitServer('getTargetItem', targetServerId, data.name, data.amount, data.uniqueId)
                cb()
            end,
            ['addTargetItem'] = function(data, cb)
                m:EmitServer('giveItem', targetServerId, data.itemUid, data.amount)
                cb()
            end,
            ['closed'] = function()
                if isPlayingSearchAnim then
                    StopAnimTask(CPlayer().Ped, searchAnim.dict, searchAnim.anim, 2.0)
                end
                
                m:EmitServer('stopCharacterInventorySearch')
            end
        }
    })
end)
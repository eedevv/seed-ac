--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')

local HOTBAR_DELAY_MS = 500
local hotbarLastKeyPress = 0

m.hotbarKeysInfos = {
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } }
}

function m.GetHotbarUIMessage()
    local hotbar = {}

    for keyIdx = 1, #m.hotbarKeysInfos do
        local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]

        if hotbarKeyInfos and hotbarKeyInfos.itemUid then
            hotbar[tostring(keyIdx)] = {
                label = hotbarKeyInfos.htmlInfo.label,
                icon = hotbarKeyInfos.htmlInfo.icon
            }
        end
    end

    return hotbar
end

local function hotbarKeyPressed(keyIdx)
    if hotbarLastKeyPress + HOTBAR_DELAY_MS > GetGameTimer() then
        return
    end

    local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]
    if not hotbarKeyInfos or not hotbarKeyInfos.itemUid then
        return
    end

    local name, uniqueId = m.UnpackItemUid(hotbarKeyInfos.itemUid)
    local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
    if invItemIdx == -1 or invItem.amount == 0 then
        return
    end

    hotbarLastKeyPress = GetGameTimer()
    m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, hotbarKeyInfos.itemUid, 'use')
end

if IS_GTA5 then
    local hotbarInputs = {
        { idx = 1, name = 'hotbar_1', label = 'Utilisation rapide #1', mapper = 'KEYBOARD', key = '1' },
        { idx = 2, name = 'hotbar_2', label = 'Utilisation rapide #2', mapper = 'KEYBOARD', key = '2' },
        { idx = 3, name = 'hotbar_3', label = 'Utilisation rapide #3', mapper = 'KEYBOARD', key = '3' },
        { idx = 4, name = 'hotbar_4', label = 'Utilisation rapide #4', mapper = 'KEYBOARD', key = '4' },
        { idx = 5, name = 'hotbar_5', label = 'Utilisation rapide #5', mapper = 'KEYBOARD', key = '5' }
    }

    for i = 1, #hotbarInputs do
        local hotbarInput = hotbarInputs[i]
        local inKey = ('+%s'):format(hotbarInput.name)
        local outKey = ('-%s'):format(hotbarInput.name)

        GAME.RegisterControl(hotbarInput.name, hotbarInput.label, { hotbarInput.mapper, hotbarInput.key }, nil,  function()
            if SEED.IsAnyFrameFocused() then return end
            if CPlayer().Dead then return end
            hotbarKeyPressed(hotbarInput.idx)
        end)

        TriggerEvent('chat:removeSuggestion', ('/%s'):format(inKey))
        TriggerEvent('chat:removeSuggestion', ('/%s'):format(outKey))
    end

    m:Thread(function()
        while true do
            DisableControlAction(0, 37 --[[INPUT_SELECT_WEAPON]], false)
            DisableControlAction(0, 99 --[[INPUT_VEH_SELECT_NEXT_WEAPON]], false)
            DisableControlAction(0, 100 --[[INPUT_VEH_SELECT_PREV_WEAPON]], false)

            for controlIdx = 157, 165 do
                DisableControlAction(0, controlIdx --[[INPUT_SELECT_WEAPON_*]], false)
            end

            Wait(0)
        end
    end)
elseif IS_RDR3 then
    local hotbarInputs = {
        { idx = 1, name = 'hotbar_1', label = 'Utilisation rapide #1', control = `INPUT_SELECT_QUICKSELECT_SIDEARMS_LEFT` },
        { idx = 2, name = 'hotbar_2', label = 'Utilisation rapide #2', control = `INPUT_SELECT_QUICKSELECT_DUALWIELD` },
        { idx = 3, name = 'hotbar_3', label = 'Utilisation rapide #3', control = `INPUT_SELECT_QUICKSELECT_SIDEARMS_RIGHT` },
        { idx = 4, name = 'hotbar_4', label = 'Utilisation rapide #4', control = `INPUT_SELECT_QUICKSELECT_UNARMED` },
        { idx = 5, name = 'hotbar_5', label = 'Utilisation rapide #5', control = `INPUT_SELECT_QUICKSELECT_MELEE_NO_UNARMED` }
    }

    m:Thread(function()
        while true do
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SIDEARMS_LEFT`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_DUALWIELD`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SIDEARMS_RIGHT`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_UNARMED`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_MELEE_NO_UNARMED`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SECONDARY_LONGARM`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_THROWN`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_PRIMARY_LONGARM`, false)

            for i = 1, #hotbarInputs do
                local hotbarInput = hotbarInputs[i]

                if IsDisabledControlJustPressed(0, hotbarInput.control) and not SEED.IsAnyFrameFocused() then
                    hotbarKeyPressed(hotbarInput.idx)
                end
            end

            Wait(0)
        end
    end)
end
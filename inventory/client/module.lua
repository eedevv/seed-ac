--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')

---@type CUI
local ui = Modules.Get('ui')

---@type CMiniped
local miniped = Modules.Get('miniped')

---@type CAdmin
local admin = Modules.Get('admin')

---@type CNinjaCore
local ninjaCore = Modules.Get('ninja-core')

function m.CallHook(hookName, data, cb)
    if m.currentInventoryData and m.currentInventoryData.hooks and m.currentInventoryData.hooks[hookName] then
        m.currentInventoryData.hooks[hookName](data, cb)
    end
end

function m.InvItemToUiItem(invItem)
    local uiInvItemActions = {}

    if invItem.actions then
        for i = 1, #invItem.actions do
            local action = invItem.actions[i]
            uiInvItemActions[i] = {
                id = action.id,
                name = action.name,
                priority = action.priority,
                icon = action.icon,
                needInput = action.needInput
            }
        end
    end

    local uiInvItem = {
        name = invItem.name,
        category = invItem.category,
        label = invItem.label,
        icon = invItem.icon,
        actions = uiInvItemActions,
        amount = invItem.amount,
        canRemove = invItem.canRemove,
        weight = invItem.weight,
        uniqueId = invItem.uniqueId,
        extra = invItem.extra,
        cannotPickAmount = invItem.cannotPickAmount,
        metaUi = invItem.metaUi
    }

    if invItem.category == 'liquidity' then
        local currency = SEED.GetCurrency(invItem.name)

        if currency then
            uiInvItem.currencyLocaleDivisor = currency.localeDivisor
            uiInvItem.currencySymbol = currency.symbol
        end
    end

    return uiInvItem
end

function m.InvItemsToUiItems(invItems)
    local uiItems = {}

    for i = 1, #invItems do
        uiItems[i] = m.InvItemToUiItem(invItems[i])
    end

    return uiItems
end

local pedScreenActive = false
local pedScreenMiniped = nil

local deletePedScreen = nil
local createPedScreen = nil

if IS_GTA5 then
    deletePedScreen = function()
        if not pedScreenActive then
            return
        end

        pedScreenActive = false

        if pedScreenMiniped then
            GAME.DeleteEntity(pedScreenMiniped)
            pedScreenMiniped = nil
        end
    end

    createPedScreen = function()
        if admin and admin.noclipActive then
            return
        end

        if pedScreenActive then
            return
        end

        pedScreenActive = true

        local xOffset = 0.0
        if MATCH_PROJECT('rp:ninja') then
            xOffset = (ninjaCore and ninjaCore.IsCombatModeActive() and -0.82) or -0.57
        end

        local zOffset = 0.05

        pedScreenMiniped = miniped.Create(zOffset, xOffset)
    end

    function m.RefreshPedScreen()
        if not pedScreenActive then
            return
        end

        miniped.Refresh(pedScreenMiniped)
    end
end

function m.ToggleInventoryUi(visible, inventoryData)
    if visible then
        if not m.IsUiVisible() and IsPauseMenuActive() then
            return
        end

        if CPlayer().Dead or not m.isOpenable then
            return
        end

        if inventoryData then
            m.currentInventoryData = inventoryData

            local uiPayload = { infos = { target = nil } }

            local personalInventory = inventoryData.personal

            if personalInventory then
                m.modifiedPersonalInventoryId = personalInventory.id

                uiPayload.infos.personal = {
                    id = personalInventory.id,
                    name = personalInventory.name,
                    maxWeight = personalInventory.maxWeight + 0.0,
                    items = m.InvItemsToUiItems(personalInventory.items)
                }
            end

            local targetInventory = inventoryData.target

            uiPayload.infos.target = {
                id = targetInventory.id,
                name = targetInventory.name,
                maxWeight = targetInventory.maxWeight + 0.0,
                items = m.InvItemsToUiItems(targetInventory.items)
            }

            ui.SendMessage('setInfos', uiPayload)
        end

        if not m.IsUiVisible() then
            DisplayRadar(false)

            ui.SetCurrentPage('Inventory_UI')

            if createPedScreen then
                createPedScreen()
            end

            m:ThreadNow(function()
                while ui.GetCurrentPage() == 'Inventory_UI' do
                    m:Emit('disabledControlsTick')

                    DisableAllControlActions(0)
                    DisableAllControlActions(1)
                    DisableAllControlActions(2)
                    GAME.DisableAllAddonControlActions()
                    EnableControlAction(0, IS_RDR3 and `INPUT_PUSH_TO_TALK` or 249, true)

                    Wait(0)
                end
            end)

            ui.frame:Focus(true, true)
        end
    else
        if not m.IsUiVisible() then
            return
        end

        ui.frame:Unfocus()

        if deletePedScreen then
            deletePedScreen()
        end

        DisplayRadar(true)

        ui.SetCurrentPage(nil)

        if m.modifiedPersonalInventoryId then
            m.modifiedPersonalInventoryId = nil

            local GM_DATA = CPlayer.Get("GM")
            local character = GM_DATA.character

            local inventory = CPlayer.GetCharacterInventory()

            ui.SendMessage('setInfos', {
                infos = {
                    personal = {
                        name = ('%s %s'):format(character.firstname or 'Jhon', character.lastname or 'Doe'),
                        maxWeight = inventory.maxWeight + 0.0,
                        items = m.InvItemsToUiItems(inventory.items),
                        ninja = ninjaCore and ninjaCore.GetInventoryNinjaInfos() or nil
                    }
                } 
            })
        end

        m.CallHook('closed')
        m.currentInventoryData = nil
    end
end

function m.CloseInventory(inventoryId)
    if inventoryId then
        local openedTargetInventoryId = m.currentInventoryData and m.currentInventoryData.target and m.currentInventoryData.target.id
        if not openedTargetInventoryId or tostring(openedTargetInventoryId) ~= tostring(inventoryId) then
            return
        end
    end

    m.ToggleInventoryUi(false)
end

function m.SendUiMessage(action, data)
    ui.SendMessage(action, data, 'inventory')
end

function m.SetInventoryOpenable(openable)
    m.isOpenable = openable
end

function m.GetInventory(inventoryId)
    return m.inventories[inventoryId]
end

function m.IsUiVisible()
    return ui.GetCurrentPage() == 'Inventory_UI'
end

-- DEPRECATED
function m.GetInventoryItem(name, uniqueId, inventory)
    inventory = inventory or CPlayer.GetCharacterInventory()
    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    return invItemIdx, invItem
end

do
    ---@class CPlayer
    local Player = SEED.Classes.CPlayer

    ---@return string | nil
    function Player.GetCharacterInventoryId()
        return Player.GM.character?.inventoryId
    end

    ---@return CInventory | nil
    function Player.GetCharacterInventory()
        local charInventoryId = Player.GetCharacterInventoryId()
        if not charInventoryId then
            return nil
        end

        return m.inventories[charInventoryId]
    end
end

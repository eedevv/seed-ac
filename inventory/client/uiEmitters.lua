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

local function getInventoryUiSectionName(inventory)
    local invId = inventory.identifier

    local mpId = m.modifiedPersonalInventoryId
    if mpId and mpId == invId or CPlayer.GetCharacterInventoryId() == invId then
        return 'personal'
    end

    if m.currentInventoryData?.target?.id == invId then
        return 'target'
    end

    return nil
end

local function initInventoryUiUpdates(inventory)
    inventory:on('itemAdded', function(invItem)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('addItem', {
            sectionName = sectionName,
            item = m.InvItemToUiItem(invItem)
        })
    end)

    inventory:on('itemRemoved', function(invItem)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('removeItem', {
            sectionName = sectionName,
            itemUid = invItem:GetUID()
        })
    end)

    inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('updateItemAmount', {
            sectionName = sectionName,
            itemUid = invItem:GetUID(),
            itemAmount = amount
        })
    end)

    inventory:on('item:renamed', function(invItem, label, oldLabel)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('renameItem', {
            sectionName = sectionName,
            itemUid = invItem:GetUID(),
            itemLabel = label
        })
    end)

    inventory:on('item:extraUpdated', function(invItem, key, values)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('setItemExtra', {
            sectionName = sectionName,
            itemUid = invItem:GetUID(),
            itemKey = key,
            itemValue = values.new
        })
    end)

    inventory:on('item:weightUpdated', function(invItem, weight, oldWeight)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        m.SendUiMessage('updateItemWeight', {
            sectionName = sectionName,
            itemUid = invItem:GetUID(),
            itemWeight = weight
        })
    end)

    inventory:on('maxWeightUpdated', function(maxWeight, oldMaxWeight)
        local sectionName = getInventoryUiSectionName(inventory)
        if not sectionName then
            return
        end

        ui.SendMessage('setInfos', {
            infos = {
                [sectionName] = {
                    maxWeight = maxWeight + 0.0
                }
            }
        })
    end)
end

local function formatInvItemAmount(invItem, amount)
    if invItem.category == 'liquidity' then
        return SEED.LocalizeCurrency(amount, invItem.name, false)
    end

    return amount
end

SEED.On('cinventory:init', function(inventory)
    while not m.ready do
        Wait(0)
    end

    local inventoryId = inventory.identifier
    initInventoryUiUpdates(inventory)

    if CPlayer.GetCharacterInventoryId() == inventoryId then
        for keyIdx = 1, #m.hotbarKeysInfos do
            local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(keyIdx))
            local kvpValue = GetResourceKvpString(kvpKey)

            if kvpValue and kvpValue ~= '' then
                kvpValue = json.decode(kvpValue)

                local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]
                hotbarKeyInfos.itemUid = kvpValue.itemUid

                local name, uniqueId = m.UnpackItemUid(kvpValue.itemUid)
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)

                if invItemIdx ~= -1 and invItem.amount > 0 then
                    hotbarKeyInfos.htmlInfo.icon = invItem.icon
                    hotbarKeyInfos.htmlInfo.label = invItem.label

                    kvpValue.htmlInfoIcon = invItem.icon
                    kvpValue.htmlInfoLabel = invItem.label
                    SetResourceKvp(kvpKey, json.encode(kvpValue))
                else
                    hotbarKeyInfos.htmlInfo.icon = kvpValue.htmlInfoIcon
                    hotbarKeyInfos.htmlInfo.label = kvpValue.htmlInfoLabel
                end
            end
        end

        ui.SendMessage('setInfos', { infos = {
            personal = {
                maxWeight = inventory.maxWeight + 0.0,
                items = m.InvItemsToUiItems(inventory.items)
            },
            hotbar = m.GetHotbarUIMessage()
        } })

        inventory:on('itemAdded', function(invItem)
            ui.AddToFeed(("+ %s %s"):format(formatInvItemAmount(invItem, invItem.amount), invItem.label))
        end)

        inventory:on('itemRemoved', function(invItem)
            ui.AddToFeed(("- %s %s"):format(formatInvItemAmount(invItem, invItem.amount), invItem.label))
        end)

        inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
            local amountDiff = amount - oldAmount
            local formattedAmountDiff = formatInvItemAmount(invItem, math.abs(amountDiff))

            if amountDiff > 0 then
                ui.AddToFeed(("+ %s %s"):format(formattedAmountDiff, invItem.label))
            else
                ui.AddToFeed(("- %s %s"):format(formattedAmountDiff, invItem.label))
            end
        end)

        inventory:on('item:renamed', function(invItem, label, oldLabel)
            local invItemUid = invItem:GetUID()

            for keyIdx = 1, #m.hotbarKeysInfos do
                local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]

                if hotbarKeyInfos.itemUid == invItemUid then
                    hotbarKeyInfos.htmlInfo.label = label
                    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(keyIdx)), json.encode({ itemUid = invItemUid, htmlInfoIcon = invItem.icon, htmlInfoLabel = label }))
                    ui.SendMessage('setInfos', { infos = { hotbar = m.GetHotbarUIMessage() } })
                    break
                end
            end
        end)
    elseif m.currentInventoryData?.target?.id == inventoryId then
        ui.SendMessage('setInfos', { infos = { target = {
            id = inventoryId,
            name = inventory.name,
            maxWeight = inventory.maxWeight + 0.0,
            items = m.InvItemsToUiItems(inventory.items)
        } } })
    end
end)

-- DROPPED LOOTS --
m:On('createdDroppedLoot', function(droppedLootId, droppedLoot)
    if not m.IsUiVisible() or m.currentInventoryData?.target?.id ~= 'proximity' then
        return
    end

    if #(CPlayer().Coords - droppedLoot.coords) <= 5.0 then
        local invItem = m.GetPickupAsItem(droppedLootId, droppedLoot.item)
        m.currentInventoryData.target.items[#m.currentInventoryData.target.items + 1] = invItem
        m.SendUiMessage('addItem', { sectionName = 'target', item = m.InvItemToUiItem(invItem) })
    end
end)

local function removeDroppedLoot(items, pickupIdsToCheck, id)
    if not pickupIdsToCheck[id] then
        return
    end

    for i = #items, 1, -1 do
        local invItem = items[i]

        if invItem.metaUi?.pickupId == id then
            table.remove(items, i)
            m.SendUiMessage('removeItem', { sectionName = 'target', itemUid = tostring(id) })
        end
    end
end

m:OnNet('removeDroppedLoot', function(id)
    if not m.IsUiVisible() or m.currentInventoryData?.target?.id ~= 'proximity' then
        return
    end

    local targetItems = m.currentInventoryData.target.items
    local pickupIdsToCheck = {}

    for i = 1, #targetItems do
        local invItem = targetItems[i]
        local pickupId = invItem.metaUi?.pickupId

        if pickupId then
            pickupIdsToCheck[pickupId] = true
        end
    end

    if type(id) == 'table' then
        for i = 1, #id do
            removeDroppedLoot(targetItems, pickupIdsToCheck, id[i])
        end

        return
    end

    removeDroppedLoot(targetItems, pickupIdsToCheck, id)
end)
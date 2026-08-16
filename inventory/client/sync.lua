--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')

local function waitReadyForInventoryUpdates(inventoryId)
    while not m.ready do
        Wait(0)
    end

    if inventoryId == CPlayer.GetCharacterInventoryId() then
        while not m.inventories[inventoryId] do
            Wait(0)
        end
    end
end

local function reconstructItem(clInvItem)
    local item = SEED.GetItem(clInvItem.name)
    if not item then
        return
    end

    local actionAdded = false

    local actionsById = {}

    if clInvItem.actions then
        for i = 1, #clInvItem.actions do
            local action = clInvItem.actions[i]
            actionsById[action.id] = action
        end
    end

    for id, action in pairs(item.actions) do
        if action.client and not actionsById[id] then
            actionsById[id] = action
            clInvItem.actions[#clInvItem.actions + 1] = item:GetActionClientData(id, action)
            actionAdded = true
        end
    end

    m:EmitSync('item:addingActionsHook', clInvItem, item, function(id, name, options, fn)
        options = options or {}
        local priority = options.priority

        if not priority then
            for _id, _action in pairs(item.actions) do
                if not priority or _action.priority >= priority then
                    priority = _action.priority + 1
                end
            end
        end

        local actionCl = {
            id = id,
            name = name,
            priority = priority,
            icon = options.icon,
            needInput = options.needInput,
            fn = fn,
            client = true
        }

        clInvItem.actions[#clInvItem.actions + 1] = actionCl
        actionAdded = true
    end)

    if actionAdded then
        item:SortClientActions(clInvItem.actions)
    end
end

SEED.OnNet('inventory:init', function(clInventory)
    while not CPlayer.GetCharacterInventoryId() do
        Wait(0)
    end

    local inventoryId = clInventory.identifier

    if inventoryId == CPlayer.GetCharacterInventoryId() and CPlayer.HasPermission('delete_items') then
        for i = 1, #clInventory.items do
            local clInvItem = clInventory.items[i]

            local deleteActionCl = {
                id = 'delete',
                name = 'Supprimer',
                priority = -100,
                icon = 'fa-solid fa-circle-xmark',
                needInput = { type = 'amount' }
            }

            clInvItem.actions[#clInvItem.actions + 1] = deleteActionCl

            reconstructItem(clInvItem)
        end
    else
        for i = 1, #clInventory.items do
            reconstructItem(clInventory.items[i])
        end
    end

    local inventory = SEED.Classes.CInventory(inventoryId, clInventory.items, {}, clInventory.maxWeight)

    m.inventories[inventoryId] = inventory

    SEED.Emit('cinventory:init', inventory)
end)

SEED.OnNet('inventory:removed', function(inventoryId)
    local inventory = m.inventories[inventoryId]
    if not inventory then
        return
    end

    table.wipe(inventory)
    m.inventories[inventoryId] = nil
end)

---@return CInventory
local function ensureInventory(inventoryId)
    if not m.inventories[inventoryId] then
        m.inventories[inventoryId] = SEED.Classes.CInventory(nil, {}, {}, 0.0)
    end

    return m.inventories[inventoryId]
end

SEED.OnNet('inventory:itemAdded', function(inventoryId, clInvItem)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)

    if inventoryId == CPlayer.GetCharacterInventoryId() and CPlayer.HasPermission('delete_items') then
        local deleteActionCl = {
            id = 'delete',
            name = 'Supprimer',
            priority = -100,
            icon = 'fa-solid fa-circle-xmark',
            needInput = { type = 'amount' }
        }

        clInvItem.actions[#clInvItem.actions + 1] = deleteActionCl

        reconstructItem(clInvItem)
    else
        reconstructItem(clInvItem)
    end

    inventory:AddItem(clInvItem.name, {
        label = clInvItem.label,
        amount = clInvItem.amount,
        canRemove = clInvItem.canRemove,
        weight = clInvItem.weight,
        uniqueId = clInvItem.uniqueId,
        extra = clInvItem.extra,
        -- CLIENT NEEDS
        category = clInvItem.category,
        icon = clInvItem.icon,
        actions = clInvItem.actions
    })
end)

SEED.OnNet('inventory:itemRemoved', function(inventoryId, itemUid)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)
    inventory:RemoveItem(name, uniqueId)
end)

SEED.OnNet('inventory:item:amountUpdated', function(inventoryId, itemUid, amount, oldAmount)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    if invItemIdx == -1 then return end

    invItem:SetAmount(amount)
end)

SEED.OnNet('inventory:item:renamed', function(inventoryId, itemUid, label, oldLabel)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    if invItemIdx == -1 then return end

    invItem:Rename(label)
end)

SEED.OnNet('inventory:item:extraUpdated', function(inventoryId, itemUid, key, values)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    if invItemIdx == -1 then return end

    invItem:SetExtra(key, values.new)
end)

SEED.OnNet('inventory:item:weightUpdated', function(inventoryId, itemUid, weight, oldWeight)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    if invItemIdx == -1 then return end

    invItem:SetWeight(weight)
end)

SEED.OnNet('inventory:maxWeightUpdated', function(inventoryId, maxWeight, oldMaxWeight)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    inventory:SetMaxWeight(maxWeight)
end)

SEED.OnNet('inventory:cleared', function(inventoryId)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    inventory:Clear()
end)

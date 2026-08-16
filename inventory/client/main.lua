--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')

local bags = Modules.Get('bags')

---@type CUI
local ui = Modules.Get('ui')

m.inventories = { }
m.currentInventoryData = nil

m.modifiedPersonalInventoryId = nil

m.isOpenable = true

m.ready = false

function m.RunInventoryItemAction(inventory, invItem, itemUid, actionId)
    if invItem.actions then
        for i = 1, #invItem.actions do
            local actionCl = invItem.actions[i]
            if actionCl.id == actionId and actionCl.client and actionCl.fn then
                actionCl.fn(inventory, invItem)
                return
            end
        end
    end

    local item = SEED.GetItem(invItem.name)

    if item then
        local action = item:GetAction(actionId)

        if action and action.client then
            item:RunAction(actionId, inventory, invItem)
            return
        end
    end

    m:EmitServer('item:action', actionId, itemUid)
end

SEED.On('playerDied', function()
    if not m.IsUiVisible() then
        return
    end

    m.CloseInventory()
end)

ui:On('ready', function()
    local function getInventoryTargetData()
        local targetData = {
            id = 'proximity',
            name = i18n('proximity_inventory'),
            maxWeight = 0.0,
            items = m.GetNearestPickupsAsItems(5.0)
        }

        if bags and bags.currentBagInventoryId then
            local inventory = m.GetInventory(bags.currentBagInventoryId)

            if inventory then
                targetData = {
                    id = 'bag',
                    name = 'Votre sac',
                    maxWeight = inventory.maxWeight + 0.0,
                    items = inventory.items
                }
            end
        end

        return targetData
    end

    local function openPersonalInventory(forceRefresh)
        if not forceRefresh and m.IsUiVisible() or m.currentInventoryData ~= nil then
            return
        end

        m.ToggleInventoryUi(true, {
            target = getInventoryTargetData(),
            hooks = {
                ['closed'] = function()
                    m:Emit('closedPersonalInventory')
                end
            }
        })
    end

    if IS_GTA5 and not MATCH_PROJECT('squidgame') then
        GAME.RegisterControl('openinventory', 'Ouvrir l\'inventaire', { 'KEYBOARD', 'TAB' }, nil, function()
            openPersonalInventory()
        end)
    elseif IS_RDR3 then
        m:Thread(function()
            while true do
                DisableControlAction(0, `INPUT_OPEN_WHEEL_MENU`, false)
                DisableControlAction(0, `INPUT_TOGGLE_HOLSTER`, false)
                --DisableControlAction(0, `INPUT_CREATOR_MENU_TOGGLE`, false)

                if IsControlJustReleased(0, `INPUT_CREATOR_MENU_TOGGLE`) then
                    openPersonalInventory()
                end

                Wait(0)
            end
        end)
    end

    local function openInventory(data, itemsParsingCb)
        local inventoryData = { personal = nil, target = nil, hooks = data.hooks or {} }

        if data.personal then
            inventoryData.personal = data.personal

            local inventory = m.GetInventory(data.personal.id)

            if inventory then
                inventoryData.personal.items = inventory.items
                inventoryData.personal.maxWeight = inventory.maxWeight
            else
                if not inventoryData.personal.items then
                    inventoryData.personal.items = {}
                end

                if not inventoryData.personal.maxWeight then
                    inventoryData.personal.maxWeight = 0.0
                end
            end
        end

        if data.target then
            inventoryData.target = data.target

            local inventory = m.GetInventory(data.target.id)

            if inventory then
                inventoryData.target.items = inventory.items
                inventoryData.target.maxWeight = inventory.maxWeight

                if itemsParsingCb then
                    inventoryData.target.items = itemsParsingCb(inventoryData.target.items)
                end
            else
                if not inventoryData.target.items then
                    inventoryData.target.items = {}
                end

                if not inventoryData.target.maxWeight then
                    inventoryData.target.maxWeight = 0.0
                end
            end
        else
            inventoryData.target = {
                id = 'proximity',
                name = i18n('proximity_inventory'),
                maxWeight = 0.0,
                items = m.GetNearestPickupsAsItems(5.0)
            }
        end

        m.ToggleInventoryUi(true, inventoryData)
    end

    m:OnNet('open', openInventory)

    m.OpenInventory = openInventory
    m.OpenPersonalInventory = openPersonalInventory

    exports('inventory_CloseInventory', m.CloseInventory)
end)

m:On('lootPickedUp', function()
    local dict <const> = 'random@domestic'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, 'pickup_low', 8.0, -8.0, -1, 48)
    freeAnimDict()
end)

local function startGiveItemAnim()
    local dict <const> = 'mp_common'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, 'givetake1_a', 8.0, -8.0, -1, 48)
    freeAnimDict()
end

m:On('giveItemTriggered', function()
    startGiveItemAnim()
end)

m:OnNet('receivedItem', function(amount, itemLabel)
    GAME.Notification(('Vous avez reçu %d %s.'):format(amount, itemLabel))
    startGiveItemAnim()
end)

m:OnStart(function()
    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if not firstSpawn then
            return
        end

        ui.frame:on('message', function(data, cb)
            local action = data?.action
            if not action then
                return
            end

            local prefixLen = string.len('inventory_')
            if action:sub(1, prefixLen) ~= 'inventory_' then
                return
            end

            action = string.sub(action, prefixLen + 1)

            if not m.UiReceivers[action] then
                cb('ok')
                return
            end

            m.UiReceivers[action](data, cb)
        end)

        while not ui.IsReady() do
            Wait(0)
        end

        m.ready = true
        m:Emit('ready')
    end)
end)
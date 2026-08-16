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

---@type CItems
local items = Modules.Get('items')

local function inventoryKeyboardInput(title, type, minCharacters, maxCharacters)
    ui.frame:Unfocus()
    ui.frame:Hide()
    local input = SEED.Classes.InputBox(title, { type = type, minCharacters = minCharacters, maxCharacters = maxCharacters })

    return input, function()
        ui.frame:Show()
        ui.frame:Focus(true, false)
    end
end

local function parseAmountFromUi(name, amount)
    local currency = SEED.GetCurrency(name)
    if currency and currency.localeDivisor then
        return math.floor(amount * currency.localeDivisor)
    end

    return amount
end

local function dropItem(itemUid, amount)
    m:EmitServer('dropItem', itemUid, amount)

    local dict <const> = 'anim@heists@narcotics@trash'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, 'throw_a', 8.0, -8.0, -1, 48)
    freeAnimDict()
end

m.UiReceivers = {
    ['hideUi'] = function(data, cb)
        m.ToggleInventoryUi(false)
        cb('ok')
    end,
    ['assignHotbarItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.from == 'personal' then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('ok')
                return
            end

            --[[
            for keyIdx = 1, #m.hotbarKeysInfos do
                local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]

                if hotbarKeyInfos.itemUid == data.itemUid and keyIdx ~= data.to then
                    hotbarKeyInfos.itemUid = nil
                    hotbarKeyInfos.htmlInfo.icon = nil
                    hotbarKeyInfos.htmlInfo.label = nil
                    DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(keyIdx)))
                    break
                end
            end
            ]]

            local hotbarKeyInfos = m.hotbarKeysInfos[data.to]
            hotbarKeyInfos.itemUid = data.itemUid
            hotbarKeyInfos.htmlInfo.icon = invItem.icon
            hotbarKeyInfos.htmlInfo.label = invItem.label

            SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(data.to)), json.encode({ itemUid = data.itemUid, htmlInfoIcon = invItem.icon, htmlInfoLabel = invItem.label }))

            ui.SendMessage('setInfos', { infos = { hotbar = m.GetHotbarUIMessage() } })
            cb('ok')
        else
            -- should not happen
            cb('ok')
        end
    end,
    ['cancelHotbarItem'] = function(data, cb)
        if data.from == 'personal' then
            local hotbarKeyInfos = m.hotbarKeysInfos[data.to]
            if not hotbarKeyInfos or not hotbarKeyInfos.itemUid then
                cb('ok')
                return
            end

            hotbarKeyInfos.itemUid = nil
            hotbarKeyInfos.htmlInfo.icon = nil
            hotbarKeyInfos.htmlInfo.label = nil

            DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(data.to)))

            ui.SendMessage('setInfos', { infos = { hotbar = m.GetHotbarUIMessage() } })
            cb('ok')
        else
            -- should not happen
            cb('ok')
        end
    end,
    ['transferItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)
        local amount = parseAmountFromUi(name, data.amount)

        local isFromPersonal = data.from == 'personal'
        if isFromPersonal then
            data.from = m.modifiedPersonalInventoryId or 'personal'
        elseif data.to == 'personal' then
            data.to = m.modifiedPersonalInventoryId or 'personal'
        end

        if isFromPersonal then
            if data.from == 'personal' then
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
                if invItemIdx == -1 or invItem.amount == 0 then
                    cb('err')
                    return
                end

                if data.to == 'proximity' then
                    if not invItem.canRemove then
                        GAME.Notification(i18nU('not_droppable', invItem.label))
                        cb('err')
                        return
                    end

                    if not CPlayer().OnFoot then
                        GAME.Notification(i18nU('in_vehicle_drop', invItem.label))
                        cb('err')
                        return
                    end

                    dropItem(data.itemUid, amount)
                    cb('ok')
                    return
                elseif data.to == 'bag' then
                    if name == 'bag' then
                        cb('err')
                        return
                    end

                    bags:EmitServer('transferItemToBag', data.itemUid, amount)
                    cb('ok')
                    return
                end
            end

            m.CallHook('addTargetItem', { name = name, uniqueId = uniqueId, amount = amount, itemUid = data.itemUid  }, function(err)
                if err then
                    cb('err')
                    return
                end

                cb('ok')
            end)
        elseif data.from == 'proximity' then
            -- should not happen
            if data.to ~= 'personal' then
                cb('err')
                return
            end

            m:EmitServer('pickupLoot', tonumber(data.itemUid))
            m:Emit('lootPickedUp')
            cb('ok')
        elseif data.from == 'bag' then
            local inventory = m.GetInventory(bags.currentBagInventoryId)
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId, inventory)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            -- should not happen
            if data.to ~= 'personal' then
                cb('err')
                return
            end

            bags:EmitServer('getBagItem', data.itemUid, amount)
            cb('ok')
        else
            local inventory = m.GetInventory(m.currentInventoryData.target.id)
            if inventory then
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId, inventory)
                if invItemIdx == -1 or invItem.amount == 0 then
                    cb('err')
                    return
                end
            end

            m.CallHook('removeTargetItem', { name = name, uniqueId = uniqueId, amount = amount, itemUid = data.itemUid }, function(err)
                if err then
                    cb('err')
                    return
                end

                cb('ok')
            end)
        end
    end,
    ['mouseEnterClothItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.from == 'personal' then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            IO.Debug('mouseEnterClothItem', json.encode(data))
            local item = SEED.GetItem(name)

            if item and item.previewIn then
                item.previewIn(invItem)
            end
        end

        cb('ok')
    end,
    ['mouseLeaveClothItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.from == 'personal' then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            IO.Debug('mouseLeaveClothItem', json.encode(data))
            local item = SEED.GetItem(name)

            if item and item.previewOut then
                item.previewOut(invItem)
            end
        end

        cb('ok')
    end,
    ['clothWear'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.from == 'personal' then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            -- should not happen
            if data.to ~= 'personal' then
                cb('err')
                return
            end

            if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
                GAME.Notification('Vous ne pouvez pas changer de vêtements pour le moment.')
                cb('err')
                return
            end

            m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, data.itemUid, 'use')
            cb('ok')
        else
            --TODO equip from another inventory
            cb('ok')
        end
    end,
    ['clothUnwear'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.from ~= 'personal' then
            -- should not happen
            cb('err')
            return
        end

        local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
        if invItemIdx == -1 or invItem.amount == 0 then
            cb('err')
            return
        end

        if data.to == 'personal' then
            if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
                GAME.Notification('Vous ne pouvez pas changer de vêtements pour le moment.')
                cb('err')
                return
            end

            m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, data.itemUid, 'use')
            cb('ok')
        else
            --TODO unequip to another inventory
            cb('ok')
        end
    end,
    ['actionItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)
        local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
        if invItemIdx == -1 or invItem.amount == 0 then
            cb('err')
            return
        end

        if data.id == 'rename' then
            if not uniqueId then
                GAME.Notification(i18nU('cannot_rename_stackable', invItem.label))
                cb('err')
                return
            end

            local newLabelInput, done = inventoryKeyboardInput('Nouveau nom', 'text', 0, 20)

            newLabelInput:on('cancelled', function()
                cb('err')
                done()
            end)

            newLabelInput:on('confirmed', function(result)
                m:EmitServer('renameItem', data.itemUid, result)
                newLabelInput:Close()
                done()
                cb('ok')
            end)
        elseif data.id == 'give' then
            if not invItem.canRemove then
                GAME.Notification(i18nU('not_droppable', invItem.label))
                cb('err')
                return
            end

            local closestPlayer, closestDistance = GAME.GetClosestPlayer()

            if closestDistance == -1 or closestDistance > 3 then
                GAME.Notification(i18nU('players_nearby'))
                cb('err')
                return
            end

            local closestPlayerPed = GetPlayerPed(closestPlayer)

            if not IsPedOnFoot(closestPlayerPed) then
                GAME.Notification(i18nU('in_vehicle_give', invItem.label))
                cb('err')
                return
            end

            local amount = parseAmountFromUi(name, data.amount)
            m:EmitServer('giveItem', GetPlayerServerId(closestPlayer), data.itemUid, amount)
            m:Emit('giveItemTriggered')
            cb('ok')
        elseif data.id == 'drop' then
            if not invItem.canRemove then
                GAME.Notification(i18nU('not_droppable', invItem.label))
                cb('err')
                return
            end

            if not CPlayer().OnFoot then
                GAME.Notification(i18nU('in_vehicle_drop', invItem.label))
                cb('err')
                return
            end

            local amount = parseAmountFromUi(name, data.amount)
            dropItem(data.itemUid, amount)
            cb('ok')
        elseif data.id == 'delete' then
            local amount = parseAmountFromUi(name, data.amount)
            m:EmitServer('deleteItem', data.itemUid, amount)
            cb('ok')
        else
            m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, data.itemUid, data.id, data)
            cb('ok')
        end
    end,
    ['toggleParachuteVisibility'] = function(data, cb)
        local parachuteState = GetPedParachuteState(CPlayer().Ped)
        local parachuteItem = items.GetEquippedClothItem('gadget_parachute')
        if (parachuteState ~= -1 and parachuteState ~= 0) or items.GetEquippedClothItem('bag') or not parachuteItem then
            cb('err')
            return
        end

        if data.visible then
            local d, t = items.GetComponentDrawableAndTexture(parachuteItem.extra.h, parachuteItem.extra.fh)
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, d, t)
        else
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, 0, 0)
        end

        cb('ok')
        ui.SendMessage('inventory_parachuteVisibilityResult', { visible = data.visible })
    end,
}
--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CWeapons : SHWeapons
local m = iAm('weapons')

m.ActiveWeaponChangeRequestIID = IID.NewFactory()

m.activeWeapon = nil
m.ammoUpdateQueue = {}

function m.GetInventoryItemExtraWeaponComponents(weapon, invItemExtra)
    local weaponComponents, weaponComponentsLen = {}, 0

    for k, v in pairs(invItemExtra) do
        if string.sub(k, 1, 3) == 'cs:' then
            local componentName = string.sub(k, 4)
            local weaponComponent = weapon:GetComponent(componentName)

            if weaponComponent then
                weaponComponentsLen = weaponComponentsLen + 1
                weaponComponents[weaponComponentsLen] = weaponComponent
            end
        end
    end

    return weaponComponents, weaponComponentsLen
end

function m.IsWeaponItemActive(playerWeapon, weaponName, weaponUniqueId, assert)
    local weapon = m.GetWeapon(weaponName)
    local uWeaponHash = ujoaat(weapon.hash)
    local uPlayerWeaponHash = ujoaat(playerWeapon)

    if uWeaponHash ~= uPlayerWeaponHash or not m.activeWeapon or weaponName ~= m.activeWeapon.name or weaponUniqueId ~= m.activeWeapon.uid then
        if assert then
            IO.Warn(('Weapon sync error, server : %s, %s / client : %s, %s'):format(uWeaponHash, weaponUniqueId, uPlayerWeaponHash, m.activeWeapon and m.activeWeapon.uid or nil))
        end

        return false
    end

    return true
end

function m.GetWeaponOnBackChoice()
    local weaponOnBackNameChoice = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:name'))
    local weaponOnBackUniqueIdChoice = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:unique_id'))

    return weaponOnBackNameChoice, weaponOnBackUniqueIdChoice
end

function m.UnequipWeapon(weaponName, weaponUniqueId)
    local requestId = m.ActiveWeaponChangeRequestIID:NextId()

    local oldActiveWeapon = m.activeWeapon
    m.activeWeapon = nil

    local weapon = m.GetWeapon(weaponName)

    local function physicallyRemoveWeapon()
        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return false
        end

        local PlayerPed = CPlayer().Ped

        if IS_RDR3 then
            if oldActiveWeapon.ammoHash then
                RemoveAmmoFromPedByType(PlayerPed, oldActiveWeapon.ammoHash, GetPedAmmoByType(PlayerPed, oldActiveWeapon.ammoHash), `REMOVE_REASON_USED`)
            else
                RemoveAmmoFromPed(PlayerPed, weapon.hash, GetAmmoInPedWeapon(PlayerPed, weapon.hash), `REMOVE_REASON_USED`)
            end
        end

        if HasPedGotWeapon(PlayerPed, weapon.hash, 0, false) then
            RemoveWeaponFromPed(PlayerPed, weapon.hash, false, `REMOVE_REASON_DEFAULT`)
        end

        SetCurrentPedWeapon(PlayerPed, `weapon_unarmed`, false, 0) -- weird rage behaviour, we need to set it last else ammo go glitched

        local weaponOnBackNameChoice, weaponOnBackUniqueIdChoice = m.GetWeaponOnBackChoice()
        if weaponOnBackNameChoice == weaponName and weaponOnBackUniqueIdChoice == weaponUniqueId then
            m:EmitServer('refreshWeaponOnBack')
        end

        return true
    end

    if m.PlayWeaponAnim then
        m.PlayWeaponAnim(weapon.hash, `weapon_unarmed`, physicallyRemoveWeapon, nil)
    else
        physicallyRemoveWeapon()
    end
end

m:OnNet('unequip', m.UnequipWeapon)

do
    local function haveClipInvItem(clipInvItemName)
        local characterInventory <const> = CPlayer.GetCharacterInventory()
        for i = 1, #characterInventory.items do
            local inventoryItem <const> = characterInventory.items[i]
            if inventoryItem.name == clipInvItemName then
                return true
            end
        end

        return false
    end

    local reloadLastKeyPress = 0

    function m.ReloadCurrentWeapon()
        local charActiveWeaponInvItem = m.activeWeapon?.item
        if not charActiveWeaponInvItem then
            return
        end

        local reloadDelay = CPlayer().InVehicle and 1750 or 250
        if reloadLastKeyPress + reloadDelay > GetGameTimer() then
            return
        end

        local currentWeapon <const> = m.GetWeapon(charActiveWeaponInvItem.name)
        local clipInvItemName <const> = currentWeapon:GetClipName()
        if not haveClipInvItem(clipInvItemName) then
            return
        end

        local isClipFull, isReloading = m.IsClipFull(charActiveWeaponInvItem.name, charActiveWeaponInvItem.uniqueId)

        if isReloading then
            return
        end

        if isClipFull then
            GAME.Notification('~r~Action impossible~s~ : Le chargeur est déjà plein !')
            return
        end

        reloadLastKeyPress = GetGameTimer()
        m:EmitServer('reloadCurrentWeapon', charActiveWeaponInvItem.name, charActiveWeaponInvItem.uniqueId)
    end
end

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemRemoved', function(invItem)
        local weaponOnBackNameChoice, weaponOnBackUniqueIdChoice = m.GetWeaponOnBackChoice()
        if invItem.name == weaponOnBackNameChoice and invItem.uniqueId == weaponOnBackUniqueIdChoice then
            DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:name'))
            DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:unique_id'))
        end

        if m.activeWeapon and invItem.name == m.activeWeapon.name and invItem.uniqueId == m.activeWeapon.uid then
            m.UnequipWeapon(invItem.name)
        end
    end)
end)

m:Thread(function()
    while true do
        if m.activeWeapon then
            m.ActiveWeaponTick()
        end

        Wait(m.activeWeapon and 0 or 250)
    end
end)

m:Thread(function()
    local sentToNet = {}

    while true do
        local timeNow = GetGameTimer()

        for weaponId, queued in pairs(m.ammoUpdateQueue) do
            if timeNow >= queued.gt + 1000 then
                local weaponName, weaponUniqueId = table.unpack(Utils.String.Split(weaponId, '|'))
                m:EmitServer('ammoUpdated', weaponName, weaponUniqueId, queued.ammo)
                sentToNet[#sentToNet + 1] = weaponId
            end
        end

        for i = #sentToNet, 1, -1 do
            m.ammoUpdateQueue[sentToNet[i]] = nil
            sentToNet[i] = nil
        end

        Wait(100)
    end
end)
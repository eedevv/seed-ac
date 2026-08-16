---@class SHWeapons : Module
local m = iAm('weapons')

---@type table<string, WeaponGTA5 | WeaponRDR3>
m.Weapons = {}
---@type table<number, WeaponGTA5 | WeaponRDR3>
m.WeaponsFromHash = {}

--[[ WEAPON MANAGER ]] --

---@param weaponHash number
---@return WeaponGTA5|WeaponRDR3|nil
function m.GetWeaponFromHash(weaponHash)
    return m.WeaponsFromHash[weaponHash & 0xFFFFFFFF]
end

---@param weaponHashKey string|number
---@return WeaponGTA5|WeaponRDR3|nil
function m.GetWeapon(weaponHashKey)
    if type(weaponHashKey) == "number" then
        return m.GetWeaponFromHash(weaponHashKey)
    end

    weaponHashKey = weaponHashKey:lower()
    return m.Weapons[weaponHashKey]
end

function m.DoesWeaponExist(weaponName)
    return m.GetWeapon(weaponName) ~= nil
end

--- gta5: only handheld weapons become inventory items — vehicle-mounted
--- weapons and gadgets have no model or CarriedInHand flag. rdr3 weapons
--- carry none of these fields, so the filter is gta5-only.
---@param weapon WeaponGTA5|WeaponRDR3
---@return boolean
function m.IsWeaponCarriable(weapon)
    if not IS_GTA5 then
        return true
    end

    return not (not weapon.modelHashKey or weapon.modelHashKey == '' or weapon.vehicleWeaponHashKey or not weapon.carriedInHand)
end

function m.RegisterWeaponItem(weaponHashKey, weapon)
    -- Before the filter: weapons without an item still need their parameters.
    m.ApplyWeaponParameters(weapon)

    if not m.IsWeaponCarriable(weapon) then
        return nil
    end

    local itemName = weaponHashKey:lower()

    -- Idempotent: a WEAPONINFO_FILE_PATCH override re-registers the weapon
    -- object, but the item (with its blueprint and actions) must only be
    -- created once.
    if SEED.DoesItemExist(itemName) then
        return nil
    end

    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]
    if not weaponGroupCfg then
        IO.Warn(('Missing weapon group config for weapon %s (group %s) — item not registered'):format(weaponHashKey, weapon.group))
        return nil
    end

    local weaponName = weapon:GetName()
    if not weaponName then
        IO.Warn(('Missing weapon name for weapon %s'):format(weaponHashKey))
        weaponName = weaponHashKey
    end

    local itemInfoOptions = {
        category = 'weapon',
        icon = weapon.parameters.icon,
        weight = m.GetWeaponItemWeight(weapon),
        isUnique = true,
        canRemove = weapon.canRemove,
        hooks = {
            getOptions = function(invItem, options, amount)
                if options.weight then
                    options.weight = nil
                end
            end
        }
    }

    if IS_SERVER then
        itemInfoOptions.hooks.remove = function(inventory, invItem)
            local inventoryParent = inventory.parent
            if not inventoryParent or type(inventoryParent) ~= 'Character' then
                return
            end

            local charCurrentWeapon = inventoryParent.currentWeapon
            if charCurrentWeapon and charCurrentWeapon.name == itemName and charCurrentWeapon.uid == invItem.uniqueId then
                inventoryParent:SetCurrentWeapon(nil, nil)
            end

            local weaponOnBackChoice = inventoryParent:GetSession('weaponOnBackChoice')
            if weaponOnBackChoice and weaponOnBackChoice.name == itemName and weaponOnBackChoice.uniqueId == invItem.uniqueId then
                invItem:SetWeight(nil, true)
                inventoryParent:SetSession('weaponOnBackChoice', nil)
                m.RefreshWeaponOnBack(inventoryParent.parent)
            end
        end
    end

    local itemInfo = SEED.RegisterItem(itemName, weaponName, itemInfoOptions)

    if weapon.canRemove then
        m.RegisterWeaponBlueprintItem(weapon)
    end

    if IS_SERVER then
        itemInfo:Action('use', 'Utiliser', nil, function(player, invItem)
            local charCurrentWeapon = player.character.currentWeapon
            if not charCurrentWeapon or charCurrentWeapon.name ~= itemName or charCurrentWeapon.uid ~= invItem.uniqueId then
                player.character:SetCurrentWeapon(itemName, invItem.uniqueId)
                m:EmitClient('equip', player.serverId, itemName, invItem.uniqueId)
            else
                player.character:SetCurrentWeapon(nil, nil)
                m:EmitClient('unequip', player.serverId, itemName, invItem.uniqueId)
            end
        end)
    end
end

function m.RegisterWeaponComponentItem(componentHashKey, component)
    local componentItemName = componentHashKey:lower()

    local itemLabel = component.nameGxt and SEED.GetLabelText(component.nameGxt, true) or componentItemName
    local itemIcon = 'weap_comp'

    if IS_GTA5 then
        if component.type and component.type:find('CWeaponComponent') and not component.type:find('CWeaponComponentInfo') then
            local cWeaponComponentLen = ('CWeaponComponent'):len()
            local infoLen = ('Info'):len()
            itemIcon = ('weap_comp_%s'):format(component.type:sub(cWeaponComponentLen + 1, -infoLen - 1):lower())
        end
    elseif IS_RDR3 then
        if component.category then
            itemIcon = ('weap_comp_%s'):format(component.category:lower())
        end
    end

    local universalItem = SEED.RegisterItem(componentItemName, ('%s (Universel)'):format(itemLabel), {
        category = 'weapon_component',
        icon = itemIcon,
        weight = 0.1
    })

    local item = SEED.RegisterItem(('u_%s'):format(componentItemName), itemLabel, {
        category = 'weapon_component',
        icon = itemIcon,
        weight = 0.1,
        isUnique = true,
        preventStaffGive = true
    })

    local function onUse(player, invItem)
        local charCurrentWeapon = player.character.currentWeapon
        if not charCurrentWeapon then
            player:RPC('Notification', '~r~Action impossible~s~ : Aucune arme équipée !')
            return
        end

        local weapon = m.GetWeapon(charCurrentWeapon.name)
        if not weapon:DoesComponentExist(componentItemName) or (invItem.extra?.onlyOn and invItem.extra.onlyOn ~= charCurrentWeapon.name) then
            player:RPC('Notification', ('~r~Action impossible~s~ : %s n\'est pas compatible avec cette arme !'):format(itemLabel))
            return
        end

        local weaponItem, weaponItemIdx = player.character.inventory:GetItem(charCurrentWeapon.name, charCurrentWeapon.uid)
        if weaponItemIdx == -1 then
            return
        end

        local extraKey = ('cs:%s'):format(componentItemName)
        local weaponItemComponent = weaponItem.extra[extraKey]

        if weaponItemComponent then
            player:RPC('Notification', ('~r~Action impossible~s~ : %s est déjà équipé sur cette arme !'):format(itemLabel))
            return
        end

        if IS_GTA5 then
            local weaponComponents = weapon:GetComponents()

            for i = 1, #weaponComponents do
                local otherWeaponComponent = weaponComponents[i]

                if otherWeaponComponent.attachBone == component.attachBone then
                    local otherWeaponComponentItemName = otherWeaponComponent.hashKey:lower()

                    if otherWeaponComponentItemName ~= componentItemName then
                        weaponItem:SetExtra(('cs:%s'):format(otherWeaponComponentItemName), nil)
                    end
                end
            end
        elseif IS_RDR3 then
        end

        invItem:Remove(1)
        weaponItem:SetExtra(extraKey, true)
    end

    if IS_SERVER then
        item:Action('use', 'Utiliser', nil, onUse)
        universalItem:Action('use', 'Utiliser', nil, onUse)
    end
end
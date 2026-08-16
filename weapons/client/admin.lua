--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ WEAPONS ADMIN MENU ]] --
-- Admin > Gestion du serveur > Gestion des armes. Everything is derived from
-- the shared weapon registry and the synced overrides, the server is only
-- contacted to save.
--
-- Fields always show their effective value. Only the ones the admin actually
-- edits land in the draft and get persisted, the rest keep following
-- m.GetWeaponDefaultParameters and pick up future changes to it.

---@class CWeapons : SHWeapons
local m = iAm('weapons')

---@type CFGWeapons
local CFG = m:CFG()

---@type CAdmin
local adminMod = Modules.Get('admin')

-- Only groups worth browsing on their own, everything else lands in "Autre".
---@type table<string, string>
local WEAPON_GROUP_LABELS = {}

if IS_GTA5 then
    WEAPON_GROUP_LABELS = {
        ['group_melee'] = 'Corps à corps',
        ['group_pistol'] = 'Pistolets',
        ['group_smg'] = 'Pistolets-mitrailleurs',
        ['group_rifle'] = 'Fusils d\'assaut',
        ['group_mg'] = 'Mitrailleuses',
        ['group_shotgun'] = 'Fusils à pompe',
        ['group_sniper'] = 'Fusils de précision',
        ['group_heavy'] = 'Armes lourdes',
        ['group_thrown'] = 'Armes de jet'
    }
elseif IS_RDR3 then
    WEAPON_GROUP_LABELS = {
        ['group_melee'] = 'Corps à corps',
        ['group_bow'] = 'Arcs',
        ['group_pistol'] = 'Pistolets',
        ['group_revolver'] = 'Revolvers',
        ['group_repeater'] = 'Armes à répétition',
        ['group_rifle'] = 'Fusils',
        ['group_shotgun'] = 'Fusils à pompe',
        ['group_sniper'] = 'Fusils de précision',
        ['group_thrown'] = 'Armes de jet'
    }
end

local OTHER_GROUP_LABEL <const> = 'Autre'
local MAX_SEARCH_RESULTS <const> = 50

local carriableWeapons = {}
local listedWeapons = {}
local listedWeaponsChanged = false

---@type WeaponGTA5|WeaponRDR3
local currentWeapon
-- Effective values, what the menu displays and edits.
---@type table
local currentValues
-- Code defaults, restored by the per field reset.
---@type table
local currentDefaults
-- Only the fields the admin touched, sent as-is to the server on save.
---@type table
local currentDraft

local function getWeaponName(weapon)
    return weapon:GetName() or weapon.hashKey
end

adminMod:OnStarted(function()
    ---@type xMenu
    local weaponsMenu = SEED.Classes.xMenu('admin_weapons_management', 'Gestion des armes', 'Catégories d\'armes')

    ---@type xMenu
    local weaponsListMenu = SEED.Classes.xMenu('admin_weapons_list', 'Armes', 'Liste des armes')

    ---@type xMenu
    local weaponMenu = SEED.Classes.xMenu('admin_weapon_parameters', 'Arme', 'Paramètres de l\'arme')

    ---@type xMenu
    local blockedInputMenu = SEED.Classes.xMenu('admin_weapon_blocked_input', 'Contrôles bloqués', 'Contrôles désactivés arme en main')

    --[[ WEAPONS LIST ]] --

    local function openWeaponsList(fromMenu, label, weapons)
        listedWeapons = weapons
        listedWeaponsChanged = true

        weaponsListMenu.label = label
        weaponsListMenu.description = ('%i arme(s)'):format(#weapons)

        -- Searching from a list reopens that same list: switching a menu onto
        -- itself would make it its own parent and trap the back navigation.
        if fromMenu == weaponsListMenu then
            fromMenu = weaponsMenu
        end

        fromMenu:SwitchTo(weaponsListMenu)
    end

    local function openSearch(fromMenu)
        local inputBox = SEED.Classes.InputBox('Rechercher une arme', { maxCharacters = 40 })
        if not inputBox then
            return
        end

        inputBox:on('confirmed', function(result)
            inputBox:Close()

            if type(result) ~= 'string' or result == '' or not fromMenu:IsVisible() then
                return
            end

            local search = result:lower()
            local matches = {}

            for i = 1, #carriableWeapons do
                local weapon = carriableWeapons[i]

                if getWeaponName(weapon):lower():find(search, 1, true) or weapon.hashKey:find(search, 1, true) then
                    matches[#matches + 1] = weapon

                    if #matches >= MAX_SEARCH_RESULTS then
                        break
                    end
                end
            end

            if #matches == 0 then
                GAME.Notification('~r~Aucune arme ne correspond à cette recherche.')
                return
            end

            openWeaponsList(fromMenu, ('Recherche : %s'):format(result), matches)
        end)
    end

    local function addSearchButton(menu)
        menu:AddButton('Rechercher une arme'):SetIcon('fa-regular fa-magnifying-glass'):on('buttonPress', function()
            openSearch(menu)
        end)
    end

    weaponsListMenu:on('beforeOpening', function()
        weaponsListMenu:Reset(not listedWeaponsChanged)
        listedWeaponsChanged = false

        addSearchButton(weaponsListMenu)

        for i = 1, #listedWeapons do
            local weapon = listedWeapons[i]

            weaponsListMenu:AddButton(getWeaponName(weapon), weapon.hashKey)
                :SetRightText(m.WeaponsParametersOverrides[weapon.hashKey] and 'Modifiée' or '')
                :on('buttonPress', function()
                    currentWeapon = weapon
                    currentDefaults = m.GetWeaponDefaultParameters(weapon)
                    currentDraft = table.clone(m.WeaponsParametersOverrides[weapon.hashKey] or {})
                    currentValues = table.clone(weapon.parameters)
                    currentValues.blockedInput = currentValues.blockedInput and table.clone(currentValues.blockedInput) or {}

                    weaponMenu.label = getWeaponName(weapon)
                    weaponMenu.description = weapon.hashKey

                    weaponsListMenu:SwitchTo(weaponMenu)
                end)
        end

        weaponsListMenu:Refresh()
    end)

    --[[ ROOT MENU ]] --

    weaponsMenu:on('beforeOpening', function()
        weaponsMenu:Reset(true)
        addSearchButton(weaponsMenu)

        table.wipe(carriableWeapons)

        for _, weapon in pairs(m.Weapons) do
            if m.IsWeaponCarriable(weapon) then
                carriableWeapons[#carriableWeapons + 1] = weapon
            end
        end

        table.sort(carriableWeapons, function(a, b)
            return getWeaponName(a) < getWeaponName(b)
        end)

        local weaponsPerLabel = {}
        local groupLabels = {}

        for i = 1, #carriableWeapons do
            local weapon = carriableWeapons[i]
            local groupLabel = WEAPON_GROUP_LABELS[weapon.group] or OTHER_GROUP_LABEL

            if not weaponsPerLabel[groupLabel] then
                weaponsPerLabel[groupLabel] = {}
                groupLabels[#groupLabels + 1] = groupLabel
            end

            local groupWeapons = weaponsPerLabel[groupLabel]
            groupWeapons[#groupWeapons + 1] = weapon
        end

        table.sort(groupLabels, function(a, b)
            if a == OTHER_GROUP_LABEL or b == OTHER_GROUP_LABEL then
                return b == OTHER_GROUP_LABEL
            end

            return a < b
        end)

        for i = 1, #groupLabels do
            local groupLabel = groupLabels[i]
            local groupWeapons = weaponsPerLabel[groupLabel]

            weaponsMenu:AddButton(('%s (%i)'):format(groupLabel, #groupWeapons)):SetRightText('➤'):on('buttonPress', function()
                openWeaponsList(weaponsMenu, groupLabel, groupWeapons)
            end)
        end

        weaponsMenu:Refresh()
    end)

    --[[ BLOCKED INPUT SUBMENU ]] --

    local function populateBlockedInputMenu()
        local blockedInput = currentValues.blockedInput

        blockedInputMenu:Reset()

        blockedInputMenu:AddButton('Ajouter un contrôle'):SetIcon('fa-regular fa-plus'):on('buttonPress', function()
            if #blockedInput >= m.MAX_BLOCKED_INPUTS then
                GAME.Notification(('~r~%i contrôles bloqués au maximum.'):format(m.MAX_BLOCKED_INPUTS))
                return
            end

            local inputBox = SEED.Classes.InputBox('Identifiant du contrôle', { type = 'number' })
            if not inputBox then
                return
            end

            inputBox:on('confirmed', function(result)
                inputBox:Close()

                local inputId = tonumber(result)
                if not inputId or inputId ~= math.floor(inputId) or inputId < 0 or inputId > m.MAX_INPUT_ID then
                    GAME.Notification('~r~Identifiant de contrôle invalide.')
                    return
                end

                if Utils.Table.Has(blockedInput, inputId) then
                    GAME.Notification('~r~Ce contrôle est déjà bloqué.')
                    return
                end

                blockedInput[#blockedInput + 1] = inputId
                currentDraft.blockedInput = blockedInput
                populateBlockedInputMenu()
            end)
        end)

        -- The menu is rebuilt after every change, so i always matches the entry
        -- the button was created for.
        for i = 1, #blockedInput do
            blockedInputMenu:AddButton(('Contrôle %i'):format(blockedInput[i]), 'Appuyez pour retirer ce contrôle'):on('buttonPress', function()
                table.remove(blockedInput, i)
                currentDraft.blockedInput = blockedInput
                populateBlockedInputMenu()
            end)
        end

        blockedInputMenu:Refresh()
    end

    -- Backing out re-emits beforeOpening on the weapon menu, which rebuilds it
    -- from the draft, so there is nothing to refresh here.
    blockedInputMenu:on('beforeOpening', function(preventOpening)
        if not currentValues then
            preventOpening()
            return
        end

        populateBlockedInputMenu()
    end)

    --[[ WEAPON PARAMETERS MENU ]] --

    local function addToggleField(field, label, description)
        weaponMenu:AddCheckbox(label, currentValues[field], description):on('checkboxChange', function(checked)
            currentValues[field] = checked
            currentDraft[field] = checked
        end)
    end

    local function addValueField(field, label, description)
        local fieldCfg = m.WeaponParameterFields[field]
        local item = weaponMenu:AddButton(label, description)

        local function refresh()
            local value = currentValues[field]
            item:SetRightText(value ~= nil and tostring(value) or 'Aucun')
        end

        item:on('buttonPress', function()
            -- Text even for numbers: a number input turns an empty field into 0,
            -- which is a valid value here and so cannot mean "clear".
            local inputBox = SEED.Classes.InputBox(label, {
                maxCharacters = fieldCfg.maxLength,
                placeholder = 'Vide pour réinitialiser',
                text = currentValues[field]
            })

            if not inputBox then
                return
            end

            inputBox:on('confirmed', function(result)
                inputBox:Close()

                local value = nil

                if result ~= '' then
                    local input = result

                    if fieldCfg.type == 'number' then
                        input = tonumber(result)
                    end

                    value = m.SanitizeWeaponParameter(field, input)

                    if value == nil then
                        GAME.Notification(('~r~Valeur invalide, attendu %s.'):format(fieldCfg.type == 'number'
                            and ('un nombre entre %s et %s'):format(fieldCfg.min, fieldCfg.max)
                            or ('%i caractères maximum'):format(fieldCfg.maxLength)))
                        return
                    end
                end

                currentValues[field] = value == nil and currentDefaults[field] or value
                currentDraft[field] = value
                refresh()
            end)
        end)

        refresh()
    end

    local function saveWeapon(draft)
        local weaponHashKey = currentWeapon.hashKey

        m:EmitServerCb('admin:saveWeaponParameters', function(errorCode)
            if errorCode then
                GAME.Notification(('~r~%s'):format(CFG.Errors[errorCode] or CFG.Errors[0x1]))
                return
            end

            -- Applied right away, the broadcast will confirm it shortly after.
            m.SetWeaponParametersOverrides(weaponHashKey, draft and next(draft) and draft or nil)

            GAME.Notification(draft and 'Paramètres de l\'arme ~g~sauvegardés !' or 'Paramètres de l\'arme ~g~réinitialisés !')

            if weaponMenu:IsVisible() then
                weaponMenu:Show(false)
            end
        end, weaponHashKey, draft)
    end

    weaponMenu:on('beforeOpening', function(preventOpening)
        -- xMenu can restore a previously opened submenu on its own, so this can
        -- fire without a weapon having been picked first.
        if not currentValues then
            preventOpening()
            return
        end

        -- Every weapon produces the same item layout, keeping the index avoids
        -- losing the cursor when coming back from the blocked input submenu.
        weaponMenu:Reset(true)

        addValueField('recoil', 'Recul', 'Amplitude du tremblement de recul appliquée pendant le tir.')
        addValueField('damageModifier', 'Multiplicateur de dégâts', '1 = dégâts d\'origine, 0 = aucun dégât.')

        addToggleField('anim', 'Animation d\'équipement', 'Joue l\'animation d\'intimidation à l\'équipement et au rangement.')
        addToggleField('infiniteAmmo', 'Munitions infinies')
        addToggleField('safezoneAllowed', 'Autorisée en SafeZone', 'Prend effet au prochain équipement de l\'arme.')

        weaponMenu:AddButton('Contrôles bloqués', 'Contrôles désactivés lorsque l\'arme est en main.')
            :SetRightText(#currentValues.blockedInput > 0 and table.concat(currentValues.blockedInput, ', ') or 'Aucun')
            :on('buttonPress', function()
                weaponMenu:SwitchTo(blockedInputMenu)
            end)

        addValueField('icon', 'Icône', 'Identifiant de l\'icône affichée dans l\'inventaire.')
        addToggleField('canRemove', 'Peut être jetée / donnée',
            'Détermine aussi le poids de l\'arme et l\'existence de son plan. Désactiver ne supprime pas un plan déjà créé, un redémarrage est nécessaire.')

        weaponMenu:AddButton('Sauvegarder'):SetIcon('fa-regular fa-floppy-disk'):on('buttonPress', function()
            saveWeapon(currentDraft)
        end)

        weaponMenu:AddButton('Réinitialiser l\'arme', 'Annule toutes les modifications enregistrées pour cette arme.')
            :SetIcon('fa-regular fa-arrow-rotate-left')
            :on('buttonPress', function()
                saveWeapon(nil)
            end)

        weaponMenu:Refresh()
    end)

    weaponMenu:on('close', function(_, nextMenu)
        if nextMenu ~= blockedInputMenu then
            ---@diagnostic disable-next-line: cast-local-type
            currentWeapon, currentValues, currentDefaults, currentDraft = nil, nil, nil, nil
        end
    end)

    adminMod.adminServerManagementMenu:AddButton('Gestion des armes'):SetRightText('➤'):SetIcon('fa-regular fa-gun'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_weapons') then
            GAME.Notification('Vous n\'avez ~r~pas la permission requise.')
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(weaponsMenu)
    end)
end)

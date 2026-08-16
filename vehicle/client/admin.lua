--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle
local m = iAm('vehicle')

---@type CFGVehicle
local CFG = m:CFG()

---@type CAdmin
local adminMod = Modules.Get('admin')

---@type SHEconomy
local eco = Modules.Get('economy')

local currentVehicle = nil

local vehiclesListDirty = false

adminMod:OnStarted(function()
    ---@type xMenu
    local vehiclesMenu = SEED.Classes.xMenu('admin_vehicles_management', 'Gestion des véhicules', 'Catégories disponibles')

    ---@type xMenu
    local pickCategoryMenu = SEED.Classes.xMenu('admin_vehicles_pick_category', 'Choisir une catégorie', 'Catégories disponibles')

    pickCategoryMenu:on('close', function()
        currentVehicle = nil
    end)

    -- Sort categories per name
    local categories = {
        { id = nil, label = 'Aucune' }
    }

    for id, category in pairs(CFG.VehicleCategories) do
        categories[#categories + 1] = { id = id, label = category.label }
    end

    table.sort(categories, function(a, b)
        return a.label < b.label
    end)

    for i = 1, #categories do
        local category = categories[i]

        ---@type xMenu
        local categoryMenu = SEED.Classes.xMenu('admin_vehicles_management_' .. (category.id or 'none'), category.label, 'Véhicules disponibles')
        vehiclesMenu:AddSubmenu(categoryMenu)

        categoryMenu:on('close', function(triggeredByPlayer, _)
            if not triggeredByPlayer then
                return
            end

            adminMod.DisablePreview()
        end)

        pickCategoryMenu:AddButton(category.label):on('buttonPress', function()
            m:EmitServerCb('admin:editVehicleCategory', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(CFG.Errors[errorCode]))
                    return
                end

                vehiclesListDirty = true
                pickCategoryMenu:Show(false)
            end, currentVehicle.model, category.id)
        end)

        categoryMenu:on('beforeOpening', function()
            categoryMenu:Reset()

            -- Sort category vehicles per name
            local allVehicles = m.GetAllVehicles(vehiclesListDirty)
            vehiclesListDirty = false

            local categoryVehicles = {}

            for j = 1, #allVehicles do
                local vehicle = allVehicles[j]
                if vehicle.category ~= category.id then
                    goto continue
                end

                vehicle.name = SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or 'Inconnu'
                categoryVehicles[#categoryVehicles + 1] = vehicle
                ::continue::
            end

            table.sort(categoryVehicles, function(a, b)
                return a.name < b.name
            end)

            -- Add vehicles to menu
            for j = 1, #categoryVehicles do
                local vehicle = categoryVehicles[j]

                local localizedPrice <const> = eco.SLA(vehicle.price, eco.AT.MIXED, 'cash', true)
                local vehicleBtn <const> = categoryMenu:AddList(('%s (%s)'):format(vehicle.name, localizedPrice), { 'Modifier prix', 'Modifier catégorie' })

                local vehicleCategoryCfg = vehicle.category and CFG.VehicleCategories[vehicle.category] or nil
                local categoryLabel = vehicleCategoryCfg and vehicleCategoryCfg.label or 'Aucune'
                vehicleBtn:SetDescription(('Model: %s\nCatégorie de vente: %s'):format(vehicle.model, categoryLabel))

                local actionIndex = 1

                vehicleBtn:on('hovered', function()
                    adminMod.SetPreviewEntity(rageE.EntityType.Vehicle, ujoaat(vehicle.model))
                end)

                vehicleBtn:on('listChange', function(listIndex)
                    actionIndex = listIndex
                end)

                vehicleBtn:on('buttonPress', function()
                    if actionIndex == 1 then
                        local inputBox = SEED.Classes.InputBox('Prix d\'usine', { type = 'number' })

                        inputBox:on('confirmed', function(result)
                            inputBox:Close()

                            if result <= 0 then return end

                            local unscaledPrice <const> = eco.USA(result, eco.AT.MIXED)

                            m:EmitServerCb('admin:editVehiclePrice', function(errorCode)
                                if errorCode then
                                    GAME.Notification(i18n(CFG.Errors[errorCode]))
                                    return
                                end

                                vehicle.price = unscaledPrice
                                vehicleBtn:SetText(('%s (%s)'):format(vehicle.name, SEED.LocalizeCurrency(result, 'cash', true)))
                                GAME.Notification('Prix d\'usine ~g~modifié avec succès !')
                            end, vehicle.model, unscaledPrice)
                        end)
                    elseif actionIndex == 2 then
                        currentVehicle = vehicle
                        categoryMenu:SwitchTo(pickCategoryMenu)
                    end
                end)
            end

            categoryMenu:Refresh()
        end)
    end

    adminMod.adminServerManagementMenu:AddButton('Gestion des véhicules'):SetRightText('➤'):SetIcon('fa-regular fa-car'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_vehicles') then
            GAME.Notification('Vous n\'avez ~r~pas la permission requise.')
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(vehiclesMenu)
    end)
end)
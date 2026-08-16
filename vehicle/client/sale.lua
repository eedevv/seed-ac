--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

---@class CVehicle : SHVehicle
local m = iAm('vehicle')
---@type CFGVehicle
local CFG = m:CFG()

---@type CTargetSelection
local targetSelection = Modules.Get('target-selection')

---@type CPayment
local paymentGateway = Modules.Get('payment-gateway-gta5')

AddEventHandler(m:EventFormatter('sellVehicle'), function(data)
    local vehicleState = Entity(data.entity).state

    local vehicleIdentifier = vehicleState.identifier
    if not vehicleIdentifier then
        GAME.Notification('Ce véhicule ne vous appartient pas.')
        return
    end

    local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(vehicleIdentifier)
    if not ownedVehicle then
        GAME.Notification('Ce véhicule ne vous appartient pas.')
        return
    end

    if ownedVehicle.purchaseOrigin == m.OwnedVehiclePurchaseOrigin.IG_SHOP then
        GAME.Notification('Vous ne pouvez pas échanger un véhicule acheté en boutique !')
        return
    end

    targetSelection.StartSelection(false, true, function(selectedPlayer, selectedPlayerServerId)
        Wait(100)
        local inputBox = SEED.Classes.InputBox('Prix', { type = 'number' })

        inputBox:on('confirmed', function(price)
            m:EmitServer('sellVehicleToPlayer', vehicleIdentifier, selectedPlayerServerId, price)
            inputBox:Close()
        end)
    end, nil, 'Veuillez sélectionner une personne à qui céder votre véhicule.')
end)

m:OnNet('askForVehicleSale', function(price)
    GAME.ChoiceNotification('Vente de véhicule', 'Proposition', ('Quelqu\'un souhaite vous vendre un véhicule pour ~g~%s'):format(SEED.LocalizeCurrency(price, 'cash', true)), 'CHAR_CARSITE', nil, function()
        if price > 0 then
            paymentGateway.OpenPaymentMenu(price, true, nil, function(paymentMethod)
                if not paymentMethod then return end
                m:EmitServer('acceptVehicleSale', paymentMethod)
            end, true)
        else
            m:EmitServer('acceptVehicleSale')
        end
    end, function()
        m:EmitServer('denyVehicleSale')
    end)
end)
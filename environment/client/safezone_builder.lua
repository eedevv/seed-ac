--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironmentGTA5
local m = iAm("environment")

---@type CAdmin
local adminMod = Modules.Get('admin')

local shouldDrawSafeZone = false

local currentSafeZones = nil
local currentSafeZone = nil

local function drawSafeZone()
    if not currentSafeZone then
        return
    end

    m:ThreadNow(function()
        while shouldDrawSafeZone do
            DrawGlowSphere(currentSafeZone.coords.x, currentSafeZone.coords.y, currentSafeZone.coords.z, currentSafeZone.range, 227, 127, 227, 0.4, false, true)
            Wait(0)
        end
    end)
end 

adminMod:OnStarted(function()
    local menu = SEED.Classes.xMenu('safezone_management', 'Gestion des SafeZones', i18nU('available_actions'))
    local editorMenu = SEED.Classes.xMenu('safezone_edit', 'Modifier une SafeZone', i18nU('available_actions'))
    local creationMenu = SEED.Classes.xMenu('safezone_create', 'Créer une SafeZone', i18nU('available_actions'))

    menu:on('beforeOpening', function()
        menu:Reset()

        currentSafeZones = table.clone(m.safeZones)

        menu:AddButton('Créer une SafeZone'):SetIcon('fa-regular fa-plus-circle'):on('buttonPress', function()
            menu:SwitchTo(creationMenu)
        end)

        menu:AddButton('Accéder à la SafeZone la plus proche'):on('buttonPress', function()
            local coords = CPlayer().Coords
            local minDistance = 10000.0

            if not currentSafeZones then
                GAME.Notification('Aucune SafeZone trouvée')
                return
            end

            for i = 1, #currentSafeZones do
                local dist = #(currentSafeZones[i].coords - coords)

                if dist < minDistance then
                    minDistance = dist
                    currentSafeZone = currentSafeZones[i]
                end
            end

            if not currentSafeZone then
                GAME.Notification('Aucune SafeZone trouvée')
                return
            end

            menu:SwitchTo(editorMenu)
        end):SetIcon('fa-regular fa-earth-europe')

        if currentSafeZones then
            for i = 1, #currentSafeZones do
                local safeZone = currentSafeZones[i]

                local streetHash <const> = GAME.GetStreetNameAtCoord(safeZone.coords)
                local streetName <const> = GAME.GetStreetNameFromHashKey(streetHash)
                
                local btn = menu:AddButton(('SafeZone %s'):format(streetName)):on('buttonPress', function()
                    currentSafeZone = table.clone(safeZone)
                    menu:SwitchTo(editorMenu)
                end)
                
                btn:SetRightText(safeZone.active and 'Active' or 'Inactive')
    
                --btn:on('hovered', function()
                    -- Change glow sphere color
                --end)
            end
        end
    end)

    menu:on('close', function()
        shouldDrawSafeZone = false
    end)

    editorMenu:on('open', function()
        shouldDrawSafeZone = true
        drawSafeZone()
    end)

    editorMenu:on('beforeOpening', function()
        editorMenu:Reset()

        editorMenu:AddButton('Se téléporter'):on('buttonPress', function()
            GAME.Teleport(CPlayer().Ped, currentSafeZone.coords)
        end):SetIcon('fa-regular fa-person-to-portal')

        editorMenu:AddButton('Définir position', 'Met les coordonnées du centre de la SafeZone sur votre position'):on('buttonPress', function()
            currentSafeZone.coords = CPlayer().Coords
            currentSafeZone.edited = true
        end):SetIcon('fa-regular fa-location-arrow')

        local rangeBtn = editorMenu:AddButton('Changer le rayon', 'Change le rayon de la SafeZone (défaut : 50)')
        rangeBtn:SetRightText(('%.2f'):format(currentSafeZone.range))
        rangeBtn:SetIcon('fa-regular fa-ruler')

        rangeBtn:on('buttonPress', function()
            local inputBox = SEED.Classes.InputBox('Rayon', { type = 'number', placeholder = 50.0 })

            inputBox:on('confirmed', function(result)
                if not tofloat(result) or result <= 0.0 then
                    GAME.Notification('Veuillez entrer un nombre valide')
                    return
                end

                inputBox:Close()
                currentSafeZone.range = result
                currentSafeZone.edited = true

                rangeBtn:SetRightText(('%.2f'):format(currentSafeZone.range))
            end)
        end)

        editorMenu:AddCheckbox('Activer', currentSafeZone.active):on('checkboxChange', function(checked)
            currentSafeZone.active = checked
            currentSafeZone.edited = true
        end):SetIcon('fa-regular fa-toggle-on')

        editorMenu:AddButton('Sauvegarder'):on('buttonPress', function()
            if not currentSafeZone.edited then
                GAME.Notification('Aucune modification à sauvegarder')
                return
            end

            currentSafeZone.edited = false
            m:EmitServer('updateSafezone', currentSafeZone)
            -- TODO: Proper fix
            Wait(250)
            editorMenu:Show(false)
        end):SetIcon('fa-regular fa-floppy-disk')

        editorMenu:AddButton('SUPPRIMER'):on('buttonPress', function()
            m:EmitServer('deleteSafezone', currentSafeZone.id)
            -- TODO: Proper fix
            Wait(250)
            editorMenu:Show(false)
        end):SetIcon('fa-regular fa-triangle-exclamation')
    end)

    editorMenu:on('close', function()
        shouldDrawSafeZone = false
    end)

    creationMenu:on('open', function()
        shouldDrawSafeZone = true
        drawSafeZone()
    end)

    creationMenu:on('beforeOpening', function()
        creationMenu:Reset()

        currentSafeZone = {
            coords = CPlayer().Coords,
            range = 50.0,
            active = true
        }

        creationMenu:AddButton('Se téléporter'):on('buttonPress', function()
            GAME.Teleport(CPlayer().Ped, currentSafeZone.coords)
        end):SetIcon('fa-regular fa-person-to-portal')

        creationMenu:AddButton('Définir position', 'Met les coordonnées du centre de la SafeZone sur votre position'):on('buttonPress', function()
            currentSafeZone.coords = CPlayer().Coords 
        end):SetIcon('fa-regular fa-location-arrow')

        local rangeBtn = creationMenu:AddButton('Changer le rayon', 'Change le rayon de la SafeZone (défaut : 50)')
        rangeBtn:SetRightText(('%.2f'):format(currentSafeZone.range))
        rangeBtn:SetIcon('fa-regular fa-ruler')

        rangeBtn:on('buttonPress', function()
            local inputBox = SEED.Classes.InputBox('Rayon', { type = 'number', placeholder = 50.0 })

            inputBox:on('confirmed', function(result)
                if not tofloat(result) or result <= 0.0 then
                    GAME.Notification('Veuillez entrer un nombre valide')
                    return
                end

                inputBox:Close()
                currentSafeZone.range = result

                rangeBtn:SetRightText(('%.2f'):format(currentSafeZone.range))
            end)
        end)

        creationMenu:AddCheckbox('Activer', currentSafeZone.active):on('checkboxChange', function(checked)
            currentSafeZone.active = checked
        end):SetIcon('fa-regular fa-toggle-on')

        creationMenu:AddButton('Valider la création'):on('buttonPress', function()
            m:EmitServer('createSafezone', currentSafeZone)
            -- TODO: Proper fix
            Wait(250)
            creationMenu:Show(false)
        end):SetIcon('fa-regular fa-hexagon-plus')
    end)

    creationMenu:on('close', function()
        shouldDrawSafeZone = false
    end)

    adminMod.adminServerManagementMenu:AddButton('Gestion des safezones'):SetRightText("➤"):SetIcon('fa-regular fa-shield-halved'):on('buttonPress', function()
        adminMod.adminServerManagementMenu:SwitchTo(menu)
    end)
end)

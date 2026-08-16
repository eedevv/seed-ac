--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local adminMod = Modules.Get('admin')

local player = CPlayer()

---@type xMenu
local teleportPointsManagementMenu, manageTeleportPointsMenu, createTeleportPointMenu

local teleportPointCreationData = {}
local currentData = nil
local forceNextRefreshTypeId = nil

local creationErrors = {
    [0x1] = "~r~Veuillez définir les coordonnées d'entrée et de sortie du point de téléportation",
    [0x2] = "~r~Veuillez ajouter au moins 2 étages à l'ascenseur"
}

local function doesPointExists(identifier)
    if not identifier then
        return false
    end

    for _, pointData in pairs(m.createdTeleportPoints) do
        for i = 1, #pointData do
            if pointData[i].name == identifier or pointData[i].id == identifier then
                return true
            end
        end
    end

    return false
end

local function formatCoordsToString(coords)
    return string.format('X: %.2f, Y: %.2f, Z: %.2f', coords.x, coords.y, coords.z)
end

local function resetTeleportPointCreationData(typeId)
    local id, name, data = nil, nil, {}
    if currentData then
        id = currentData.id
        name = currentData.name
        data = currentData.data
    end

    if typeId == m.TeleportPointTypes.TP then
        teleportPointCreationData = {
            type = typeId,
            name = name,
            entryCoords = data[1],
            exitCoords = data[2],
            withVehicles = data[3] or false,
            onewayIdx = data[4]
        }
    else
        teleportPointCreationData = {
            type = m.TeleportPointTypes.ELEVATOR,
            name = name,
            floors = data
        }
    end

    teleportPointCreationData.id = id
    currentData = nil
end

local function enterCustomCoords()
    local prom = promise.new()
    local coords = {}

    local list = { "x", "y", "z" }
    local index = 1

    local function askNext()
        local coordType = list[index]

        local box = SEED.Classes.InputBox("Coordonnée " .. coordType:upper(), {
            type = "number",
            minCharacters = 1,
            maxCharacters = 10
        })

        box:on('confirmed', function(value)
            box:Close()

            coords[coordType] = tonumber(value)
            index = index + 1

            if index > #list then
                prom:resolve(vector3(coords.x, coords.y, coords.z)) --force vector3 type for mongodb serialization
            else
                askNext()
            end
        end)

        box:on('cancelled', function()
            prom:resolve(nil)
        end)
    end

    askNext()

    return Citizen.Await(prom)
end

local function isCurrentCreationDataValid()
    if teleportPointCreationData.type == m.TeleportPointTypes.TP then
        if not teleportPointCreationData.entryCoords or not teleportPointCreationData.exitCoords then
            return false, 0x1
        end
    else
        if #teleportPointCreationData.floors < 2 then
            return false, 0x2
        end
    end

    return true
end

local function validateButtonHandler()
    local isValid, errCode = isCurrentCreationDataValid()
    if not isValid then
        GAME.Notification(creationErrors[errCode])
        return
    end

    if doesPointExists(teleportPointCreationData.id) then
        m:EmitServer('updateTeleportPoint', teleportPointCreationData)
    else
        m:EmitServer('createTeleportPoint', teleportPointCreationData)
    end

    teleportPointCreationData = {}
    createTeleportPointMenu:Show(false)
end

local function deleteButtonHandler()
    m:EmitServer('removeTeleportPoint', teleportPointCreationData.type, teleportPointCreationData.id)
    teleportPointCreationData = {}
    createTeleportPointMenu:SwitchTo(teleportPointsManagementMenu)
end

local function populateTeleportPointCreationMenu()
    local pointNameButton = createTeleportPointMenu:AddButton("Nom", ""):SetRightText(teleportPointCreationData.name or "Non défini")
    pointNameButton:SetDescription(not teleportPointCreationData.name and "Définissez le nom du point de téléportation" or nil)

    pointNameButton:on('buttonPress', function()
        local inputBox = SEED.Classes.InputBox('Nom du point de téléportation', { minCharacters = 1, maxCharacters = 50 })
        inputBox:on('confirmed', function(result)
            teleportPointCreationData.name = result
            pointNameButton:SetRightText(result)
            createTeleportPointMenu:Refresh()
            inputBox:Close()
        end)
    end)

    local tpPointEntryCoordsListIndex = 1
    local tpPointEntryCoordsList = createTeleportPointMenu:AddList('Entrée', {"Position actuelle", "Position custom"}, "Définir les coordonnées de l'entrée", tpPointEntryCoordsListIndex)

    tpPointEntryCoordsList:SetRightText(not teleportPointCreationData.entryCoords and 'Non défini' or nil)
    tpPointEntryCoordsList:SetDescription(teleportPointCreationData.entryCoords and formatCoordsToString(teleportPointCreationData.entryCoords) or 'Définissez les coordonnées de l\'entrée')

    tpPointEntryCoordsList:on('listChange', function(newIndex)
        tpPointEntryCoordsListIndex = newIndex
    end)

    tpPointEntryCoordsList:on('buttonPress', function()
        local coords
        if tpPointEntryCoordsListIndex == 1 then
            coords = player.Coords
        else
            coords = enterCustomCoords()
            if not coords then
                return
            end
        end

        tpPointEntryCoordsList:SetRightText(nil)
        tpPointEntryCoordsList:SetDescription(formatCoordsToString(coords))
        teleportPointCreationData.entryCoords = coords
    end)

    local tpPointExitCoordsListIndex = 1
    local tpPointExitCoordsList = createTeleportPointMenu:AddList('Sortie', {"Position actuelle", "Position custom"}, "Définir les coordonnées de l'entrée", tpPointExitCoordsListIndex):SetRightText('Non défini')

    tpPointExitCoordsList:SetRightText(not teleportPointCreationData.exitCoords and 'Non défini' or nil)
    tpPointExitCoordsList:SetDescription(teleportPointCreationData.exitCoords and formatCoordsToString(teleportPointCreationData.exitCoords) or 'Définissez les coordonnées de la sortie')

    tpPointExitCoordsList:on('listChange', function(newIndex)
        tpPointEntryCoordsListIndex = newIndex
    end)

    tpPointExitCoordsList:on('buttonPress', function()
        local coords
        if tpPointEntryCoordsListIndex == 1 then
            coords = player.Coords
        else
            coords = enterCustomCoords()
            if not coords then
                return
            end
        end

        tpPointExitCoordsList:SetRightText(nil)
        tpPointExitCoordsList:SetDescription(formatCoordsToString(coords))
        teleportPointCreationData.exitCoords = coords
    end)

    local tpPointOneWayListIndex = teleportPointCreationData.onewayIdx and teleportPointCreationData.onewayIdx + 1 or  1
    local tpPointOneWayList = createTeleportPointMenu:AddList("Une seule voie", {"Désactivé", "Entrée", "Sortie"}, nil, tpPointOneWayListIndex)

    local function refreshTpPointOneWayListDescription()
        local current = not teleportPointCreationData.onewayIdx and "Désactivé" or teleportPointCreationData.onewayIdx == 1 and "Entrée" or "Sortie"
        tpPointOneWayList:SetDescription("Actuellement: " .. current)
        createTeleportPointMenu:Refresh()
    end

    refreshTpPointOneWayListDescription()

    tpPointOneWayList:on('listChange', function(listIndex)
        tpPointOneWayListIndex = listIndex
    end)

    tpPointOneWayList:on('buttonPress', function()
        if tpPointOneWayListIndex == 1 then
            teleportPointCreationData.onewayIdx = nil
        else
            teleportPointCreationData.onewayIdx = tpPointOneWayListIndex - 1
        end

        refreshTpPointOneWayListDescription()
    end)

    createTeleportPointMenu:AddCheckbox("Autoriser véhicules", teleportPointCreationData.withVehicles or false):on('checkboxChange', function(checked)
        teleportPointCreationData.withVehicles = checked
    end)

    if doesPointExists(teleportPointCreationData.id) then
        local deleteButton = createTeleportPointMenu:AddButton("Supprimer")
        deleteButton:on('buttonPress', deleteButtonHandler)
    end

    createTeleportPointMenu:AddButton("Valider", "Valider la création du point de téléportation"):on('buttonPress', validateButtonHandler)
end

local function populateElevatorCreationMenu()
    local validationButton, deleteButton
    local function stickValidationButtonToBottom(fn)
        if validationButton then
            validationButton:Remove()
        end

        if deleteButton then
            deleteButton:Remove()
        end

        if fn then
            fn()
        end

        if doesPointExists(teleportPointCreationData.id) then
            deleteButton = createTeleportPointMenu:AddButton("Supprimer")
            deleteButton:on('buttonPress', deleteButtonHandler)
        end

        validationButton = createTeleportPointMenu:AddButton("Valider", "Valider la création du point de téléportation"):on('buttonPress', validateButtonHandler)
        createTeleportPointMenu:Refresh()
    end

    local function addFloorMenuList(floor, i)
        local createdFloorListIndex = 1
        local createdFloorList = createTeleportPointMenu:AddList(floor.label, {"Supprimer", "Modifier"}, formatCoordsToString(floor.coords), createdFloorListIndex)
        createdFloorList:on('listChange', function(listIndex)
            createdFloorListIndex = listIndex
        end)

        createdFloorList:on('buttonPress', function()
            if createdFloorListIndex == 1 then
                stickValidationButtonToBottom(function()
                    table.remove(teleportPointCreationData.floors, i)
                    createdFloorList:Remove()
                end)
            else
                local coords = player.Coords
                local inputBox = SEED.Classes.InputBox('Nom de l\'étage', { minCharacters = 1, maxCharacters = 50, text = floor.label })
                inputBox:on('confirmed', function(result)
                    floor.label = result
                    floor.coords = coords

                    createdFloorList:SetText(result)
                    createdFloorList:SetDescription(formatCoordsToString(coords))
                    createTeleportPointMenu:Refresh()
                    inputBox:Close()
                end)
            end
        end)
    end

    local pointNameButton = createTeleportPointMenu:AddButton("Nom", ""):SetRightText(teleportPointCreationData.name or "Non défini")
    pointNameButton:on('buttonPress', function()
        local inputBox = SEED.Classes.InputBox('Nom du point de téléportation', { minCharacters = 1, maxCharacters = 50 })
        inputBox:on('confirmed', function(result)
            teleportPointCreationData.name = result
            pointNameButton:SetRightText(result)
            createTeleportPointMenu:Refresh()
            inputBox:Close()
        end)
    end)

    createTeleportPointMenu:AddButton("Ajouter un étage", "Enregistrer un nouvel étage aux coordonnées actuelles"):on('buttonPress', function()
        local coords = player.Coords
        local inputBox = SEED.Classes.InputBox('Nom de l\'étage', { minCharacters = 1, maxCharacters = 50 })
        inputBox:on('confirmed', function(result)
            local nIndex = #teleportPointCreationData.floors + 1
            local floorData = { coords = coords, label = result}
            teleportPointCreationData.floors[nIndex] = floorData
            addFloorMenuList(floorData, nIndex)

            stickValidationButtonToBottom(function()
                inputBox:Close()
            end)
        end)
    end)

    for i = 1, #teleportPointCreationData.floors do
        local floor = teleportPointCreationData.floors[i]
        addFloorMenuList(floor, i)
    end

    stickValidationButtonToBottom()
end

local function refreshTeleportPointsCreationMenu(typeId)
    createTeleportPointMenu:Reset()
    local tpPointTypeListIndex = typeId or 1
    resetTeleportPointCreationData(tpPointTypeListIndex)

    if doesPointExists(teleportPointCreationData.id) then
        createTeleportPointMenu:AddList("", {tpPointTypeListIndex == m.TeleportPointTypes.TP and "Point de téléportation" or "Ascenseur"}, "", 1)
        createTeleportPointMenu:AddButton("Se téléporter"):SetRightText('➤'):on('buttonPress', function()
            if tpPointTypeListIndex == m.TeleportPointTypes.TP then
                GAME.Teleport(player.Ped, teleportPointCreationData.entryCoords, { noOffset = true })
            else
                GAME.Teleport(player.Ped, teleportPointCreationData.floors[1].coords, { noOffset = true })
            end
        end)
    else
        local tpPointTypeList = createTeleportPointMenu:AddList("", {"Point de téléportation", "Ascenseur"}, "", tpPointTypeListIndex)
        tpPointTypeList:on('listChange', function(listIndex)
            refreshTeleportPointsCreationMenu(listIndex)
        end)
    end

    if tpPointTypeListIndex == 1 then
        populateTeleportPointCreationMenu()
    elseif tpPointTypeListIndex == 2 then
        populateElevatorCreationMenu()
    end

    createTeleportPointMenu:Refresh()
end

local function getStreetNameAtCoords(coords)
    local streetNameHash = GAME.GetStreetNameAtCoord(coords)
    return GAME.GetStreetNameFromHashKey(streetNameHash)
end

local function refreshTeleportPointsManagementMenu(typeId)
    manageTeleportPointsMenu:Reset()
    local tpPointTypeListIndex = typeId or 1
    local tpPointTypeList = manageTeleportPointsMenu:AddList("", {"Point de téléportation", "Ascenseur"}, "", tpPointTypeListIndex)
    tpPointTypeList:on('listChange', function(listIndex)
        refreshTeleportPointsManagementMenu(listIndex)
        manageTeleportPointsMenu:Refresh()
    end)

    local points = tpPointTypeListIndex == 1 and m.createdTeleportPoints.tp or m.createdTeleportPoints.elevator
    for i = 1, #points do
        local point = points[i]
        local firstCoords = tpPointTypeListIndex == 1 and point.data[1] or point.data[1].coords
        local pointDescription = tpPointTypeListIndex == 1 and formatCoordsToString(point.data[1]) or nil
        local pointButton = manageTeleportPointsMenu:AddButton(point.name or getStreetNameAtCoords(firstCoords), pointDescription)
        pointButton:on('buttonPress', function()
            currentData = point
            forceNextRefreshTypeId = tpPointTypeListIndex
            manageTeleportPointsMenu:SwitchTo(createTeleportPointMenu)
        end)
    end
end

local function getClosestTeleportPoint()
    local closestPoint, closestPointDist = nil, math.huge
    local playerCoords = player.Coords
    local createdPoints = m.createdTeleportPoints

    for i = 1, #createdPoints.tp do
        local point = createdPoints.tp[i]
        local entryDist, exitDist = #(playerCoords - point.data[1]), #(playerCoords - point.data[2])
        if entryDist < closestPointDist or exitDist < closestPointDist then
            closestPoint, closestPointDist = point, math.min(entryDist, exitDist)
        end
    end

    for i = 1, #createdPoints.elevator do
        local point = createdPoints.elevator[i]
        for j = 1, #point.data do
            local floorCoords = point.data[j].coords
            local dist = #(playerCoords - floorCoords)
            if dist < closestPointDist then
                closestPoint, closestPointDist = point, dist
            end
        end
    end

    return closestPoint
end

adminMod:OnStarted(function()
    teleportPointsManagementMenu = SEED.Classes.xMenu('admin_manage_teleport_points_menu', 'Points de téléportation', 'Gérer les points de téléportation')
    manageTeleportPointsMenu = SEED.Classes.xMenu('admin_teleport_points_management', 'Gestion des points de téléportation', 'Gérer les points de téléportation créés')
    createTeleportPointMenu = SEED.Classes.xMenu('admin_create_teleport_point', 'Créer un point de téléportation', 'Gérer les points de téléportation')

    teleportPointsManagementMenu:AddSubmenu(createTeleportPointMenu)
    teleportPointsManagementMenu:AddSubmenu(manageTeleportPointsMenu)
    teleportPointsManagementMenu:AddButton('Gérer le point le plus proche'):SetRightText('➤'):on('buttonPress', function()
        if not CPlayer.HasPermission('access_server_management_menu') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        local closestPoint = getClosestTeleportPoint()
        if not closestPoint then
            GAME.Notification("~r~Aucun point de téléportation à proximité")
            return
        end

        currentData = closestPoint
        forceNextRefreshTypeId = closestPoint.type

        teleportPointsManagementMenu:SwitchTo(createTeleportPointMenu)
    end)

    createTeleportPointMenu:on('beforeOpening', function()
        refreshTeleportPointsCreationMenu(forceNextRefreshTypeId)
        forceNextRefreshTypeId = nil
    end)

    manageTeleportPointsMenu:on('beforeOpening', function()
        refreshTeleportPointsManagementMenu()
    end)

    adminMod.adminServerManagementMenu:AddButton('Gérer les points de téléportation'):SetIcon('fa-solid fa-portal-exit'):SetRightText('➤'):on('buttonPress', function()
        if not CPlayer.HasPermission('access_server_management_menu') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(teleportPointsManagementMenu)
    end)
end)

--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local spawned = false

---@param lastPosition? vector3
---@return vector3
function SEED.DetermineSpawnCoords(lastPosition)
    local spawnCoords = nil
    local mapInfo = SEED.GetCurrentMapInfo()

    if not MATCH_PROJECT('squidgame') then
        if mapInfo.SpawnPoints then
            return lastPosition or mapInfo.SpawnPoints[1].coords
        end

        spawnCoords = lastPosition or mapInfo.SpawnCoords
    else
        spawnCoords = mapInfo.SpawnCoords
    end

    return spawnCoords
end

if IS_GTA5 then
    SEED.Global.MasksCFG = Utils.LoadJsonFile(CURRENT_RESOURCE, "shared/data/gta5/masks.json") or {[tostring(`mp_m_freemode_01`)] = {}, [tostring(`mp_f_freemode_01`)] = {}}
elseif IS_RDR3 then
    SEED.Global.DoorHashes = Utils.LoadJsonFile(CURRENT_RESOURCE, "shared/data/rdr3/doorHashes.json") or {}
end

SEED.Thread(function()
    AddTextEntry("UNKNOWN", "Inconnu")

    -- Create relation ship group used for shopkeeper peds
    if IS_RDR3 then
        local _, groupHash = AddRelationshipGroup('shopkeeper')
        SetRelationshipBetweenGroups(1, `PLAYER`, groupHash)
        SetRelationshipBetweenGroups(1, groupHash, `PLAYER`)
    end

    -- Sound preferences
    local defaultSoundsPreferencesCfg = GlobalCFG.DefaultSoundsPreferences
    local soundsVolumePreferenceKvpValue = GetResourceKvpString('gm_sounds_volume')
    local soundsVolumePreference = type(soundsVolumePreferenceKvpValue) == "string" and soundsVolumePreferenceKvpValue ~= "" and json.decode(soundsVolumePreferenceKvpValue)

    local soundTypesEnum = E.SoundTypes

    SEED.Global.SoundsVolumePreferences = {
        [soundTypesEnum.EFFECT] = soundsVolumePreference and soundsVolumePreference[soundTypesEnum.EFFECT] or defaultSoundsPreferencesCfg[soundTypesEnum.EFFECT],
        [soundTypesEnum.MUSIC] = soundsVolumePreference and soundsVolumePreference[soundTypesEnum.MUSIC] or defaultSoundsPreferencesCfg[soundTypesEnum.MUSIC]
    }

    IO.Debug("Loaded volume preferences: ", json.encode(SEED.Global.SoundsVolumePreferences))
end)

SEED.On('character:hookGmData', function(character)
    if character.vehicles then
        -- vehiclesById
        character.vehiclesById = {}

        for i = 1, #character.vehicles do
            local vehicle = character.vehicles[i]
            character.vehiclesById[vehicle.id] = vehicle
        end
    end

    -- Replace raw skin data with a CSkin class
    local skin = character.skin

    if IS_GTA5 then
        character.skin = SEED.Classes.CSkin(skin.model, skin.head, skin.faceFeatures, skin.headOverlays, skin.components, skin.props, skin.extra, skin.decorations)
    else
        character.skin = SEED.Classes.CSkin(skin.model, skin.appearance, skin.whistle)
    end
end)

local function setGMData(target, data, cb)
    local GM_DATA = CPlayer.Get("GM")
    local updated = false

    if target == "character" then
        local character = Utils.Table.Clone(data)

        SEED.EmitSync('character:hookGmData', character)

        GM_DATA.character = character
        updated = true
    elseif target == "account:shopTokens:updated" then
        GM_DATA.account.shopTokens = data
    elseif target == "account:temporary:updated" then
        GM_DATA.account.isTemporary = data
    elseif target == "account:addonGroup:added" then
        GM_DATA.account.addonGroups[#GM_DATA.account.addonGroups + 1] = data
        updated = true
    elseif target == "account:addonGroup:removed" then
        for i = #GM_DATA.addonGroups, 1, -1 do
            if GM_DATA.addonGroups[i].name == data then
                table.remove(GM_DATA.addonGroups, i)
                updated = true
                break
            end
        end
    elseif target == "character:name" then
        GM_DATA.character.firstname = data.firstname
        GM_DATA.character.lastname = data.lastname
        updated = true
    elseif target == "character:ninjaRank" then
        GM_DATA.character.ninjaRank = data
        updated = true
    elseif target == "character:skillLevel" then
        GM_DATA.character.skillLevel = data
        updated = true
    elseif target == "character:skillExperiences" then
        GM_DATA.character.skillExperiences = data
        updated = true
    elseif target == "character:ninjaSkills" then
        if data and type(data) == 'table' then
            for name, value in pairs(data) do
                GM_DATA.character.ninjaSkills[name] = value
            end
        end
        updated = true
    elseif target == "character:celestialGatesLevel" then
        GM_DATA.character.celestialGatesLevel = data
        updated = true
    elseif target == "character:sharinganId" then
        GM_DATA.character.sharinganId = data
        updated = true
    elseif target == "character:sharinganMsId" then
        GM_DATA.character.sharinganMsId = data
        updated = true
    elseif target == "character:sharinganEmsId" then
        GM_DATA.character.sharinganEmsId = data
        updated = true
    elseif target == "character:ninjaUnlockedJutsus" then
        if data and type(data) == 'table' then
            for name, value in pairs(data) do
                GM_DATA.character.ninjaUnlockedJutsus[name] = value and value or nil
            end
        end

        if not data or (type(data) == 'table' and next(data) == nil) then
            GM_DATA.character.ninjaUnlockedJutsus = {}
        end

        updated = true
    elseif target == "character:ninjaMainElement" then
        GM_DATA.character.ninjaMainElement = data
        updated = true
    elseif target == "currency" then
        local currencyData = GM_DATA.character.currencies[data.name]

        if currencyData then
            currencyData.amount = data.amount
            updated = true
        end
    elseif target == "isOwner:updated" then
        GM_DATA.isOwner = data
        updated = true
    elseif target == "role:added" then
        GM_DATA.roles[#GM_DATA.roles + 1] = data
        updated = true
    elseif target == "role:removed" then
        for i = #GM_DATA.roles, 1, -1 do
            if GM_DATA.roles[i].id == data then
                table.remove(GM_DATA.roles, i)
                updated = true
                break
            end
        end
    elseif target == "serverAddonGroup:added" then
        GM_DATA.serverAddonGroups[#GM_DATA.serverAddonGroups + 1] = data
        updated = true
    elseif target == "serverAddonGroup:removed" then
        for i = #GM_DATA.serverAddonGroups, 1, -1 do
            if GM_DATA.serverAddonGroups[i].name == data then
                table.remove(GM_DATA.serverAddonGroups, i)
                updated = true
                break
            end
        end
    elseif target == 'extraUpdatedKey' then
        GM_DATA[data.key] = data.value
        updated = true
    elseif target == 'ticketsClanUpdated' then
        GM_DATA.ticketsClans[data.key] = data.value
        updated = true
    elseif target == "skill" then
        local skillData = GM_DATA.character.skills[data.type]

        if skillData then
            skillData.points = data.points
            updated = true
        end
    elseif target == "society:added" then
        GM_DATA.character.societies[#GM_DATA.character.societies + 1] = data
        updated = true
    elseif target == "society:removed" then
        local societies = GM_DATA.character.societies

        for i = 1, #societies do
            if societies[i].id == data then
                table.remove(societies, i)
                updated = true
                break
            end
        end
    elseif target == "society:renamed" then
        local society = CPlayer.GetCharacterSociety(data.societyId)

        if society then
            society.name = data.name
            updated = true
        end
    elseif target == "society:isOpened" then
        local society = CPlayer.GetCharacterSociety(data.societyId)

        if society then
            society.isOpened = data.isOpened
            updated = true
        end
    elseif target == "society:settings" then
        local society = CPlayer.GetCharacterSociety(data.societyId)

        if society then
            society.settings = data.settings
            updated = true
        end
    elseif target == "society:extraUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)

        if society then
            society.extra = data.extra
            updated = true
        end
    elseif target == "society:grade:inserted" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            SEED.PositionManager.Adding(society.grades, data.grade.position)
            table.insert(society.grades, data.grade.position + 1, data.grade)
            updated = true
        end
    elseif target == "society:grade:deleted" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                table.remove(society.grades, grade.position + 1)
                SEED.PositionManager.Removed(society.grades, grade.position)
                updated = true
            end
        end
    elseif target == "society:grade:permissionsUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                if data.permissionsGroupId then
                    if data.permissions == 0 then
                        grade.permissionsGroups[data.permissionsGroupId] = nil
                    else
                        grade.permissionsGroups[data.permissionsGroupId] = data.permissions
                    end
                else
                    grade.permissions = data.permissions
                end

                updated = true
            end
        end
    elseif target == "society:grade:renamed" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                grade.label = data.label
                updated = true
            end
        end
    elseif target == "society:grade:salaryUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                grade.salary = data.salary
                updated = true
            end
        end
    elseif target == "society:grade:serviceZoneUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                grade.serviceZone = data.serviceZone
                updated = true
            end
        end
    elseif target == "society:grade:positionUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, data.gradeId)
            if gradeIdx ~= -1 then
                local oldPosition = grade.position
                grade.position = data.position
                SEED.PositionManager.UpdatePosition(society.grades, grade.id, data.position, true)
                updated = true
            end
        end
    elseif target == "society:gradesPositionUpdated" then
        local society = CPlayer.GetCharacterSociety(data.societyId)
        if society then
            SEED.PositionManager.UpdateAllPositions(society.grades, data.updates, true)
            updated = true
        end
    elseif target == "society:member:gradeUpdated" then
        local societies = GM_DATA.character.societies

        for i = 1, #societies do
            if societies[i].id == data.societyId then
                societies[i].gradeId = data.gradeId
                updated = true
                break
            end
        end
    elseif target == "society:member:inServiceUpdated" then
        local societies = GM_DATA.character.societies

        for i = 1, #societies do
            if societies[i].id == data.societyId then
                societies[i].inService = data.inService
                updated = true
                break
            end
        end
    elseif target == "vehicleAdded" then
        if not CPlayer.GetCharacterOwnedVehicle(data.id) then
            GM_DATA.character.vehiclesById[data.id] = data

            local vehicles = GM_DATA.character.vehicles
            vehicles[#vehicles + 1] = data
            updated = true
        end
    elseif target == "vehicleNameUpdated" then
        local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(data.id)
        if ownedVehicle then
            ownedVehicle.name = data.name
            updated = true
        end
    elseif target == "vehicleRepairTimeUpdated" then
        local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(data.id)
        if ownedVehicle then
            ownedVehicle.startTimeRepair = data.startTimeRepair
            updated = true
        end
    elseif target == "vehiclePropsUpdated" then
        local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(data.id)
        if ownedVehicle then
            ownedVehicle.props = data.props
            updated = true
        end
    elseif target == "vehicleRemoved" then
        if CPlayer.GetCharacterOwnedVehicle(data) then
            GM_DATA.character.vehiclesById[data] = nil

            local vehicles = GM_DATA.character.vehicles
            for i = 1, #vehicles do
                if vehicles[i].id == data then
                    table.remove(vehicles, i)
                    updated = true
                    break
                end
            end
        end
    elseif target == "accountExtra:updated" then
        GM_DATA.account.extra[data.key] = data.value
        updated = true
    end

    return updated
end

local function gmDataWrapper(target, data)
    local success = setGMData(target, data)

    if success then
        SEED.Emit('gm:data:updated', target, data)
    end
end

SEED.OnNet("gm:data", gmDataWrapper)
SEED.On("gm:data", gmDataWrapper)

SEED.OnNet("data:items", function(data, key)
    if key then
        SEED.Items[key] = data
    else
        SEED.Items = data
    end
end)

SEED.OnNet("initUser", function(userData)
    AUTH.DestroyUi()

    userData = Utils.Table.Clone(userData)

    userData.joinedAt = GetGameTimer()

    if userData.character then
        SEED.EmitSync('character:hookGmData', userData.character)
    end

    CPlayer.Set('GM', userData)

    SEED.Thread(function()
        while true do
            Wait(0)
            local PlayerPed = PlayerPedId()

            if PlayerPed and PlayerPed ~= -1 then
                local GM_DATA = CPlayer.Get("GM")

                if GM_DATA.character then
                    if DEV then
                        DoScreenFadeOut(0)
                        Wait(0)
                    else
                        DoScreenFadeOut(1000)
                        Wait(1000)
                    end

                    GAME.LoadingPrompt('Chargement en cours...', rageE.LoadingIconSymbols.LOADING_ICON_STAR)

                    local spawnCoords = SEED.DetermineSpawnCoords(GM_DATA.character.lastPosition)

                    SEED.SpawnPlayer(GM_DATA.character.skin.model, spawnCoords, GM_DATA.character.lastHeading or 0.0, function()
                        if IS_GTA5 then
                            CPlayer.ApplySkin(GM_DATA.character.skin, true)
                        else
                            RDR3.ApplyPedSkin(PlayerPedId(), GM_DATA.character.skin)
                        end

                        DisplayRadar(true)
                    end)
                else
                    ---@type CCharactersGTA5
                    local characters = Modules.Get("characters")

                    if characters then
                        while characters.state ~= "started" do
                            Wait(100)
                        end

                        if not IS_RDR3 then
                            SEED.FreezePlayer(true, true)
                            CPlayer.SetModel(GlobalCFG.DefaultPed, false, true)
                            Wait(0)

                            local tempCoords = vec3(0.0, 0.0, 0.0)

                            PlayerPed = CPlayer().Ped
                            GAME.Teleport(PlayerPed, tempCoords)
                            NetworkResurrectLocalPlayer(tempCoords.x, tempCoords.y, tempCoords.z, 0.0, 0, false)
                            ClearPedTasksImmediately(PlayerPed)
                        end

                        DoScreenFadeOut(1000)
                        Wait(1000)
                        GAME.LoadingPrompt('Chargement en cours...', rageE.LoadingIconSymbols.LOADING_ICON_STAR)

                        ClearFocus()
                        RenderScriptCams(false, false, 0, false, false, 0)
                        GAME.DestroyCam(SEED.Global.LoginCamHandle)
                        SEED.Global.LoginCamHandle = 0

                        characters.ShowCharacterSelector(function()
                            if not MATCH_PROJECT('rp:ninja') then -- In ninja we want to handle this ourselves so we can fade in after everything is loaded
                                GAME.LoadingPromptHide()
                                DoScreenFadeIn(1000)
                            end
                        end, function()
                            if GM_DATA.character.firstname then
                                PlayerPed = CPlayer().Ped

                                local spawnCoords = SEED.DetermineSpawnCoords(GM_DATA.character.lastPosition)

                                SEED.SpawnPlayer(GM_DATA.character.skin.model, spawnCoords, GM_DATA.character.lastHeading or 0.0, function()
                                    if IS_GTA5 then
                                        CPlayer.ApplySkin(GM_DATA.character.skin, true)
                                    else
                                        RDR3.ApplyPedSkin(PlayerPedId(), GM_DATA.character.skin)
                                    end

                                    DisplayRadar(true)
                                    characters.characterSelectorActive = false
                                end)
                            end
                        end)
                    else
                        SEED.SpawnPlayer(GlobalCFG.DefaultPed, SEED.DetermineSpawnCoords(nil), 0.0)
                    end
                end

                break
            end
        end
    end)
end)

if IS_GTA5 then
    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if firstSpawn then
            SEED.EmitServer('positionUpdateReady') -- TODO: Support character swapping while in game
            spawned = true
        end

        SetCanAttackFriendly(CPlayer().Ped, true, true)
        NetworkSetFriendlyFireOption(true)
    end)
elseif IS_RDR3 then
    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if firstSpawn then
            SEED.EmitServer('positionUpdateReady') -- TODO: Support character swapping while in game
            spawned = true
        end

        NetworkSetFriendlyFireOption(true)
    end)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    for name, module in pairs(Modules.GetList()) do
        module:Stop()
    end
end)

SEED.Thread(function()
    while not SEED.Global.SwitchFinished do
        GAME.ClearScreen()
        Wait(0)
    end
end)

SEED.Thread(function()
    while true do
        Wait(0)

        if NetworkIsSessionStarted() then
            SetEntityCoordsNoOffset(PlayerPedId(), 0.0, 0.0, 0.0, false, false, false, true)

            if MAP == 'gta5' then
                OnEnterMp()

                if IS_GTA5_G8 then
                    SetInstancePriorityMode(1)
                end
            end

            ShutdownLoadingScreen()
            ResetPausedRenderphases()

            if IS_RDR3 then
                N_0x2e399eafbeea74d5()
                while IsLoadingScreenVisible() do
                    Wait(0)
                end
            end

            SendLoadingScreenMessage(json.encode({ type = 'CONNECTED' }))
            ShutdownLoadingScreenNui()

            DoScreenFadeOut(0)
            Wait(1000) -- Thx to shitty ShutdownLoadingScreenNui() who LoadingPromptHide() internally
            GAME.LoadingPrompt("Chargement en cours...", rageE.LoadingIconSymbols.LOADING_ICON_STAR)

            while not SEED.Frames.Ready do
                Wait(0)
            end

            SEED.Emit('nui:ready')

            Wait(0)

            CPlayer.Init()

            local modules = Modules.GetList()
            for i = 1, #modules do
                modules[i]:Start()
            end

            SEED.Global.ModulesStarted = true
            SEED.EmitServer("sessionStarted", GetResourceKvpString('login_session_token'))
            break
        end
    end
end)

do
    local std = 0
    local timezoneOffset = 0

    SEED.OnNet('earlyInfo', function(st, tzOffset, resolvedFiles)
        std = GetCloudTimeAsInt() - st
        timezoneOffset = tzOffset

        if resolvedFiles then
            SEED.ReplicatedResolvedFilePaths = resolvedFiles
            table.wipe(SEED.ResolvedFilePaths)
        end

        -- Wake anything awaiting replicated glob resolutions (nil = all
        -- resources; this is the initial full-tree snapshot).
        SEED.Emit('resolvedFilesUpdated', nil)
    end)

    -- Batched by the server: one event carries the pending deltas of every
    -- resource resolved since the last flush ({ resourceName = deltaTree }).
    SEED.OnNet('resolvedFilesUpdate', function(updates)
        for resourceName, deltaTree in pairs(updates) do
            local tree = SEED.ReplicatedResolvedFilePaths[resourceName]
            if not tree then
                tree = {}
                SEED.ReplicatedResolvedFilePaths[resourceName] = tree
            end

            Files.TreeMerge(tree, deltaTree)

            -- Cached glob results may now match more files.
            SEED.ResolvedFilePaths[resourceName] = nil
        end

        for resourceName in pairs(updates) do
            SEED.Emit('resolvedFilesUpdated', resourceName)
        end
    end)

    function SEED.GetSvTime()
        return GetCloudTimeAsInt() - std
    end

    function SEED.GetSvLocalTime()
        return SEED.GetSvTime() + timezoneOffset
    end
end

CfxRegisterNetEvent('onPlayerJoining', function(playerServerId, playerName, playerId)
    if not IO.WillDisplay(IO.Debug) then
        return
    end

    Wait(0)
    Wait(0)
    IO.Debug(('[T:%d] User "%s" [%d] joined (TF-%u)'):format(SEED.GetSvTime(), playerName, playerServerId, Player(playerServerId).state.tf or 5))
end)

CfxRegisterNetEvent('onPlayerDropped', function(playerServerId, playerName, playerId)
    if not IO.WillDisplay(IO.Debug) then
        return
    end

    IO.Debug(('[T:%d] User "%s" [%d] left'):format(SEED.GetSvTime(), playerName, playerServerId))
end)

local controlsToKeep = {}

function SEED.AddControlToKeepBeforeSpawn(controlHash)
    controlsToKeep[#controlsToKeep + 1] = controlHash
end

SEED.Thread(function()
    while not spawned do
        Wait(0)

        DisableAllControlActions(0)
        if GAME.DisableAllAddonControlActions then
            GAME.DisableAllAddonControlActions()
        end

        for i = 1, #controlsToKeep do
            EnableControlAction(0, controlsToKeep[i], false)
        end
    end
end)

SEED.On('playerDied', function()
    local currentMenu = SEED.Classes.xMenu.GetCurrentMenu()
    if not currentMenu then return end

    currentMenu:Show(false, true)
end)

TriggerEvent('chat:removeSuggestion', '/claim_owner')

local copyCoordsPermissions = { permission = 'copy_coords' }

if DEV then
    copyCoordsPermissions.permission = nil
    copyCoordsPermissions.everyone = true
end

SEED.AddCommand('cc', function()
    local playerCoords = CPlayer().Coords
    local coords = ('vec3(%.3f, %.3f, %.3f)'):format(playerCoords.x, playerCoords.y, playerCoords.z - 1.0)

    SEED.CopyToClipboard(coords)
    GAME.Notification(('Coordonnées copiées %savec succès.'):format(RAGE_Color('Green')))
end, nil, copyCoordsPermissions)

SEED.AddCommand('cch', function()
    local player = CPlayer()
    local playerCoords = player.Coords
    local coords = ('vec4(%.3f, %.3f, %.3f, %.3f)'):format(playerCoords.x, playerCoords.y, playerCoords.z - 1.0, GetEntityHeading(player.Ped))

    SEED.CopyToClipboard(coords)
    GAME.Notification(('Coordonnées et direction copiés %savec succès.'):format(RAGE_Color('Green')))
end, nil, copyCoordsPermissions)

SEED.AddCommand('ccr', function()
    local rot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
    local coords = ('vec3(%.3f, %.3f, %.3f)'):format(rot.x, rot.y, rot.z)

    SEED.CopyToClipboard(coords)
    GAME.Notification(('Rotation de la caméra copié %savec succès.'):format(RAGE_Color('Green')))
end, nil, copyCoordsPermissions)

SEED.OnNet('setEntityOwner', function(entityNetId)
    local entity = GAME.GetEntityFromNetworkId(entityNetId)
    IO.Debug('setEntityOwner:1', entityNetId, entity)
    if entity <= 0 then
        return
    end

    local isAlreadyOwner = NetworkRequestControlOfEntity(entity)
    IO.Debug('setEntityOwner:2', isAlreadyOwner, IsEntityAMissionEntity(entity))

    if not isAlreadyOwner then
        local failTimer = GetGameTimer() + 10000

        while not NetworkHasControlOfEntity(entity) do
            Wait(0)
            IO.Debug('setEntityOwner:3', 'has no control')
            if not DoesEntityExist(entity) or failTimer <= GetGameTimer() then
                return
            end
        end
    end

    SEED.EmitServer('setEntityOwner:success', entityNetId)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    for i = 1, #SEED.Blips do
        SEED.Blips[i]:Remove()
    end
end)

SEED.Thread(function()
    local blipsGroupsByDistance = {}
    local lastMapPosition = nil

    local MAX_BLIPS_GROUPS = 90 -- Ideally 100, but each blip is not necessarily managed by seed

    while true do
        local mapPosition = nil
        local blipsByLegendGroup = nil
        if not IsPauseMenuActive() then
            goto continue
        end

        mapPosition = GetPauseMapPointerWorldPosition().xy
        if lastMapPosition and #(lastMapPosition - mapPosition) < 30.0 then
            goto continue
        end

        lastMapPosition = mapPosition

        blipsByLegendGroup = SEED.BlipsByLegendGroup
        table.wipe(blipsGroupsByDistance)

        for _, blipsGroup in pairs(blipsByLegendGroup) do
            local nearestDistance = nil

            for i = 1, #blipsGroup do
                local blip = blipsGroup[i]
                if blip and blip.Coords then
                    local distance = #(blip.Coords.xy - mapPosition)
                    if not nearestDistance or distance < nearestDistance then
                        nearestDistance = distance
                    end
                end
            end

            if nearestDistance then
                blipsGroupsByDistance[#blipsGroupsByDistance + 1] = {
                    blips = blipsGroup,
                    nearestDistance = nearestDistance
                }
            end
        end

        table.sort(blipsGroupsByDistance, function(a, b)
            return a.nearestDistance < b.nearestDistance
        end)

        for i = 1, #blipsGroupsByDistance do
            local blipsGroup = blipsGroupsByDistance[i]
            local blips = blipsGroup.blips

            if i > MAX_BLIPS_GROUPS then
                for j = 1, #blips do
                    blips[j]:Remove(true)
                end
            else
                for j = 1, #blips do
                    blips[j]:Init()
                end
            end
        end

        ::continue::
        Wait(100)
    end
end)

if DEV then
    SEED.AddCommand('crun', function(_, rawArgs)
        local f, err = load(rawArgs)

        if err then
            IO.Error(err)
        else
            f()
        end
    end, { rawArgs = true }, { everyone = true })

    SEED.AddCommand('testanim', function(_, args)
        local dict, anim = args[1], args[2]
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerPed = CPlayer().Ped

        ClearPedTasksImmediately(playerPed)
        TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, rageE.AF.LOOPING)
        freeAnimDict()
    end, nil, { everyone = true })
end

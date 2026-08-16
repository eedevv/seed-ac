--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CQtarget : SHQtarget
local m = iAm('qtarget')
local CFG = m:CFG()

---@type CPolyzone
local polyZone = Modules.Get('polyzone')

local frame = nil

local targetTypes <const> = {
    [rageE.EntityType.Ped] = {},
    [rageE.EntityType.Vehicle] = {},
    [rageE.EntityType.Object] = {}
}

local targetPlayers <const> = {}
local targetEntities <const> = {}
local targetEntitiesWithPrompt <const> = {}
local targetEntitiesWithPromptList <const> = {}
local targetModels <const> = {}
local targetZones <const> = {}

local allowTarget = true

local hasFocus = false
local isMenuOpen = false
local targetActive = false

local success = false
local nuiData <const> = {}
local sendData <const> = {}
local sendDistance <const> = {}

local ignoredEntities = {}

local table_wipe = table.wipe
local pairs = pairs

local Wait = Wait
local GetActiveScreenResolution = GetActiveScreenResolution
local SetMouseCursorActiveThisFrame = SetMouseCursorActiveThisFrame
local SetMouseCursorStyle = SetMouseCursorStyle
local GetNuiCursorPosition = GetNuiCursorPosition
local SetPauseMenuActive = SetPauseMenuActive
local DisableControlAction = DisableControlAction
local EnableControlAction = EnableControlAction
local IsDisabledControlPressed = IsDisabledControlPressed
local GetEntityModel = GetEntityModel
local GetEntityCoords = GetEntityCoords
local IsPedAPlayer = IsPedAPlayer

---@param element table
---@param entity number
---@param distance number
local function checkOptions(element, entity, distance, boneDistance)
    if element.distance and distance > element.distance then
        return false
    end

    if element.canInteract and not element.canInteract(entity, distance, element) then
        return false
    end

    if element.boneDistance and boneDistance > element.boneDistance then
        return false
    end

    return true
end

---@param flag number
---@return number flag
---@return vector coords
---@return number distance
---@return number entity
---@return number entity_type
local function raycastCamera(flag)
    local playerPed = CPlayer().Ped
    flag = flag or -1

    local screenW, screenH = GetActiveScreenResolution()
    local cursorX, cursorY = GetNuiCursorPosition()
    local fractX = cursorX / screenW
    local fractY = cursorY / screenH

    local coords, normal = GetWorldCoordFromScreenCoord(fractX, fractY)
    local destination = coords + normal * 45
    local shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y, destination.z, flag, 0, 4)

    local shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    while shapeTestStatus == 1 do
        Wait(0)
        shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    end

    local playerCoords = GetEntityCoords(playerPed)

    if hit and ignoredEntities[entityHit] then
        return endCoords, #(playerCoords - endCoords), 0, 0
    end

    local IGNORED_MATERIAL_HASHES <const> = {
        [rageE.MaterialHashes.Default] = true,
        [rageE.MaterialHashes.Leaves] = true,
        [rageE.MaterialHashes.GlassBulletproof] = true,
        --[rageE.MaterialHashes.MetalSolidMedium] = true,
    }

    if flag >= 0 then
        if flag & 1 > 0 then
            if IGNORED_MATERIAL_HASHES[materialHash & 0xFFFFFFFF] and #(playerCoords - endCoords) < 3.0 then
                flag = flag & ~1
                shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y, destination.z, flag, 0, 4)

                shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
                while shapeTestStatus == 1 do
                    Wait(0)
                    shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
                end
            end
        end

        if flag & 256 > 0 then
            if materialHash == rageE.MaterialHashes.Bushes and #(playerCoords - endCoords) < 3.0 then
                flag = flag & ~256
                shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y, destination.z, flag, 0, 4)

                shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
                while shapeTestStatus == 1 do
                    Wait(0)
                    shapeTestStatus, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
                end
            end
        end
    end

    if hit then
        return endCoords, #(playerCoords - endCoords), entityHit, GetEntityType(entityHit)
    end

    return endCoords, #(playerCoords - endCoords), 0, 0
end

local function getMousePosition()
    local mouseX, mouseY = GetNuiCursorPosition()
    return {
        x = mouseX,
        y = mouseY
    }
end

local function enableNUI()
    if not targetActive or hasFocus then
        return
    end

    frame:SendMessage({
        response = 'clickTarget',
        mousePosition = getMousePosition()
    })

    if #nuiData > 1 then
        --SetCursorLocation(0.5, 0.5)
        frame:Focus(true, true)
        hasFocus, isMenuOpen = true, true
    end
end

local function leaveTarget()
    success, hasFocus, isMenuOpen = false, false, false
    table_wipe(sendData)
    frame:SendMessage({ response = 'leftTarget' })
end

local POST_FX = 'FocusIn'
---@param forceDisable boolean
local function disableTarget(forceDisable)
    if not targetActive then
        return
    end

    if hasFocus and not CFG.Toggle and not forceDisable then
        return
    end

    if CFG.ScreenEffect then
        AnimpostfxStop(POST_FX)
        AnimpostfxPlay('FocusOut', 1000, true)
    end

    Wait(100)
    targetActive, success, hasFocus = false, false, false

    frame:Unfocus()
    frame:SendMessage({ response = "closeTarget" })

    SetCursorLocation(0.5, 0.5)
end

local ignoreTargetEntityThisFrame = false

function m.IgnoreTargetEntityThisFrame()
    ignoreTargetEntityThisFrame = true
end

---@param entity number
---@param bool boolean
local function drawOutlineEntity(entity, bool)
    if CFG.EnableOutline then
        if IsEntityAPed(entity) then
            return
        end

        SetEntityDrawOutline(entity, bool)
        SetEntityDrawOutlineColor(CFG.OutlineColor[1], CFG.OutlineColor[2], CFG.OutlineColor[3], CFG.OutlineColor[4])
    elseif CFG.EnableAlpha then
        if bool then
            SetEntityAlpha(entity, 204, false)
        else
            ResetEntityAlpha(entity)
        end
    end

    SetMouseCursorStyle(bool and 5 or 1)
end

---@param elements table
---@param entity number
---@param distance number
---@param isZone boolean
---@return number | string
local function setupOptions(elements, entity, distance, isZone, boneDistance)
    if not isZone then
        table_wipe(sendDistance)
    end

    table_wipe(nuiData)
    local idx = 0
    local processedInteractions = {}

    local function addElement(element)
        local uniqueId = ('%s:%s:%u:%s:%s'):format(element.label, tostring(element.action), element.level or 0, element.icon or 'nil', tostring(element.submenu))
        if processedInteractions[uniqueId] then
            return
        end

        idx = idx + 1

        sendData[idx] = element
        sendData[idx].entity = entity

        nuiData[idx] = {
            icon = element.icon,
            label = element.label,
            level = element.level or 0
        }

        if not isZone then
            sendDistance[idx] = {
                player = element.distance,
                bone = element.boneDistance
            }
        end

        processedInteractions[uniqueId] = true
    end

    for i = 1, #elements do
        local element = elements[i]

        if element.isExclusive then
            table_wipe(sendData)
            table_wipe(nuiData)
            table_wipe(sendDistance)
            idx = 0

            if checkOptions(element, entity, distance, boneDistance) then
                addElement(element)
            end

            break
        end

        if checkOptions(element, entity, distance, boneDistance) then
            addElement(element)

            if element.submenu then
                local parentDistance = element.distance or distance
                local parentBoneDistance = element.boneDistance or boneDistance

                for j = 1, #element.submenu do
                    local subElement = element.submenu[j]

                    if checkOptions(subElement, entity, parentDistance, parentBoneDistance) then
                        addElement(subElement)
                    end
                end
            end
        end
    end

    return idx
end

local Bones = {
    Options = {},
    Vehicle = { 'chassis', 'windscreen', 'seat_pside_r', 'seat_dside_r', 'bodyshell', 'suspension_lm', 'suspension_lr', 'platelight', 'attach_female', 'attach_male', 'bonnet', 'boot', 'chassis_dummy', 'chassis_Control', 'door_dside_f', 'door_dside_r', 'door_pside_f', 'door_pside_r', 'Gun_GripR', 'windscreen_f', 'platelight', 'VFX_Emitter', 'window_lf', 'window_lr', 'window_rf', 'window_rr', 'engine', 'gun_ammo', 'ROPE_ATTATCH', 'wheel_lf', 'wheel_lr', 'wheel_rf', 'wheel_rr', 'exhaust', 'overheat', 'seat_dside_f', 'seat_pside_f', 'Gun_Nuzzle', 'seat_r' }
}

local GetEntityBoneIndexByName = GetEntityBoneIndexByName
local GetWorldPositionOfEntityBone = GetWorldPositionOfEntityBone

---@param coords vector
---@param entity number
---@param bonelist table
---@return boolean | number
---@return number?
---@return string?
local function checkBones(coords, entity, bonelist)
    local closestBone, closestDistance = -1, 20.0
    local closestBoneName = nil

    for i = 1, #bonelist do
        local bone = bonelist[i]

        if Bones.Options[bone] then
            local boneIdx = GetEntityBoneIndexByName(entity, bone)

            if boneIdx ~= -1 then
                local boneCoords = GetWorldPositionOfEntityBone(entity, boneIdx)
                local distance = #(coords - boneCoords)

                if closestBone == -1 or distance < closestDistance then
                    closestBone, closestDistance = boneIdx, distance
                    closestBoneName = bone
                end
            end
        end
    end

    if closestBone ~= -1 then
        return closestBone, closestDistance, closestBoneName
    end

    return false
end

local function addTargetData(data, dataLen, newData)
    if not newData then
        return dataLen
    end

    local len = #newData

    for i = 1, len do
        data[dataLen + i] = newData[i]
    end

    return dataLen + len
end

local function prepareTargetEntityData(entity, entityType)
    local data = targetEntities[entity] and table.clone(targetEntities[entity]) or {}
    local dataLen = #data

    dataLen = addTargetData(data, dataLen, targetModels[GetEntityModel(entity)])
    dataLen = addTargetData(data, dataLen, targetTypes[entityType])

    if entityType == 1 then
        -- Player and Ped targets
        if IsPedAPlayer(entity) then
            dataLen = addTargetData(data, dataLen, targetPlayers)
        end
    end

    return data, dataLen
end

---@param flag number
---@param entity number
---@param entityType number
---@param distance number
local function checkEntity(flag, entity, entityType, coords, distance)
    local data = prepareTargetEntityData(entity, entityType)

    if entityType == 2 then
        -- Vehicle bones and models
        local closestBone, boneDistance, closestBoneName = checkBones(coords, entity, Bones.Vehicle)
        local boneData = Bones.Options[closestBoneName]

        if boneData and next(boneData) and closestBone then
            setupOptions(boneData, entity, distance, nil, boneDistance)

            if next(nuiData) then
                success = true
                frame:SendMessage({ response = 'validTarget', data = nuiData })

                drawOutlineEntity(entity, true)

                while targetActive and success do
                    local coords2, distance2, entity2 = raycastCamera(flag)

                    if entity == entity2 then
                        local closestBone2, boneDistance2 = checkBones(coords2, entity, Bones.Vehicle)

                        if closestBone ~= closestBone2 then
                            break
                        elseif not hasFocus and IsDisabledControlPressed(0, CFG.MenuControlKey) then
                            enableNUI()
                            drawOutlineEntity(entity, false)
                        else
                            for idx, dst in pairs(sendDistance) do
                                if (dst.player and distance2 > dst.player) or (dst.bone and boneDistance2 > dst.bone) then
                                    break
                                end
                            end
                        end
                    else
                        break
                    end

                    Wait(0)
                end

                leaveTarget()
                drawOutlineEntity(entity, false)
            end
        end
    end

    if not next(data) then
        return
    end
    setupOptions(data, entity, distance)

    if not next(nuiData) then
        leaveTarget()
        drawOutlineEntity(entity, false)
        return
    end

    success = true
    frame:SendMessage({ response = 'validTarget', data = nuiData })

    drawOutlineEntity(entity, true)

    while targetActive and success do
        local _, _, entity2 = raycastCamera(flag)
        if entity ~= entity2 and not isMenuOpen then
            break
        elseif not hasFocus and IsDisabledControlPressed(0, CFG.MenuControlKey) then
            enableNUI()
            drawOutlineEntity(entity, false)
        end

        Wait(0)
    end

    leaveTarget()
    drawOutlineEntity(entity, false)
end

local function enableTarget(withData)
    if not allowTarget or success then
        return
    end

    if targetActive then
        return
    end

    targetActive = true

    SetCursorLocation(0.5, 0.5)

    if CFG.ScreenEffect then
        AnimpostfxPlay(POST_FX, 0, false)
    end

    frame:SendMessage({ response = 'openTarget' })

    if withData then
        frame:SendMessage({ response = 'validTarget', data = nuiData })
        frame:SendMessage({ response = 'clickTarget' })
        frame:Focus(true, true)
        hasFocus, isMenuOpen = true, true
    end

    m:ThreadNow(function()
        repeat
            SetPauseMenuActive(false)
            EnableControlAction(0, 30, true)
            EnableControlAction(0, 31, true)

            if not hasFocus then
                EnableControlAction(0, 1, true)
                EnableControlAction(0, 2, true)
            end

            Wait(0)
        until not targetActive
    end)

    local flag = (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4) | (1 << 8)

    m:ThreadNow(function()
        while targetActive do
            if not isMenuOpen then
                SetMouseCursorActiveThisFrame()

                local cursorX, cursorY = GetNuiCursorPosition()
                --Offsetting the cursor position to center the text and place it under the cursor
                cursorX += 5
                cursorY += 20
                frame:SendMessage({ response = 'cursorPosition', x = cursorX, y = cursorY })
            end

            --Disable cam movements
            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 3, true)
            DisableControlAction(0, 4, true)
            DisableControlAction(0, 5, true)
            DisableControlAction(0, 6, true)
            DisableControlAction(0, 24, true)  -- INPUT_ATTACK
            DisableControlAction(0, 257, true) -- INPUT_ATTACK2
            DisableControlAction(0, 26, true)

            Wait(0)
        end
    end)

    while targetActive do
        local coords, distance, entity, entityType = raycastCamera(flag)

        if ignoreTargetEntityThisFrame then
            goto continue
        end

        if distance > CFG.MaxDistance then
            goto continue
        end

        if entityType > 0 then
            checkEntity(flag, entity, entityType, coords, distance)
        end

        if not success then
            local closestDistance, closestZone = nil, nil

            for k, zone in pairs(targetZones) do
                if distance < (closestDistance or CFG.MaxDistance) and distance <= zone.targetoptions.distance and zone:isPointInside(coords) then
                    closestDistance = distance
                    closestZone = zone
                end
            end

            if closestZone then
                setupOptions(closestZone.targetoptions.options, entity, distance, true)

                if next(nuiData) then
                    success = true
                    frame:SendMessage({ response = 'validTarget', data = nuiData })

                    drawOutlineEntity(entity, true)

                    while targetActive and success do
                        local coords2, distance2 = raycastCamera(flag)

                        if not isMenuOpen and (not closestZone:isPointInside(coords2) or distance2 > closestZone.targetoptions.distance) then
                            break
                        elseif not hasFocus and IsDisabledControlPressed(0, CFG.MenuControlKey) then
                            enableNUI()
                            drawOutlineEntity(entity, false)
                        end

                        Wait(0)
                    end

                    leaveTarget()
                    drawOutlineEntity(entity, false)
                else
                    repeat
                        Wait(0)
                        local coords2, _, entity2 = raycastCamera(flag)
                    until not targetActive or entity ~= entity2 or not closestZone:isPointInside(coords2)
                end
            end
        else
            leaveTarget()
            drawOutlineEntity(entity, false)
        end

        :: continue ::

        if ignoreTargetEntityThisFrame then
            ignoreTargetEntityThisFrame = false
        end
        
        Wait(100)
    end

    disableTarget(false)
end

if IS_GTA5 then
    GAME.RegisterControl('playerTarget', 'Mode focus', { 'keyboard', CFG.OpenKey }, nil, enableTarget, disableTarget)
elseif IS_RDR3 then
    m:Thread(function()
        while true do
            DisableControlAction(0, `INPUT_HUD_SPECIAL`, false)

            if IsControlJustPressed(0, `INPUT_HUD_SPECIAL`) then
                enableTarget()
            end

            if IsControlJustReleased(0, `INPUT_HUD_SPECIAL`) then
                disableTarget()
            end

            Wait(0)
        end
    end)
end

local function deleteByCookies(elements, cookies)
    if type(cookies) == 'table' then
        local cookiesToDelete = Utils.Table.MakeSet(cookies)

        for j = #elements, 1, -1 do
            local element = elements[j]
            -- We check label for backward compatibility
            if cookiesToDelete[element.cookie] or cookiesToDelete[element.label] then
                table.remove(elements, j)
            end
        end

        return #elements == 0
    end

    if cookies ~= nil then
        local cookie = cookies

        for j = #elements, 1, -1 do
            local element = elements[j]
            -- We check label for backward compatibility
            if element.cookie == cookie or element.label == cookie then
                table.remove(elements, j)
            end
        end

        return #elements == 0
    end

    table_wipe(elements)
    return true
end

---@param name string
---@param center vector3
---@param radius number
---@param options table
---@param targetoptions table
---@return CircleZone
function m.AddCircleZone(name, center, radius, options, targetoptions)
    local centerType = type(center)
    center = (centerType == 'table' or centerType == 'vector4') and vec3(center.x, center.y, center.z) or center
    targetZones[name] = polyZone.CircleZone:Create(center, radius, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[name].targetoptions = targetoptions
    return targetZones[name]
end

---@param name string
---@param center vector3
---@param length number
---@param width number
---@param options table
---@param targetoptions table
---@return BoxZone
function m.AddBoxZone(name, center, length, width, options, targetoptions)
    local centerType = type(center)
    center = (centerType == 'table' or centerType == 'vector4') and vec3(center.x, center.y, center.z) or center
    targetZones[name] = polyZone.BoxZone:Create(center, length, width, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[name].targetoptions = targetoptions

    return targetZones[name]
end

---@param name string
---@param center vector3
---@param radius number
---@param options table
---@param targetoptions table
---@return SphereZone
function m.AddSphereZone(name, center, radius, options, targetoptions)
    local centerType = type(center)
    center = (centerType == 'table' or centerType == 'vector4') and vec3(center.x, center.y, center.z) or center
    targetZones[name] = polyZone.SphereZone:Create(center, radius, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[name].targetoptions = targetoptions
    return targetZones[name]
end

---@param name string
---@param points table
---@param options table
---@param targetoptions table
---@return PolyZone
function m.AddPolyZone(name, points, options, targetoptions)
    local _points = {}
    local pointsType = type(points[1])

    if pointsType == 'table' or pointsType == 'vector3' or pointsType == 'vector4' then
        for i = 1, #points do
            _points[i] = vec2(points[i].x, points[i].y)
        end
    end

    targetZones[name] = PolyZone:Create(#_points > 0 and _points or points, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[name].targetoptions = targetoptions

    return targetZones[name]
end

---@param zones table
---@param options table
---@param targetoptions table
---@return ComboZone
function m.AddComboZone(zones, options, targetoptions)
    targetZones[options.name] = ComboZone:Create(zones, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[options.name].targetoptions = targetoptions

    return targetZones[options.name]
end

---@param name string
---@param entity number
---@param options table
---@param targetoptions table
---@return EntityZone
function m.AddEntityZone(name, entity, options, targetoptions)
    targetZones[name] = EntityZone:Create(entity, options)
    targetoptions.distance = targetoptions.distance or CFG.MaxDistance
    targetZones[name].targetoptions = targetoptions

    return targetZones[name]
end

---@param name string
function m.RemoveZone(name)
    local zone = targetZones[name]
    if not zone then
        return
    end

    if zone.destroy then
        zone:destroy()
    end

    targetZones[name] = nil
end

---@param elements table
---@param distance number
---@param options table
---@param level? number
local function setOptions(elements, distance, options, level)
    level = level or 0
    local startIdx = #elements

    for i = 1, #options do
        local option = options[i]
        if not option.distance or option.distance > distance then
            option.distance = distance
        end

        option.level = level

        if level == 0 then
            elements[startIdx + i] = option
        end

        if option.submenu then
            setOptions(elements, option.distance, option.submenu, level + 1)
        end
    end
end

local TargetOptionsIID = IID.NewFactory(1, 0xFFFFFFFF)

local function prepareSetOptions(options)
    local cookies = {}

    for i = 1, #options do
        local cookie = TargetOptionsIID:NextId()
        options[i].cookie = cookie
        cookies[i] = cookie
    end

    return cookies
end

local function processRemoveTargetEntity(entity, cookies)
    if targetEntities[entity] and deleteByCookies(targetEntities[entity], cookies) then
        targetEntities[entity] = nil

        if targetEntitiesWithPrompt[entity] then
            targetEntitiesWithPrompt[entity] = nil

            for i = #targetEntitiesWithPromptList, 1, -1 do
                if targetEntitiesWithPromptList[i] == entity then
                    table.remove(targetEntitiesWithPromptList, i)
                    break
                end
            end
        end

        return
    end

    if targetEntitiesWithPrompt[entity] then
        local highestDistance = 0
        local targetsEntity = targetEntities[entity]

        for i = 1, #targetsEntity do
            local optionDistance = targetsEntity[i].distance
            if optionDistance > highestDistance then
                highestDistance = optionDistance
            end
        end

        targetEntitiesWithPrompt[entity] = highestDistance
    end
end

local function processAddTargetEntity(entity, distance, options, prompt, cookies)
    if not targetEntities[entity] then
        targetEntities[entity] = {}
    end

    if prompt then
        local highestDistance = 0

        for i = 1, #options do
            local optionDistance = options[i].distance or distance
            if optionDistance > highestDistance then
                highestDistance = optionDistance
            end
        end

        if targetEntitiesWithPrompt[entity] then
            if highestDistance > targetEntitiesWithPrompt[entity] then
                targetEntitiesWithPrompt[entity] = highestDistance
            end
        else
            targetEntitiesWithPrompt[entity] = highestDistance
            targetEntitiesWithPromptList[#targetEntitiesWithPromptList + 1] = entity
        end
    end

    setOptions(targetEntities[entity], distance, options)
end

---@param entities table | number
---@param cookies table | string
function m.RemoveTargetEntity(entities, cookies, dontHandleCulling)
    if type(entities) == 'table' then
        for i = 1, #entities do
            local entity = entities[i]
            processRemoveTargetEntity(entity, cookies)
        end

        return
    end

    local entity = entities
    processRemoveTargetEntity(entity, cookies)
end

---@param entities table | number
---@param parameters table
function m.AddTargetEntity(entities, parameters, dontHandleCulling, prompt)
    local distance, options = parameters.distance or CFG.MaxDistance, parameters.options
    local cookies = prepareSetOptions(options)

    if type(entities) == 'table' then
        for i = 1, #entities do
            local entity = entities[i]
            processAddTargetEntity(entity, distance, options, prompt, cookies)
        end

        return cookies
    end

    local entity = entities
    processAddTargetEntity(entity, distance, options, prompt, cookies)

    return cookies
end

---@param models table | string | number
---@param parameters table
function m.AddTargetModel(models, parameters)
    local distance, options = parameters.distance or CFG.MaxDistance, parameters.options
    local cookies = prepareSetOptions(options)

    if type(models) == 'table' then
        for i = 1, #models do
            local model = models[i]
            model = type(model) == 'string' and GetHashKey(model) or model

            if not targetModels[model] then
                targetModels[model] = {}
            end

            setOptions(targetModels[model], distance, options)
        end

        return cookies
    end

    local model = models
    model = type(model) == 'string' and GetHashKey(model) or model

    if not targetModels[model] then
        targetModels[model] = {}
    end

    setOptions(targetModels[model], distance, options)

    return cookies
end

---@param models table | string | number
---@param cookies table | string
function m.RemoveTargetModel(models, cookies)
    if type(models) == 'table' then
        for i = 1, #models do
            local model = models[i]
            model = type(model) == 'string' and GetHashKey(model) or model

            if targetModels[model] and deleteByCookies(targetModels[model], cookies) then
                targetModels[model] = nil
            end
        end

        return
    end

    local model = models
    model = type(model) == 'string' and GetHashKey(model) or model

    if targetModels[model] and deleteByCookies(targetModels[model], cookies) then
        targetModels[model] = nil
    end
end

---@param bones table | string
---@param parameters table
function m.AddTargetBone(bones, parameters)
    local distance, options = parameters.distance or CFG.MaxDistance, parameters.options
    local cookies = prepareSetOptions(options)

    if type(bones) == 'table' then
        for i = 1, #bones do
            local bone = bones[i]

            if not Bones.Options[bone] then
                Bones.Options[bone] = {}
            end

            setOptions(Bones.Options[bone], distance, options)
        end

        return cookies
    end

    local bone = bones

    if not Bones.Options[bone] then
        Bones.Options[bone] = {}
    end

    setOptions(Bones.Options[bone], distance, options)

    return cookies
end

---@param bones table | string
---@param cookies table | string
function m.RemoveTargetBone(bones, cookies)
    local boneOptions = Bones.Options

    if type(bones) == 'table' then
        for i = 1, #bones do
            local bone = bones[i]

            if boneOptions[bone] and deleteByCookies(boneOptions[bone], cookies) then
                boneOptions[bone] = nil
            end
        end

        return
    end

    local bone = bones

    if boneOptions[bone] and deleteByCookies(boneOptions[bone], cookies) then
        boneOptions[bone] = nil
    end
end

---@param entityType number
---@param parameters table
local function addEntityType(entityType, parameters)
    local distance, options = parameters.distance or CFG.MaxDistance, parameters.options
    local cookies = prepareSetOptions(options)

    setOptions(targetTypes[entityType], distance, options)

    return cookies
end

---@param entityType number
---@param cookies table | string
local function removeEntityType(entityType, cookies)
    deleteByCookies(targetTypes[entityType], cookies)
end

---@param parameters table
function m.AddPed(parameters)
    return addEntityType(rageE.EntityType.Ped, parameters)
end

---@param parameters table
function m.AddVehicle(parameters)
    return addEntityType(rageE.EntityType.Vehicle, parameters)
end

---@param parameters table
function m.AddObject(parameters)
    return addEntityType(rageE.EntityType.Object, parameters)
end

---@param parameters table
function m.AddPlayer(parameters)
    local distance, options = parameters.distance or CFG.MaxDistance, parameters.options
    local cookies = prepareSetOptions(options)

    setOptions(targetPlayers, distance, options)

    return cookies
end

---@param cookies table | string
function m.RemovePed(cookies)
    removeEntityType(rageE.EntityType.Ped, cookies)
end

---@param cookies table | string
function m.RemoveVehicle(cookies)
    removeEntityType(rageE.EntityType.Vehicle, cookies)
end

---@param cookies table | string
function m.RemoveObject(cookies)
    removeEntityType(rageE.EntityType.Object, cookies)
end

---@param cookies table | string
function m.RemovePlayer(cookies)
    deleteByCookies(targetPlayers, cookies)
end

function m.PauseTarget(paused)
    allowTarget = not paused
end

local function runTargetSend(_sendData)
    local entity = _sendData.entity

    m:ThreadNow(function()
        if _sendData.action then
            _sendData.action(entity)
            return
        end

        if _sendData.event then
            local event, _type = _sendData.event, _sendData.type

            if _type == "command" then
                ExecuteCommand(event)
            else
                local payload = table.clone(_sendData)
                payload.event = nil
                payload.label = nil
                payload.icon = nil
                payload.distance = nil
                payload.job = nil
                payload.gang = nil
                payload.item = nil
                payload.canInteract = nil

                if _type == "server" then
                    TriggerServerEvent(event, payload)
                else
                    TriggerEvent(event, payload)
                end
            end

            return
        end

        error("No trigger setup")
    end)
end

local function getClosestCoordsWithEntity(entity)
    local playerCoords = CPlayer().Coords
    local entityCoords = GetEntityCoords(entity)
    local entityType = GetEntityType(entity)

    local shapeTestHandle = nil

    if entityType == rageE.EntityType.Ped then
        shapeTestHandle = StartShapeTestLosProbe(playerCoords.x, playerCoords.y, playerCoords.z, entityCoords.x, entityCoords.y, entityCoords.z, 4, CPlayer().Ped, 7)
    elseif entityType == rageE.EntityType.Vehicle then
        shapeTestHandle = StartShapeTestLosProbe(playerCoords.x, playerCoords.y, playerCoords.z, entityCoords.x, entityCoords.y, entityCoords.z, 2, CPlayer().Ped, 7)
    elseif entityType == rageE.EntityType.Object then
        shapeTestHandle = StartShapeTestLosProbe(playerCoords.x, playerCoords.y, playerCoords.z, entityCoords.x, entityCoords.y, entityCoords.z, 1 | 16, CPlayer().Ped, 7)
    end

    local shapeTestStatus, hit, endCoords, _, entityHit = GetShapeTestResult(shapeTestHandle)
    while shapeTestStatus == 1 do
        Wait(0)
        shapeTestStatus, hit, endCoords, _, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    local distance = #(playerCoords - entityCoords)

    if hit and entityHit == entity then
        local shapeTestDistance = #(playerCoords - endCoords)
        if shapeTestDistance < distance then
            return endCoords, shapeTestDistance
        end
    end

    return entityCoords, distance
end

function m.IsMe(entity)
    if GetEntityType(entity) ~= rageE.EntityType.Ped then
        return false
    end

    local targetPlayer = NetworkGetPlayerIndexFromPed(entity)
    local targetServerId = GetPlayerServerId(targetPlayer)

    return CPlayer().ServerID == targetServerId
end

---@param entity number
function m.IgnoreEntity(entity)
    ignoredEntities[entity] = true

    GAME.TrackEntityDeletion(entity, function()
        ignoredEntities[entity] = nil
    end)
end

SEED.On("nui:ready", function()
    frame = SEED.AddFrame("qtarget", ("%s/ui/index.html"):format(m:GetCfxNuiPath()), true)
    frame:Show()

    frame:on('message', function(msgData, cb)
        if msgData.action == "leftTarget" then
            cb('ok')

            if CFG.Toggle then
                Wait(100)
                table_wipe(sendData)
                success, hasFocus = false, false
            else
                disableTarget(true)
            end
        elseif msgData.action == "selectTarget" then
            local option = tonumber(msgData.id) or msgData.id
            cb('ok')

            if CFG.ScreenEffect then
                AnimpostfxStop(POST_FX)
                AnimpostfxPlay('FocusOut', 1000, true)
            end

            Wait(100)
            targetActive, success, hasFocus = false, false, false
            frame:Unfocus()

            if not next(sendData) then
                return
            end

            local data = sendData[option]
            if not data then
                return
            end

            if data.distance then
                local entityCoords, distance = getClosestCoordsWithEntity(data.entity)

                if distance > data.distance then
                    GAME.Notification("~r~Action impossible~s~: Vous êtes trop loin.")
                    return
                end
            end

            runTargetSend(data)
        end
    end)
end)

m:Thread(function()
    local transitions = {}
    local controlPressedTransitions = {}

    local nearPrompts = {}

    while true do
        local playerCoords = CPlayer().Coords
        local sleepyTick = true

        table_wipe(nearPrompts)

        local closestPrompt = nil

        for i = #targetEntitiesWithPromptList, 1, -1 do
            local entity = targetEntitiesWithPromptList[i]
            local minDistance = targetEntitiesWithPrompt[entity]
            local entityCoords = GetEntityCoords(entity)

            local distance = #(playerCoords - entityCoords)
            if distance <= minDistance * 2.5 then
                local targetsEntity = targetEntities[entity]
                local nearPrompt = nil

                for j = 1, #targetsEntity do
                    local element = targetsEntity[j]

                    if not element.canInteract or element.canInteract(entity, distance, element) then
                        if not nearPrompt then
                            nearPrompt = { entity, distance, entityCoords, { element } }
                            nearPrompts[#nearPrompts + 1] = nearPrompt
                        else
                            nearPrompt[4][#nearPrompt[4] + 1] = element
                        end

                        if distance <= minDistance and (not closestPrompt or distance < closestPrompt[2]) then
                            closestPrompt = nearPrompt
                        end
                    end
                end
            end
        end

        if closestPrompt then
            local entity = closestPrompt[1]
            local target = closestPrompt[4][1]
            local coords = closestPrompt[3]

            local controlPressedTransition = controlPressedTransitions[entity]

            if IsControlJustReleased(0, 51) then
                -- Target elements not added through #AddTargetEntity will not considered, this is on purpose for now
                -- Implementation is still a WIP until we figures out more use cases but we should probably mix the data with 'prepareTargetEntityData'
                if #closestPrompt[4] > 1 then
                    table_wipe(sendData)
                    local distance = closestPrompt[2]
                    setupOptions(closestPrompt[4], entity, distance)

                    m:ThreadNow(function()
                        enableTarget(true)
                    end)
                else
                    if not CPlayer().Dead then
                        local _sendData = table.clone(target)
                        _sendData.entity = entity
                        runTargetSend(_sendData)
                    end
                end
            end

            if IsControlPressed(0, 51) then
                if controlPressedTransition then
                    controlPressedTransition[1] = GetGameTimer()
                else
                    controlPressedTransition = { GetGameTimer(), 0.0 }
                    controlPressedTransitions[entity] = controlPressedTransition
                end
            end

            if controlPressedTransition then
                if controlPressedTransition[1] ~= -1 then
                    controlPressedTransition[2] = math.min(controlPressedTransition[2] + 0.05, 1.0)
                    if GetGameTimer() - controlPressedTransition[1] >= 200 then
                        controlPressedTransition[1] = -1
                    end
                else
                    if controlPressedTransition[2] > 0.0 then
                        controlPressedTransition[2] = math.max(controlPressedTransition[2] - 0.1, 0.0)
                    else
                        controlPressedTransitions[entity] = nil
                    end
                end
            end

            local transition = transitions[entity]
            if transitions[entity] then
                transition[1] = math.min(transition[1] + 0.05, 1.0)
            else
                transition = { 0.05, target.label, target.title }
                transitions[entity] = transition
            end

            sleepyTick = false
            GAME.DrawPrompt3D(target.label, coords, 51, target.title, transition[1], controlPressedTransition and controlPressedTransition[2] or 0.0)
        end

        for entity, transition in pairs(transitions) do
            if not closestPrompt or closestPrompt[1] ~= entity then
                local coords = GetEntityCoords(entity)

                transition[1] = math.max(transition[1] - 0.05, 0.0)
                sleepyTick = false

                local controlPressedTransition = controlPressedTransitions[entity]
                GAME.DrawPrompt3D(transition[2], coords, 51, transition[3], transition[1], controlPressedTransition and controlPressedTransition[2] or 0.0)

                if transition[1] == 0.0 then
                    transitions[entity] = nil
                end
            end
        end

        for i = 1, #nearPrompts do
            local nearPrompt = nearPrompts[i]
            local entity = nearPrompt[1]

            if nearPrompt ~= closestPrompt and not transitions[entity] then
                local coords = nearPrompt[3]
                sleepyTick = false
                GAME.DrawHint3D(coords)
            end
        end

        Wait(sleepyTick and 200 or 0)
    end
end)

function m.IsActive()
    return targetActive
end

m.DisableTarget = disableTarget
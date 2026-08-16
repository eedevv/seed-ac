--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CWeapons : SHWeapons
local m = iAm('weapons')

-- Not tested on RDR3

---@type CWeapons
local weaponsMod = Modules.Get('weapons')

---@type CAudio
local audio = Modules.Get('audio')

m.blankShotEnabled = false

local soundIID = IID.NewFactory(1, 5)

local lastShakeTimeout
local shakeType = "VIBRATE_SHAKE"
local shakeIntensity = 0.4

local textureDict = "server_assets"
local displayDuration = 500

local showHitMarker = false
local startTimeHitMaker = nil

local weaponDisabled = nil

local unaffectedWeapons = {
    [`weapon_fall`] = true,
    [`weapon_rammed_by_car`] = true,
    [`weapon_run_over_by_car`] = true
}

local function isWeaponAffected(weaponHash)
    if unaffectedWeapons[weaponHash] then
        return false
    end

    local weapon = weaponsMod.GetWeaponFromHash(weaponHash)
    if not weapon then
        return false
    end

    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]
    if not weaponGroupCfg or weaponGroupCfg.noAmmo then
        return false
    end

    return true
end

local function startBlankShotAnimation()
    local soundId = ('blank_shot:%u'):format(soundIID:NextId())
    audio.CPlayUrlPos(soundId, ('%s/sounds/blank_shot.mp3'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.8, nil, false)

    if lastShakeTimeout then
        SEED.ClearTimeout(lastShakeTimeout)
        lastShakeTimeout = nil
    end

    ShakeGameplayCam(shakeType, shakeIntensity)

    lastShakeTimeout = SEED.SetTimeout(500, function()
        StopGameplayCamShaking(false)
    end)
end

local function initShowHitMarkerThread()
    if showHitMarker then
        startTimeHitMaker = GetGameTimer()
        return
    end

    m:Thread(function()
        showHitMarker = true

        local freeDict = GAME.RequestStreamedTextureDict(textureDict)

        startTimeHitMaker = GetGameTimer()

        while GetGameTimer() - startTimeHitMaker < displayDuration do
            local spriteSize = GAME.PxToVp(vec2(50, 50))
            DrawSprite(textureDict, "hitmarker", 0.5, 0.5, spriteSize.x, spriteSize.y, 0.0, 255, 255, 255, 255)

            Wait(0)
        end

        if freeDict then
            freeDict()
        end

        showHitMarker = false
    end)
end

local function initBlankShotThread()
    m:Thread(function()
        while m.blankShotEnabled do
            if CPlayer().Shooting and isWeaponAffected(CPlayer().Weapon) then
                local foundEntity, entity = GetEntityPlayerIsFreeAimingAt(CPlayer().ID)

                if foundEntity then
                    if IsEntityAPed(entity) and IsPedAPlayer(entity) and not IsEntityDead(entity) then
                        startBlankShotAnimation()
                        initShowHitMarkerThread()
                    end
                end
            end

            Wait(0)
        end
    end)
end

function m.EnableBlankshot(state)
    if weaponDisabled then
        SetWeaponDamageModifier(weaponDisabled.weaponHash, weaponDisabled.damageModifier)
        weaponDisabled = nil
    end

    if state then
        local playerWeapon = CPlayer().Weapon

        if isWeaponAffected(playerWeapon) then
            weaponDisabled = { weaponHash = playerWeapon, damageModifier = GetWeaponDamageModifier(playerWeapon) }
            SetWeaponDamageModifier(playerWeapon, 0.01)
        end
    end

    if m.blankShotEnabled ~= state then
        m.blankShotEnabled = state

        if state then
            initBlankShotThread()
        end

        m:EmitServer('setBlankshot', state)
    end
end

SEED.On('playerTookDamage', function(data)
    local playerPed = CPlayer().Ped

    if data.isWithMeleeWeapon or not data.weaponUsed then return end
    if not isWeaponAffected(data.weaponUsed) then return end
    if IsEntityDead(playerPed) then return end
    if data.damagerId == -1 then return end
    if not IsEntityAPed(data.damagerId) and not IsPedAPlayer(data.damagerId) then return end

    local damagerServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.damagerId))

    if not GlobalState.PlayerIdsBlankShot[damagerServerId] then return end

    local newHealth = Utils.Math.Round(GetEntityHealth(playerPed) + data.damage)
    local maxHealth = GetEntityMaxHealth(playerPed)

    if newHealth < maxHealth then
        SetEntityHealth(playerPed, newHealth)
    end

    startBlankShotAnimation()
    GAME.Notification('Vous avez été ~r~touché~s~ par un ~r~tir à blanc~s~ !')
end)

SEED.On('weaponEquipped', function(weaponName, weaponHash)
    if not m.blankShotEnabled then return end
    m.EnableBlankshot(true)
end)
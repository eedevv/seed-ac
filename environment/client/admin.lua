--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironmentGTA5
local m = iAm("environment")
---@type CFGEnvironmentGTA5
local CFG = m:CFG()

---@type CAdmin
local adminMod = Modules.Get('admin')

---@type xMenu
local environmentConfigMenu, environmentConfigWeatherMenu

adminMod:OnStarted(function()
    environmentConfigMenu = SEED.Classes.xMenu('admin_environment_menu', 'Gestion environnement', 'Définir la météo et l\'heure')
    environmentConfigWeatherMenu = SEED.Classes.xMenu('admin_environment_weather_menu', 'Gestion environnement', 'Choisir une météo')

    local hoverWeatherName = nil
    local lastHoverWeatherName = nil

    environmentConfigWeatherMenu:on('open', function()
        hoverWeatherName = lastHoverWeatherName
        lastHoverWeatherName = nil

        m:Thread(function()
            while environmentConfigWeatherMenu:IsVisible() do
                SetWeatherTypeOvertimePersist(hoverWeatherName, 0.0)
                Wait(0)
            end
        end)
    end)

    environmentConfigWeatherMenu:on('close', function(triggeredByPlayer, goingToMenu)
        lastHoverWeatherName = hoverWeatherName
        hoverWeatherName = nil
    end)

    for weatherHash, weatherLabel in pairs(CFG.WeathersLabels) do
        local weatherName = m.GetWeatherNameByHash(weatherHash)
        local btnPickWeather = environmentConfigWeatherMenu:AddButton(('%s (%s)'):format(weatherLabel, weatherName))

        if not lastHoverWeatherName then
            lastHoverWeatherName = weatherName
        end

        btnPickWeather:on('hovered', function()
            hoverWeatherName = weatherName
        end)

        btnPickWeather:on('buttonPress', function()
            m:TriggerServerCallback('setWeather', function(err)
                if err then
                    GAME.Notification('Une erreur est survenue !')
                    return
                end

                GAME.Notification('La météo a été mise à jour.')

                Wait(500)
                environmentConfigWeatherMenu:Show(false)
            end, weatherHash)
        end)
    end

    adminMod.adminMenu:AddButton("Environnement", ''):SetRightText("➤"):SetIcon('fa-regular fa-hourglass'):on("buttonPress", function()
        if not CPlayer.HasPermission('manage_weather') and not CPlayer.HasPermission('send_message_to_players') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        adminMod.OpenToNextMenu(environmentConfigMenu, true)
    end)

    environmentConfigMenu:on('open', function()
        environmentConfigMenu:Reset()

        local environmentConfigState = GlobalState.EnvironmentConfig

        local btnSendRadiusMessage = environmentConfigMenu:AddButton("Envoyer un message de zone")
        btnSendRadiusMessage:SetIcon('fa-solid fa-bullhorn')
        btnSendRadiusMessage:on("buttonPress", function()
            local radiusInputBox = SEED.Classes.InputBox('Rayon', { type = 'number'})
            radiusInputBox:on('confirmed', function(radius)
                radiusInputBox:Close()

                if not radius or radius < 1 or radius > CFG.MaxMessageRadius then
                    GAME.Notification(('Rayon invalide, veuillez entrer un nombre entre 1 et %i.'):format(CFG.MaxMessageRadius))
                    return
                end

                local inputBox = SEED.Classes.InputBox('Message', { maxCharacters = 100 })
                inputBox:on('confirmed', function(message)
                    inputBox:Close()

                    if message == '' then
                        GAME.Notification('Message invalide.')
                        return
                    end

                    m:TriggerServerCallback('sendRadiusMessage', function(err)
                        if err then
                            GAME.Notification('Une erreur est survenue !')
                            return
                        end
                    end, message, radius)
                end)
            end)
        end)

        local btnSetWeather = environmentConfigMenu:AddButton("Choisir une météo")
        btnSetWeather:SetIcon('fa-solid fa-calendar-days')
        btnSetWeather:SetRightText(CFG.WeathersLabels[environmentConfigState.weather or `EXTRASUNNY`] or '')
        btnSetWeather:on("buttonPress", function()
            environmentConfigMenu:SwitchTo(environmentConfigWeatherMenu)
        end)

        local btnStopWeather = environmentConfigMenu:AddCheckbox("Arrêter la météo")
        btnStopWeather:SetIcon('fa-solid fa-stopwatch')
        btnStopWeather:SetChecked(not not environmentConfigState.autoWeatherPaused)
        btnStopWeather:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setAutoWeatherPaused', function(err)
                if err then
                    btnStopWeather:SetChecked(not checked)
                    GAME.Notification('Une erreur est survenue !')
                    return
                end

                GAME.Notification('La météo a été mise à jour.')
            end, checked)
        end)

        local btnSetClockTime = environmentConfigMenu:AddButton("Choisir l'heure")
        btnSetClockTime:SetIcon('fa-solid fa-clock')
        btnSetClockTime:SetRightText(environmentConfigState.clockTime and (environmentConfigState.clockTime[1] .. ':' .. environmentConfigState.clockTime[2]) or '00:00')
        btnSetClockTime:on("buttonPress", function(listIndex)
            local inputBox = SEED.Classes.InputBox('Temps (HH:MM)', { type = 'text', minCharacters = 5, maxCharacters = 5 })
            inputBox:on('confirmed', function(result)
                inputBox:Close()

                if not result or not result:match("^%d%d:%d%d$") then
                    GAME.Notification("Format incorrect, veuillez entrer l'heure au format HH:MM.")
                    return
                end

                local hours, minutes = result:match("(%d%d):(%d%d)")

                hours = tonumber(hours)
                minutes = tonumber(minutes)

                if hours > 23 or minutes > 59 then
                    GAME.Notification("Heure invalide, veuillez entrer une heure correcte.")
                    return
                end

                m:TriggerServerCallback('setClockTime', function(err)
                    if err then
                        GAME.Notification('Une erreur est survenue !')
                        return
                    end

                    btnSetClockTime:SetRightText(hours .. ':' .. minutes)
                    GAME.Notification('Le temps a été mis à jour.')
                end, { hours, minutes })
            end)
        end)

        local btnStopTime = environmentConfigMenu:AddCheckbox("Arrêter le temps")
        btnStopTime:SetIcon('fa-solid fa-stopwatch')
        btnStopTime:SetChecked(not not environmentConfigState.autoClockTimePaused)
        btnStopTime:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setAutoClockTimePaused', function(err)
                if err then
                    btnStopTime:SetChecked(not checked)
                    GAME.Notification('Une erreur est survenue !')
                    return
                end

                GAME.Notification('Le temps a été mis à jour.')
            end, checked)
        end)

        local overrideDayDurationButton = environmentConfigMenu:AddButton("Définir la durée d'une journée"):SetRightText(tostring(GlobalState.EnvironmentConfig.customDayDuration or CFG.DayDuration)..'h')
        overrideDayDurationButton:SetIcon("fa-solid fa-house-day")
        overrideDayDurationButton:on('buttonPress', function()
            local inputBox = SEED.Classes.InputBox('Durée d\'une journée (en heures)', { type = 'number' })
            inputBox:on('confirmed', function(result)
                m:TriggerServerCallback('setCustomDayDuration', function(err)
                    if err then
                        GAME.Notification('Une erreur est survenue !')
                        return
                    end

                    overrideDayDurationButton:SetRightText(tostring(result).."h")
                end, result)

                inputBox:Close()
            end)
        end)

        local btnBlackout = environmentConfigMenu:AddCheckbox("Activer le blackout")
        btnBlackout:SetIcon('fa-solid fa-bolt-slash')
        btnBlackout:SetChecked(not not environmentConfigState.blackout)
        btnBlackout:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setBlackout', function(err)
                if err then
                    btnBlackout:SetChecked(not checked)
                    GAME.Notification('Une erreur est survenue !')
                    return
                end

                GAME.Notification('Le blackout a été mis à jour.')
            end, checked)
        end)

        adminMod.CreateMediaManagementMenu(environmentConfigMenu)

        environmentConfigMenu:Refresh()
    end)
end)
--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

AUTH = {}

SEED.Global.LoginCamHandle = 0

local function handleAuthError(err, frame)
    if not err then
        return false
    end

    local errMsg = nil

    if type(err) == 'string' then
        errMsg = err
    else
        if err == E.ERRS.NO_GAME_IDENTIFIER then
            errMsg = i18n('err_no_game_identifier', PRODUCT_NAME)
        elseif err == E.ERRS.PLAYER_ALREADY_EXISTS then
            errMsg = i18n('err_player_already_exists')
        elseif err == E.ERRS.LOGIN_USERNAME_TAKEN then
            errMsg = i18n('err_login_username_taken')
        elseif err == E.ERRS.LOGIN_MAIL_TAKEN then
            errMsg = i18n('err_login_mail_taken')
        elseif err == E.ERRS.LOGIN_ONE_ACCOUNT_PER_GAME then
            errMsg = i18n('err_login_one_account_per_game')
        elseif err == E.ERRS.LOGIN_NO_ACCOUNT_FOUND then
            errMsg = i18n('err_login_no_account_found')
        elseif err == E.ERRS.LOGIN_NO_MAIL_ON_ACCOUNT then
            errMsg = i18n('err_login_no_mail')
        elseif err == E.ERRS.LOGIN_CANNOT_WITH then
            errMsg = i18n('err_login_cannot_with')
        elseif err == E.ERRS.LOGIN_PASSWORD_TOKEN_EXPIRED then
            errMsg = i18n('err_login_password_token_expired')
        elseif err == E.ERRS.LOGIN_ACCOUNT_NOT_TEMPORARY then
            errMsg = i18n('err_login_account_not_temp')
        end
    end

    local finalMsg = errMsg or i18n('generic_error')

    if frame then
        frame:SendMessage({
            action = "alert",
            data = { alertIcon = "error", alertTitle = "Oops...", alertText = finalMsg }
        })

        return true
    end

    GAME.Notification(finalMsg)

    return true
end

---@param token string
local function cacheLoginSessionToken(token)
    IO.Debug('Cache login session token', token)
    SetResourceKvp('login_session_token', token)
end

SEED.OnNet("auth:showUi", function(preloginData)
    local cfgLoginCamInfos = SEED.GetCurrentMapInfo().LoginCamInfos
    local cfgLoginCamInfo = cfgLoginCamInfos[math.random(1, #cfgLoginCamInfos)]

    DisplayRadar(false)

    local camCoords = cfgLoginCamInfo.coords
    SetFocusPosAndVel(camCoords.x, camCoords.y, camCoords.z, 0.0, 0.0, 0.0)

    -- Wait for area to be loaded before showing the camera
    GAME.RequestCollisionAtCoords(camCoords, 100.0)

    local camRot = cfgLoginCamInfo.rotation
    SEED.Global.LoginCamHandle = GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camCoords, camRot, 90.0, true, 2)
    RenderScriptCams(true, false, 0, false, false, 0)

    GAME.LoadingPromptHide()
    DoScreenFadeIn(1000)
    Wait(1000)

    local frame = SEED.GetFrame("auth")

    if not frame then
        frame = SEED.AddFrame("auth", ("https://cfx-nui-%s/ui/auth/dist/index.html"):format(CURRENT_RESOURCE), false)

        frame:on('load', function()
            frame:SendMessage({ action = 'setAdditionalInfos', data = {
                serverName = SERVER_NAME,
                lastAccount = preloginData?.lastAccount,
                onlinePlayers = preloginData?.onlinePlayers,
                maxPlayers = preloginData?.maxPlayers
            } })

            frame:Show()
        end)

        frame:on('message', function(message, cb)
            local action = message.action
            local data = message.data

            if action == "login" then
                SEED.TriggerServerCallback('auth:login', function(err, newPreloginData, token)
                    if handleAuthError(err, frame) then
                        return
                    end

                    if token then
                        cacheLoginSessionToken(token)
                    end

                    preloginData = newPreloginData
                    frame:SendMessage({ action = 'setAdditionalInfos', data = newPreloginData })
                end, data.username, data.password, data.remember)
            elseif action == 'loginWith' then
                SEED.TriggerServerCallback('auth:loginWith', function(err, newPreloginData, token)
                    if err == E.ERRS.LOGIN_NO_ACCOUNT_FOUND then
                        frame:SendMessage({ action = 'registerAccountWith', data = { method = data.method, username = newPreloginData.preferredAccountUsername } })
                        return
                    end

                    if handleAuthError(err, frame) then
                        return
                    end

                    if token then
                        cacheLoginSessionToken(token)
                    end

                    preloginData = newPreloginData
                    frame:SendMessage({ action = 'setAdditionalInfos', data = newPreloginData })
                end, data.method)
            elseif action == 'register' then
                SEED.TriggerServerCallback('auth:register', function(err, newPreloginData, token)
                    if handleAuthError(err, frame) then
                        return
                    end

                    if token then
                        cacheLoginSessionToken(token)
                    end

                    preloginData = newPreloginData
                    frame:SendMessage({ action = 'setAdditionalInfos', data = newPreloginData })
                end, data.username, data.password, data.mail, data.remember)
            elseif action == 'register-with' then
                SEED.TriggerServerCallback('auth:registerWith', function(err, newPreloginData, token)
                    if handleAuthError(err, frame) then
                        return
                    end

                    if token then
                        cacheLoginSessionToken(token)
                    end

                    preloginData = newPreloginData
                    frame:SendMessage({ action = 'setAdditionalInfos', data = newPreloginData })
                end, data.method, data.username)
            elseif action == 'edit-name' then
                if data.nickname == preloginData?.lastAccount?.nickname then
                    return
                end

                SEED.TriggerServerCallback('auth:editNickname', function(err)
                    if handleAuthError(err, frame) then
                        return
                    end

                    GAME.Notification(('Pseudonyme modifié %savec succès.'):format(RAGE_Color('Green')))

                    if preloginData?.lastAccount then
                        preloginData.lastAccount.nickname = data.nickname
                    end

                    frame:SendMessage({ action = 'setAdditionalInfos', data = {
                        lastAccount = {
                            nickname = data.nickname
                        }
                    } })
                end, data.nickname)
            elseif action == 'edit-mail' then
                SEED.TriggerServerCallback('auth:editMail', function(err)
                    if handleAuthError(err, frame) then
                        return
                    end

                    GAME.Notification(('Mail modifié %savec succès.'):format(RAGE_Color('Green')))
                end, data.mail)
            elseif action == 'askPasswordReset' then
                SEED.TriggerServerCallback('auth:askPasswordReset', function(err)
                    if handleAuthError(err, frame) then
                        return
                    end

                    frame:SendMessage({ action = 'passwordResetSubmitUsername', data = { username = data.username } })
                end, data.username)
            elseif action == 'isPasswordResetTokenValid' then
                SEED.TriggerServerCallback('auth:isPasswordResetTokenValid', function(err)
                    if handleAuthError(err, frame) then
                        return
                    end

                    frame:SendMessage({ action = 'passwordResetSubmitToken', data = { username = data.username, token = data.token } })
                end, data.username, data.token)
            elseif action == 'passwordReset' then
                SEED.TriggerServerCallback('auth:passwordReset', function(err)
                    if handleAuthError(err, frame) then
                        return
                    end

                    GAME.Notification(('Mot de passe modifié %savec succès.'):format(RAGE_Color('Green')))
                    frame:SendMessage({ action = 'goToIndex' })
                end, data.username, data.token, data.password)
            elseif action == 'play' then
                SEED.EmitServer('auth:play')
            elseif action == 'logout' then
                SEED.EmitServer('auth:logout')
            end

            cb('ok')
        end)

        frame:Focus(true)
    end
end)

SEED.OnNet('auth:play:error', function(err)
    handleAuthError(err, SEED.GetFrame("auth"))
end)

function AUTH.DestroyUi()
    local frame = SEED.GetFrame('auth')
    if not frame then
        return
    end

    frame:Destroy()
end

SEED.On('auth:openRegisterUi', function()
    if not CPlayer.AccountIsTemporary() then return end

    local frame = SEED.GetFrame("auth-temporary")

    if not frame then
        frame = SEED.AddFrame("auth-temporary", ("https://cfx-nui-%s/ui/auth/dist/index.html"):format(CURRENT_RESOURCE), false)

        frame:on('load', function()
            frame:SendMessage({ action = 'createPermanentAccount', data = { username = CPlayer.AccountGetUsername(), mail = CPlayer.AccountGetMail() } })
            frame:Show()
        end)

        frame:on('message', function(message, cb)
            local action = message.action
            local data = message.data

            if action == 'register' then
                SEED.TriggerServerCallback('auth:setPermanentAccount', function(err, token)
                    if handleAuthError(err, frame) then
                        return
                    end

                    frame:Destroy()

                    if token then
                        cacheLoginSessionToken(token)
                    end

                    local msg = ('Félicitations, votre compte est maintenant enregistré en tant que compte permanent ! Vous avez reçu %s %s offert en boutique !'):format(
                        SEED.LocalizeShopToken(GlobalCFG.PermanentAccountShopTokensReward),
                        SEED.GetLocalizedShopTokenName()
                    )

                    GAME.Notification(msg)
                end, data.password, data.mail, data.remember)
            elseif action == 'cancelPermanentAccount' then
                frame:Destroy()
            end

            cb()
        end)

        frame:Focus(true)
    end
end)
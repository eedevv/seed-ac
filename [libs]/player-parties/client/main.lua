--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CPlayerParties : SHPlayerParties
local m = iAm("player-parties")

---@type CTargetSelection
local targetSelection = Modules.Get("target-selection")

local currentParty

function m.GetCurrentParty()
    return currentParty
end

function m.RemoveCurrentParty()
    currentParty = nil

    m:Emit('partyRemoved')
end

function m.SetNewOwnership(newOwnerId)
    if not currentParty then return end
    currentParty.playerHostServerId = newOwnerId
end

function m.LeaveParty()
    local p = promise.new()
    m:TriggerServerCallback("leaveParty", function(err)
        p:resolve(err)
    end)
    local err = Citizen.Await(p)
    if err then
        return GAME.Notification(CFG.Errors[err])
    end
    GAME.Notification("Partie <b>~r~quittée</b>")
    PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")
    m.RemoveCurrentParty()
end

---@param text string
function m.ShowSplashText(text)
    m:Thread(function()
        local run = true
        ---@type Scaleform
        local splashScaleform = SEED.Classes.Scaleform('MIDSIZED_MESSAGE')
        splashScaleform:Init()

        SetTimeout(3000, function()
            run = false
        end)

        while run do
            splashScaleform:Call("SHOW_COND_SHARD_MESSAGE", text,"")
            splashScaleform:Draw()
            Wait(0)
        end
        splashScaleform:Destroy()
    end)
    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET")
    --PlaySoundFrontend(-1, "Criminal_Damage_High_Value", "GTAO_FM_Events_Soundset")
end

function m.InvitePlayerToParty(afterSelectCb, successCb, cancelCb)
    targetSelection.StartSelection(false, true, function(selectedPlayer, selectedPlayerServerId)
        if afterSelectCb then
            afterSelectCb()
        end

        m:TriggerServerCallback("invitePlayerToParty", function(errorCode)
            if errorCode then
                return GAME.Notification(CFG.Errors[errorCode])
            end
            GAME.Notification("Joueur <b>~g~invité</b>")

            if successCb then
                successCb()
            end
        end, selectedPlayerServerId)
    end, function()
        if cancelCb then
            cancelCb()
        end
    end)
end

function m.StartParty(successCb)
    m:TriggerServerCallback("startParty", function(errorCode)
        if errorCode then
            return GAME.Notification(CFG.Errors[errorCode])
        end

        GAME.Notification("Partie <b>~g~commencée</b>")
        PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")

        if successCb then
            successCb()
        end
    end)
end

m:OnNet("setParty", function(partyData)
    IO.Debug(("Party set to: %s"):format(json.encode(partyData)))
    currentParty = partyData
    GAME.Notification("Vous avez rejoint une ~y~partie")
end)

m:OnNet("partyRemoved", function()
    IO.Debug("Party removed")
    GAME.Notification("Votre partie est ~r~terminée")
    m.RemoveCurrentParty()
end)

m:OnNet("playerJoined", function(playerId, playerLeaderboard, playerPartyState)
    if not currentParty then
        return
    end
    if not currentParty.players then
        currentParty.players = {}
    end
    currentParty.players[playerId] = playerPartyState

    m:Emit('playerJoined', playerId, playerLeaderboard, playerPartyState)
end)

m:OnNet("playerLeft", function(playerId, newOwnerId)
    if not currentParty then return end

    currentParty.players[playerId] = nil

    if newOwnerId then
        currentParty.playerHostServerId = newOwnerId
    end
end)

m:OnNet("stateChanged", function(newState)
    if not currentParty then return end

    currentParty.state = newState
    local playersLen <const> = Utils.Table.Length(currentParty.players)
    if newState == m.PlayerPartyState.PLAYING then
        if currentParty.extra.noBigMessage then return end
        SetTimeout(500, function()
            ScaleformUI.BigMessageInstance:ShowMpWastedMessage(("~y~%s"):format(currentParty.type:upper()), ("Partie démarrée avec ~y~%i joueur%s"):format(playersLen, playersLen > 1 and "s" or ""), 4500)
            PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET")
            PlaySoundFrontend(-1, "Criminal_Damage_High_Value", "GTAO_FM_Events_Soundset")
        end)
    end
end)

m:OnNet("invited", function(hostServerId, hostDisplayName, partyType)
    if currentParty then
        return
    end

    GAME.ChoiceNotification("Parties & Activités", ("~y~Invitation (%s)"):format(partyType), ("Vous avez été invité dans la partie de ~g~%s~s~. Souhaitez-vous la rejoindre ?"):format(hostDisplayName), "CHAR_ACTING_UP", nil, function()
        m:EmitServer("acceptPartyInvitation", hostServerId)
    end, function()
        m:EmitServer("declinePartyInvitation", hostServerId)
    end)
end)

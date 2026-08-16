--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CPlayerParties : SHPlayerParties
local m = iAm("player-parties")
local CFG = m:CFG()

--- @param partyType string
--- @param onPartyCreationRequested fun(extras)
--- @param onMenuClosed fun(_: any, goingToMenu: boolean)
function m.CreatePartyMenu(partyType, npc, customButtons, onPartyCreationRequested, onMenuClosed)
    customButtons = customButtons or {}
    local menu = SEED.Classes.xMenu(("party_%s"):format(partyType), partyType:upper(), "Gestion de partie", true, false)

    local function analyzeMenuDistance()
        local playerPed = CPlayer().Ped
        local baseCoords = GetEntityCoords(playerPed)
        m:Thread(function()
            while menu:IsVisible() do
                local playerCoords = GetEntityCoords(playerPed)

                local distance = #(playerCoords - baseCoords)

                if distance > CFG.MaxDistanceMenu then
                    menu:Show(false)
                    return
                end

                Wait(1000)
            end
        end)
    end

    local function refreshMenu()
        local newMenu = m.CreatePartyMenu(partyType, npc, customButtons, onPartyCreationRequested, onMenuClosed)
        menu:SwitchTo(newMenu)
        newMenu.previousMenu = nil
    end

    local currentParty = m.GetCurrentParty()

    if not currentParty then
        menu:AddButton("Créer une partie"):on("buttonPress", function()
            onPartyCreationRequested(refreshMenu)
        end)

        --Customs buttons
        -- Exemple : {
        --	{
        --		button = "AddButton", cbName = "buttonPress", label = "Test", cb = function(menu)
        --			IO.Debug("Ceci est un test")
        --		end
        --	},
        for _, item in pairs(customButtons) do
            menu[item.button](menu, item.label):on(item.cbName, function()
                item.cb(menu, npc)
            end)
        end

        goto skip
    end

    if currentParty.type ~= partyType then
        IO.Debug("Party type mismatch")
        goto skip
    end

    -- [[ HOST ]]
    if currentParty.playerHostServerId == CPlayer().ServerID then

        if currentParty.state == m.PlayerPartyState.WAITING then
            -- Invite to party
            menu:AddButton("Inviter un joueur"):SetRightText("🔑"):on("buttonPress", function()
                menu:Show(false)
                m.InvitePlayerToParty(function()
                    menu:Show(true)
                end, function()
                    refreshMenu()
                end)
            end)

            -- Start party
            menu:AddButton("Commencer la partie"):SetRightText("🚩"):on("buttonPress", function()
                m.StartParty(function()
                    menu:Show(false)
                end)
            end)
        end

        -- End party
        menu:AddButton("Clôturer la partie"):SetRightText("❌"):on("buttonPress", function()
            m:TriggerServerCallback("endParty", function(errorCode)
                if errorCode then
                    return GAME.Notification(CFG.Errors[errorCode])
                end
                PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")
                refreshMenu()
            end)
        end)
    end
    -- Leave party
    menu:AddButton("Quitter la partie"):on("buttonPress", function()
        m.LeaveParty()
        refreshMenu()
    end)

    menu:AddButton(("Joueurs dans la partie: %i"):format(Utils.Table.Length(currentParty.players)))

    :: skip ::

    menu:on("close", onMenuClosed)
    analyzeMenuDistance()
    
    return menu
end
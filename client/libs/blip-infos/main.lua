--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_RDR3 then
    return
end

BlipInfos = BlipInfos or {}

local BLIP_INFO_DATA = {}
local freeDict = nil
local loadedDict = nil

local function ensureBlipInfo(blipHandle)
    SetBlipAsMissionCreatorBlip(blipHandle, true)
    
    if not BLIP_INFO_DATA[blipHandle] then BLIP_INFO_DATA[blipHandle] = {} end

    local blipinfoData = BLIP_INFO_DATA[blipHandle]
    if not blipinfoData.title then blipinfoData.title = "" end
    if type(blipinfoData.rockstarVerified) ~= "boolean" then blipinfoData.rockstarVerified = false end
    if not blipinfoData.info then blipinfoData.info = {} end
    if not blipinfoData.money then blipinfoData.money = "" end
    if not blipinfoData.rp then blipinfoData.rp = "" end
    if not blipinfoData.dict then blipinfoData.dict = "" end
    if not blipinfoData.tex then blipinfoData.tex = "" end
    return blipinfoData
end

local function setBlipInfoTitle(blipHandle, title, rockstarVerified)
    local data = ensureBlipInfo(blipHandle)
    data.title = title or ""
    data.rockstarVerified = rockstarVerified or false
end

local function setBlipInfoImage(blipHandle, dict, tex)
    local data = ensureBlipInfo(blipHandle)
    data.dict = dict or ""
    data.tex = tex or ""
end

local function setBlipInfoEconomy(blipHandle, rp, money)
    local data = ensureBlipInfo(blipHandle)
    data.money = tostring(money) or ""
    data.rp = tostring(rp) or ""
end

local function setBlipInfo(blipHandle, info)
    local data = ensureBlipInfo(blipHandle)
    data.info = info
end

local function addBlipInfoText(blipHandle, leftText, rightText)
    local data = ensureBlipInfo(blipHandle)
    if rightText then
        data.info[#data.info + 1] = {1, leftText or "", rightText or ""}
    else
        data.info[#data.info + 1] = {5, leftText or "", ""}
    end
end

local function addBlipInfoName(blipHandle, leftText, rightText)
    local data = ensureBlipInfo(blipHandle)
    data.info[#data.info + 1] = {3, leftText or "", rightText or ""}
end

local function addBlipInfoHeader(blipHandle, leftText, rightText)
    local data = ensureBlipInfo(blipHandle)
    data.info[#data.info + 1] = {4, leftText or "", rightText or ""}
end

local function addBlipInfoIcon(blipHandle, leftText, rightText, iconId, iconColour, checked)
    local data = ensureBlipInfo(blipHandle)
    data.info[#data.info + 1] = {2, leftText or "Blip", rightText or "", iconId or 0, iconColour or 0, checked or false}
end

local display = 1
local function updateDisplay()
    ---@type Scaleform
    SEED.Classes.Scaleform.CallFrontend("DISPLAY_DATA_SLOT", display)
end

local function setColumnState(column, state)
    SEED.Classes.Scaleform.CallFrontend("SHOW_COLUMN", column, state)
end

local function showDisplay(show)
    setColumnState(display, show)
end

local function setIcon(index, title, text, icon, iconColor, completed)
    SEED.Classes.Scaleform.CallFrontend("SET_DATA_SLOT", display, index, 65, 3, 2, 0, 1, title, text, icon, iconColor, completed)
end

local function setText(index, title, text, textType)
    SEED.Classes.Scaleform.CallFrontend("SET_DATA_SLOT", display, index, 65, 3, textType or 0, 0, 0, title, text)
end

local _entries = 0
local function clearDisplay()
    SEED.Classes.Scaleform.CallFrontend("SET_DATA_SLOT_EMPTY", display)

    _entries = 0
end

local function setTitle(title, rockstarVerified, rp, money, dict, tex)
    SEED.Classes.Scaleform.CallFrontend("SET_COLUMN_TITLE", display, "", title, rockstarVerified, dict, tex, 0, 0, rp, money)
end

local function addText(title, desc, style)
    setText(_entries, title, desc, style or 1)
    _entries = _entries + 1
end

local function addIcon(title, desc, icon, color, checked)
    setIcon(_entries, title, desc, icon, color, checked)
    _entries = _entries + 1
end

local function freeDictIfNeeded()
    if freeDict then
        freeDict()
        freeDict = nil
        loadedDict = nil
    end
end

---@param blipHandle number
---@param title string
---@param dict string
---@param tex string
---@param content table { table { type: string, ... } }
---@param rp string @Optionnal
---@param money string @Optionnal
---@param rockstarVerified boolean
function BlipInfos.RegisterInfoBlip(blipHandle, title, dict, tex, content, rp, money, rockstarVerified)
    setBlipInfoTitle(blipHandle, title, rockstarVerified)

    if dict and tex then
        setBlipInfoImage(blipHandle, dict, tex)
    end

    if rp or money then
        setBlipInfoEconomy(blipHandle, rp, money)
    end

    content = content or {}
    for i = 1, #content, 1 do
        local data = content[i]

        if data.type == "header" then
            addBlipInfoHeader(blipHandle, data.leftText, data.rightText)
        elseif data.type == "text" then
            addBlipInfoText(blipHandle, data.leftText, data.rightText)
        elseif data.type == "name" then
            addBlipInfoName(blipHandle, data.leftText, data.rightText)
        elseif data.type == "icon" then
            addBlipInfoIcon(blipHandle, data.leftText, data.rightText, data.iconId, data.iconColor, data.checked)
        end
    end
end

function BlipInfos.UnregisterBlipInfo(blipHandle)
    if not blipHandle then
        return
    end

    BLIP_INFO_DATA[blipHandle] = nil
end

SEED.Thread(function()
    local currentBlip = nil
    while true do
        Wait(0)

        --Is in map
        local triggerId, menuIndex = GetPauseMenuSelection()
        if (triggerId ~= 0 and triggerId ~= 53) or menuIndex == -1 then
            goto continue
        end

        if not IsFrontendReadyForControl() then
            freeDictIfNeeded()
            currentBlip = nil
            goto continue
        end

        if not IsHoveringOverMissionCreatorBlip() and currentBlip then
            freeDictIfNeeded()
            currentBlip = nil
            showDisplay(false)
            goto continue
        end

        local blip = GetNewSelectedMissionCreatorBlip()
        if not DoesBlipExist(blip) or currentBlip == blip or not BLIP_INFO_DATA[blip] then
            goto continue
        end

        currentBlip = blip
        local data = ensureBlipInfo(blip)

        TakeControlOfFrontend()
        clearDisplay()

        if data.dict ~= "" and data.tex ~= "" and data.dict ~= loadedDict then
            freeDictIfNeeded()
            freeDict = GAME.RequestStreamedTextureDict(data.dict)
            loadedDict = data.dict
        end

        setTitle(data.title, data.rockstarVerified, data.rp, data.money, data.dict, data.tex)
        for i = 1, #data.info, 1 do
            local info = data.info[i]
            if info[1] == 2 then
                addIcon(info[2], info[3], info[4], info[5], info[6])
            else
                addText(info[2], info[3], info[1])
            end
        end

        showDisplay(true)
        updateDisplay()
        ReleaseControlOfFrontend()

        :: continue ::
    end
end)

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

ScaleformUI = {}

--///////////////////////////////////////////////////////////--
local function strIsNullOrEmpty(s)
    return s == nil or s == '' or not not tostring(s):find("^%s*$")
end

local function math_round(num, numDecimalPlaces)
    return tonumber(string.format("%." .. (numDecimalPlaces or 0) .. "f", num))
end

local function resolutionMaintainRatio()
    local screenW, screenH = GetActiveScreenResolution()
    local ratio = screenW / screenH
    local width = 1080 * ratio
    return vec2(width, 1080)
end

local function safezoneBounds()
    local t = GetSafeZoneSize()
    local  g = math_round(t, 2)
    g = (g * 100) - 90
    g = 10 - g

    local screenW = 720 * GetScreenAspectRatio(false)
    local screenH = 720
    local ratio = screenW / screenH
    local wmp = ratio * 5.4

    return vec2(math_round(g * wmp), math_round(g * 5.4))
end

local function formatXWYH(value)
    local ratio = resolutionMaintainRatio()
    return value / ratio
end

local string_sub = string.sub
local string_byte = string.byte
local addSubstring = AddTextComponentSubstringPlayerName

local MAX_CHUNK_BYTES = 99

---@param str string
local function addTextComponentSubstrings(str)
    local len = #str
    if len <= MAX_CHUNK_BYTES then
        addSubstring(str)
        return
    end

    local startPos = 1
    while startPos <= len do
        local endPos = startPos + MAX_CHUNK_BYTES - 1
        if endPos >= len then
            addSubstring(string_sub(str, startPos))
            return
        end

        local nextByte = string_byte(str, endPos + 1)
        while nextByte and nextByte >= 0x80 and nextByte <= 0xBF and endPos > startPos do
            endPos = endPos - 1
            nextByte = string_byte(str, endPos + 1)
        end

        addSubstring(string_sub(str, startPos, endPos))
        startPos = endPos + 1
    end
end

--///////////////////////////////////////////////////////////--
ScaleformUI.Colours = {
    NONE = -1,
    HUD_COLOUR_PURE_WHITE = 0,
    HUD_COLOUR_WHITE = 1,
    HUD_COLOUR_BLACK = 2,
    HUD_COLOUR_GREY = 3,
    HUD_COLOUR_GREYLIGHT = 4,
    HUD_COLOUR_GREYDARK = 5,
    HUD_COLOUR_RED = 6,
    HUD_COLOUR_REDLIGHT = 7,
    HUD_COLOUR_REDDARK = 8,
    HUD_COLOUR_BLUE = 9,
    HUD_COLOUR_BLUELIGHT = 10,
    HUD_COLOUR_BLUEDARK = 11,
    HUD_COLOUR_YELLOW = 12,
    HUD_COLOUR_YELLOWLIGHT = 13,
    HUD_COLOUR_YELLOWDARK = 14,
    HUD_COLOUR_ORANGE = 15,
    HUD_COLOUR_ORANGELIGHT = 16,
    HUD_COLOUR_ORANGEDARK = 17,
    HUD_COLOUR_GREEN = 18,
    HUD_COLOUR_GREENLIGHT = 19,
    HUD_COLOUR_GREENDARK = 20,
    HUD_COLOUR_PURPLE = 21,
    HUD_COLOUR_PURPLELIGHT = 22,
    HUD_COLOUR_PURPLEDARK = 23,
    HUD_COLOUR_PINK = 24,
    HUD_COLOUR_RADAR_HEALTH = 25,
    HUD_COLOUR_RADAR_ARMOUR = 26,
    HUD_COLOUR_RADAR_DAMAGE = 27,
    HUD_COLOUR_NET_PLAYER1 = 28,
    HUD_COLOUR_NET_PLAYER2 = 29,
    HUD_COLOUR_NET_PLAYER3 = 30,
    HUD_COLOUR_NET_PLAYER4 = 31,
    HUD_COLOUR_NET_PLAYER5 = 32,
    HUD_COLOUR_NET_PLAYER6 = 33,
    HUD_COLOUR_NET_PLAYER7 = 34,
    HUD_COLOUR_NET_PLAYER8 = 35,
    HUD_COLOUR_NET_PLAYER9 = 36,
    HUD_COLOUR_NET_PLAYER10 = 37,
    HUD_COLOUR_NET_PLAYER11 = 38,
    HUD_COLOUR_NET_PLAYER12 = 39,
    HUD_COLOUR_NET_PLAYER13 = 40,
    HUD_COLOUR_NET_PLAYER14 = 41,
    HUD_COLOUR_NET_PLAYER15 = 42,
    HUD_COLOUR_NET_PLAYER16 = 43,
    HUD_COLOUR_NET_PLAYER17 = 44,
    HUD_COLOUR_NET_PLAYER18 = 45,
    HUD_COLOUR_NET_PLAYER19 = 46,
    HUD_COLOUR_NET_PLAYER20 = 47,
    HUD_COLOUR_NET_PLAYER21 = 48,
    HUD_COLOUR_NET_PLAYER22 = 49,
    HUD_COLOUR_NET_PLAYER23 = 50,
    HUD_COLOUR_NET_PLAYER24 = 51,
    HUD_COLOUR_NET_PLAYER25 = 52,
    HUD_COLOUR_NET_PLAYER26 = 53,
    HUD_COLOUR_NET_PLAYER27 = 54,
    HUD_COLOUR_NET_PLAYER28 = 55,
    HUD_COLOUR_NET_PLAYER29 = 56,
    HUD_COLOUR_NET_PLAYER30 = 57,
    HUD_COLOUR_NET_PLAYER31 = 58,
    HUD_COLOUR_NET_PLAYER32 = 59,
    HUD_COLOUR_SIMPLEBLIP_DEFAULT = 60,
    HUD_COLOUR_MENU_BLUE = 61,
    HUD_COLOUR_MENU_GREY_LIGHT = 62,
    HUD_COLOUR_MENU_BLUE_EXTRA_DARK = 63,
    HUD_COLOUR_MENU_YELLOW = 64,
    HUD_COLOUR_MENU_YELLOW_DARK = 65,
    HUD_COLOUR_MENU_GREEN = 66,
    HUD_COLOUR_MENU_GREY = 67,
    HUD_COLOUR_MENU_GREY_DARK = 68,
    HUD_COLOUR_MENU_HIGHLIGHT = 69,
    HUD_COLOUR_MENU_STANDARD = 70,
    HUD_COLOUR_MENU_DIMMED = 71,
    HUD_COLOUR_MENU_EXTRA_DIMMED = 72,
    HUD_COLOUR_BRIEF_TITLE = 73,
    HUD_COLOUR_MID_GREY_MP = 74,
    HUD_COLOUR_NET_PLAYER1_DARK = 75,
    HUD_COLOUR_NET_PLAYER2_DARK = 76,
    HUD_COLOUR_NET_PLAYER3_DARK = 77,
    HUD_COLOUR_NET_PLAYER4_DARK = 78,
    HUD_COLOUR_NET_PLAYER5_DARK = 79,
    HUD_COLOUR_NET_PLAYER6_DARK = 80,
    HUD_COLOUR_NET_PLAYER7_DARK = 81,
    HUD_COLOUR_NET_PLAYER8_DARK = 82,
    HUD_COLOUR_NET_PLAYER9_DARK = 83,
    HUD_COLOUR_NET_PLAYER10_DARK = 84,
    HUD_COLOUR_NET_PLAYER11_DARK = 85,
    HUD_COLOUR_NET_PLAYER12_DARK = 86,
    HUD_COLOUR_NET_PLAYER13_DARK = 87,
    HUD_COLOUR_NET_PLAYER14_DARK = 88,
    HUD_COLOUR_NET_PLAYER15_DARK = 89,
    HUD_COLOUR_NET_PLAYER16_DARK = 90,
    HUD_COLOUR_NET_PLAYER17_DARK = 91,
    HUD_COLOUR_NET_PLAYER18_DARK = 92,
    HUD_COLOUR_NET_PLAYER19_DARK = 93,
    HUD_COLOUR_NET_PLAYER20_DARK = 94,
    HUD_COLOUR_NET_PLAYER21_DARK = 95,
    HUD_COLOUR_NET_PLAYER22_DARK = 96,
    HUD_COLOUR_NET_PLAYER23_DARK = 97,
    HUD_COLOUR_NET_PLAYER24_DARK = 98,
    HUD_COLOUR_NET_PLAYER25_DARK = 99,
    HUD_COLOUR_NET_PLAYER26_DARK = 100,
    HUD_COLOUR_NET_PLAYER27_DARK = 101,
    HUD_COLOUR_NET_PLAYER28_DARK = 102,
    HUD_COLOUR_NET_PLAYER29_DARK = 103,
    HUD_COLOUR_NET_PLAYER30_DARK = 104,
    HUD_COLOUR_NET_PLAYER31_DARK = 105,
    HUD_COLOUR_NET_PLAYER32_DARK = 106,
    HUD_COLOUR_BRONZE = 107,
    HUD_COLOUR_SILVER = 108,
    HUD_COLOUR_GOLD = 109,
    HUD_COLOUR_PLATINUM = 110,
    HUD_COLOUR_GANG1 = 111,
    HUD_COLOUR_GANG2 = 112,
    HUD_COLOUR_GANG3 = 113,
    HUD_COLOUR_GANG4 = 114,
    HUD_COLOUR_SAME_CREW = 115,
    HUD_COLOUR_FREEMODE = 116,
    HUD_COLOUR_PAUSE_BG = 117,
    HUD_COLOUR_FRIENDLY = 118,
    HUD_COLOUR_ENEMY = 119,
    HUD_COLOUR_LOCATION = 120,
    HUD_COLOUR_PICKUP = 121,
    HUD_COLOUR_PAUSE_SINGLEPLAYER = 122,
    HUD_COLOUR_FREEMODE_DARK = 123,
    HUD_COLOUR_INACTIVE_MISSION = 124,
    HUD_COLOUR_DAMAGE = 125,
    HUD_COLOUR_PINKLIGHT = 126,
    HUD_COLOUR_PM_MITEM_HIGHLIGHT = 127,
    HUD_COLOUR_SCRIPT_VARIABLE = 128,
    HUD_COLOUR_YOGA = 129,
    HUD_COLOUR_TENNIS = 130,
    HUD_COLOUR_GOLF = 131,
    HUD_COLOUR_SHOOTING_RANGE = 132,
    HUD_COLOUR_FLIGHT_SCHOOL = 133,
    HUD_COLOUR_NORTH_BLUE = 134,
    HUD_COLOUR_SOCIAL_CLUB = 135,
    HUD_COLOUR_PLATFORM_BLUE = 136,
    HUD_COLOUR_PLATFORM_GREEN = 137,
    HUD_COLOUR_PLATFORM_GREY = 138,
    HUD_COLOUR_FACEBOOK_BLUE = 139,
    HUD_COLOUR_INGAME_BG = 140,
    HUD_COLOUR_DARTS = 141,
    HUD_COLOUR_WAYPOINT = 142,
    HUD_COLOUR_MICHAEL = 143,
    HUD_COLOUR_FRANKLIN = 144,
    HUD_COLOUR_TREVOR = 145,
    HUD_COLOUR_GOLF_P1 = 146,
    HUD_COLOUR_GOLF_P2 = 147,
    HUD_COLOUR_GOLF_P3 = 148,
    HUD_COLOUR_GOLF_P4 = 149,
    HUD_COLOUR_WAYPOINTLIGHT = 150,
    HUD_COLOUR_WAYPOINTDARK = 151,
    HUD_COLOUR_PANEL_LIGHT = 152,
    HUD_COLOUR_MICHAEL_DARK = 153,
    HUD_COLOUR_FRANKLIN_DARK = 154,
    HUD_COLOUR_TREVOR_DARK = 155,
    HUD_COLOUR_OBJECTIVE_ROUTE = 156,
    HUD_COLOUR_PAUSEMAP_TINT = 157,
    HUD_COLOUR_PAUSE_DESELECT = 158,
    HUD_COLOUR_PM_WEAPONS_PURCHASABLE = 159,
    HUD_COLOUR_PM_WEAPONS_LOCKED = 160,
    HUD_COLOUR_END_SCREEN_BG = 161,
    HUD_COLOUR_CHOP = 162,
    HUD_COLOUR_PAUSEMAP_TINT_HALF = 163,
    HUD_COLOUR_NORTH_BLUE_OFFICIAL = 164,
    HUD_COLOUR_SCRIPT_VARIABLE_2 = 165,
    HUD_COLOUR_H = 166,
    HUD_COLOUR_HDARK = 167,
    HUD_COLOUR_T = 168,
    HUD_COLOUR_TDARK = 169,
    HUD_COLOUR_HSHARD = 170,
    HUD_COLOUR_CONTROLLER_MICHAEL = 171,
    HUD_COLOUR_CONTROLLER_FRANKLIN = 172,
    HUD_COLOUR_CONTROLLER_TREVOR = 173,
    HUD_COLOUR_CONTROLLER_CHOP = 174,
    HUD_COLOUR_VIDEO_EDITOR_VIDEO = 175,
    HUD_COLOUR_VIDEO_EDITOR_AUDIO = 176,
    HUD_COLOUR_VIDEO_EDITOR_TEXT = 177,
    HUD_COLOUR_HB_BLUE = 178,
    HUD_COLOUR_HB_YELLOW = 179,
    HUD_COLOUR_VIDEO_EDITOR_SCORE = 180,
    HUD_COLOUR_VIDEO_EDITOR_AUDIO_FADEOUT = 181,
    HUD_COLOUR_VIDEO_EDITOR_TEXT_FADEOUT = 182,
    HUD_COLOUR_VIDEO_EDITOR_SCORE_FADEOUT = 183,
    HUD_COLOUR_HEIST_BACKGROUND = 184,
    HUD_COLOUR_VIDEO_EDITOR_AMBIENT = 185,
    HUD_COLOUR_VIDEO_EDITOR_AMBIENT_FADEOUT = 186,
    HUD_COLOUR_GB = 187,
    HUD_COLOUR_G = 188,
    HUD_COLOUR_B = 189,
    HUD_COLOUR_LOW_FLOW = 190,
    HUD_COLOUR_LOW_FLOW_DARK = 191,
    HUD_COLOUR_G1 = 192,
    HUD_COLOUR_G2 = 193,
    HUD_COLOUR_G3 = 194,
    HUD_COLOUR_G4 = 195,
    HUD_COLOUR_G5 = 196,
    HUD_COLOUR_G6 = 197,
    HUD_COLOUR_G7 = 198,
    HUD_COLOUR_G8 = 199,
    HUD_COLOUR_G9 = 200,
    HUD_COLOUR_G10 = 201,
    HUD_COLOUR_G11 = 202,
    HUD_COLOUR_G12 = 203,
    HUD_COLOUR_G13 = 204,
    HUD_COLOUR_G14 = 205,
    HUD_COLOUR_G15 = 206,
    HUD_COLOUR_ADVERSARY = 207,
    HUD_COLOUR_DEGEN_RED = 208,
    HUD_COLOUR_DEGEN_YELLOW = 209,
    HUD_COLOUR_DEGEN_GREEN = 210,
    HUD_COLOUR_DEGEN_CYAN = 211,
    HUD_COLOUR_DEGEN_BLUE = 212,
    HUD_COLOUR_DEGEN_MAGENTA = 213,
    HUD_COLOUR_STUNT_1 = 214,
    HUD_COLOUR_STUNT_2 = 215,
    HUD_COLOUR_SPECIAL_RACE_SERIES = 216,
    HUD_COLOUR_SPECIAL_RACE_SERIES_DARK = 217,
    HUD_COLOUR_CS = 218,
    HUD_COLOUR_CS_DARK = 219,
    HUD_COLOUR_TECH_GREEN = 220,
    HUD_COLOUR_TECH_GREEN_DARK = 221,
    HUD_COLOUR_TECH_RED = 222,
    HUD_COLOUR_TECH_GREEN_VERY_DARK = 223,
}

local Scaleform = {}

---@class Scaleform
---@field public CallFunction fun(self:Scaleform, theFunction:string, ...:any):nil
---@field public Dispose fun(self:Scaleform):nil
---@field public IsLoaded fun(self:Scaleform):boolean
---@field public Render2D fun(self:Scaleform):nil
---@field public handle number

---Create a new scaleform instance
---@param Name string
---@return Scaleform
function Scaleform.Request(Name)
    assert(Name ~= "string", "^1ScaleformUI [ERROR]: ^7The first argument must be a string, not a ^1" .. type(Name) .. "^7.")
    local _scaleform = {
        name = Name,
        handle = RequestScaleformMovie(Name)
    }
    return setmetatable(_scaleform, {
        __index = Scaleform,
        __call = function()
            return "Scaleform"
        end
    })
end

---Call a function on the scaleform
---@param theFunction string -- The name of the function to call
---@vararg any -- The arguments to pass to the function
---@return nil|number -- If returndata is true, returns the return value of the function
function Scaleform:CallFunction(theFunction, ...)
    BeginScaleformMovieMethod(self.handle, theFunction)
    local arg = { ... }
    if arg ~= nil and #arg > 0 then
        for i = 1, #arg do
            assert(arg[i] ~= nil and type(arg[i]) ~= table, "ScaleformUI - function ".. theFunction.." - argument nil or table at position " .. i)
            local sType = type(arg[i])
            if sType == "boolean" then
                ScaleformMovieMethodAddParamBool(arg[i])
            elseif sType == "number" then
                if math.type(arg[i]) == "integer" then
                    ScaleformMovieMethodAddParamInt(arg[i])
                else
                    ScaleformMovieMethodAddParamFloat(arg[i])
                end
            elseif sType == "table" then
                local type = arg[i].type
                if type == "label" then
                    local label = arg[i].data
                    BeginTextCommandScaleformString(label)
                    EndTextCommandScaleformString() -- END_TEXT_COMMAND_SCALEFORM_STRING
                elseif type == "literal" then
                    local label = arg[i].data
                    ScaleformMovieMethodAddParamTextureNameString_2(label) -- SCALEFORM_MOVIE_METHOD_ADD_PARAM_LITERAL_STRING
                elseif arg[i]() == "SColor" then
                    ScaleformMovieMethodAddParamInt(arg[i]:ToArgb())
                else
                    assert(false, "^1ScaleformUI [ERROR]: ^7Unknown type ^1" .. type .. "^7.")
                end
            elseif sType == "string" then
                if arg[i]:find("^menu_") or arg[i]:find("^menu_lobby_desc_{") or arg[i]:find("^PauseMenu_") or arg[i]:find("^menu_pause_playerTab{") then
                    BeginTextCommandScaleformString(arg[i])
                    EndTextCommandScaleformString_2()
                elseif arg[i]:find("^b_") or arg[i]:find("^t_") then
                    ScaleformMovieMethodAddParamPlayerNameString(arg[i])
                else
                    ScaleformMovieMethodAddParamTextureNameString(arg[i])
                end
            end
        end
    end
    EndScaleformMovieMethod()
end

---Render the scaleform full screen
function Scaleform:Render2D()
    DrawScaleformMovieFullscreen(self.handle, 255, 255, 255, 255, 0)
end

---Disposes the scaleform
function Scaleform:Dispose()
    SetScaleformMovieAsNoLongerNeeded(self.handle)
end

---Returns true if the scaleform is loaded
---@return boolean
function Scaleform:IsLoaded()
    return HasScaleformMovieLoaded(self.handle)
end

--///////////////////////////////////////////////////////////--
local BigMessageInstance = {}

local m = {}
m = setmetatable({}, m)

m.__call = function()
    return true
end
m.__index = m

function BigMessageInstance.New()
    local _sc = nil
    local _start = 0
    local _timer = 0
    local data = {_sc = _sc, _start = _start, _timer = _timer}
    return setmetatable(data, m)
end

function m:Load()
    if self._sc then return end
    self._sc = Scaleform.Request("MP_BIG_MESSAGE_FREEMODE")
    local timeout = 1000
    local start = GetGameTimer()
    while not self._sc:IsLoaded() and GetGameTimer() - start < timeout do Wait(0) end
end

function m:Dispose()
    self._sc:Dispose()
    self._sc = nil
end

function m:ShowMissionPassedMessage(msg, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_MISSION_PASSED_MESSAGE", false, msg, "", 100, true, 0, true)
    self._timer = time
end

function m:ShowColoredShard(msg, desc, textColor, bgColor, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_SHARD_CENTERED_MP_MESSAGE", false, msg, desc, bgColor, textColor)
    self._timer = time
end

function m:ShowOldMessage(msg, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_MISSION_PASSED_MESSAGE", false, msg)
    self._timer = time
end

function m:ShowSimpleShard(msg, subtitle, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_SHARD_CREW_RANKUP_MP_MESSAGE", false, msg, subtitle)
    self._timer = time
end

function m:ShowRankupMessage(msg, subtitle, rank, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_BIG_MP_MESSAGE", false, msg, subtitle, rank, "", "")
    self._timer = time
end

function m:ShowWeaponPurchasedMessage(bigMessage, weaponName, weaponHash, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_WEAPON_PURCHASED", false, bigMessage, weaponName, weaponHash, "", 100)
    self._timer = time
end

function m:ShowMpMessageLarge(msg, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_CENTERED_MP_MESSAGE_LARGE", false, msg, "", 100, true, 100)
    self._sc:CallFunction("TRANSITION_IN", false)
    self._timer = time
end

function m:ShowMpWastedMessage(msg, subtitle, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_SHARD_WASTED_MP_MESSAGE", false, msg, subtitle)
    self._timer = time
end

function m:Update()
    if not self._sc or IsPauseMenuActive() then return end
    self._sc:Render2D()

    if self._start ~= 0 and GetGameTimer() - self._start > self._timer then
        self._sc:CallFunction("TRANSITION_OUT", false)
        self._start = 0
        self:Dispose()
    end
end

--///////////////////////////////////////////////////////////--
local MidMessageInstance = {}

local m = {}
m = setmetatable({}, m)

m.__call = function()
    return true
end
m.__index = m

function MidMessageInstance.New()
    local _sc = nil
    local _start = 0
    local _timer = 0
    local _hasAnimatedOut = false
    local data = {_sc = _sc, _start = _start, _timer = _timer, _hasAnimatedOut = _hasAnimatedOut}
    return setmetatable(data, m)
end

function m:Load()
    if self._sc then return end
    self._sc = Scaleform.Request("MIDSIZED_MESSAGE")
    local timeout = 1000
    local start = GetGameTimer()
    while not self._sc:IsLoaded() and GetGameTimer() - start < timeout do Wait(0) end
end

function m:Dispose()
    self._sc:Dispose()
    self._sc = nil
end

function m:ShowColoredShard(msg, desc, bgColor, useDarkerShard, useCondensedShard, time)
    if time == nil then  time = 5000 end
    self:Load()
    self._start = GetGameTimer()
    self._sc:CallFunction("SHOW_SHARD_MIDSIZED_MESSAGE", false, msg, desc, bgColor, useDarkerShard, useCondensedShard)
    self._timer = time
    self._hasAnimatedOut = false
end

function m:Update()
    if not self._sc then return end
    self._sc:Render2D()

    if self._start ~= 0 and GetGameTimer() - self._start > self._timer then
        if not self._hasAnimatedOut then
            self._sc:CallFunction("SHARD_ANIM_OUT", false, 21, 750)
            self._hasAnimatedOut = true
            self._timer = self._timer + 750
        else
            PlaySoundFrontend(-1, "Shard_Disappear", "GTAO_FM_Events_Soundset", true)
            self._start = 0
            self:Dispose()
        end
    end
end


--///////////////////////////////////////////////////////////--
local JobSelectionButton = {}

function JobSelectionButton.New(title, description, details)
    local data = {
        Text = title,
        Description = description,
        Details = details,
        OnButtonPressed = function()
        end
    }
    return setmetatable(data, {
        __index = JobSelectionButton,
        __call = function()
            return "JobSelectionButton"
        end
    })
end


--///////////////////////////////////////////////////////////--
local JobSelectionCard = {}

function JobSelectionCard.New(title, description, txd, txn, rpMult, cashMult, icon, iconColor, apMultiplier,details)
    local data = {
        Title = title,
        Description = description,
        Txd = txd,
        Txn = txn,
        RpMultiplier = rpMult,
        CashMultiplier = cashMult,
        Icon = icon,
        IconColor = iconColor,
        ApMultiplier = apMultiplier,
        Details = details
    }
    return setmetatable(data, {
        __index = JobSelectionCard,
        __call = function()
            return "JobSelectionCard"
        end
    })
end


--///////////////////////////////////////////////////////////--
local MissionDetailsItem = {}

function MissionDetailsItem.New(textLeft, textRight, seperator, icon, iconColor, tick)
    local _type
    if seperator == true then
        _type = 4
    elseif icon ~= nil and iconColor ~= nil then
        _type = 2
    else
        _type = 0
    end
    _MissionDetailsItem = {
        Type = _type,
        TextLeft = textLeft,
        TextRight = textRight,
        Icon = icon,
        IconColor = iconColor,
        Tick = tick or false
	}
    return setmetatable(_MissionDetailsItem, {
        __index = MissionDetailsItem,
        __call = function()
            return "MissionDetailsItem"
        end
    })
end


--///////////////////////////////////////////////////////////--
local MissionSelectorHandler = {}

local m = {}
m = setmetatable({}, m)

m.__call = function()
    return true
end
m.__index = m

function MissionSelectorHandler.New()
    local data = {
        _sc = nil,
        _start = 0,
        _timer = 0,
        enabled = false,
        alreadyVoted = false,
        Votes = {0, 0, 0, 0, 0, 0, 0, 0, 0},
        VotedFor = -1,
        MaxVotes = 0,
        SelectedCard = 1,
        VotesColor = ScaleformUI.Colours.HUD_COLOUR_BLUE,
        JobTitle = {
            Title = "",
            Label = "",
            Votes = "",
        },
        Cards = {},
        Buttons = {},
    }
    return setmetatable(data, m)
end

function m:SetTitle(title)
    self.JobTitle.Title = title
end

function m:SetVotes(actual, label)
    local tot = actual .. " / " .. self.MaxVotes
    if not strIsNullOrEmpty(label) then
        self.JobTitle.Label = label
    end
    self.JobTitle.Votes = tot .. " " .. self.JobTitle.Label
end

function m:AddCard(card)
    if #self.Cards < 9 then
        self.Cards[#self.Cards + 1] = card
    end
end

function m:AddButton(button)
    if #self.Buttons < 3 then
        self.Buttons[#self.Buttons + 1] = button
    end
end

function m:Enabled(bool)
    if bool == nil then
        return self.enabled
    else
        if bool then
            self:BuildMenu()
        else
            self:Dispose()
        end
        self.enabled = bool
    end
end

function m:AlreadyVoted()
    return self.alreadyVoted
end

function m:Dispose()
    self._sc:Dispose()
    self._sc = nil
end

function m:BuildMenu()
    self:Load()
    while not self._sc or not self._sc:IsLoaded() do Wait(0) end
    self:_SetTitle(self.JobTitle.Title, self.JobTitle.Votes)
    for i, card in ipairs(self.Cards) do
        if not strIsNullOrEmpty(card.Txd) then
            while not HasStreamedTextureDictLoaded(card.Txd) do
                Wait(0)
                RequestStreamedTextureDict(card.Txd, true)
            end
        end
        self:SetGridItem(i-1,card.Title, card.Txd, card.Txn, 1, 0, card.Icon, false, card.RpMultiplier, card.CashMultiplier, false, card.IconColor, card.ApMultiplier)
        SetStreamedTextureDictAsNoLongerNeeded(card.Txd)
    end

    for i, button in ipairs(self.Buttons) do
        self:SetButtonItem(i-1, button.Text)
    end
    self:SetSelection(0, self.Cards[1].Title, self.Cards[1].Description)
    for i, detail in ipairs(self.Cards[1].Details) do
        self:SetDetailsItem(i-1, 0, i-1, detail.Type, 0, 0, detail.TextLeft, detail.TextRight, detail.Icon, detail.IconColor, detail.Tick)
    end
end

function m:SelectCard(idx)
    if idx <= 6 then
        self:SetSelection(idx-1, self.Cards[idx].Title, self.Cards[idx].Description)
        for i, detail in pairs(self.Cards[idx].Details) do
            self:SetDetailsItem(i-1, idx, i-1, detail.Type, 0, 0, detail.TextLeft, detail.TextRight, detail.Icon, detail.IconColor, detail.Tick)
        end
    else
        self:SetSelection(idx-1, self.Buttons[idx-6].Text, self.Buttons[idx-6].Description)
        for i, detail in pairs(self.Buttons[idx-6].Details) do
            self:SetDetailsItem(i-1, idx, i-1, detail.Type, 0, 0, detail.TextLeft, detail.TextRight, detail.Icon, detail.IconColor, detail.Tick)
        end
    end
end

function m:UpdateOwnVote(idx, oldidx, showCheckMark, flashBG)
    if showCheckMark == nil then showCheckMark = false end
    if flashBG == nil then flashBG = false end
    if idx == oldidx then return end
    for i=1, 9 do
        self._sc:CallFunction("SET_GRID_ITEM_VOTE", false, i-1, self.Votes[i], self.VotesColor, showCheckMark, flashBG)
    end
    local votes = 0
    for _,v in ipairs(self.Votes) do
        if v > 0 then votes = votes + v end
    end
    self:SetVotes(votes)
    self:_SetTitle(self.JobTitle.Title, self.JobTitle.Votes)
end

function m:ShowPlayerVote(idx, playerName, color, showCheckMark, flashBG)
    self.Votes[idx] = self.Votes[idx] + 1
    if showCheckMark == nil then showCheckMark = false end
    if flashBG == nil then flashBG = false end

    local r,g,b,a = GetHudColour(color)
    self._sc:CallFunction("SHOW_PLAYER_VOTE",false, idx-1, playerName, r, g, b)
    local votes = 0
    for _,v in ipairs(self.Votes) do
        if v > 0 then votes = votes + v end
    end
    self:SetVotes(votes)
    self:_SetTitle(self.JobTitle.Title, self.JobTitle.Votes)
    self._sc:CallFunction("SET_GRID_ITEM_VOTE", false, idx-1, self.Votes[idx], self.VotesColor, showCheckMark, flashBG)
end

function m:Load()
    if self._sc then return end
    self._sc = Scaleform.Request("MP_NEXT_JOB_SELECTION")
    local timeout = 1000
    local start = GetGameTimer()
    while not self._sc:IsLoaded() and GetGameTimer() - start < timeout do Wait(0) end
end

local success = nil
local event_type = nil
local context = nil

function m:Update()
    if not self.enabled or not self._sc or not self._sc:IsLoaded() then return end
    self._sc:Render2D()
    DisableAllControlActions(0)
    DisableAllControlActions(1)
    DisableAllControlActions(2)

    if IsUsingKeyboard(2) then
        SetMouseCursorActiveThisFrame()
        SetInputExclusive(2, 239)
        SetInputExclusive(2, 240)
        SetInputExclusive(2, 237)
        SetInputExclusive(2, 238)

        success, event_type, context = GetScaleformMovieCursorSelection(self._sc.handle)

        if success then
            if event_type == 5 then
                if self.SelectedCard ~= context+1 then
                    self.SelectedCard = context+1
                    self:SelectCard(self.SelectedCard)
                    return
                else
                    if self.SelectedCard <= 6 then
                        if self.alreadyVoted then
                            local old = self.VotedFor
                            self.Votes[self.VotedFor] = self.Votes[self.VotedFor] - 1
                            if(old ~= self.SelectedCard) then
                                self.VotedFor = self.SelectedCard
                                self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                            end
                            self:UpdateOwnVote(self.VotedFor, old)
                        else
                            self.alreadyVoted = true
                            self.VotedFor = self.SelectedCard
                            self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                            self:UpdateOwnVote(self.VotedFor, -1)
                        end
                    else
                        local btn = self.Buttons[self.SelectedCard-6]
                        if btn.Selectable then
                            if self.alreadyVoted then
                                local old = self.VotedFor
                                self.Votes[self.VotedFor] = self.Votes[self.VotedFor] - 1
                                if(old ~= self.SelectedCard) then
                                    self.VotedFor = self.SelectedCard
                                    self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                                end
                                self:UpdateOwnVote(self.VotedFor, old)
                            else
                                self.alreadyVoted = true
                                self.VotedFor = self.SelectedCard
                                self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                                self:UpdateOwnVote(self.VotedFor, -1)
                            end
                        end
                        btn.OnButtonPressed()
                    end
                end
            end
        end
    end

    if IsDisabledControlJustPressed(2, 188) then
        if self.SelectedCard - 3 >= 1 and self.SelectedCard - 3 <= 9 then
            self.SelectedCard = self.SelectedCard - 3
            self:SelectCard(self.SelectedCard)
        end
    elseif IsDisabledControlJustPressed(2, 187) then
        if self.SelectedCard + 3 >= 1 and self.SelectedCard + 3 <= 9 then
            self.SelectedCard = self.SelectedCard + 3
            self:SelectCard(self.SelectedCard)
        end
    elseif IsDisabledControlJustPressed(2, 189) then
        if self.SelectedCard - 1 >= 1 and self.SelectedCard - 1 <= 9 then
            self.SelectedCard = self.SelectedCard - 1
            self:SelectCard(self.SelectedCard)
        end
    elseif IsDisabledControlJustPressed(2, 190) then
        if self.SelectedCard + 1 >= 1 and self.SelectedCard + 1 <= 9 then
            self.SelectedCard = self.SelectedCard + 1
            self:SelectCard(self.SelectedCard)
        end
    elseif IsDisabledControlJustPressed(2, 201) then
        if self.SelectedCard <= 6 then
            if self.alreadyVoted then
                local old = self.VotedFor
                self.Votes[self.VotedFor] = self.Votes[self.VotedFor] - 1
                if(old ~= self.SelectedCard) then
                    self.VotedFor = self.SelectedCard
                    self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                end
                self:UpdateOwnVote(self.VotedFor, old)
            else
                self.alreadyVoted = true
                self.VotedFor = self.SelectedCard
                self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                self:UpdateOwnVote(self.VotedFor, -1)
            end
        else
            local btn = self.Buttons[self.SelectedCard-6]
            if btn.Selectable then
                if self.alreadyVoted then
                    local old = self.VotedFor
                    self.Votes[self.VotedFor] = self.Votes[self.VotedFor] - 1
                    if(old ~= self.SelectedCard) then
                        self.VotedFor = self.SelectedCard
                        self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                    end
                    self:UpdateOwnVote(self.VotedFor, old)
                else
                    self.alreadyVoted = true
                    self.VotedFor = self.SelectedCard
                    self.Votes[self.VotedFor] = self.Votes[self.VotedFor] + 1
                    self:UpdateOwnVote(self.VotedFor, -1)
                end
            end
            btn.OnButtonPressed()
        end
    end
end

function m:_SetTitle(left, votes)
    self._sc:CallFunction("SET_TITLE", false, left, votes)
end

function m:SetGridItem(id, title, txd, txn, loadtype, verified_type, icon, check, rp_multiplier, cash_multiplier, disabled, iconColor, ap_multiplier)
    self._sc:CallFunction("SET_GRID_ITEM", false, id, title, txd, txn, loadtype, verified_type, icon, check, rp_multiplier, cash_multiplier, disabled, iconColor, ap_multiplier)
end

function m:SetButtonItem(id, title)
    self._sc:CallFunction("SET_GRID_ITEM", false, id+6, title, "", "", -1, -1, -1, false, -1, -1, false, -1, -1)
end

function m:SetSelection(index, title, description, hideHighlight)
    if hideHighlight == nil then hideHighlight = false end
    self._sc:CallFunction("SET_SELECTION", false, index, title, description, hideHighlight)
end

function m:SetDetailsItem(id, menu_id, unique_id, type, initial_index, is_selectable, lText, rText, icon, iconColor, tick)
    if iconColor == nil then iconColor = ScaleformUI.Colours.HUD_COLOUR_WHITE end
    if tick == nil then tick = false end
    self._sc:CallFunction("SET_DETAILS_ITEM", false, id, menu_id, unique_id, type, initial_index, is_selectable, lText, rText, icon, iconColor, tick)
end

--///////////////////////////////////////////////////////////--
ScaleformUI.JobIcon = {
    NONE = -1,
    GTAOMission = 0,
    Deathmatch = 1,
    RaceFinish = 2,
    GTAOSurvival = 3,
    TeamDeathmatch = 4,
    Castle = 6,
    Parachute = 8,
    VehicleDeathmatch = 9,
    RaceCar = 10,
    RaceFoot = 11,
    RaceSea = 12,
    RaceBike = 13,
    RaceAir = 14,
    LastTeamStanding = 15,
    Briefcase = 16,
    RaceStunt = 18
}

ScaleformUI.JobSelectionCardIcon = {
    NONE = -1,
    CUSTOM_MISSION = 0,
    DEATHMATCH = 1,
    RACE = 2,
    SURVIVAL = 3,
    TEAM_DEATHMATCH = 4,
    GANG_ATTACK = 6,
    BASE_JUMPING = 8,
    VEHICLE_DEATHMATCH = 9,
    RACE_LAND = 10,
    RACE_FOOT = 11,
    RACE_BICYCLE = 12,
    RACE_WATER = 13,
    RACE_AIR = 14,
    LAST_TEAM_STANDING = 15,
    CAPTURE_THE_FLAG = 16,
    HEIST_PREPARATION = 17,
    HEIST = 18,
    RACE_STUNT = 19,
}

--///////////////////////////////////////////////////////////--
local Sprite = {}

---New
---@param TxtDictionary string
---@param TxtName string
---@param X number
---@param Y number
---@param Width number
---@param Height number
---@param Heading number
---@param R number
---@param G number
---@param B number
---@param A number
function Sprite.New(TxtDictionary, TxtName, X, Y, Width, Height, Heading, R, G, B, A)
	local _Sprite = {
		TxtDictionary = tostring(TxtDictionary),
		TxtName = tostring(TxtName),
		_Position = vec2(tonumber(X) or 0, tonumber(Y) or 0),
		_Size = vec2(tonumber(Width) or 0, tonumber(Height) or 0),
		Heading = tonumber(Heading) or 0,
		_Colour = {R = tonumber(R) or 255, G = tonumber(G) or 255, B = tonumber(B) or 255, A = tonumber(A) or 255},
	}
	return setmetatable(_Sprite, {
		__index = Sprite,
		__call = function()
			return "Sprite"
		end
	})
end

---Position
---@param X? number
---@param Y? number
function Sprite:Position(X, Y)
	if tonumber(X) and tonumber(Y) then
		self._Position = vec2(tonumber(X), tonumber(Y))
	else
		return self._Position
	end
end

---Size
---@param Width? number
---@param Height? number
function Sprite:Size(Width, Height)
	if tonumber(Width) and tonumber(Width) then
		self._Size = vec2(tonumber(Width), tonumber(Height))
	else
		return self._Size
	end
end

---Colour
---@param R number
---@param G number
---@param B number
---@param A number
function Sprite:Colour(R, G, B, A)
    if tonumber(R) or tonumber(G) or tonumber(B) or tonumber(A) then
        self._Colour.R = tonumber(R) or 255
        self._Colour.B = tonumber(B) or 255
        self._Colour.G = tonumber(G) or 255
        self._Colour.A = tonumber(A) or 255
    else
    	return self._Colour
    end
end

---Draw
function Sprite:Draw()
	if not HasStreamedTextureDictLoaded(self.TxtDictionary) then
		RequestStreamedTextureDict(self.TxtDictionary, true)
	end
	local Position = self:Position()
	local Size = self:Size()
	Size = formatXWYH(Size)
    Position = formatXWYH(Position)
	DrawSprite(self.TxtDictionary, self.TxtName, Position.x + Size.x * 0.5, Position.y + Size.y * 0.5, Size.x, Size.y, self.Heading, self._Colour.R, self._Colour.G, self._Colour.B, self._Colour.A)
end

local UIResRectangle = {}

---New
---@param X number|0
---@param Y number|0
---@param Width number|0
---@param Height number|0
---@param R number|255
---@param G number|255
---@param B number|255
---@param A number|255
function UIResRectangle.New(X, Y, Width, Height, R, G, B, A)
    local _UIResRectangle = {
        _Position = vec2(tonumber(X) or 0, tonumber(Y) or 0),
        _Size = vec2(tonumber(Width) or 0, tonumber(Height) or 0),
        _Colour = { R = tonumber(R) or 255, G = tonumber(G) or 255, B = tonumber(B) or 255, A = tonumber(A) or 255 },
    }
    return setmetatable(_UIResRectangle, {
        __index = UIResRectangle,
        __call = function()
            return "Rectangle"
        end
    })
end

---Position
---@param X number?
---@param Y number?
function UIResRectangle:Position(X, Y)
    if tonumber(X) and tonumber(Y) then
        self._Position = vec2(tonumber(X), tonumber(Y))
    else
        return self._Position
    end
end

---Size
---@param Width number?
---@param Height number?
function UIResRectangle:Size(Width, Height)
    if tonumber(Width) and tonumber(Height) then
        self._Size = vec2(tonumber(Width), tonumber(Height))
    else
        return self._Size
    end
end

---Colour
---@param R number?
---@param G number?
---@param B number?
---@param A number?
function UIResRectangle:Colour(R, G, B, A)
    if tonumber(R) or tonumber(G) or tonumber(B) or tonumber(A) then
        self._Colour.R = tonumber(R) or 255
        self._Colour.B = tonumber(B) or 255
        self._Colour.G = tonumber(G) or 255
        self._Colour.A = tonumber(A) or 255
    else
        return self._Colour
    end
end

---Draw
function UIResRectangle:Draw()
    local Position = self:Position()
    local Size = self:Size()
    Size = formatXWYH(Size)
    Position = formatXWYH(Position)
    DrawRect(Position.x + Size.x * 0.5, Position.y + Size.y * 0.5, Size.x, Size.y, self._Colour.R, self._Colour.G, self._Colour.B, self._Colour.A)
end

local UIResText = {}

---New
---@param Text string
---@param X number|0
---@param Y number|0
---@param Scale number|0
---@param R number|255
---@param G number|255
---@param B number|255
---@param A number|255
---@param Font number|0
---@param Alignment? number
---@param DropShadow? number
---@param Outline? number
---@param WordWrap? number|0
function UIResText.New(Text, X, Y, Scale, R, G, B, A, Font, Alignment, DropShadow, Outline, WordWrap)
    local _UIResText = {
        _Text = tostring(Text) or "",
        _Position = vec2(tonumber(X) or 0, tonumber(Y) or 0),
        Scale = tonumber(Scale) or 0,
        _Colour = { R = tonumber(R) or 255, G = tonumber(G) or 255, B = tonumber(B) or 255, A = tonumber(A) or 255 },
        Font = tonumber(Font) or 0,
        Alignment = Alignment or nil,
        DropShadow = DropShadow or nil,
        Outline = Outline or nil,
        WordWrap = tonumber(WordWrap) or 0,
    }
    return setmetatable(_UIResText, {
        __index = UIResText,
        __call = function()
            return "Text"
        end
    })
end

---Position
---@param X number?
---@param Y number?
function UIResText:Position(X, Y)
    if tonumber(X) and tonumber(Y) then
        self._Position = vec2(tonumber(X), tonumber(Y))
    else
        return self._Position
    end
end

---Colour
---@param R number?
---@param G number?
---@param B number?
---@param A number?
function UIResText:Colour(R, G, B, A)
    if tonumber(R) and tonumber(G) and tonumber(B) and tonumber(A) then
        self._Colour.R = tonumber(R)
        self._Colour.B = tonumber(B)
        self._Colour.G = tonumber(G)
        self._Colour.A = tonumber(A)
    else
        return self._Colour
    end
end

---Text
---@param Text? string
function UIResText:Text(Text)
    if tostring(Text) and Text ~= nil then
        self._Text = tostring(Text)
    else
        return self._Text
    end
end

---Draw
function UIResText:Draw()
    local Position = self:Position()
    Position = formatXWYH(Position)

    SetTextFont(self.Font)
    SetTextScale(1.0, self.Scale)
    SetTextColour(self._Colour.R, self._Colour.G, self._Colour.B, self._Colour.A)

    if self.DropShadow then
        SetTextDropShadow()
    end
    if self.Outline then
        SetTextOutline()
    end

    if self.Alignment ~= nil then
        if self.Alignment == 1 or self.Alignment == "Center" or self.Alignment == "Centre" then
            SetTextCentre(true)
        elseif self.Alignment == 2 or self.Alignment == "Right" then
            SetTextRightJustify(true)
            SetTextWrap(0, Position.x)
        end
    end

    if tonumber(self.WordWrap) then
        if tonumber(self.WordWrap) ~= 0 then
            local Width, Height = GetScreenResolution()
            SetTextWrap(Position.x, Position.x + (tonumber(self.WordWrap) / Width))
        end
    end

    BeginTextCommandDisplayText("STRING")
    addTextComponentSubstrings(self._Text)
    EndTextCommandDisplayText(Position.x, Position.y)
end

--///////////////////////////////////////////////////////////--
local ProgressTimerBar = {}

function ProgressTimerBar.New(label, backgroundColor, foregroundColor)
    if backgroundColor == nil then backgroundColor = {R = 112, G = 25, B = 25, A = 255} end
    if foregroundColor == nil then foregroundColor = {R = 224, G = 50, B = 50, A = 255} end
    ---@class ProgressTimerBar
    local _data = {
        _percentage = 0,
        _backgroundRect = UIResRectangle.New(0, 0, 150, 15, backgroundColor.R or 112, backgroundColor.G  or 25, backgroundColor.B or 25, backgroundColor.A or 255),
        _foregroundRect = UIResRectangle.New(0, 0, 0, 15, foregroundColor.R or 224, foregroundColor.G  or 50, foregroundColor.B or 50, foregroundColor.A or 255),
        _labelText = UIResText.New(label or "", 0, 0, 0.3, 240, 240, 240, 255, 0, 2),
        _sprite = Sprite.New("timerbars", "all_black_bg", 0, 0, 300, 37, 0.0, 255, 255, 255, 180),
        _enabled = true,
    }

    return setmetatable(_data, {
        __index = ProgressTimerBar,
        __call = function()
            return "TimerBarBase", "ProgressTimerBar"
        end
    })
end

function ProgressTimerBar:Label(label)
    if label == nil then
        return self._labelText:Text()
    else
        self._labelText:Text(label)
    end
end

function ProgressTimerBar:BackgroundColor(color)
    if color == nil then
        return self._backgroundRect:Colour()
    else
        self._backgroundRect:Colour(color.R, color.G, color.B, color.A)
    end
end

function ProgressTimerBar:ForegroundColor(color)
    if color == nil then
        return self._foregroundRect:Colour()
    else
        self._foregroundRect:Colour(color.R, color.G, color.B, color.A)
    end
end

function ProgressTimerBar:Percentage(val)
    if val == nil then
        return self._percentage
    else
        self._percentage = val
    end
end

function ProgressTimerBar:Enabled(bool)
    if bool == nil then
        return self._enabled
    else
        self._enabled = bool
    end
end

function ProgressTimerBar:Draw(interval)
    if not self._enabled then return end
    local res = resolutionMaintainRatio()
    local saf = safezoneBounds()

    self._labelText:Position(res.x - saf.x - 180, res.y - saf.y - (30 + (4 * interval)))
    self._labelText:Draw()
    self._sprite:Position(res.x - saf.x - 298, res.y - saf.y - (40 + (4 * interval)))
    self._sprite:Draw()

    local startx, starty = res.x - saf.x - 160, res.y - saf.y - (28 + (4 * interval))
    self._backgroundRect:Position(startx, starty)
    self._foregroundRect:Position(startx, starty)
    self._foregroundRect:Size(150*self._percentage, 15)

    self._backgroundRect:Draw()
    self._foregroundRect:Draw()

    HideHudComponentThisFrame(6)
    HideHudComponentThisFrame(7)
    HideHudComponentThisFrame(9)
end

ScaleformUI.ProgressTimerBar = ProgressTimerBar

--///////////////////////////////////////////////////////////--
---@class TextTimerBar
local TextTimerBar = {}

function TextTimerBar.New(label, text, captionColor)
    if captionColor == nil then captionColor = {R = 240, G = 240, B = 240, A = 255} end
    ---@class TextTimerBar
    local _data = {
        _labelText = UIResText.New(label or "", 0, 0, 0.28, 240, 240, 240, 255, 0, 2),
        _sprite = Sprite.New("timerbars", "all_black_bg", 0, 0, 300, 37, 0.0, 255, 255, 255, 180),
        _captionText = UIResText.New(text or "", 0, 0, 0.35, captionColor.R, captionColor.G, captionColor.B, captionColor.A, 0, 2),
        _enabled = true
    }

    return setmetatable(_data, {
        __index = TextTimerBar,
        __call = function()
            return "TextTimerBarBase", "TextTimerBar"
        end
    })
end

function TextTimerBar:Label(label)
    if label == nil then
        return self._labelText:Text()
    else
        self._labelText:Text(label)
    end
end

function TextTimerBar:Caption(caption)
    if caption == nil then
        return self._captionText:Text()
    else
        self._captionText:Text(caption)
    end
end

function TextTimerBar:Color(color)
    if color == nil then
        return self._captionColor
    else
        self._captionColor = color
    end
end

function TextTimerBar:Enabled(bool)
    if bool == nil then
        return self._enabled
    else
        self._enabled = bool
    end
end

function TextTimerBar:Draw(interval)
    if not self._enabled then return end
    local res = resolutionMaintainRatio()
    local saf = safezoneBounds()

    self._labelText:Position(res.x - saf.x - 110, res.y - saf.y + 7 - (42 + (4 * interval)))
    self._labelText:Draw()

    self._sprite:Position(res.x - saf.x - 298, res.y - saf.y - (40 + (4 * interval)))
    self._sprite:Draw()

    self._captionText:Position(res.x - saf.x - 10, res.y - saf.y + 5 - (42 + (4 * interval)))
    self._captionText:Draw()

    HideHudComponentThisFrame(6)
    HideHudComponentThisFrame(7)
    HideHudComponentThisFrame(9)
end

ScaleformUI.TextTimerBar = TextTimerBar

CreateThread(function()
    ScaleformUI.BigMessageInstance = BigMessageInstance.New()
    ScaleformUI.MidMessageInstance = MidMessageInstance.New()
    ScaleformUI.JobMissionSelector = MissionSelectorHandler.New()

    while true do
        Wait(0)

        ScaleformUI.BigMessageInstance:Update()
        ScaleformUI.MidMessageInstance:Update()
        ScaleformUI.JobMissionSelector:Update()
    end
end)
--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@type Frame
local xMenuFrame = nil
---@type xMenu | nil
local currentMenu = nil
---@type table<string, xMenu>
local lastMenus = {}

---@param menu xMenu
---@return boolean
local function doesCurrentItemContainAnyPanel(menu)
    local item = menu.items[menu.index]
    if item and (item.colorPanel or item.colorPicker or item.sliderPanel or item.gridPanel) then
        return true
    end

    return false
end

local function startControlsTick(menu)
    CreateThread(function()
        while menu:IsVisible() do
            if not currentMenu.disablePlayerControls then
                if IS_RDR3 then
                    -- Next Weapon
                    DisableControlAction(0, 0xFD0F0C2C, true)

                    -- Previous Weapon
                    DisableControlAction(0, 0xCC1075A7, true)
                else
                    if currentMenu.currentItemContainsPanel then
                        DisableControlAction(0, 1, true) -- INPUT_LOOK_LR
                        DisableControlAction(0, 2, true) -- INPUT_LOOK_UD
                    end

                    DisableControlAction(0, 24, true) -- INPUT_ATTACK
                    DisableControlAction(0, 106, true) -- INPUT_VEH_MOUSE_CONTROL_OVERRIDE
                    DisableControlAction(0, 257, true) -- INPUT_ATTACK2
                    DisableControlAction(0, 140, true) -- INPUT_MELEE_ATTACK_LIGHT
                    DisableControlAction(0, 141, true) -- INPUT_MELEE_ATTACK_HEAVY
                    DisableControlAction(0, 142, true) -- INPUT_MELEE_ATTACK_ALTERNATE
                    DisableControlAction(0, 263, true) -- INPUT_MELEE_ATTACK1
                    DisableControlAction(0, 264, true) -- INPUT_MELEE_ATTACK2
                    DisableControlAction(0, 25, true) -- INPUT_AIM

                    SEED.Emit('xMenu:disabledControlsTick')
                end
            end

            -- Disable vehicle radio scroll controls
            if CPlayer().InVehicle then
                DisableControlAction(0, 81, true) -- INPUT_VEH_NEXT_RADIO
                DisableControlAction(0, 82, true) -- INPUT_VEH_PREV_RADIO
            end

            Wait(0)
        end
    end)
end

-- xMenu Class
---@class xMenu : EventBase
local xMenu = { ready = false, cache = {} }
local __menuInstance = {
    __index = xMenu,
    __type = 'xMenu'
}

--- Returns a new instance of xMenu.
---
--- @param id string
--- @param label string
--- @param description string
--- @param closable boolean
--- @param disablePlayerControls boolean
--- @param disableIndexFallback boolean
--- @return xMenu | nil
function xMenu.new(id, label, description, closable, disablePlayerControls, disableIndexFallback)
    ---@class xMenu : EventBase
    local self = setmetatable(EventBase(), __menuInstance)

    if closable == nil then
        closable = true
    end

    if disablePlayerControls == nil then
        disablePlayerControls = false
    end

    if disableIndexFallback == nil then
        disableIndexFallback = false
    end

    self.id = id
    self.label = label
    self.description = description
    self.closable = closable
    self.disablePlayerControls = disablePlayerControls

    self.lastItemId = 0
    self.eventBuses = {}
    self.items = {}
    self.index = 1
    self.minIndex = 1
    self.maxIndex = 10
    self.disableIndexFallback = disableIndexFallback
    self.controlsPaused = false
    self.currentItemContainsPanel = false

    self:on('close', function()
        PlaySoundFrontend(-1, 'BACK', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    end)

    xMenu.cache[id] = self

    return self
end

--- @return xMenu | nil
function xMenu.GetCurrentMenu()
    return currentMenu
end

--- @return boolean
function xMenu.IsAnyMenuOpened()
    return currentMenu ~= nil
end

function xMenu.HideCurrentMenu()
    if not currentMenu then
        return
    end

    currentMenu:Show(false, true)
end

local function refreshItemsInternal(menu)
    xMenuFrame:SendMessage({ action = 'setItems', items = menu.items })
end

function xMenu:Refresh()
    if currentMenu ~= self then return end
    refreshItemsInternal(self)
end

---@class xMenuItem : EventBase
local xMenuItem = {}
local __itemInstance = {
    __index = xMenuItem,
    __type = 'xMenuItem'
}

---@param menuId string
---@param itemId string
---@return xMenuItem | nil
---@return xMenu | nil
local function getMenuItemFromId(menuId, itemId)
    local menu = xMenu.cache[menuId]

    if not menu then
        return nil, nil
    end

    for i = 1, #menu.items do
        local menuItem = menu.items[i]

        if menuItem.id == itemId then
            return menuItem, menu
        end
    end

    return nil, nil
end

--- @param type string
--- @param id string
--- @param menu string
--- @return xMenuItem
function xMenuItem.new(type, id, menu)
    ---@class xMenuItem : EventBase
    local self = setmetatable(EventBase(), __itemInstance)

    self.type = type
    self.id = id
    self.menu = menu

    return self
end

function xMenuItem:GetId()
    return self.id
end

---@param item xMenuItem
---@param key string
---@param value any
---@param ignoreRefresh boolean | nil
local function setItemField(item, key, value, ignoreRefresh)
    if ignoreRefresh == nil then
        ignoreRefresh = false
    end

    local menuItem, parentMenu = getMenuItemFromId(item.menu, item.id)
    if not menuItem then
        return
    end

    menuItem[key] = value

    -- Refresh if the menu is visible
    if parentMenu and parentMenu:IsVisible() and not ignoreRefresh then
        refreshItemsInternal(parentMenu)
    end
end

--- Sets the text for an item.
--- @param value string
--- @return xMenuItem
function xMenuItem:SetText(value)
    setItemField(self, 'label', value)
    return self
end

--- Sets the description for an item.
--- @param value string | nil
--- @return xMenuItem
function xMenuItem:SetDescription(value)
    setItemField(self, 'unsafeDescription', nil, true)
    setItemField(self, 'description', value)
    return self
end

--- Sets the right text for an item.
--- @param value string | nil
--- @return xMenuItem
function xMenuItem:SetRightText(value)
    if self.type == 'checkbox' or self.type == 'list' then
        return self
    end

    setItemField(self, 'rightText', value)
    return self
end

--- Sets the checked state for a checkbox item.
--- @param value boolean
--- @return xMenuItem
function xMenuItem:SetChecked(value)
    if self.type ~= 'checkbox' then
        return self
    end

    setItemField(self, 'checked', value)
    return self
end

--- Sets the index for a list item.
--- @param value number
--- @return xMenuItem
function xMenuItem:SetListIndex(value)
    if self.type ~= 'list' then
        return self
    end

    setItemField(self, 'listIndex', value)
    return self
end

--- Sets the content for a list item.
--- @param value string[]
--- @return xMenuItem
function xMenuItem:SetListContent(value)
    if self.type ~= 'list' then
        return self
    end

    setItemField(self, 'content', value)
    return self
end

--- Sets the unsafe description for the item.
--- This description is not sanitized and can contain HTML or other unsafe content.
--- @param value string | nil
--- @return xMenuItem
function xMenuItem:SetUnsafeDescription(value)
    setItemField(self, 'description', nil, true)
    setItemField(self, 'unsafeDescription', value)
    return self
end

--- Remove the item from the menu.
function xMenuItem:Remove()
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then return end

    for i = 1, #parentMenu.items do
        if parentMenu.items[i].id == self.id then
            table.remove(parentMenu.items, i)
            break
        end
    end

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end
end

--- Get the list index of the item.
--- @return number | nil
function xMenuItem:GetListIndex()
    if self.type ~= 'list' then
        return nil
    end

    local item, _ = getMenuItemFromId(self.menu, self.id)
    if not item then
        return nil
    end

    return item.listIndex
end

--- @param type string
--- @return xMenuItem
function xMenuItem:AddColorPanel(type)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.colorPanel = { type = type, index = 0, minIndex = 0, maxIndex = 7 }

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @return xMenuItem
function xMenuItem:AddColorPicker()
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.colorPicker = true

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @param maxRange number
--- @param value number
--- @return xMenuItem
function xMenuItem:AddSliderPanel(maxRange, value)
    if value == nil then
        value = 0
    end

    if type(maxRange) ~= 'number' or type(value) ~= 'number' or value < 0 then
        return self
    end

    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.sliderPanel = { maxRange = maxRange, value = value }

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:UpdateSliderPanelValue(value)
    if type(value) ~= 'number' or value < 0 then
        return self
    end

    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item or not item.sliderPanel then
        return self
    end

    item.sliderPanel.value = value

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @param topText string
--- @param bottomText string
--- @param leftText string
--- @param rightText string
--- @return xMenuItem
function xMenuItem:AddGridPanel(topText, bottomText, leftText, rightText)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.gridPanel = { type = 'default', xAxis = 0.5, yAxis = 0.5, topText = topText, bottomText = bottomText, leftText = leftText, rightText = rightText }

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @param leftText string
--- @param rightText string
--- @return xMenuItem
function xMenuItem:AddHorizontalGridPanel(leftText, rightText)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.gridPanel = { type = 'horizontal', xAxis = 0.5, leftText = leftText, rightText = rightText }

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @param x number
--- @param y number
--- @return xMenuItem
function xMenuItem:SetGridPanelAxis(x, y)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item or not item.gridPanel then
        return self
    end

    if x ~= nil and (x < 0.0 or x > 1.0) then
        return self
    end

    if y ~= nil and (y < 0.0 or y > 1.0) then
        return self
    end

    item.gridPanel.xAxis = x
    item.gridPanel.yAxis = y

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

--- @param icon string | nil
--- @return xMenuItem
function xMenuItem:SetIcon(icon)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.icon = icon

    -- Refresh if the menu is visible
    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

setmetatable(xMenuItem, {
    __index = EventBase,
    __call = function(self, ...)
        return xMenu.new(...)
    end
})

--- @return boolean
function xMenu:GetDisablePlayerControls()
    return self.disablePlayerControls
end

--- Disables or enables player controls for the menu.
--- @param toggle boolean
function xMenu:SetDisablePlayerControls(toggle)
    self.disablePlayerControls = toggle
end

--- Get xMenu next item id.
--- @return string
function xMenu:GetNextItemId()
    self.lastItemId += 1
    return 'item_' .. self.lastItemId
end

--- Check whether an xMenu is visible or not.
--- @return boolean
function xMenu:IsVisible(checkForSubmenus)
    if not currentMenu then
        return false
    end

    if checkForSubmenus then
        return (currentMenu.mainMenu and currentMenu.mainMenu.id == self.id) or currentMenu.id == self.id
    end

    return currentMenu.id == self.id
end

--- Get the currently hovered item in an xMenu.
--- @return xMenuItem | nil
function xMenu:GetHoveredItem()
    if not self:IsVisible() then
        return nil
    end

    return self.items[self.index]
end

--- Adds a button to an xMenu.
--- @param label string
--- @param description? string
--- @return xMenuItem
function xMenu:AddButton(label, description)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('button', id, self.id)

    self.items[#self.items + 1] = { type = 'button', id = id, label = label, description = description }
    self.eventBuses[id] = itemInstance

    return itemInstance
end

--- Adds a list to an xMenu.
--- @param label string
--- @param content string[]
--- @param description? string
--- @param index? number
--- @return xMenuItem
function xMenu:AddList(label, content, description, index)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('list', id, self.id)

    self.items[#self.items + 1] = { type = 'list', id = id, label = label, description = description, content = content, listIndex = index or 1 }
    self.eventBuses[id] = itemInstance

    return itemInstance
end

--- Adds a numeral list to an xMenu.
--- @param label string
--- @param min number
--- @param max number
--- @param description? string
--- @param index? number
--- @return xMenuItem
function xMenu:AddNumeralList(label, min, max, description, index)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('list', id, self.id)

    local content, contentLen = {}, 0

    for i = min, max do
        contentLen = contentLen + 1
        content[contentLen] = i
    end

    self.items[#self.items + 1] = { type = 'list', id = id, label = label, description = description, content = content, listIndex = index or 1 }
    self.eventBuses[id] = itemInstance

    return itemInstance
end

--- Adds a checkbox to an xMenu.
--- @param label string
--- @param checked boolean
--- @param description? string
--- @return xMenuItem
function xMenu:AddCheckbox(label, checked, description)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('checkbox', id, self.id)

    self.items[#self.items + 1] = { type = 'checkbox', id = id, label = label, description = description, checked = checked }
    self.eventBuses[id] = itemInstance

    return itemInstance
end

---@param menu xMenu
---@param skipParent? boolean
---@param triggeredByPlayer boolean
---@param skipBeforeOpening boolean
---@return boolean
local function showMenuInternal(menu, skipParent, triggeredByPlayer, skipBeforeOpening)
    local isAnyMenuOpened = currentMenu ~= nil

    if skipParent == nil then
        skipParent = true
    end

    if isAnyMenuOpened then
        return false
    end

    -- Check if a main menu has a last sub menu
    local lastSubMenu = lastMenus[menu.id]
    if lastSubMenu and lastSubMenu.previousMenu and not skipParent then
        local fromMenu = lastSubMenu.previousMenu
        lastSubMenu.previousMenu = fromMenu
        lastSubMenu.mainMenu = fromMenu.mainMenu or fromMenu
        menu = lastSubMenu
        --triggeredByPlayer = false
    end

    if not skipBeforeOpening then
        -- Allows to cancel opening
        local preventOpening = false

        menu:emitSync('beforeOpening', function()
            preventOpening = true
        end, triggeredByPlayer)

        if preventOpening then
            return false
        end
    end

    xMenuFrame:SendMessage({
        action = 'createMenu',
        id = menu.id,
        label = menu.label,
        description = menu.description,
        closable = menu.closable,
        index = (menu.index - 1),
        minIndex = (menu.minIndex - 1),
        maxIndex = (menu.maxIndex - 1),
        disableIndexFallback = menu.disableIndexFallback,
        items = menu.items,
        controlsPaused = menu.controlsPaused
    })

    xMenuFrame:Show()

    menu.currentItemContainsPanel = doesCurrentItemContainAnyPanel(menu)
    xMenuFrame:Focus(menu.currentItemContainsPanel, not menu.disablePlayerControls)

    currentMenu = menu

    if menu.mainMenu then
        lastMenus[menu.mainMenu.id] = menu
    end

    menu:emit('open', menu.index)
    SEED.Emit('xMenu:menuOpened', menu.id)

    startControlsTick(menu)

    return true
end

---@param menu xMenu
---@param skipParent? boolean
---@param triggeredByPlayer boolean
---@param submenu? xMenu | nil
---@param fromUiClosed? boolean
---@return boolean
local function hideMenuInternal(menu, skipParent, triggeredByPlayer, submenu, fromUiClosed)
    local isAnyMenuOpened = currentMenu ~= nil

    local function close()
        xMenuFrame:Hide()
        xMenuFrame:Unfocus()
        xMenuFrame:SendMessage({ action = 'menuClosed' })

        SEED.Emit('xMenu:menuClosed', menu.id)
    end

    if not isAnyMenuOpened then
        if fromUiClosed then -- Detect UI & Lua desync
            close()
        end

        return false
    end

    local parentMenu = not skipParent and menu.previousMenu or nil
    local nextMenu = parentMenu or submenu

    if not parentMenu then
        close()
    end

    currentMenu = nil

    menu:emit('close', not not triggeredByPlayer, nextMenu)

    if menu.mainMenu then
        lastMenus[menu.mainMenu.id] = nil
    end

    -- Go back to parent menu if any
    if parentMenu then
        showMenuInternal(parentMenu, true, false, false)
        menu.previousMenu = nil
    end

    return true
end

local function switchToMenu(fromMenu, toMenu, triggeredByPlayer)
    -- Allows to cancel opening
    local preventOpening = false

    toMenu:emitSync('beforeOpening', function()
        preventOpening = true
    end, false)

    if preventOpening then
        return false
    end

    hideMenuInternal(fromMenu, true, triggeredByPlayer, toMenu, false)

    toMenu.previousMenu = fromMenu
    toMenu.mainMenu = fromMenu.mainMenu or fromMenu
    showMenuInternal(toMenu, true, false, true)

    return true
end

--- Shows an xMenu.
--- @param toggle boolean
--- @param skipParent? boolean
--- @return boolean
function xMenu:Show(toggle, skipParent)
    if toggle then
        return showMenuInternal(self, skipParent, false, false)
    end

    return hideMenuInternal(self, skipParent, false, nil, false)
end

---@param submenu xMenu
---@return xMenuItem
function xMenu:AddSubmenu(submenu)
    local button = self:AddButton(submenu.label)
    button:SetRightText('➤')

    button:on('buttonPress', function()
        switchToMenu(self, submenu, false)
    end)

    return button
end

--- Resets the xMenu.
--- @param keepIndex? boolean
function xMenu:Reset(keepIndex)
    self.items = {}
    self.eventBuses = {}
    self.lastItemId = 0

    local isMenuVisible = self:IsVisible()
    if not keepIndex then
        self.index = 1
        self.minIndex = 1
        self.maxIndex = 10 -- NOTE: This index have to be MAX_MENU_ITEMS (from Vue project) + 1

        if isMenuVisible then
            xMenuFrame:SendMessage({ action = 'resetMenuIndex', id = self.id })
        end
    end

    -- If the menu is visible, refresh
    if isMenuVisible then
        refreshItemsInternal(self)
    end
end

---@param menu xMenu
---@return boolean
function xMenu:SwitchTo(menu)
    return switchToMenu(self, menu, false)
end

---@param index number
function xMenu:SetIndex(index)
    local isIndexInvalid = index < 1 or index > #self.items
    if isIndexInvalid or self.index == index then
        return
    end

    self.index = index
    xMenuFrame:SendMessage({ action = 'setMenuIndex', id = self.id, index = index })
end

---@param paused boolean
function xMenu:PauseControls(paused)
    self.controlsPaused = paused
    xMenuFrame:SendMessage({ action = 'setMenuControlsPaused', id = self.id, paused = paused })
end

-- Metatable
setmetatable(xMenu, {
    __index = EventBase,
    __call = function(self, ...)
        return xMenu.new(...)
    end
})

SEED.Classes.xMenu = xMenu

---@class ClassesTableClient : ClassesTableShared
---@field xMenu xMenu

-- Frame creation
SEED.On('nui:ready', function()
    local frameName <const> = 'xmenu'
    local frame = SEED.AddFrame(frameName, ('https://cfx-nui-%s/client/libs/xmenu/dist/index.html'):format(CURRENT_RESOURCE), false)

    frame:on('message', function(data, cb)
        local menu = currentMenu

        if data.action == 'closed' then
            hideMenuInternal(menu, false, true, nil, true)
        else
            local item, _ = getMenuItemFromId(menu.id, data.id)

            -- Dispatch events
            if data.action == 'buttonPressed' then
                menu:emit('buttonPress', data.id)
                menu.eventBuses[data.id]:emit('buttonPress')
                PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            elseif data.action == 'listChanged' then
                item.listIndex = data.listIndex
                menu:emit('listChange', data.id, data.listIndex, data.listText)
                menu.eventBuses[data.id]:emit('listChange', data.listIndex, data.listText)
                PlaySoundFrontend(-1, 'NAV_LEFT_RIGHT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            elseif data.action == 'checkboxChanged' then
                item.checked = data.checked
                menu:emit('checkboxChange', data.id, data.checked)
                menu.eventBuses[data.id]:emit('checkboxChange', data.checked)
                PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            elseif data.action == 'itemHovered' then
                menu.index = data.itemIndex
                menu.minIndex = data.minIndex
                menu.maxIndex = data.maxIndex
                menu.currentItemContainsPanel = doesCurrentItemContainAnyPanel(menu)

                xMenuFrame:Focus(menu.currentItemContainsPanel, not menu.disablePlayerControls)

                menu:emit('hovered', data.id)
                menu.eventBuses[data.id]:emit('hovered')
                PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            elseif data.action == 'colorUpdated' then
                menu:emit('colorUpdated', data.id, data.index)
                menu.eventBuses[data.id]:emit('colorUpdated', data.index)
                PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            elseif data.action == 'rgbColorUpdated' then
                menu:emit('colorUpdated', data.id, data.color)
                menu.eventBuses[data.id]:emit('colorUpdated', data.color)
            elseif data.action == 'sliderValueUpdated' then
                item.sliderPanel.value = data.value
                menu:emit('sliderUpdated', data.id, data.value)
                menu.eventBuses[data.id]:emit('sliderUpdated', data.value)
            elseif data.action == 'gridUpdated' then
                local x, y = data.x + .0, data.y + .0

                if data.x ~= nil then item.gridPanel.xAxis = x end
                if data.y ~= nil then item.gridPanel.yAxis = y end

                menu:emit('gridUpdated', data.id, x, y)
                menu.eventBuses[data.id]:emit('gridUpdated', x, y)
            end
        end

        cb({})
    end)

    xMenuFrame = frame
end)

--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Item Class ]]--
--- @class Item : EventBase
local Item = {}
local __instance = {
    __index = Item,
    __type = "Item"
} -- Metatable for instances

--- Return a new instance of Item.
---
--- @return Item
function Item.New(name, label, options)
    ---@class Item : EventBase
    local self = setmetatable(EventBase(), __instance)
    options = options or {}

    if options.canUse == nil then
        options.canUse = true
    end
    if options.isUnique == nil then
        options.isUnique = false
    end
    if options.preventStaffGive == nil then
        options.preventStaffGive = false
    end

    self.category = options.category or "other"
    self.name = name
    self.icon = options.icon or "none"
    self.label = label
    self.weight = options.weight or 1.0
    self.isUnique = options.isUnique
    self.limit = options.limit
    self.objectModel = options.objectModel
    self.objectModelKey = options.objectModelKey
    self.canRemove = options.canRemove
    self.preset = options.preset or 0
    self.statuses = options.statuses
    self.consumableAnimPreset = options.consumableAnimPreset

    self.preventStaffGive = options.preventStaffGive
    self.staffGiveRequiredPerm = options.staffGiveRequiredPerm
    self.isCustomItem = options.isCustomItem or false

    if MATCH_PROJECT('rp:ninja') then
        self.rarity = options.rarity or GlobalCFG.DefaultItemRarity
    end

    if IS_SERVER then
        if options.canRemove == nil then
            options.canRemove = true
        end

        self.canRemove = options.canRemove -- boolean
        self.canAdd = options.canAdd -- function that returns true/false if the item can be added to the inventory
        self.addToLogString = options.addToLogString
        self.getDefaultExtra = options.getDefaultExtra
        self.hooks = options.hooks or {}
    end

    self.actions = {}
    if self.isUnique then
        self:Action('rename', i18n('rename'), { priority = -1, icon = 'fa-solid fa-pencil' })
    end
    self:Action('give', i18n('give'), { priority = -2, icon = 'fa-solid fa-hand-holding-hand', needInput = { type = 'amount' } })
    self:Action('drop', i18n('drop'), { priority = -3, icon = 'fa-solid fa-trash', needInput = { type = 'amount' } })

    return self
end

function Item:GetActionClientData(id, action)
    return {
        id = id,
        name = action.name,
        priority = action.priority,
        icon = action.icon,
        needInput = action.needInput
    }
end

function Item:SortClientActions(clActions)
    table.sort(clActions, function(a, b)
        return a.priority > b.priority
    end)
end

function Item:GetClientData(minimal)
    local clItem = {
        name = self.name,
        label = self.label,
        category = self.category,
        icon = self.icon,
        weight = self.weight,
        isUnique = self.isUnique,
        limit = self.limit,
        preset = self.preset,
        isCustomItem = self.isCustomItem,
        canRemove = self.canRemove,
        statuses = self.statuses,
        consumableAnimPreset = self.consumableAnimPreset
    }

    if MATCH_PROJECT('rp:ninja') then
        clItem.rarity = self.rarity
    end

    if not minimal then
        local clActions = {}

        for id, action in pairs(self.actions) do
            clActions[#clActions + 1] = self:GetActionClientData(id, action)
        end

        self:SortClientActions(clActions)

        clItem.actions = clActions
    end

    return clItem
end

function Item:GetAction(id, ...)
    return self.actions[id]
end

function Item:RunAction(id, ...)
    local action = self.actions[id]
    if not action then return end
    action.fn(...)
end

---@param id string
---@param name string
---@param options? table
---@param fn? fun(player: Player, invItem: InventoryItem)
function Item:Action(id, name, options, fn)
    options = options or {}
    local priority = options.priority

    if not priority then
        for _id, _action in pairs(self.actions) do
            if not priority or _action.priority >= priority then
                priority = _action.priority + 1
            end
        end
    end

    local action = {
        name = name,
        priority = priority,
        icon = options.icon,
        needInput = options.needInput,
        fn = fn
    }

    if not IS_SERVER then
        action.client = true
    end

    self.actions[id] = action
end

---@param properties table properties to update: { label, weight, canRemove, .. }
function Item:Update(properties)
    local updates = {}
    local oldValues = {}

    for key, newValue in pairs(properties) do
        local value = self[key]
        if value ~= nil and value ~= newValue then
            updates[key] = newValue
        end

        oldValues[key] = value
        self[key] = newValue
    end

    -- emit update event if any properties changed
    if next(updates) then
        -- TODO: Proper sync to clients, old sync was removed because it was too much inv item oriented, re-syncing the updates multiples times to same player
        self:emit('updated', updates, oldValues)
    end
end

setmetatable(Item, {
    __index = EventBase,
    __call = function(self, ...)
        return Item.New(...)
    end
})

SEED.Classes.Item = Item

---@class ClassesTableShared
---@field Item Item

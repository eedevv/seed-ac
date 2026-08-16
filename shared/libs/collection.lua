--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Collection Class ]]--
---@class Collection
Collection = {}
local __instance = {
    __index = Collection,
    __type = "Collection"
} -- Metatable for instances

setmetatable(Collection, {
    __call = function(cls, ...)
        return cls.New(...)
    end
})

--- Return a new instance of Collection.
---
---@param entries table
function Collection.New(entries)
    local self = setmetatable({}, __instance)

    entries = entries or {}
    local size = #entries

    local valuesByKey = {}
    local keys = {}
    local values = {}

    for i = 1, size do
        local entry = entries[i]
        local key, value = entry[1], entry[2]

        valuesByKey[key] = value
        keys[i] = key
        values[i] = value
    end

    self.__entries = entries
    self.size = size

    self.__valuesByKey = valuesByKey
    self.__keys = keys
    self.__values = values

    return self
end

function Collection:clear()
    table.wipe(self.__entries)
    self.size = 0

    table.wipe(self.__valuesByKey)
    table.wipe(self.__keys)
    table.wipe(self.__values)
end

---@param key any
function Collection:delete(key)
    if self.__valuesByKey[key] == nil then
        return false
    end

    self.__valuesByKey[key] = nil

    local oldSize = self.size
    local __keys = self.__keys

    -- Find the index
    for i = 1, oldSize do
        if __keys[i] == key then
            local __entries = self.__entries
            local __values = self.__values

            -- Swap with last element instead of shifting because order is not important
            __entries[i] = __entries[oldSize]
            __keys[i] = __keys[oldSize]
            __values[i] = __values[oldSize]

            -- Clear the last element
            __entries[oldSize] = nil
            __keys[oldSize] = nil
            __values[oldSize] = nil

            break
        end
    end

    self.size = oldSize - 1

    return true
end

---@param keys table
function Collection:deleteMany(keys)
    local keysSize = #keys
    if keysSize == 0 then
        return false
    end

    local keysToDeleteSize = 0
    local keysToDeleteMap = {}
    local oldSize = self.size

    local __valuesByKey = self.__valuesByKey

    -- Build deletion map
    for i = 1, keysSize do
        local key = keys[i]

        if __valuesByKey[key] ~= nil then
            keysToDeleteSize = keysToDeleteSize + 1
            keysToDeleteMap[key] = true
            __valuesByKey[key] = nil

            if keysToDeleteSize == oldSize then
                self:clear()
                return true
            end
        end
    end

    if keysToDeleteSize == 0 then
        return false
    end

    local __entries = self.__entries
    local __keys = self.__keys
    local __values = self.__values

    -- In-place compression
    local writeIndex = 1
    for readIndex = 1, oldSize do
        local key = __keys[readIndex]

        if not keysToDeleteMap[key] then
            -- Keep this element - move it to writeIndex if needed
            if writeIndex ~= readIndex then
                __entries[writeIndex] = __entries[readIndex]
                __keys[writeIndex] = key
                __values[writeIndex] = __values[readIndex]
            end

            writeIndex = writeIndex + 1
        end
    end

    -- Update size and clear tail
    self.size = writeIndex - 1
    for i = writeIndex, oldSize do
        __entries[i] = nil
        __keys[i] = nil
        __values[i] = nil
    end

    return true
end

function Collection:entries()
    return self.__entries
end

---@param key any
function Collection:get(key)
    return self.__valuesByKey[key]
end

---@param key any
function Collection:has(key)
    return self.__valuesByKey[key] ~= nil
end

function Collection:keys()
    return self.__keys
end

---@param key any
---@param value any
function Collection:set(key, value)
    if self.__valuesByKey[key] ~= nil then
        self.__valuesByKey[key] = value

        for i = self.size, 1, -1 do
            if self.__keys[i] == key then
                self.__entries[i][2] = value
                self.__values[i] = value
                break
            end
        end
    else
        local idx = self.size + 1

        self.__entries[idx] = { key, value }

        self.__valuesByKey[key] = value
        self.__keys[idx] = key
        self.__values[idx] = value

        self.size = idx
    end
end

function Collection:values()
    return self.__values
end

---@param index any
function Collection:at(index)
    return self.__values[index]
end

---@param index any
function Collection:keyAt(index)
    return self.__keys[index]
end

if DEV then
    function Collection:__debug()
        return ('[%u], entries: %s, valuesByKey: %s, keys: %s, values: %s'):format(
            self.size,
            Utils.StringSerializer(self.__entries),
            Utils.StringSerializer(self.__valuesByKey),
            Utils.StringSerializer(self.__keys),
            Utils.StringSerializer(self.__values)
        )
    end
else
    function Collection:__debug()
        return ""
    end
end
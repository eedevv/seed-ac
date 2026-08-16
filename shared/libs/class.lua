--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Class Library ]]--
--
-- Lightweight OOP abstraction. Captures every metatable idiom the codebase
-- already rebuilds by hand in 110+ class files (vanilla, EventBase-style,
-- multi-level inheritance, contract+driver split, extensions/hooks) behind a
-- single `Class.Define(name, opts)` entry-point.
--
-- The author keeps writing `function Foo:New(...)` exactly like every existing
-- class in the codebase. The library uses a `__newindex` hook on the class
-- table to detect that assignment, capture the user's body, and replace
-- `Foo.New` with a wrapper that allocates the instance (chaining through
-- `Foo.Super.New(...)` if there's a parent), runs the user's body, and
-- returns. No metatable boilerplate in user code.
--
-- See docs/architecture.md for the integrated overview.

Class = {}

-- ============================================================================
-- Internal helpers
-- ============================================================================

local rawType = rawtype or type

--- Walks a class's ancestor chain looking for a name match.
--- Accepts either a string class name or a class table as the target.
---@param class table
---@param target string|table
---@return boolean
local function classChainContains(class, target)
    local targetName = nil
    if rawType(target) == 'table' then
        targetName = target.__className or target.__type
    elseif rawType(target) == 'string' then
        targetName = target
    else
        return false
    end

    if not targetName then
        return false
    end

    local cls = class
    while cls do
        local name = cls.__className
        if name == targetName then
            return true
        end

        -- Legacy class fallback: hand-rolled classes don't carry __className but
        -- expose their parent through their class-level metatable's __index.
        if not name then
            local mt = getmetatable(cls)
            if rawType(mt) == 'table' and rawType(mt.__index) == 'table' then
                cls = mt.__index
                goto continue
            else
                return false
            end
        end

        cls = cls.__parent
        ::continue::
    end

    return false
end

--- Resolves the closest .New constructor on a parent (legacy-aware).
---@param parent table
---@return function?
local function resolveParentNew(parent)
    if rawType(parent) ~= 'table' then
        return nil
    end
    if rawType(rawget(parent, 'New')) == 'function' then
        return rawget(parent, 'New')
    end
    -- Fall back to metatable lookup (legacy classes use __index chain)
    local v = parent.New
    if rawType(v) == 'function' then
        return v
    end
    return nil
end

--- Identity transform — used when no super-arg transform is provided.
local function identityTransform(...)
    return ...
end

--- Builds the per-class instance metatable.
---@param class table
---@param name string
---@param extraMeta table?
---@return table
local function buildInstanceMeta(class, name, extraMeta)
    local meta = {
        __index = class,
        __type = name,
    }

    -- Default __tostring — overridable via opts.metatable
    meta.__tostring = function(self)
        return ('<%s>'):format(name)
    end

    if rawType(extraMeta) == 'table' then
        ---@cast extraMeta table
        for k, v in pairs(extraMeta) do
            meta[k] = v
        end
    end

    return meta
end

--- Tracks an instance on a class's Instances registry, supporting both array
--- and key-extractor modes. No-op when not tracked.
---@param class table
---@param instance table
local function trackInstance(class, instance)
    local mode = class.__tracked
    if not mode then
        return
    end

    if rawType(mode) == 'function' then
        local key = mode(instance)
        if key ~= nil then
            class.Instances[key] = instance
        end
    else
        class.Instances[#class.Instances + 1] = instance
    end
end

--- Errors with the same shape as SEED.UnsupportedHelper for consistency with
--- the contract+driver pattern in shared/common/helpers.lua.
---@param className string
---@param what string
local function abstractError(className, what)
    error(('%s is not instantiable: %s is abstract (no driver loaded for %s).'):format(
        what, className, className
    ), 3)
end

-- ============================================================================
-- Public API
-- ============================================================================

--- Defines a new class.
---
--- Example:
--- ```
--- local Foo = Class.Define('Foo', { extends = Bar })
--- function Foo:New(a, b) self.a, self.b = a, b end
--- function Foo:Greet() return 'hi from ' .. type(self) end
--- ```
---
---@param name string Class name (must match the global type() override).
---@param opts table? Options table:
---   - extends   table?              Parent class (new-style or legacy).
---   - mixins    table[]?            Tables whose entries are copied as methods.
---   - abstract  boolean?            Block instantiation until a driver defines :New.
---   - tracked   boolean|function?   Auto-track instances. `true` -> array; function -> dict (key = fn(instance)).
---   - final     boolean?            Refuse further extension.
---   - manual    boolean?            Skip auto-wrapping of Foo.New (full author control).
---   - super     fun(...): ...       Transforms ctor args before they reach Foo.Super.New.
---   - metatable table?              Extra metamethods merged into instance metatable.
---@return table class
function Class.Define(name, opts)
    assert(rawType(name) == 'string' and #name > 0,
        'Class.Define: `name` must be a non-empty string')

    opts = opts or {}
    assert(rawType(opts) == 'table', 'Class.Define: `opts` must be a table')

    local parent = opts.extends
    if parent ~= nil then
        assert(rawType(parent) == 'table',
            ('Class.Define(%q): `extends` must be a class table'):format(name))

        if parent.__final then
            error(('Class.Define(%q): cannot extend final class %s'):format(
                name, parent.__className or '<unknown>'
            ), 2)
        end
    end

    local class = {}

    -- ----- Private metadata -----
    class.__className = name
    class.__parent = parent
    class.__abstract = opts.abstract == true
    class.__tracked = opts.tracked or false
    class.__final = opts.final == true
    class.__manual = opts.manual == true
    class.__superTransform = opts.super -- nil = identity (default forwarding)
    class.__extensionHooks = {}

    -- ----- Public class fields -----
    class.Super = parent

    if class.__tracked then
        class.Instances = {}
    end

    class.__instanceMeta = buildInstanceMeta(class, name, opts.metatable)

    -- ----- Built-in methods (set BEFORE setmetatable so __newindex never sees them) -----

    --- Returns true if the instance is of the given class (or any ancestor).
    --- Accepts either a class name (string) or a class table.
    function class.isA(self, target)
        local mt = getmetatable(self)
        if rawType(mt) ~= 'table' then return false end
        local cls = mt.__index
        if rawType(cls) ~= 'table' then return false end
        return classChainContains(cls, target)
    end

    --- Returns the class name as carried on the instance metatable's __type.
    function class.getClassName(self)
        local mt = getmetatable(self)
        return mt and mt.__type or nil
    end

    --- Returns the underlying class table for an instance.
    function class.getClass(self)
        local mt = getmetatable(self)
        return mt and mt.__index or nil
    end

    --- Returns a fresh blank instance with this class's metatable applied.
    --- Honors `abstract`. Tracking happens at end-of-construction (in the
    --- auto-wrapper) so that function-mode trackers can read fields populated
    --- by the user's :New body. Equivalent to today's
    --- `local self = setmetatable({}, __instance)`.
    function class.NewInstance(self)
        if self.__abstract then
            abstractError(self.__className, ('%s:NewInstance()'):format(self.__className))
        end
        return setmetatable({}, self.__instanceMeta)
    end

    --- Re-stamps an existing instance under this class's metatable.
    --- Typically used as `self = Foo:Adopt(Foo.Super.New(...))` for child
    --- classes in manual mode. Honors `abstract`. Tracking deferred to
    --- end-of-construction (see NewInstance comment). Equivalent to today's
    --- `setmetatable(EventBase(), __instance)`.
    function class.Adopt(self, instance)
        if self.__abstract then
            abstractError(self.__className, ('%s:Adopt()'):format(self.__className))
        end
        assert(rawType(instance) == 'table',
            ('%s:Adopt expects a table instance'):format(self.__className))
        setmetatable(instance, self.__instanceMeta)
        return instance
    end

    --- Adds an instance to this class's `Instances` registry. Called
    --- automatically by the auto-wrapped Foo.New after the user's :New body
    --- runs; manual-mode authors should call this themselves at the end of
    --- their `Foo.New(...)`.
    function class.Track(self, instance)
        trackInstance(self, instance)
        return instance
    end

    --- Registers an extension (methods + hooks). Methods are copied onto the
    --- class via rawset (no __newindex wrapping, so extensions can't define
    --- :New — use hooks for that). Hooks are queued and fired by EmitHook.
    function class.RegisterExtension(self, ext)
        if rawType(ext) ~= 'table' then return self end

        if rawType(ext.methods) == 'table' then
            for k, v in pairs(ext.methods) do
                rawset(self, k, v)
            end
        end

        if rawType(ext.hooks) == 'table' then
            for hookName, hookFn in pairs(ext.hooks) do
                if rawType(hookFn) == 'function' then
                    local hooks = self.__extensionHooks[hookName]
                    if not hooks then
                        hooks = {}
                        self.__extensionHooks[hookName] = hooks
                    end
                    hooks[#hooks + 1] = hookFn
                end
            end
        end

        return self
    end

    --- Fires every registered hook of `hookName` in registration order.
    --- The instance is conventionally passed as first arg.
    function class.EmitHook(self, hookName, ...)
        local hooks = self.__extensionHooks[hookName]
        if not hooks then return self end
        for i = 1, #hooks do
            hooks[i](...)
        end
        return self
    end

    -- ----- Mixins (copied at definition time, last-wins on collision) -----
    if rawType(opts.mixins) == 'table' then
        for i = 1, #opts.mixins do
            local mixin = opts.mixins[i]
            if rawType(mixin) == 'table' then
                for k, v in pairs(mixin) do
                    if k ~= 'New' then -- can't shortcut the New wrapper via mixins
                        class[k] = v
                    end
                end
            end
        end
    end

    -- ============================================================================
    -- Class-level metatable
    -- ============================================================================
    local classMeta = {
        __index = parent,
        __call = function(cls, ...)
            local ctor = rawget(cls, 'New')
            if rawType(ctor) ~= 'function' then
                if cls.__abstract then
                    abstractError(cls.__className, ('%s(...)'):format(cls.__className))
                end
                error(('Class %s has no New constructor — define `function %s:New(...)` first'):format(
                    cls.__className, cls.__className
                ), 2)
            end
            return ctor(...)
        end,
    }

    -- __newindex captures `function Foo:New(...)` and wraps it. Other keys
    -- pass through unmodified. Skipped entirely when manual = true.
    if not class.__manual then
        classMeta.__newindex = function(t, k, v)
            if k ~= 'New' or rawType(v) ~= 'function' then
                rawset(t, k, v)
                return
            end

            -- User-defined :New body
            local userBody = v
            t.__newBody = userBody

            -- Auto-flip abstract -> concrete: defining :New is the canonical
            -- signal that a driver has loaded.
            if t.__abstract then
                t.__abstract = false
            end

            local function wrappedNew(...)
                if t.__abstract then
                    abstractError(t.__className, ('%s.New(...)'):format(t.__className))
                end

                local self
                local p = t.__parent
                if p then
                    local parentNew = resolveParentNew(p)
                    if not parentNew then
                        error(('Class %s extends %s which has no .New constructor — cannot chain construction. Use { manual = true } to take full control.'):format(
                            t.__className, p.__className or '<unknown>'
                        ), 2)
                    end

                    local parentSelf
                    local transform = t.__superTransform
                    if transform then
                        parentSelf = parentNew(transform(...))
                    else
                        parentSelf = parentNew(...)
                    end
                    self = t:Adopt(parentSelf)
                else
                    self = t:NewInstance()
                end

                userBody(self, ...)
                trackInstance(t, self)
                return self
            end

            rawset(t, 'New', wrappedNew)
        end
    end

    setmetatable(class, classMeta)

    return class
end

-- ============================================================================
-- Introspection / utility
-- ============================================================================

--- Returns true if `x` is a class table produced by Class.Define.
---@param x any
---@return boolean
function Class.IsClass(x)
    return rawType(x) == 'table' and rawType(rawget(x, '__className')) == 'string'
end

--- Returns true if `x` is an instance of any Class.Define-built class.
---@param x any
---@return boolean
function Class.IsInstance(x)
    if rawType(x) ~= 'table' then return false end
    local mt = getmetatable(x)
    if rawType(mt) ~= 'table' then return false end
    return rawType(mt.__type) == 'string' and rawType(mt.__index) == 'table'
end

--- Returns the underlying class table for an instance, or nil.
---@param instance any
---@return table?
function Class.GetClass(instance)
    if rawType(instance) ~= 'table' then return nil end
    local mt = getmetatable(instance)
    return mt and mt.__index or nil
end

--- Marks an existing class as concrete — typically called inside a driver
--- after wiring up `function Foo:New(...)`. Note: defining :New via the
--- auto-wrapper already flips this automatically; MarkConcrete is only useful
--- for `manual = true` classes where the wrapper isn't installed.
---@param class table
function Class.MarkConcrete(class)
    assert(Class.IsClass(class), 'Class.MarkConcrete: argument must be a class')
    class.__abstract = false
end

--- Marks a class as final after definition.
---@param class table
function Class.Final(class)
    assert(Class.IsClass(class), 'Class.Final: argument must be a class')
    class.__final = true
end

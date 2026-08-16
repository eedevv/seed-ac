--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[
	Title : Lua Module Handler
	Description : A lua Module handler created to allow modularity between a single resource // Build on top of FiveM
	Author : Korioz
]]

--[[ Module Class ]]--
---@class Module
---@field __vars__ table
---@field eventManager EventBase
---@field name string
---@field moduleEventNamePrefix string
---@field path string
---@field description string
---@field author string
---@field version string
---@field dependencies string[]
---@field state string
---@field configFiles string[]
---@field loadedConfigFiles table
---@field cfg table
local Module = {}
local __instance = {
    __index = function(t, k)
        if Module[k] then
            return Module[k]
        end

        return t:Get(k)
    end,
    __newindex = function(t, k, v)
        if type(v) == 'function' then
            rawset(t, k, v)
            return
        end

        t:Set(k, v)
    end,
    __type = "Module"
} -- Metatable for instances

--- Creates a new Module value.
---
---@param name string
---@param path string
---@param configFiles table|nil
---@return Module
function Module.New(name, path, configFiles)
    local self = {}

    self.__vars__ = {}
    self.eventManager = EventBase()

    self.name = name
    self.moduleEventNamePrefix = name .. ":" -- optimization trick
    self.path = path
    self.description = "Undefined"
    self.author = "Unknown"
    self.version = "1.0.0"
    self.dependencies = {}
    self.state = "uninitialized"

    self.configFiles = configFiles or {}
    self.loadedConfigFiles = {}
    self.cfg = {}

    Module.ExtendNew(self)

    setmetatable(self, __instance)

    return self
end

function Module:ExtendNew()
end

--- Get Module Name
---
---@return string
function Module:GetName()
    return self.name
end

--- Set Module Description
---
---@param description string
---@return Module
function Module:Description(description)
    assert(type(description) == "string", "Module:Description expects 'description' as a 'string'")
    self.description = description
    return self
end

--- Set Module Author
---
---@param author string
---@return Module
function Module:Author(author)
    assert(type(author) == "string", "Module:Author expects 'author' as a 'string'")
    self.author = author
    return self
end

--- Set Module Version
---
---@param version string
---@return Module
function Module:Version(version)
    assert(type(version) == "string", "Module:Version expects 'version' as a 'string'")
    self.version = version
    return self
end

--- Add Module Dependency
---
---@param name string
---@return Module|boolean
function Module:Dependency(name)
    assert(type(name) == "string", "Module:Dependency expects 'name' as a 'string'")
    local foundIndex = Utils.Table.IndexOf(self.dependencies, name)

    if foundIndex ~= -1 then
        IO.Warn(("Can't register Module '%s' dependency '%s' cause it's already registered"):format(self.name, name))
        return false
    end

    table.insert(self.dependencies, name)
    return self
end

---@return Module
function Module:Start()
    if self.state == "started" or self.state == "starting" then
        return self
    end

    CreateThread(function()
        while self.state == "stopping" do
            Wait(0)
        end

        self.state = "starting"
        IO.Debug(("Module '%s' starting..."):format(self.name))
        self:Emit('start')
        self.state = "started"
        self:Emit('started')
        IO.Info(("Module '%s' started!"):format(self.name))
    end)

    return self
end

---@return Module
function Module:Stop()
    if self.state == "stopped" or self.state == "stopping" or self.state == "uninitialized" then
        return self
    end

    Citizen.CreateThreadNow(function()
        while self.state == "starting" do
            Wait(0)
        end

        self.state = "stopping"
        IO.Debug(("Module '%s' stopping..."):format(self.name))
        self:Emit('stop')
        self.state = "stopped"
        self:Emit('stopped')
        IO.Info(("Module '%s' stopped!"):format(self.name))
    end)

    return self
end

---@param cb function
---@return Module
function Module:OnStart(cb)
    self:On('start', cb)
    return self
end

---@param cb function
---@return Module
function Module:OnStarted(cb)
    self:On('started', cb)
    return self
end

---@param cb function
---@return Module
function Module:OnStop(cb)
    self:On('stop', cb)
    return self
end

---@param cb function
---@return Module
function Module:OnStopped(cb)
    self:On('stopped', cb)
    return self
end

function Module:GetPath()
    return self.path
end

function Module:GetCfxNuiPath(filePath)
    if filePath then
        return ("https://cfx-nui-%s/%s/%s"):format(GetCurrentResourceName(), self:GetPath(), filePath)
    end

    return ("https://cfx-nui-%s/%s"):format(GetCurrentResourceName(), self:GetPath())
end

function Module:LoadDataFile(file)
    return Utils.EvalFile(GetCurrentResourceName(), ("%s/data/%s"):format(self:GetPath(), file), { vector3 = vector3 })
end

do
    local seedEventNamePrefix = "seed:"
    function Module:EventFormatter(eventName, withoutPrefix)
        return withoutPrefix and self.moduleEventNamePrefix .. eventName or seedEventNamePrefix .. self.moduleEventNamePrefix .. eventName
    end
end

-- Cfx.re --
---@param threadFunction function
---@return Module
function Module:Thread(threadFunction)
    if not threadFunction then
        IO.Error(("Module '%s' #Thread expects 'threadFunction' as a 'function'"):format(self.name))
        return self
    end

    CreateThread(threadFunction)
    return self
end

---@param threadFunction function
---@return Module
function Module:ThreadNow(threadFunction)
    if not threadFunction then
        IO.Error(("Module '%s' #Thread expects 'threadFunction' as a 'function'"):format(self.name))
        return self
    end

    Citizen.CreateThreadNow(threadFunction)
    return self
end

---@param eventName string
---@param fn function
---@return Module
function Module:RemoveListener(eventName, fn)
    self.eventManager:removeListener(eventName, fn)
    return self
end

---@param eventName string
---@return Module
function Module:RemoveListeners(eventName)
    self.eventManager:removeListeners(eventName)
    return self
end

---@param eventName string
---@param eventRoutine function
---@return any
function Module:On(eventName, eventRoutine)
    return self.eventManager:on(eventName, eventRoutine)
end

---@param eventName string
---@param eventRoutine function
---@return any
function Module:Once(eventName, eventRoutine)
    return self.eventManager:once(eventName, eventRoutine)
end

---@param eventName string
---@return Module
function Module:EmitSync(eventName, ...)
    self.eventManager:emitSync(eventName, ...)
    return self
end

---@param eventName string
---@return Module
function Module:Emit(eventName, ...)
    self.eventManager:emit(eventName, ...)
    return self
end

---@param eventName string
---@param eventRoutine function
---@return Module
function Module:OnNet(eventName, eventRoutine) return self end

if IS_SERVER then
    ---@param eventName string
    ---@param playerId number
    ---@return Module
    function Module:EmitClient(eventName, playerId, ...) return self end

    ---@param eventName string
    ---@param playersId table
    ---@return Module
    function Module:EmitClients(eventName, playersId, ...) return self end

    ---@param eventName string
    ---@param playersIdMap table<number, any>
    ---@param exceptId number|nil player id to skip, or nil to emit to every key
    ---@return Module
    function Module:EmitClientsMap(eventName, playersIdMap, exceptId, ...) return self end

    ---@param eventName string
    ---@param playerId number
    ---@param bps number
    ---@return Module
    function Module:EmitLatentClient(eventName, playerId, bps, ...) return self end

    ---@param eventName string
    ---@param playersId table
    ---@param bps number
    ---@return Module
    function Module:EmitLatentClients(eventName, playersId, bps, ...) return self end

    ---@param eventName string
    ---@param eventRoutine fun(playerServerId: number, cb: function, ...)
    ---@return Module
    function Module:OnNetCb(eventName, eventRoutine) return self end

    ---@param eventName string
    ---@param eventRoutine fun(playerServerId: number, cb: function, ...)
    ---@return Module
    ---@deprecated Do not use, it will be removed soon
    function Module:RegisterServerCallback(eventName, eventRoutine) return self end
else
    ---@param eventName string
    ---@return Module
    function Module:EmitServer(eventName, ...) return self end

    ---@param eventName string
    ---@param bps number
    ---@return Module
    function Module:EmitLatentServer(eventName, bps, ...) return self end

    ---@param eventName string
    ---@param cb function
    ---@return Module
    function Module:EmitServerCb(eventName, cb, ...) return self end

    ---@param eventName string
    ---@param cb function
    ---@return Module
    ---@deprecated Do not use, it will be removed soon
    function Module:TriggerServerCallback(eventName, cb, ...) return self end

    ---@param eventName string
    ---@param cb function
    ---@param bps number
    ---@return Module
    function Module:EmitLatentServerCb(eventName, cb, bps, ...) return self end
end

---@param k string
---@return any
function Module:Get(k)
    return self.__vars__[k]
end

---@param k string
---@param v any
function Module:Set(k, v)
    self.__vars__[k] = v
end

---@generic T : { [string]: any }
---@param v table|nil
---@return T
function Module:CFG(v)
    if v == nil then
        return self.cfg
    end

    self.cfg = v
    return nil
end

---@param fileName string
---@param reload boolean
---@param addonConfigEnv? table
function Module:LoadConfig(fileName, reload, addonConfigEnv)
    if self.loadedConfigFiles[fileName] and not reload then
        return
    end

    local fullPath = ('%s/%s'):format(self:GetPath(), fileName)
    local configFile = LoadResourceFile(CURRENT_RESOURCE, fullPath)
    if not configFile then
        IO.Warn(("[%s] Can't find config file %s"):format(self:GetName(), fileName))
        return
    end

    local modCfg = self:CFG()

    local configEnvFakeModule = setmetatable({}, {
        __index = function(t, k)
            if k ~= 'CFG' then
                IO.Error(('[%s] Config file %s attempt to access module variable %s'):format(self:GetName(), fileName, k))
                return nil
            end

            return function(self, v)
                if v == nil then
                    return setmetatable({}, {
                        __index = function(t2, k2)
                            return modCfg[k2]
                        end,
                        __newindex = function(t2, k2, v2)
                            modCfg[k2] = v2
                        end
                    })
                end

                for k2, v2 in pairs(v) do
                    modCfg[k2] = v2
                end

                return nil
            end
        end
    })

    local function configEnvMetaGetModule()
        return function(name)
            if name ~= self:GetName() then
                IO.Error(('[%s] Config file %s attempt to access module %s'):format(self:GetName(), fileName, name))
                return nil
            end

            return configEnvFakeModule
        end
    end

    local configEnvFakeModules = setmetatable({}, {
        __index = function(t, k)
            if k == 'Get' then
                return configEnvMetaGetModule()
            end
        end
    })

    local configEnv = table.clone(SEED.GetConfigEnv())

    if addonConfigEnv then
        for k, v in pairs(addonConfigEnv) do
            if type(v) == 'table' then
                v = Utils.Table.GetReadOnlyRef(v, true)
            end

            configEnv[k] = v
        end
    end

	setmetatable(configEnv, {
		__index = function(t, k)
            -- backward compatibility
            if k == 'iAm' then
                return configEnvMetaGetModule()
            elseif k == 'Modules' then
                return configEnvFakeModules
            elseif modCfg[k] then
                return modCfg[k]
            end

            IO.Error(('[%s] Can\'t find variable %s in config file %s'):format(self:GetName(), k, fileName))
		end,
        __newindex = function(t, k, v)
            modCfg[k] = v
        end
	})

	local func, err = load(configFile, '@' .. fullPath, 't', configEnv)
    if not func then
        IO.Error(('[%s] Can\'t load config file %s\nError: %s'):format(self:GetName(), fileName, err))
        return
    end

    func()
    self.loadedConfigFiles[fileName] = true
end

function Module:LoadConfigs(addonConfigEnv)
    for i = 1, #self.configFiles do
        self:LoadConfig(self.configFiles[i], false, addonConfigEnv)
    end
end

function Module:Destroy()
    table.wipe(self)
end

Modules = {}
Modules.ListByName = {}
Modules.List = {}

-- Trie indexed by '/'-separated path segments. Lookup walks the trie one
-- segment at a time and remembers the deepest node carrying a `moduleName`,
-- which yields a longest-prefix match in O(path-segment-count) (~ O(1) in
-- practice) regardless of how many modules are registered.
local moduleNameTrieRoot = { children = {} }

---@param path string
---@param name string
local function moduleNameTrieInsert(path, name)
    local node = moduleNameTrieRoot

    for segment in path:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            child = { children = {} }
            node.children[segment] = child
        end
        node = child
    end

    node.moduleName = name
end

---@param path string
local function moduleNameTrieRemove(path)
    local node = moduleNameTrieRoot

    for segment in path:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            return
        end
        node = child
    end

    node.moduleName = nil
end

---Returns the registered module name whose `path` is the longest prefix of
---`filePath`, or nil if `filePath` does not belong to any module.
---
---Lookup runs in O(path-segment-count) (~ O(1)) regardless of the registered
---module count.
---@param filePath string
---@return string|nil
function Modules.GetModuleNameByFilePath(filePath)
    if type(filePath) ~= 'string' then
        return nil
    end

    local node = moduleNameTrieRoot
    local lastMatch = nil

    for segment in filePath:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            break
        end

        node = child
        if node.moduleName then
            lastMatch = node.moduleName
        end
    end

    return lastMatch
end

-- O(1) cache: `debug.getinfo` source string -> module name. Only positives
-- are stored; misses fall back to the trie lookup which is ~ O(1) anyway,
-- so there is no staleness to worry about when modules register late.
local moduleNameByCallerSource = {}

-- CFX loads resource scripts with a chunk name shaped like
-- `@@<resource>/<file>`. We only care about sources from the current
-- resource, so we reduce them to a path relative to the resource root
-- before looking them up in the trie. Sources from other resources
-- (or non-file chunks like `=[C]`) are ignored.
local CFX_SOURCE_PREFIX <const> = '@@' .. (CURRENT_RESOURCE or '') .. '/'
local CFX_SOURCE_PREFIX_LEN <const> = #CFX_SOURCE_PREFIX

---@param source string
---@return string|nil
local function sourceToFilePath(source)
    if source:sub(1, CFX_SOURCE_PREFIX_LEN) == CFX_SOURCE_PREFIX then
        return source:sub(CFX_SOURCE_PREFIX_LEN + 1)
    end

    return nil
end

---Returns the module name a stack frame's source file belongs to, or nil if
---it is not part of any registered module.
---
---`stackLevel` is relative to the caller of `GetCallerModuleName`:
---  - 1 (default) = direct caller
---  - 2           = the function that called the direct caller
---  - ...
---
---Result is cached per source file, so repeated calls from the same file
---are O(1).
---@param stackLevel? number
---@return string|nil
function Modules.GetCallerModuleName(stackLevel)
    local info = debug.getinfo((stackLevel or 1) + 1, 'S')
    if not info then
        return nil
    end

    local source = info.source
    if not source then
        return nil
    end

    local cached = moduleNameByCallerSource[source]
    if cached then
        return cached
    end

    local filePath = sourceToFilePath(source)
    if not filePath then
        return nil
    end

    local moduleName = Modules.GetModuleNameByFilePath(filePath)
    if moduleName then
        moduleNameByCallerSource[source] = moduleName
    end

    return moduleName
end

---@generic T : Module
---@param name string
---@param needed? boolean
---@return T
function Modules.Get(name, needed)
    assert(type(name) == "string", "Modules.Get expects 'name' as a 'string'")
    local module = Modules.ListByName[name]

    if not module then
        if needed then
            IO.Error(("Modules.Get / Can't get Module '%s' cause it's not registered"):format(name))
        end

        return nil
    end

    return module
end

---@generic T : Module
---@param name string
---@return T
function Modules.iAm(name)
    assert(type(name) == "string", "Modules.iAm expects 'name' as a 'string'")
    local module = Modules.ListByName[name]

    if not module then
        IO.Warn(("Modules.iAm / Can't get Module '%s' cause it's not registered"):format(name))
        return nil
    end

    return module
end

iAm = Modules.iAm

---@generic T : Module
---@param name string
---@param path string
---@param configFiles string[]|nil
---@return T|nil
function Modules.Register(name, path, configFiles)
    assert(type(name) == "string", "Modules.Register expects 'name' as a 'string'")
    assert(type(path) == "string", "Modules.Register expects 'path' as a 'string'")

    if Modules.ListByName[name] then
        IO.Warn(("Modules.Register / Can't register Module '%s' cause it's already registered"):format(name))
        return nil
    end

    local module = Module.New(name, path, configFiles)

    Modules.List[#Modules.List + 1] = module
    Modules.ListByName[name] = module
    moduleNameTrieInsert(path, name)

    IO.Debug(("Module '%s' successfully registered"):format(name))

    return module
end

---@param name string
---@return boolean
function Modules.Unregister(name)
    assert(type(name) == "string", "Modules.Unregister expects 'name' as a 'string'")
    local moduleIdx = -1

    for i = 1, #Modules.List do
        if Modules.List[i].name == name then
            moduleIdx = i
            break
        end
    end

    if moduleIdx == -1 then
        IO.Warn(("Modules.Unregister / Can't unregister Module '%s' cause it's not registered"):format(name))
        return false
    end

    local module = Modules.ListByName[name]
    moduleNameTrieRemove(module.path)

    table.remove(Modules.List, moduleIdx)
    Modules.ListByName[name] = nil

    module:Destroy()
    IO.Debug(("Module '%s' successfully unregistered"):format(name))

    return true
end

---@return Module[]
function Modules.GetList()
    return Modules.List
end

Modules.Module = Module

setmetatable(Modules, {
    __call = function(self, ...)
        return Modules.Register(...)
    end
})
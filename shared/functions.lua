--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

-- Cfx.re --
---@param threadFunction function
function SEED.Thread(threadFunction)
    CreateThread(threadFunction)
end

---@param threadFunction function
function SEED.ThreadNow(threadFunction)
    Citizen.CreateThreadNow(threadFunction)
end

do
    local eventManager = EventBase()

    ---@param eventName string
    ---@param fn function
    function SEED.RemoveListener(eventName, fn)
        eventManager:removeListener(eventName, fn)
    end

    ---@param eventName string
    function SEED.RemoveListeners(eventName)
        eventManager:removeListeners(eventName)
    end

    ---@param eventName string
    ---@param eventRoutine function
    ---@return any
    function SEED.On(eventName, eventRoutine)
        return eventManager:on(eventName, eventRoutine)
    end

    ---@param eventName string
    ---@param eventRoutine function
    ---@return any
    function SEED.Once(eventName, eventRoutine)
        return eventManager:once(eventName, eventRoutine)
    end

    ---@param eventName string
    function SEED.EmitSync(eventName, ...)
        eventManager:emitSync(eventName, ...)
    end

    ---@param eventName string
    function SEED.Emit(eventName, ...)
        eventManager:emit(eventName, ...)
    end
end

if IS_GTA5 then
    --[[ PER-RESOURCE LANG SCRIPTS ]]--
    -- Any resource may ship `lang/<code>.lua` at its root, where <code> is a
    -- CFX locale (fr-FR, en-US, ...). The script calls AddTextEntry(label,
    -- text) / AddTextEntryByHash(hash, text). Seed executes exactly one file
    -- per resource — the current language's, else the fallback fr-FR one:
    --
    --   - client: with the real AddTextEntry natives (registers game text),
    --   - server: with redefined functions feeding the labels table behind
    --     SEED.GetLabelText (SEED.AddTextEntry / SEED.AddTextEntryByHash),
    --     flushed after the baked labels_texts/<code>.dat so lang entries
    --     override baked ones (single table, last write wins).
    --
    -- Note for resource authors: the client can only LoadResourceFile files
    -- declared in the resource's manifest (`files({ 'lang/*.lua' })`); the
    -- server reads from disk regardless.

    local LANGUAGES_CODES_PER_LANGUAGE_ID = {
        [0] = 'en-US',
        [1] = 'fr-FR',
        [2] = 'de-DE',
        [3] = 'it-IT',
        [4] = 'es-ES',
        [5] = 'pt-BR',
        [6] = 'pl-PL',
        [7] = 'ru-RU',
        [8] = 'ko-KR',
        [9] = 'zh-TW',
        [10] = 'ja-JP',
        [11] = 'es-MX',
        [12] = 'zh-CN'
    }

    local FALLBACK_LANGUAGE = 'fr-FR'

    ---@return string
    function SEED.GetLanguageCode()
        if IS_SERVER then
            return GetConvar('locale', FALLBACK_LANGUAGE)
        end

        return LANGUAGES_CODES_PER_LANGUAGE_ID[GetCurrentLanguage()] or FALLBACK_LANGUAGE
    end

    local languageCode = SEED.GetLanguageCode()

    function SEED.RunResourceLangScript(resourceName)
        local filePath = ('lang/%s.lua'):format(languageCode)
        local code = LoadResourceFile(resourceName, filePath)

        if not code and languageCode ~= FALLBACK_LANGUAGE then
            filePath = ('lang/%s.lua'):format(FALLBACK_LANGUAGE)
            code = LoadResourceFile(resourceName, filePath)
        end

        if not code or #code == 0 then
            return
        end

        local env = {
            pairs = pairs,
            ipairs = ipairs,
            next = next,
            type = type,
            tonumber = tonumber,
            tostring = tostring,
            AddTextEntry = IS_SERVER and SEED.AddTextEntry or AddTextEntry,
            AddTextEntryByHash = IS_SERVER and SEED.AddTextEntryByHash or AddTextEntryByHash,
        }

        local chunk, chunkError = load(code, ('@%s/%s'):format(resourceName, filePath), 't', env)
        if not chunk then
            IO.Warn(('labels: failed to compile %s from resource %s: %s'):format(filePath, resourceName, chunkError))
            return
        end

        local ok, runError = pcall(chunk)
        if not ok then
            IO.Warn(('labels: error running %s from resource %s: %s'):format(filePath, resourceName, runError))
            return
        end
    end
end

--[[ RESOUCE METADATA ]]--
function SEED.GetResourcesStartOrder()
    return SEED.ResourcesStartOrder or {}
end

if IS_SERVER then
    --- Lists a resource directory through the FXServer sandbox API.
    --- Returns nil when the path does not exist or is not a directory.
    ---@param resourceName string
    ---@param relativeDir string
    ---@return string[]?
    local function listDir(resourceName, relativeDir)
        local dirPath
        if relativeDir == "" then
            dirPath = ("@%s/"):format(resourceName)
        else
            dirPath = ("@%s/%s"):format(resourceName, relativeDir)
        end

        ---@diagnostic disable-next-line: undefined-field
        local ok, entries = pcall(io.readdir, dirPath)
        if not ok or entries == nil then
            return nil
        end

        if type(entries) == "table" then
            return entries
        end

        -- Directory handle variant (io.readdir may return a handle with :lines()).
        local names = {}
        local okLines, iter = pcall(entries.lines, entries)
        if okLines and iter then
            for name in iter do
                names[#names + 1] = name
            end
        end

        if entries.close then
            pcall(entries.close, entries)
        end

        return names
    end

    --- io.readdir never errors — plain files, empty directories and even
    --- nonexistent paths all yield an empty listing — so a non-nil result
    --- cannot be used as an "is directory" test (that misread made every
    --- file classify as a directory, so globs matched nothing and `**`
    --- recursed into every file of the resource). An entry is a directory
    --- exactly when its listing has children; empty directories classify as
    --- files, which is harmless since there is nothing inside them to match.
    ---@param subEntries string[] | nil
    ---@return boolean
    local function isDirListing(subEntries)
        return subEntries ~= nil and #subEntries > 0
    end

    -- Per-resource directory listing cache. Asset packs declare several
    -- `**` data_file globs (weapons + components + archetypes + anims + ped
    -- personality is the common manifest), and a `**` walk costs one
    -- io.readdir VFS call per tree entry to classify dir-vs-file — without
    -- this cache each pattern re-walks the whole pack (thousands of VFS
    -- calls, times five, times every pack: the whole server boot stall).
    -- A resource's files can only change across a stop, so entries are
    -- dropped on onResourceStop — same invalidation as ResolvedFilePaths.
    local DIR_LISTINGS = {}

    AddEventHandler('onResourceStop', function(resourceName)
        DIR_LISTINGS[resourceName] = nil
    end)

    ---@param listings table<string, string[]|false>
    ---@return string[]? entries
    ---@return boolean fromDisk true when this call hit io.readdir
    local function listDirCached(listings, resourceName, relativeDir)
        local cached = listings[relativeDir]
        if cached ~= nil then
            return cached or nil, false
        end

        local entries = listDir(resourceName, relativeDir)
        listings[relativeDir] = entries or false
        return entries, true
    end

    --- Pattern-guided walk: only descends into directories that can still
    --- match the remaining pattern segments. preEntries carries an already
    --- obtained listing for relativeDir to avoid duplicate readdir calls.
    --- walkState counts readdir calls and, when yielding is allowed,
    --- Wait(0)s periodically so a `**` walk over a huge resource (streamed
    --- asset packs) cannot hitch the server thread.
    ---@param resourceName string
    ---@param relativeDir string
    ---@param patternParts string[]
    ---@param pi integer
    ---@param results string[]
    ---@param seen table<string, boolean>
    ---@param walkState { reads: integer, yields: boolean, listings: table }
    ---@param preEntries string[] | nil
    local function walkPattern(resourceName, relativeDir, patternParts, pi, results, seen, walkState, preEntries)
        local entries = preEntries or listDirCached(walkState.listings, resourceName, relativeDir)
        if not entries then
            return
        end

        local seg = patternParts[pi]
        local isLast = pi == #patternParts

        if seg == "**" and not isLast then
            -- `**` consumes zero directories: remaining segments apply here.
            walkPattern(resourceName, relativeDir, patternParts, pi + 1, results, seen, walkState, entries)
        end

        for i = 1, #entries do
            local entry = entries[i]
            local entryPath = relativeDir == "" and entry or (relativeDir .. "/" .. entry)
            local subEntries, fromDisk = listDirCached(walkState.listings, resourceName, entryPath)
            local isDir = isDirListing(subEntries)

            -- Yield on actual disk listings only: cache-hit walks are cheap
            -- and must not burn a tick every 128 entries.
            if fromDisk then
                walkState.reads = walkState.reads + 1
                if walkState.yields and walkState.reads % 128 == 0 then
                    Wait(0)
                end
            end

            if seg == "**" then
                if isDir then
                    -- `**` consumes this directory and stays active below it.
                    walkPattern(resourceName, entryPath, patternParts, pi, results, seen, walkState, subEntries)
                elseif isLast and not seen[entryPath] then
                    seen[entryPath] = true
                    results[#results + 1] = entryPath
                end
            elseif isDir then
                if not isLast and Files.SegmentMatch(seg, entry) then
                    walkPattern(resourceName, entryPath, patternParts, pi + 1, results, seen, walkState, subEntries)
                end
            elseif isLast and Files.SegmentMatch(seg, entry) then
                if not seen[entryPath] then
                    seen[entryPath] = true
                    results[#results + 1] = entryPath
                end
            end
        end
    end

    ---@param resourceName string
    ---@param pattern string normalized glob pattern
    ---@param allowYield? boolean
    ---@return string[] sorted matching file paths
    local function resolveGlob(resourceName, pattern, allowYield)
        local listings = DIR_LISTINGS[resourceName]
        if not listings then
            listings = {}
            DIR_LISTINGS[resourceName] = listings
        end

        local results = {}
        walkPattern(resourceName, "", Files.Split(pattern), 1, results, {}, { reads = 0, yields = allowYield == true, listings = listings })
        table.sort(results)
        return results
    end

    -- Replication batching: ResolveFilePath never broadcasts on its own —
    -- deltas accumulate into a pending { resourceName = deltaTree } batch
    -- that SEED.FlushResolvedFilesUpdates sends as one event. main.lua
    -- flushes once when the seed boot sequence finishes (everything parsed,
    -- single broadcast) and once per newly started resource, so a live
    -- start sends exactly one event no matter how many data_file globs its
    -- manifest declares.
    local pendingResolvedUpdates = nil

    --- Returns the pending delta tree for a resource, creating it as
    --- needed. An entry with an empty delta is still meaningful to clients:
    --- it announces the tree exists, i.e. "resolved, the glob really
    --- matches nothing".
    ---@param resourceName string
    ---@return table deltaTree
    local function queueResolvedFilesUpdate(resourceName)
        local pending = pendingResolvedUpdates
        if not pending then
            pending = {}
            pendingResolvedUpdates = pending
        end

        local delta = pending[resourceName]
        if not delta then
            delta = {}
            pending[resourceName] = delta
        end

        return delta
    end

    --- Broadcasts the pending resolution deltas as a single
    --- 'resolvedFilesUpdate' event and clears the batch. With nobody
    --- connected the batch is simply dropped: every client receives the
    --- full replicated table with earlyInfo at login.
    function SEED.FlushResolvedFilesUpdates()
        local updates = pendingResolvedUpdates
        if not updates then
            return
        end

        pendingResolvedUpdates = nil

        if GetNumPlayerIndices() > 0 then
            SEED.EmitClient('resolvedFilesUpdate', -1, updates)
        end
    end

    ---@param resourceName string
    ---@param filePath string direct path or glob pattern (`*`, `?`, `**`)
    ---@param replicated? boolean replicate glob results to clients
    ---@param allowYield? boolean allow the glob walk to Wait(0) — only from thread contexts
    ---@return string[] files read-only resolved file paths
    function SEED.ResolveFilePath(resourceName, filePath, replicated, allowYield)
        filePath = Files.Normalize(filePath)

        local filePaths = SEED.ResolvedFilePaths[resourceName]
        if not filePaths then
            filePaths = {}
            SEED.ResolvedFilePaths[resourceName] = filePaths
        end

        local files = filePaths[filePath]
        if files then
            return files
        end

        if not Files.HasGlob(filePath) then
            -- Direct paths are never replicated: clients resolve them locally.
            files = { filePath }
            filePaths[filePath] = files
            return files
        end

        files = resolveGlob(resourceName, filePath, allowYield)
        filePaths[filePath] = files

        if replicated then
            local tree = SEED.ReplicatedResolvedFilePaths[resourceName]
            local createdTree = false
            if not tree then
                tree = {}
                createdTree = true
                SEED.ReplicatedResolvedFilePaths[resourceName] = tree
            end

            local deltaTree = nil
            for i = 1, #files do
                if Files.TreeInsert(tree, files[i]) then
                    deltaTree = deltaTree or queueResolvedFilesUpdate(resourceName)
                    Files.TreeInsert(deltaTree, files[i])
                end
            end

            -- A freshly created tree is announced even when the delta is
            -- empty: clients rely on the tree entry's existence to tell
            -- "server resolved this resource, the glob really matches
            -- nothing" apart from "resolutions not replicated yet".
            if createdTree and not deltaTree then
                queueResolvedFilesUpdate(resourceName)
            end
        end

        return files
    end
else
    ---@param resourceName string
    ---@param filePath string direct path or glob pattern (`*`, `?`, `**`)
    ---@param replicated? boolean unused on client, kept for call-site symmetry
    ---@return string[] files read-only resolved file paths
    ---@diagnostic disable-next-line: unused-local
    function SEED.ResolveFilePath(resourceName, filePath, replicated)
        filePath = Files.Normalize(filePath)

        if not Files.HasGlob(filePath) then
            return { filePath }
        end

        local filePaths = SEED.ResolvedFilePaths[resourceName]
        if not filePaths then
            filePaths = {}
            SEED.ResolvedFilePaths[resourceName] = filePaths
        end

        local files = filePaths[filePath]
        if files then
            return files
        end

        local tree = SEED.ReplicatedResolvedFilePaths[resourceName]
        files = tree and Files.TreeMatch(tree, filePath) or {}
        filePaths[filePath] = files

        return files
    end
end

function SEED.GetResourceMetadata(resourceName, metadataKey)
    local resourceMetadatas = RESOURCES_METADATAS[resourceName]
    if not resourceMetadatas then
        return {}
    end

    local resourceMetadata = resourceMetadatas[metadataKey]
    if not resourceMetadata then
        return {}
    end

    return resourceMetadata
end

function SEED.RegisterMetadataLoader(resourceFilter, keyFilter, valueFilter, fn)
    if resourceFilter == '' then
        resourceFilter = nil
    end

    if keyFilter == '' then
        keyFilter = nil
    end

    if valueFilter == '' then
        valueFilter = nil
    end

    RESOURCES_METADATAS_LOADERS[#RESOURCES_METADATAS_LOADERS + 1] = {
        resourceFilter = resourceFilter,
        keyFilter = keyFilter,
        valueFilter = valueFilter,
        fn = fn
    }

    SEED.ThreadNow(function()
        local function continueMetadata(resourceName, metadataKey, resourceMetadata)
            for i = 1, #resourceMetadata do
                local metadataValues = resourceMetadata[i]

                if not valueFilter or valueFilter == metadataValues.value then
                    fn(resourceName, metadataKey, metadataValues.value, metadataValues.extra, false)
                end
            end
        end

        local function continueResource(resourceName)
            local resourceMetadatas = RESOURCES_METADATAS[resourceName]
            if not resourceMetadatas then
                return
            end

            if keyFilter then
                local resourceMetadata = resourceMetadatas[keyFilter]
                if resourceMetadata then
                    continueMetadata(resourceName, keyFilter, resourceMetadata)
                end
            else
                for key, resourceMetadata in pairs(resourceMetadatas) do
                    continueMetadata(resourceName, key, resourceMetadata)
                end
            end
        end

        if resourceFilter then
            continueResource(resourceFilter)
        else
            for i = 1, #SEED.ResourcesStartOrder do
                continueResource(SEED.ResourcesStartOrder[i])
            end
        end

        if IS_SERVER then
            -- The replay above may have resolved replicated globs, and it
            -- runs in this thread which can yield mid-walk — so replay
            -- completion, right here, is the only deterministic point to
            -- send them. No-op when the loader resolved nothing.
            SEED.FlushResolvedFilesUpdates()
        end
    end)
end

--[[ DATA FILE LOADERS ]]--
-- Consumes other resources' `data_file` entries (streamed addon metas):
-- each declaration from the metadata loaders is resolved and handed to its
-- consumer (weapons, vehicles, clothes, ...) as the resource mounts. Client
-- glob declarations that can't resolve yet (the replicated resolution trees
-- only arrive with earlyInfo at login) are parked and re-processed by the
-- 'resolvedFilesUpdated' event — no polling.
do
    local pendingByResource = {}

    local function processEntry(entry)
        local files = SEED.ResolveFilePath(entry.resourceName, entry.filePath, entry.replicate, true)

        if #files == 0 and not IS_SERVER and Files.HasGlob(entry.filePath)
            and SEED.ReplicatedResolvedFilePaths[entry.resourceName] == nil then
            -- This resource's resolutions were not replicated yet:
            -- park until 'resolvedFilesUpdated' re-queues it. Once
            -- the tree entry exists (the server announces it even
            -- for globs matching nothing), an empty result is
            -- authoritative and the declaration simply ends here.
            local bucket = pendingByResource[entry.resourceName]
            if not bucket then
                bucket = {}
                pendingByResource[entry.resourceName] = bucket
            end
            bucket[#bucket + 1] = entry
        end

        for i = 1, #files do
            local ok, loaderError = pcall(entry.fn, entry.resourceName, entry.fileType, files[i])
            if not ok then
                IO.Warn(('data file loader failed on %s from resource %s: %s'):format(files[i], entry.resourceName, tostring(loaderError)))
            end
        end
    end

    if not IS_SERVER then
        SEED.On('resolvedFilesUpdated', function(resourceName)
            if resourceName then
                local bucket = pendingByResource[resourceName]
                if bucket then
                    pendingByResource[resourceName] = nil
                    for i = 1, #bucket do
                        processEntry(bucket[i])
                    end
                end
            else
                local buckets = pendingByResource
                pendingByResource = {}

                for _, bucket in pairs(buckets) do
                    for i = 1, #bucket do
                        processEntry(bucket[i])
                    end
                end
            end
        end)
    end

    --- Registers a loader for `data_file <fileType> <path|glob>` declarations
    --- from other resources (already-started ones are replayed, later starts
    --- are picked up live).
    ---
    --- options.replicate (default true): push glob resolutions to clients.
    --- Set false for server-only consumers so clients never receive (or wait
    --- on) resolution trees they don't need.
    ---@param fileTypes string[]
    ---@param onFile fun(resourceName: string, fileType: string, filePath: string)
    ---@param options { replicate: boolean } | nil
    function SEED.RegisterDataFileLoader(fileTypes, onFile, options)
        local replicate = not options or options.replicate ~= false

        for i = 1, #fileTypes do
            local fileType = fileTypes[i]

            SEED.RegisterMetadataLoader(nil, 'data_file', fileType, function(resourceName, _, _, metadataExtra)
                if type(metadataExtra) ~= 'string' or metadataExtra == '' then
                    return
                end

                processEntry({
                    resourceName = resourceName,
                    fileType = fileType,
                    filePath = metadataExtra,
                    replicate = replicate,
                    fn = onFile
                })
            end)
        end
    end
end

---@param name string
---@param label string
---@param options table
---@return Item
function SEED.RegisterItem(name, label, options)
    local item = SEED.Classes.Item(name, label, options)
    SEED.Items[name] = item
    SEED.EmitSync('itemRegistered', item)
    return item
end

---@param item Item
function SEED.BackupItem(item)
    if SEED.ItemsBackup[item.name] then
        return
    end

    SEED.ItemsBackup[item.name] = {
        category = item.category,
        name = item.name,
        icon = item.icon,
        label = item.label,
        weight = item.weight,
        isUnique = item.isUnique,
        limit = item.limit,
        objectModel = item.objectModel,
        objectModelKey = item.objectModelKey,
        canRemove = item.canRemove,
        preset = item.preset
    }
end

function SEED.RemoveItemBackup(name)
    SEED.ItemsBackup[name] = nil
end

---@param name string
---@return table | nil
function SEED.RestoreItem(name)
    local itemData = SEED.ItemsBackup[name]
    if not itemData then
        return nil
    end

    local item = SEED.Items[name]
    if not item then
        return nil
    end

    item:Update({
        category = itemData.category,
        name = itemData.name,
        icon = itemData.icon,
        label = itemData.label,
        weight = itemData.weight,
        isUnique = itemData.isUnique,
        limit = itemData.limit,
        objectModel = itemData.objectModel,
        objectModelKey = itemData.objectModelKey,
        canRemove = itemData.canRemove,
        preset = itemData.preset
    })

    SEED.RemoveItemBackup(name)
    return itemData
end

---@return Item
function SEED.GetItem(itemName)
    assert(type(itemName) == "string", ("SEED.GetItem expects 'itemName' as a 'string'"):format(itemName))
    return SEED.Items[itemName]
end

function SEED.DoesItemExist(itemName)
    return not not SEED.GetItem(itemName)
end

function SEED.RemoveItem(itemName)
    SEED.Items[itemName] = nil
end

function SEED.GetCurrency(currencyName)
    assert(type(currencyName) == "string", ("SEED.GetCurrency expects 'currencyName' as a 'string'"):format(currencyName))
    return GlobalCFG.Currencies[currencyName]
end

function SEED.DoesCurrencyExist(currencyName)
    return not not SEED.GetCurrency(currencyName)
end

---@return string
function SEED.GetLocalizedShopTokenName()
    local shopMod = Modules.Get('shop')
    if shopMod and shopMod.TokenName then
        return shopMod.TokenName
    end
    return "Token"
end

function SEED.LocalizeSocietyGradePermission(permission, permissionsGroupId)
    local labelKeys = nil

    if permissionsGroupId then
        if permissionsGroupId == 'POLICE' then
            labelKeys = {
                [E.SGPG.POLICE.ASSIGN_WEAPON_LICENSE] = 'perms_assign_weapon_license',
                [E.SGPG.POLICE.CHANGE_RADIO_ENCRYPTION] = "perms_change_radio_encryption",
            }
        elseif permissionsGroupId == 'AMBULANCE' then
            labelKeys = {
                [E.SGPG.AMBULANCE.ASSIGN_WEAPON_LICENSE] = 'perms_assign_weapon_license',
                [E.SGPG.AMBULANCE.CHANGE_RADIO_ENCRYPTION] = "perms_change_radio_encryption",
            }
        -- elseif permissionsGroupId == 'government' then
        --     labelKeys = {
        --         [E.SGPG.GOVERNMENT.USE_MDT] = 'perms_use_mdt',
        --         [E.SGPG.GOVERNMENT.MANAGE_MDT] = 'perms_manage_mdt',
        --     }
        elseif permissionsGroupId == 'VILLAGE' then
            labelKeys = {
                [E.SGPG.VILLAGE.USE_BELL] = 'perms_use_bell',
                [E.SGPG.VILLAGE.RETREAT] = 'perms_retreat'
            }
        elseif permissionsGroupId == 'MISSION_OFFICE' then
            labelKeys = {
                [E.SGPG.MISSION_OFFICE.CREATE_MISSION] = 'perms_create_mission',
                [E.SGPG.MISSION_OFFICE.ASSIGN_MISSION] = 'perms_assign_mission',
                [E.SGPG.MISSION_OFFICE.MANAGE_MISSION] = 'perms_manage_mission',
                [E.SGPG.MISSION_OFFICE.SHOW_ALL_MISSION] = 'perms_show_all_mission',
            }
        end
    else
        labelKeys = {
            [E.SGPermissions.MANAGE_GRADES] = 'perms_manage_grades',
            [E.SGPermissions.MANAGE_MEMBERS] = 'perms_manage_members',
            [E.SGPermissions.MANAGE_TREASURY] = 'perms_manage_treasury',
            [E.SGPermissions.ACCESS_GARAGE] = 'perms_access_garage',
            [E.SGPermissions.ACCESS_WEAPONS] = 'perms_access_weapons',
            [E.SGPermissions.ACCESS_ITEMS] = 'perms_access_items',
            [E.SGPermissions.MANAGE_VEHICLES] = 'perms_manage_vehicles',
            [E.SGPermissions.MANAGE_PROPERTIES] = 'perms_manage_properties',
            [E.SGPermissions.MANAGE_BILLBOARDS] = 'perms_manage_billboards',
        }
    end

    return i18nU(labelKeys[permission])
end

function SEED.GetSkillStageByPoints(points)
    local lastStagePoints = 0

    for minPoints in pairs(GlobalCFG.SkillsStages) do
        if points >= minPoints and minPoints > lastStagePoints then
            lastStagePoints = minPoints
        end
    end

    return GlobalCFG.SkillsStages[lastStagePoints], lastStagePoints
end

---@param amount number
---@param currencyName string
---@param symbol? boolean
function SEED.LocalizeCurrency(amount, currencyName, symbol)
    currencyName = currencyName or 'cash'

    local currency = SEED.GetCurrency(currencyName)
    if not currency then
        return ('Currency %s not found'):format(currencyName)
    end

    if currency.localeDivisor then
        amount = amount / currency.localeDivisor
    end

    local localizedAmount = Utils.Math.GroupDigits(amount)

    if symbol then
        localizedAmount = ('%s %s'):format(localizedAmount, currency.symbol)
    end

    return localizedAmount
end

---@param amount number
function SEED.LocalizeShopToken(amount)
    return Utils.Math.GroupDigits(amount)
end

if IS_SERVER then
    function SEED.SendChatMessage(playerId, msg, author, color)
        TriggerClientEvent('chat:addMessage', playerId, { color = color or { 0, 0, 0 }, args = { author or 'SYSTEME', msg or '' } })
    end
else
    function SEED.AddChatMessage(msg, author, color)
        TriggerEvent('chat:addMessage', { color = color or { 0, 0, 0 }, args = { author or 'SYSTEME', msg or '' } })
    end
end

local makeRegisterCommandFn = nil

if IS_SERVER then
    makeRegisterCommandFn = function(command)
        return function(playerId, args, rawCommand)
            local cmdSuggestion = command.suggestion
            if cmdSuggestion and cmdSuggestion.rawArgs then
                args = rawCommand:sub(command.name:len() + 1)
            end

            if playerId > 0 then
                local player = SEED.GetPlayer(playerId)
                if not player then
                    return
                end

                if not command:CanAPlayerRun() then
                    return
                end

                if not command:CanPlayerRun(player) then
                    SEED.SendChatMessage(playerId, 'Permissions Insuffisantes !')
                    return
                end

                if type(args) == 'table' and not command:CheckArguments(args) then
                    return
                end

                if command.permissions.permission then
                    local staffMode = player:GetSession('staffMode')
                    if not staffMode and not player:HasPermission('bypass_staff_mode') and not command.permissions.noStaffMode then
                        player:RPC('Notification', 'Vous devez être en mode staff pour utiliser cette commande !')
                        return
                    end

                    ---@type SLogs
                    local logs = Modules.Get("logs")

                    if logs then
                        logs.SendLogsTo('staff_command', 'Commande', 'Un staff a utilisé une commande', {
                            color = 5096499,
                            fields = {
                                { name = 'Commande', value = ('/%s %s'):format(command.name, table.concat(args, ' ')) },
                                { name = 'Identifiant du staff', value = player:ToLogString() }
                            }
                        })
                    end
                end

                command:Run(playerId, args, player, function(msg)
                    SEED.SendChatMessage(playerId, msg)
                end)
            else
                if not command:CanConsoleRun() then
                    return
                end

                if type(args) == 'table' and not command:CheckArguments(args) then
                    SEED.Emit("command:incorrectArguments", playerId, args, #args)
                    return
                end

                command:Run(playerId, args, nil, function(msg)
                    IO.Warn(msg)
                end)
            end
        end
    end
else
    makeRegisterCommandFn = function(command)
        return function(playerId, args, rawCommand)
            local cmdSuggestion = command.suggestion
            if cmdSuggestion and cmdSuggestion.rawArgs then
                args = rawCommand:sub(command.name:len() + 1)
            end

            local player = CPlayer
            if not player then
                return
            end

            if not command:CanAPlayerRun() then
                return
            end

            if not command:CanPlayerRun(player) then
                SEED.AddChatMessage('Permissions Insuffisantes !')
                return
            end

            if type(args) == 'table' and not command:CheckArguments(args) then
                return
            end

            if command.permissions.permission then
                ---@type CAdmin
                local adminMod = Modules.Get('admin')
                if not command.permissions.noStaffMode and not adminMod.IsInStaffMode() then
                    player:RPC('Notification', 'Vous devez être en mode staff pour utiliser cette commande !')
                    return
                end
            end

            command:Run(playerId, args, player, function(msg)
                SEED.AddChatMessage(msg)
            end)
        end
    end
end

---@param name string
---@param handler fun(playerId: number, args: string[] | string, player: Player, reply: fun(msg: string))
---@param suggestion table|nil
---@param permissions table|nil
---@return Command
function SEED.AddCommand(name, handler, suggestion, permissions)
    local command = SEED.Classes.Command(name, handler, suggestion, permissions)
    SEED.Commands[name] = command

    local commandSuggestion = command.suggestion
    if commandSuggestion then
        SEED.CommandsSuggestions[#SEED.CommandsSuggestions + 1] = {
            name = ('/%s'):format(name),
            help = commandSuggestion.help,
            params = commandSuggestion.params
        }
    end

    RegisterCommand(name, makeRegisterCommandFn(command), false)

    return command
end

--[[ POSITION MANAGER ]] --

SEED.PositionManager = {}

function SEED.PositionManager.Adding(input, position)
    if table.type(input) ~= 'array' then
        for _key, _value in pairs(input) do
            if _value.position >= position then
                _value.position = _value.position + 1
            end
        end

        return
    end

    for i = 1, #input do
        local _value = input[i]
        if _value.position >= position then
            _value.position = _value.position + 1
        end
    end
end

function SEED.PositionManager.Removed(input, position)
    if table.type(input) ~= 'array' then
        for _key, _value in pairs(input) do
            if _value.position > position then
                _value.position = _value.position - 1
            end
        end

        return
    end

    for i = 1, #input do
        local _value = input[i]
        if _value.position > position then
            _value.position = _value.position - 1
        end
    end
end

function SEED.PositionManager.GetSorted(input)
    local sortedInput = {}

    if table.type(input) == 'array' then
        for i = 1, #input do
            sortedInput[i] = input[i]
        end
    else
        for key, value in pairs(input) do
            sortedInput[#sortedInput + 1] = value
        end
    end

    table.sort(sortedInput, function(a, b)
        if a.position == b.position then
            return a.id < b.id
        end

        return a.position < b.position
    end)

    return sortedInput
end

function SEED.PositionManager.UpdatePosition(input, id, position, isSortedInput)
    local sortedInput = isSortedInput and input or SEED.PositionManager.GetSorted(input)

    for i = 1, #sortedInput do
        local value = sortedInput[i]
        if value.id == id then
            table.insert(sortedInput, position + 1, table.remove(sortedInput, i))
        end
    end

    for i = 1, #sortedInput do
        sortedInput[i].position = i - 1
    end
end

function SEED.PositionManager.UpdatePositions(input, updates, isSortedInput)
    local sortedInput = isSortedInput and input or SEED.PositionManager.GetSorted(input)

    for i = 1, #sortedInput do
        local value = sortedInput[i]
        if updates[value.id] then
            table.insert(sortedInput, updates[value.id] + 1, table.remove(sortedInput, i))
        end
    end

    for i = 1, #sortedInput do
        sortedInput[i].position = i - 1
    end
end

function SEED.PositionManager.UpdateAllPositions(input, updates, isSortedInput)
    if table.type(input) ~= 'array' then
        if table.type(updates) == 'array' then
            for i = 1, #updates do
                local value = updates[i]
                if input[value[1]] then
                    input[value[1]].position = value[2]
                end
            end
        else
            for key, value in pairs(input) do
                if updates[value.id] then
                    value.position = updates[value.id]
                end
            end
        end

        return
    end

    if table.type(updates) == 'array' then
        local updatesById = {}

        for i = 1, #updates do
            updatesById[updates[i][1]] = updates[i][2]
        end

        for i = 1, #input do
            local value = input[i]
            if updatesById[value.id] then
                value.position = updatesById[value.id]
            end
        end
    else
        for i = 1, #input do
            local value = input[i]
            if updates[value.id] then
                value.position = updates[value.id]
            end
        end
    end

    if isSortedInput then
        table.sort(input, function(a, b)
            if a.position == b.position then
                return a.id < b.id
            end

            return a.position < b.position
        end)
    end
end

function SEED.SecondsToLocalizedString(seconds, minUnits, noZeros)
    minUnits = minUnits or 2

    local days = math.floor(seconds / (60 * 60 * 24))
    local hours = math.floor((seconds % (60 * 60 * 24)) / (60 * 60))
    local minutes = math.floor((seconds % (60 * 60)) / 60)
    seconds = math.ceil(seconds % 60)

    local unitsAdded = 0
    local sexyDateStr, sexyDateStrLen = '', 0

    if days > 0 then
        sexyDateStr = ('%s%u jour%s'):format(sexyDateStr, days, days > 1 and 's' or '')
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if hours > 0 or (not noZeros and sexyDateStrLen > 0) then
        sexyDateStr = ('%s%s%u heure%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', hours, hours > 1 and 's' or '')
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if (minutes > 0 or (not noZeros and sexyDateStrLen > 0)) and unitsAdded < minUnits then
        sexyDateStr = ('%s%s%u minute%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', minutes, minutes > 1 and 's' or '')
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if unitsAdded < minUnits then
        sexyDateStr = ('%s%s%u seconde%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', seconds, seconds > 1 and 's' or '')
        unitsAdded += 1
    end

    return sexyDateStr
end

local DAYS_IN_MONTHS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
function SEED.FormatSecondsToDate(seconds, utcOffset)
    utcOffset = utcOffset or 0

    local secondsPerMinute = 60
    local secondsPerHour = 60 * secondsPerMinute
    local secondsPerDay = 24 * secondsPerHour

    local adjustedSeconds = seconds + (utcOffset * secondsPerHour)

    local daySeconds = adjustedSeconds % secondsPerDay
    local hours = math.floor(daySeconds / secondsPerHour)
    local minutes = math.floor((daySeconds % secondsPerHour) / secondsPerMinute)

    local days = math.floor(adjustedSeconds / secondsPerDay)
    local year = 1970

    for i = 1970, 2050 do
        local daysInYear = 365
        if (i % 4 == 0 and i % 100 ~= 0) or (i % 400 == 0) then
            daysInYear = 366
        end

        if days < daysInYear then
            year = i
            break
        end

        days = days - daysInYear
    end

    if (year % 4 == 0 and year % 100 ~= 0) or (year % 400 == 0) then
        DAYS_IN_MONTHS[2] = 29
    end

    local month = 1
    while days >= DAYS_IN_MONTHS[month] do
        days = days - DAYS_IN_MONTHS[month]
        month = month + 1
    end

    local day = days + 1

    return string.format("%02d/%02d %02d:%02d", day, month, hours, minutes)
end

local TimeoutCallbacksIID = IID.NewFactory(1, 0xFFFFFFFF)

function SEED.SetTimeout(msec, cb)
    local id = TimeoutCallbacksIID:NextId()

    Citizen.SetTimeout(msec, function()
        if SEED.CancelledTimeouts[id] then
            SEED.CancelledTimeouts[id] = nil
            return
        end

        cb()
    end)

    return id
end

function SEED.ClearTimeout(id)
    SEED.CancelledTimeouts[id] = true
end

function SEED.GetCurrentMapInfo()
    return GlobalCFG.Maps[MAP]
end

function SEED.DefaultColor()
    return E.Colors["Default"]
end

DefaultColor = SEED.DefaultColor

function SEED.Color(colorName)
    return E.Colors[colorName]
end

Color = SEED.Color

function SEED.RAGE_DefaultColor()
    return rageE.Colors["Default"]
end

RAGE_DefaultColor = SEED.RAGE_DefaultColor

function SEED.RAGE_Color(colorName)
    return rageE.Colors[colorName]
end

RAGE_Color = SEED.RAGE_Color

function SEED.RAGE_NewLine()
    return rageE.Colors["NewLine"]
end

RAGE_NewLine = SEED.RAGE_NewLine

function SEED.RAGE_Bold()
    return rageE.Colors["Bold"]
end

RAGE_Bold = SEED.RAGE_Bold

---@return table
function SEED.GetTheme()
    return SEED.Theme
end

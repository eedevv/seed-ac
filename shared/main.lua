--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local resourcesMetadatas = RESOURCES_METADATAS

local function mountResourceMetadata(resourceName, metadataKey, noDefferred)
    local numMetadata = GetNumResourceMetadata(resourceName, metadataKey)
    if numMetadata == 0 then
        return
    end

    local resourceMetadatas = resourcesMetadatas[resourceName]
    if not resourceMetadatas then
        resourceMetadatas = {}
        resourcesMetadatas[resourceName] = resourceMetadatas
    end

    local metadataValues = resourceMetadatas[metadataKey]
    if not metadataValues then
        metadataValues = {}
        resourceMetadatas[metadataKey] = metadataValues
    end

    local function mounter()
        for i = 0, numMetadata - 1 do
            local metadataValue = GetResourceMetadata(resourceName, metadataKey, i)

            local rawMetadataExtra = GetResourceMetadata(resourceName, ('%s_extra'):format(metadataKey), i)
            local metadataExtra = nil

            if rawMetadataExtra then
                metadataExtra = json.decode(rawMetadataExtra)
            end

            for j = 1, #RESOURCES_METADATAS_LOADERS do
                local loader = RESOURCES_METADATAS_LOADERS[j]

                if
                    (not loader.resourceFilter or loader.resourceFilter == resourceName) and
                    (not loader.keyFilter or loader.keyFilter == metadataKey) and
                    (not loader.valueFilter or loader.valueFilter == metadataValue)
                then
                    loader.fn(resourceName, metadataKey, metadataValue, metadataExtra, true)
                end
            end

            metadataValues[#metadataValues + 1] = { value = metadataValue, extra = metadataExtra }
        end
    end

    if noDefferred then
        mounter()
    else
        SEED.ThreadNow(mounter)
    end
end

local function mountResourceMetadatas(resourceName)
    mountResourceMetadata(resourceName, 'data_file')
    mountResourceMetadata(resourceName, 'seed_data_file')
end

local function unmountResourceMetadatas(resourceName)
    local resourceMetadatas = resourcesMetadatas[resourceName]
    if not resourceMetadatas then
        return
    end

    for metadataKey, metadataValues in pairs(resourceMetadatas) do
        for i = 1, #metadataValues do
            local metadataValue = metadataValues[i]
            SEED.EmitSync('resourceMetadataUnmounting', resourceName, metadataKey, metadataValue.value, metadataValue.extra)
        end
    end

    table.wipe(resourceMetadatas)
    resourcesMetadatas[resourceName] = nil
end

AddEventHandler("onResourceStarting", function(resourceName)
    unmountResourceMetadatas(resourceName)

    for i = 1, #SEED.ResourcesStartOrder do
        if SEED.ResourcesStartOrder[i] == resourceName then
            table.remove(SEED.ResourcesStartOrder, i)
            break
        end
    end

    SEED.ResourcesStartOrder[#SEED.ResourcesStartOrder + 1] = resourceName

    SEED.RunResourceLangScript(resourceName)
    mountResourceMetadatas(resourceName)

    if IS_SERVER then
        -- One broadcast per started resource, however many data_file globs
        -- its manifest declared during the mount above (the mount runs the
        -- loaders in this same coroutine, so they are done by now even if
        -- their glob walks yielded).
        SEED.FlushResolvedFilesUpdates()
    end
end)

AddEventHandler("onResourceStop", function(resourceName)
    unmountResourceMetadatas(resourceName)

    if IS_SERVER then
        -- Stopped resources may change files on restart: force a re-scan.
        SEED.ResolvedFilePaths[resourceName] = nil
    end

    for i = 1, #SEED.ResourcesStartOrder do
        if SEED.ResourcesStartOrder[i] == resourceName then
            table.remove(SEED.ResourcesStartOrder, i)
            break
        end
    end
end)

mountResourceMetadata(CURRENT_RESOURCE, '_module', true)

for i = 1, #SEED.ResourcesStartOrder do
    local resourceName = SEED.ResourcesStartOrder[i]
    SEED.RunResourceLangScript(resourceName)
    mountResourceMetadatas(resourceName)
end

local moduleEntries = SEED.GetResourceMetadata(CURRENT_RESOURCE, '_module')

for i = 1, #moduleEntries do
    local moduleEntry = moduleEntries[i]
    local moduleExtra = moduleEntry.extra

    if moduleExtra and (IS_SERVER or moduleExtra.server_only == nil) then
        local configs = IS_SERVER and moduleExtra.server_configs or moduleExtra.client_configs
        local module = Modules(moduleEntry.value, moduleExtra.path, configs)

        if moduleExtra.description then
            module:Description(moduleExtra.description)
        end

        if moduleExtra.author then
            module:Author(moduleExtra.author)
        end

        if moduleExtra.version then
            module:Version(moduleExtra.version)
        end

        if configs and moduleExtra.manual_config_load == nil then
            module:LoadConfigs()
        end
    end
end

GlobalCFG.PedsByHash = {}

for i = 1, #GlobalCFG.Peds, 1 do
    GlobalCFG.PedsByHash[GlobalCFG.Peds[i].hash] = GlobalCFG.Peds[i]
end

-- TODO: Workaround for old ids, some scripts needs this
if CHECK_SERVER_ID("unity") then
    SEED.SocietiesIdsToScriptId = {
        ['6980d696cd079c644ec22c7b'] = 'bcso_pb',
        ['65eba0570beede45e9d4801d'] = 'bcso_ss',
        ['65ec7015aafa0bee66d60e53'] = 'fib1',
        ['6980eaa9cd079c644ec269a2'] = 'lspd_mr',
        ['6980ebe5cd079c644ec26bdd'] = 'lspd_vp',
        ['68cc4dd1fb5ce4fbcf38ae1a'] = 'sabp',
        ['6644ff3dcdc08824339665f4'] = 'bolingbroke',
        ['65eba4dd0beede45e9d4803f'] = 'gouvernement',
        ['65ec70b7aafa0bee66d60e5c'] = 'gouvernement_bc',
        ['68ba4c8cccd0124118a6e1b5'] = 'gouv_ls_security',
        ['68babcaaccd0124118a6fc80'] = 'gouv_bc_security',
        ['670a9749761eef51cad434de'] = 'blackmarket_officiel'
    }
elseif CHECK_SERVER_ID("unity_legacy") then
    SEED.SocietiesIdsToScriptId = {
        ['679feac678c0d5ec874791ce'] = 'sasp_ls',
        ['679fee8278c0d5ec874791e2'] = 'sasp_bc',
        ['679fed6d78c0d5ec874791d8'] = 'sasp_hq',
        ['681ce79563c93367b690f3da'] = 'sasp_rw',
        ['65eba4dd0beede45e9d4803f'] = 'gouvernement',
        ['65ec70b7aafa0bee66d60e5c'] = 'gouvernement_bc',
        ['670a9749761eef51cad434de'] = 'blackmarket_officiel',
        ['68ced8eb35c8bc423c57a736'] = 'ace_ace'
    }
elseif CHECK_SERVER_ID("hurricane") then
    SEED.SocietiesIdsToScriptId = {
        ['67e0a62745c995ad5bdadab2'] = 'lspd',
        ['67e090de45c995ad5bdada34'] = 'lssd',
        ['67e04f5f45c995ad5bdad9a1'] = 'gouvernement',
        ['65ec70b7aafa0bee66d60e5c'] = 'gouvernement_bc',
        ['670a9749761eef51cad434de'] = 'blackmarket_officiel'
    }
elseif CHECK_SERVER_ID("hurricane") then
    SEED.SocietiesIdsToScriptId = {
        ['67e0a62745c995ad5bdadab2'] = 'lspd',
        ['67e090de45c995ad5bdada34'] = 'lssd',
        ['67e04f5f45c995ad5bdad9a1'] = 'gouvernement',
        ['65ec70b7aafa0bee66d60e5c'] = 'gouvernement_bc',
        ['670a9749761eef51cad434de'] = 'blackmarket_officiel'
    }
else
    SEED.SocietiesIdsToScriptId = {}
end

SEED.SocietiesScriptIdsToId = {}
for societyId, societyScriptId in pairs(SEED.SocietiesIdsToScriptId) do
    SEED.SocietiesScriptIdsToId[societyScriptId] = societyId
end

local function loadServerTheme()
    local serverThemeCustomStr = GetConvar('sv_themeCustom', '')

    if serverThemeCustomStr ~= '' then
        local theme = json.decode(serverThemeCustomStr)
        if type(theme) ~= 'table' or not next(theme) then
            IO.Error(('Failed to load custom server theme file: %s'):format(serverThemeCustomStr))
            return
        end

        if not theme.id then
            theme.id = 'custom'
        end

        SEED.Theme = theme
        IO.Debug('Loaded custom server theme file')
    else
        local serverThemeId = GetConvar('sv_theme', 'unity')
        local serverThemeFileStr = LoadResourceFile(CURRENT_RESOURCE, ('shared/data/themes/%s.json'):format(serverThemeId))

        if not serverThemeFileStr then
            IO.Error(('Failed to load server theme file: %s'):format(serverThemeId))
            return
        end

        local theme = json.decode(serverThemeFileStr)
        theme.id = serverThemeId
        SEED.Theme = theme
        IO.Debug(('Loaded server theme file: %s'):format(serverThemeId))
    end

    if SEED.Theme['primary'] then
        SEED.Theme['primary-r'], SEED.Theme['primary-g'], SEED.Theme['primary-b'] = Utils.HexToRGB(SEED.Theme['primary'])
    end

    if SEED.Theme['primary-dark'] then
        SEED.Theme['primary-dark-r'], SEED.Theme['primary-dark-g'], SEED.Theme['primary-dark-b'] = Utils.HexToRGB(SEED.Theme['primary-dark'])
    end

    if not SEED.Theme['hud'] then
        SEED.Theme['hud'] = 'classic'
    end
end

-- Server theme
loadServerTheme()

exports("getTheme", function()
    return SEED.Theme
end)

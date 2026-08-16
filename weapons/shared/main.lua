---@class SHWeapons : Module
local m = iAm('weapons')

m.LoadWeaponFile()

if IS_GTA5 then
    -- Streamed addon weapon metas: resources declaring
    -- `data_file 'WEAPONINFO_FILE' <path|glob>` (or WEAPONINFO_FILE_PATCH /
    -- WEAPONCOMPONENTSINFO_FILE) get their meta XML parsed through the
    -- shared format spec (shared/gameinfo/gta5/weapons.lua) and registered
    -- exactly like the baked game data, following the engine's load order:
    -- baked game data first, then resources in start order. WEAPONINFO_FILE
    -- entries never override an already-registered weapon;
    -- WEAPONINFO_FILE_PATCH entries replace it (last patch wins).

    local spec = nil
    local specWarned = false

    SEED.RegisterDataFileLoader({ 'WEAPONINFO_FILE', 'WEAPONINFO_FILE_PATCH', 'WEAPONCOMPONENTSINFO_FILE' }, function(resourceName, fileType, filePath)
        spec = spec or GameInfo.LoadSpec('weapons')
        if not spec then
            if not specWarned then
                specWarned = true
                IO.Warn('weapons: gameinfo weapons spec unavailable — addon weapon metas ignored')
            end
            return
        end

        local xml = LoadResourceFile(resourceName, filePath)
        if not xml or #xml == 0 then
            IO.Warn(('weapons: could not read %s from resource %s'):format(filePath, resourceName))
            return
        end

        local rootTag = GameInfo.PeekRootTag(xml)
        if not GameInfo.SpecConsumesRoot(spec, rootTag) then
            IO.Debug(('weapons: skipping %s from resource %s (root %s not consumed by the weapons spec)'):format(filePath, resourceName, rootTag))
            return
        end

        local root, parseError = GameInfo.ParseMeta(xml)
        if not root then
            IO.Warn(('weapons: failed to parse %s from resource %s: %s'):format(filePath, resourceName, tostring(parseError)))
            return
        end

        local isPatch = fileType == 'WEAPONINFO_FILE_PATCH'

        GameInfo.RunSpec(spec, root, {
            fileType = fileType,
            pack = resourceName,
            path = filePath
        }, function(sectionName, _, record)
            if sectionName == 'weapons' then
                m.RegisterWeaponRecord(record, resourceName, isPatch)
            elseif sectionName == 'ammo' then
                m.RegisterAmmoRecord(record)
            elseif sectionName == 'components' then
                m.RegisterWeaponComponentRecord(record)
            end
        end)
    end)
end

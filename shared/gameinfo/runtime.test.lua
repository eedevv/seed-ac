--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ GameInfo runtime — boot tests (DEV only) ]]--
-- Feeds embedded meta XML snippets through GameInfo.ParseMeta + the real
-- weapons format spec and asserts the extracted records, so contract drift
-- between the Go (bake) and Lua (runtime) parsers is caught on dev boot.
-- Failure logs via IO but never aborts startup.

if not DEV then
    return
end

local spec = GameInfo.LoadSpec('weapons')
if not spec then
    -- No weapons spec for this game (e.g. rdr3): nothing to test.
    return
end

local results = { passed = 0, failed = 0, failures = {} }

local function it(name, fn)
    local ok, err = pcall(fn)
    if ok then
        results.passed = results.passed + 1
    else
        results.failed = results.failed + 1
        results.failures[#results.failures + 1] = ('  - %s\n      %s'):format(name, tostring(err))
    end
end

local function expect(cond, msg)
    if not cond then
        error(msg or 'assertion failed', 2)
    end
end

local WEAPONS_META = [[<?xml version="1.0" encoding="UTF-8"?>
<!-- comment before the root element -->
<CWeaponInfoBlob>
  <Infos>
    <Item>
      <Infos>
        <Item type="CAmmoInfo">
          <Name>AMMO_PISTOL</Name>
          <AmmoMax value="120"/>
        </Item>
        <Item type="CWeaponInfo">
          <Name>WEAPON_PISTOL</Name>
          <Model>w_pi_pistol</Model>
          <Group>GROUP_PISTOL</Group>
          <AmmoInfo ref="AMMO_PISTOL"/>
          <ClipSize value="12"/>
          <HumanNameHash>WT_PIST</HumanNameHash>
          <WeaponFlags>CarriedInHand Silenced CanLockonOnFoot CanFreeAim</WeaponFlags>
          <Damage value="26.0"/>
          <TimeBetweenShots value="0.15"/>
          <AccuracySpread value="2.0"/>
          <AttachPoints>
            <Item>
              <AttachBone>WAPClip</AttachBone>
              <Components>
                <Item>
                  <Name>COMPONENT_PISTOL_CLIP_01</Name>
                  <Default value="true"/>
                </Item>
                <Item>
                  <Name>COMPONENT_PISTOL_CLIP_02</Name>
                  <Default value="false"/>
                </Item>
              </Components>
            </Item>
          </AttachPoints>
        </Item>
      </Infos>
    </Item>
  </Infos>
</CWeaponInfoBlob>]]

local COMPONENTS_META = [[<?xml version="1.0" encoding="UTF-8"?>
<CWeaponComponentInfoBlob>
  <Infos>
    <Item type="CWeaponComponentClipInfo">
      <Name>COMPONENT_PISTOL_CLIP_01</Name>
      <Model>w_pi_pistol_mag1</Model>
      <LocName>WCT_CLIP1</LocName>
      <LocDesc>WCD_P_CLIP1</LocDesc>
      <ClipSize value="12"/>
    </Item>
    <Item type="CWeaponComponentInfo">
      <Name>COMPONENT_AT_AR_AFGRIP</Name>
      <Model>w_at_afgrip</Model>
      <LocName>WCT_INVALID</LocName>
      <LocDesc>WCD_INVALID</LocDesc>
    </Item>
    <Item type="CWeaponComponentReloadData">
      <Name>RELOAD_DATA_PISTOL</Name>
    </Item>
  </Infos>
</CWeaponComponentInfoBlob>]]

local function extractAll(xml)
    local rootTag = GameInfo.PeekRootTag(xml)
    expect(GameInfo.SpecConsumesRoot(spec, rootTag), ('spec should consume root %s'):format(tostring(rootTag)))

    local root, parseError = GameInfo.ParseMeta(xml)
    expect(root ~= nil, ('parse failed: %s'):format(tostring(parseError)))
    expect(root.tag == rootTag, 'peeked root tag must match parsed root tag')

    local records = {}
    GameInfo.RunSpec(spec, root, { fileType = 'TEST', pack = 'test', path = 'test.meta' }, function(sectionName, key, record)
        records[sectionName] = records[sectionName] or {}
        records[sectionName][key] = record
    end)

    return records
end

it('peek: skips declaration and comments, rejects unknown roots', function()
    expect(GameInfo.PeekRootTag(WEAPONS_META) == 'CWeaponInfoBlob', 'wrong peeked root')
    expect(GameInfo.PeekRootTag('<?xml version="1.0"?><SomethingElse/>') == 'SomethingElse', 'peek failed on self-closing root')
    expect(not GameInfo.SpecConsumesRoot(spec, 'CHandlingDataMgr'), 'weapons spec must not consume handling roots')
end)

it('weapons: record fields match the bake contract', function()
    local records = extractAll(WEAPONS_META)
    local weapon = records.weapons and records.weapons.WEAPON_PISTOL

    expect(weapon ~= nil, 'WEAPON_PISTOL not extracted')
    -- Records carry names only; the runtime computes hashes on registration.
    expect(ujoaat(weapon.nameHash:lower()) == 0x1B06D571, ('ujoaat(%s) mismatch'):format(weapon.nameHash))
    expect(weapon.model == 'w_pi_pistol', 'model mismatch')
    expect(weapon.group == 'group_pistol', 'group must be lowercased')
    expect(weapon.ammo == 'AMMO_PISTOL', 'ammo ref mismatch')
    expect(weapon.clipSize == 12, 'clipSize mismatch')
    expect(weapon.gxtDescription == 'WTD_PIST', 'gxt description mismatch')
    expect(weapon.damage == 26.0, 'damage mismatch')
    expect(weapon.fireRate == 150, ('fireRate must be ms, got %s'):format(tostring(weapon.fireRate)))
    expect(weapon.accuracySpread == 2.0, 'accuracySpread mismatch')
    expect(weapon.carriedInHand == true, 'carriedInHand flag must be extracted from WeaponFlags')
    -- Absent flags are omitted from records (lean blob); the Weapon class
    -- turns them into booleans at registration.
    expect(weapon.meleeBlade == nil, 'absent meleeBlade flag must be nil on the record')
    expect(weapon.butcherBlade == nil, 'absent butcherBlade flag must be nil on the record')
end)

it('weapons: attach-point components extracted with defaults and bones', function()
    local records = extractAll(WEAPONS_META)
    local components = records.weapons.WEAPON_PISTOL.components

    expect(components ~= nil and #components == 2, 'expected 2 attach components')
    expect(components[1].nameHash == 'COMPONENT_PISTOL_CLIP_01', 'component order mismatch')
    expect(components[1].isDefault == true, 'clip 1 must be default')
    expect(components[2].isDefault == false, 'clip 2 must not be default')
    expect(components[1].attachBone == 'WAPClip', 'attach bone mismatch')
end)

it('ammo: extracted alongside weapons', function()
    local records = extractAll(WEAPONS_META)
    expect(records.ammo and records.ammo.AMMO_PISTOL and records.ammo.AMMO_PISTOL.max == 120, 'ammo record missing/wrong')
end)

it('components: gxt fallback labels resolved at extract time', function()
    local records = extractAll(COMPONENTS_META)
    local components = records.components

    expect(components.COMPONENT_PISTOL_CLIP_01.gxtName == 'WCT_CLIP1', 'meta-provided label must win')
    expect(components.COMPONENT_PISTOL_CLIP_01.clipSize == 12, 'clip size mismatch')
    expect(components.COMPONENT_AT_AR_AFGRIP.gxtName == 'WCT_GRIP', 'WCT_INVALID must fall back to hardcoded label')
    expect(components.COMPONENT_AT_AR_AFGRIP.gxtDescription == 'WCD_GRIP', 'WCD_INVALID must fall back to hardcoded label')
    expect(components.RELOAD_DATA_PISTOL.model == nil, 'reload data must not carry model/gxt fields')
end)

-- Vehicles spec: parity with the Go bake pipeline (same fixture numbers as
-- breakout's spec_test.go).
local VEHICLES_META = [[<CVehicleModelInfo__InitDataList>
  <InitDatas>
    <Item>
      <modelName>firetruk</modelName>
      <handlingId>FIRETRUK</handlingId>
      <type>VEHICLE_TYPE_CAR</type>
    </Item>
    <Item>
      <modelName>buzzard</modelName>
      <handlingId>BUZZARD</handlingId>
      <type>VEHICLE_TYPE_HELI</type>
    </Item>
  </InitDatas>
</CVehicleModelInfo__InitDataList>]]

local HANDLING_META = [[<CHandlingDataMgr>
  <HandlingData>
    <Item type="CHandlingData">
      <handlingName>FIRETRUK</handlingName>
      <fInitialDragCoeff value="9.0" />
      <fInitialDriveMaxFlatVel value="130.0" />
      <SubHandlingData>
        <Item type="CVehicleWeaponHandlingData">
          <uWeaponHash>
            <Item>VEHICLE_WEAPON_WATER_CANNON</Item>
            <Item />
          </uWeaponHash>
        </Item>
      </SubHandlingData>
    </Item>
    <Item type="CHandlingData">
      <handlingName>BUZZARD</handlingName>
      <fInitialDragCoeff value="10.0" />
      <fInitialDriveMaxFlatVel value="160.0" />
      <SubHandlingData>
        <Item type="CFlyingHandlingData">
          <fThrust value="0.55" />
          <fThrustFallOff value="0.035" />
          <fMoveRes value="0.035" />
        </Item>
      </SubHandlingData>
    </Item>
  </HandlingData>
</CHandlingDataMgr>]]

-- Real-world addon metas: UTF-8 BOM before the declaration, a missing
-- </SubHandlingData> (outer </Item> closes over it), a stray extra </Item>,
-- and a missing root close at EOF. The engine loads these; so must we.
local MALFORMED_HANDLING_META = '\239\187\191\r\n' .. [[<?xml version="1.0" encoding="UTF-8"?>
<CHandlingDataMgr>
  <HandlingData>
    <Item type="CHandlingData">
      <handlingName>BADMETA</handlingName>
      <fInitialDragCoeff value="8.0" />
      <fInitialDriveMaxFlatVel value="140.0" />
      <SubHandlingData>
        <Item type="CVehicleWeaponHandlingData">
          <uWeaponHash>
            <Item>VEHICLE_WEAPON_TURRET</Item>
          </uWeaponHash>
        </Item>
    </Item>
    </Item>
  </HandlingData>
]]

it('parse: recovers from BOM, stray and missing closing tags', function()
    local vehiclesSpec = GameInfo.LoadSpec('vehicles')
    expect(vehiclesSpec ~= nil, 'vehicles spec must load')

    local root, parseError = GameInfo.ParseMeta(MALFORMED_HANDLING_META)
    expect(root ~= nil, ('parse failed: %s'):format(tostring(parseError)))
    expect(root.tag == 'CHandlingDataMgr', 'root tag mismatch after recovery')

    local handling = {}
    GameInfo.RunSpec(vehiclesSpec, root, { fileType = 'TEST', pack = 'test', path = 'test.meta' }, function(sectionName, key, record)
        if sectionName == 'handlingData' then
            handling[key] = record
        end
    end)

    local entry = handling.badmeta
    expect(entry ~= nil, 'BADMETA handling entry not extracted')
    expect(entry.driveMaxFlatVelKmh == 140.0, 'driveMaxFlatVel mismatch')
    expect(entry.weapons and entry.weapons[1] == 'VEHICLE_WEAPON_TURRET', 'weapons mismatch')
end)

it('vehicles: sections extract and estimateMaxSpeed matches the bake', function()
    local vehiclesSpec = GameInfo.LoadSpec('vehicles')
    expect(vehiclesSpec ~= nil, 'vehicles spec must load')
    expect(type(vehiclesSpec.estimateMaxSpeed) == 'function', 'spec must export estimateMaxSpeed')

    local vehicles, handling = {}, {}

    for _, xml in ipairs({ VEHICLES_META, HANDLING_META }) do
        local root, parseError = GameInfo.ParseMeta(xml)
        expect(root ~= nil, ('parse failed: %s'):format(tostring(parseError)))

        GameInfo.RunSpec(vehiclesSpec, root, { fileType = 'TEST', pack = 'test', path = 'test.meta' }, function(sectionName, key, record)
            if sectionName == 'vehicles' then
                vehicles[key] = record
            elseif sectionName == 'handlingData' then
                handling[key] = record
            end
        end)
    end

    local firetruk = vehicles.firetruk
    expect(firetruk and firetruk.type == 'automobile', 'firetruk net type mismatch')
    expect(handling.firetruk and handling.firetruk.weapons and handling.firetruk.weapons[1] == 'VEHICLE_WEAPON_WATER_CANNON', 'firetruk handling weapons mismatch')
    expect(handling.buzzard.weapons == nil, 'empty handling weapons must be nil')

    -- Ground: 130/3.6*1.2 = 43.3333 (same expectation as the Go test).
    local groundSpeed = vehiclesSpec.estimateMaxSpeed(firetruk, handling.firetruk, 0)
    expect(groundSpeed > 43.33 and groundSpeed < 43.34, ('firetruk speed = %s'):format(tostring(groundSpeed)))

    -- Heli with max engine mod: ~57.95 * 1.15 * 1.3 ~= 86.63.
    local heliSpeed = vehiclesSpec.estimateMaxSpeed(vehicles.buzzard, handling.buzzard, 100)
    expect(heliSpeed > 86.5 and heliSpeed < 86.8, ('buzzard speed = %s'):format(tostring(heliSpeed)))
end)

if results.failed == 0 then
    IO.Info(('GameInfo.test: %d/%d passed'):format(results.passed, results.passed))
else
    IO.Error(('GameInfo.test: %d passed, %d failed'):format(results.passed, results.failed))
    for i = 1, #results.failures do
        IO.Error(results.failures[i])
    end
end

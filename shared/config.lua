--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Maps = {
    ['rdr3'] = {
        SpawnCoords = vector3(-716.288, -1243.008, 43.750),
        LoginCamInfos = {
            { coords = vec3(2569.996, -1486.151, 60.0), rotation = vec3(0.0, 0.0, 0.0) },
            { coords = vec3(-1986.21, 1735.8, 281.35), rotation = vec3(-14.84, 0.0, -70.12) }
        }
    },
    ['ninja'] = {
        SpawnCoords = vector3(2427.138, 759.099, 515.368),
        SpawnPoints = { -- NOTE: Do not change the order
            { coords = vec3(2427.138, 759.099, 515.368) },
            { coords = vec3(-881.898, 1400.229, 520.666) },
        },
        LoginCamInfos = {
            { coords = vec3(2298.724, 663.342, 543.489), rotation = vec3(0.0, 0.0, 292.788) }
        }
    },
    ['london'] = {
        SpawnCoords = vector3(853.234, 773.936, 5.439),
        LoginCamInfos = {
            { coords = vec3(-607.158, 484.356, 54.397), rotation = vec3(-1.69, 0.0, -107.08) }
        }
    }
}

Maps['gta5'] = {
    LoginCamInfos = {
        { coords = vec3(2569.996, -1486.151, 60.0), rotation = vec3(0.0, 0.0, 0.0) },
        { coords = vec3(-1986.21, 1735.8, 281.35), rotation = vec3(-14.84, 0.0, -70.12) },
        { coords = vec3(-766.618, 4454.368, 104.997), rotation = vec3(-10.94, 0.0, -97.29) },
        { coords = vec3(-1474.536, -1015.875, 40.524), rotation = vec3(-9.0, 0.0, 92.0) },
        { coords = vec3(-1640.284, 5375.045, 124.407), rotation = vec3(-3.47, 0.0, -25.0) },
        { coords = vec3(84.202, 6440.221, 85.871), rotation = vec3(-8.65, 0.0, -65.41) },
        { coords = vec3(2041.217, 3962.764, 67.205), rotation = vec3(-3.87, 0.0, 133.61) },
        { coords = vec3(-87.004, -1617.803, 231.458), rotation = vec3(-7.24, 0.0, 3.11) }
    }
}

if CHECK_SERVER(eServerType.HURRICANE) then
    Maps['gta5'].SpawnPoints = {
        { name = 'Sud (Aéroport)', coords = vector3(-1041.298, -2744.308, 20.359) },
        { name = 'Nord (Paleto)', coords = vector3(-144.365, 6438.163, 30.431) }
    }
else
    Maps['gta5'].SpawnCoords = vector3(-814.064, -142.537, 18.950)
end

PermanentAccountShopTokensReward = 400
if GAMENAME == 'rdr3' then
    SwitchInOnSpawn = not DEV
else
    SwitchInOnSpawn = false
end

Statuses = GAMENAME == 'rdr3' and {
    ['hunger'] = { default = 100, maximum = 100 },
    ['thirst'] = { default = 100, maximum = 100 }
} or {
    ['hunger'] = { default = 100, maximum = 100 },
    ['thirst'] = { default = 100, maximum = 100 },
    ['alcohol'] = { default = 0, maximum = 100, resetValue = 0 }
}

if PROJECT == "rp:ninja" then
    Statuses['life'] = { default = 100, maximum = 100 }
    Statuses['chakra'] = { default = 100, maximum = 100 }
    Statuses['stamina'] = { default = 100, maximum = 100 }

    DefaultItemRarity = 'D'
    ItemRarities = {
        ['D'] = { id = 0, name = 'D', icon = 'd', color = '#A0A0A0' },
        ['C'] = { id = 1, name = 'C', icon = 'c', color = '#2ECC71' },
        ['B'] = { id = 2, name = 'B', icon = 'b', color = '#3498DB' },
        ['A'] = { id = 3, name = 'A', icon = 'a', color = '#9B59B6' },
        ['S'] = { id = 4, name = 'S', icon = 's', color = '#F1C40F' },
        ['S+'] = { id = 5, name = 'S+', icon = 's+', color = '#E67E22' }
    }
end

StatusesBoostDuration = 60 * 60 * 2 * 1000 -- 2 hours

MaxCashPaymentLimit = 150

if MAP == 'gta5' then
    Currencies = {
        ["cash"] = {
            label = 'Argent',
            symbol = '$',
            start = CHECK_SERVER(eServerType.HURRICANE) and 2000 or 25000,
            minimum = 0,
            maximum = 1000000000,
            item = { category = "liquidity", icon = "cash_dollar", weight = 0.00001, objectModel = `prop_cash_pile_02` }
        },
        ["black_cash"] = {
            label = 'Argent sale',
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = { category = "liquidity", icon = "black_cash_dollar", weight = 0.00001, objectModel = `prop_cash_pile_02` }
        },
        ["peso"] = {
            label = 'Peso mexicain',
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000, -- CAYO PERICO DLC // Probably need to adjust maximum in future?
            item = {
                category = "liquidity",
                icon = "peso",
                weight = 0.0000005,
                objectModel = `prop_cash_pile_02`
            }
        },
        ["casino_chips"] = {
            label = 'Jetons casino',
            symbol = '',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = { category = "liquidity", icon = "casino_chips", weight = 0.00001, objectModel = `prop_cash_pile_02` }
        },
    }
elseif MAP == 'rdr3' then
    Currencies = {
        ["cash"] = {
            label = 'Argent',
            symbol = '$',
            start = 25000,
            minimum = 0,
            maximum = 1000000000,
            localeDivisor = 100,
            item = { category = "liquidity", icon = "cash_dollar", weight = 0.00001 }
        },
        ["black_cash"] = {
            label = 'Argent sale',
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            localeDivisor = 100,
            item = { category = "liquidity", icon = "black_cash_dollar", weight = 0.00001 }
        }
    }
elseif MAP == 'london' then
    Currencies = {
        ["cash"] = {
            label = 'Argent',
            symbol = '£',
            start = CHECK_SERVER_ID("unity_london_wl") and 5000 or 2500,
            minimum = 0,
            maximum = 1000000000,
            item = { category = "liquidity", icon = "cash_pound", weight = 0.00001, objectModel = `prop_cash_pile_02` }
        },
        ["black_cash"] = {
            label = 'Argent sale',
            symbol = '£',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = { category = "liquidity", icon = "black_cash_pound", weight = 0.00001, objectModel = `prop_cash_pile_02` }
        }
    }
elseif MAP == 'ninja' then
    Currencies = {
        ["cash"] = {
            label = 'Ryo',
            symbol = 'Ryo',
            start = 1800,
            minimum = 0,
            maximum = 100000000,
            item = { category = "liquidity", icon = "ryo", weight = 0.00001 }
        }
    }
else
    Currencies = {}
end

ItemsCategoriesNames = {
    ['liquidity'] = 'liquidities',
    ['consumable'] = 'consumables',
    ['weapon'] = 'weapons',
    ['weapon_clip'] = 'weapons_clips',
    ['weapon_component'] = 'weapons_components',
    ['clothes'] = 'clothes',
    ['documents'] = 'documents',
    ['keys'] = 'keys',
    ['case'] = 'cases',
    ['other'] = 'others'
}

if MATCH_PROJECT('rp:ninja') then
    ItemsCategoriesNames['jutsu_scroll'] = 'jutsu_scrolls'
end

local WEP_WEIGHT_MULT = 2.0

if GAMENAME == 'gta5' then
    DefaultPed = `mp_m_freemode_01`
    Peds = {
        { hash = `mp_m_freemode_01`, name = 'male', public = true, freemode = true, male = true },
        { hash = `mp_f_freemode_01`, name = 'female', public = true, freemode = true, female = true },
        --{ hash = `g_m_m_armboss_01`, name = "Mafia Boss", public = true },
        --{ hash = `a_m_m_beach_01`, name = "Homme Plage", public = false },
        --{ hash = `a_m_m_bevhills_01`, name = "Beverly Hills", public = true }
    }

    WeaponsGroups = {
        ['group_unknown'] = { weight = 0.1, noAmmo = true },
        ['group_unarmed'] = { weight = 0.1, noAmmo = true },
        ['group_melee'] = { weight = 0.2, noAmmo = true },
        ['group_shotgun'] = { weight = 2.2 * WEP_WEIGHT_MULT },
        ['group_pistol'] = { weight = 0.6 * WEP_WEIGHT_MULT },
        ['group_smg'] = { weight = 2.0 * WEP_WEIGHT_MULT },
        ['group_rifle'] = { weight = 2.8 * WEP_WEIGHT_MULT },
        ['group_mg'] = { weight = 3.6 * WEP_WEIGHT_MULT },
        ['group_sniper'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_heavy'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_thrown'] = { weight = 0.1, noAmmo = true },
        ['group_stungun'] = { weight = 0.1, noAmmo = true },
        ['group_petrolcan'] = { weight = 0.4, noAmmo = true },
        ['group_fireextinguisher'] = { weight = 0.6, noAmmo = false },
        ['group_metaldetector'] = { weight = 0.2, noAmmo = true },
        ['group_digiscanner'] = { weight = 0.2, noAmmo = true },
        ['group_hackingdevice'] = { weight = 0.2, noAmmo = true },
        ['group_tranqilizer'] = { weight = 0.2, noAmmo = true }
    }

    WeaponsClips = {
        ['pistol_clip'] = { ammo = 'AMMO_PISTOL', group = 'group_pistol', label = 'Chargeur de pistolet', icon = 'pistol_clip' },
        ['smg_clip'] = { ammo = 'AMMO_SMG', group = 'group_smg', label = 'Chargeur de smg', icon = 'smg_clip' },
        ['rifle_clip'] = { ammo = 'AMMO_RIFLE', group = 'group_rifle', label = 'Chargeur de fusil', icon = 'weapon_clip' },
        ['mg_clip'] = { ammo = 'AMMO_MG', group = 'group_mg', label = 'Chargeur de machine gun', icon = 'mg_clip' },
        ['shotgun_clip'] = { ammo = 'AMMO_SHOTGUN', group = 'group_shotgun', label = 'Chargeur de fusil à pompe', icon = 'shotgun_clip' },
        ['sniper_clip'] = { ammo = 'AMMO_SNIPER', group = 'group_sniper', label = 'Chargeur de sniper', icon = 'sniper_bullet' },
        ['flaregun_clip'] = { ammo = 'AMMO_FLAREGUN', group = 'group_pistol', label = 'Chargeur de fusil de détresse', icon = 'flaregun_clip' },
        ['rpg_clip'] = { ammo = 'AMMO_RPG', group = 'group_heavy', label = 'Missile de lance-roquettes' },
        ['minigun_clip'] = { ammo = 'AMMO_MINIGUN', group = 'group_heavy', label = 'Chargeur de minigun' },
        ['smoke_grenade_clip'] = { ammo = 'AMMO_GRENADELAUNCHER_SMOKE', group = 'group_thrown', label = 'Chargeur de lanceur gaz lacrymogène' }
    }

    Skills = {}
elseif GAMENAME == 'rdr3' then
    DefaultPed = `mp_male`
    Peds = {
        { hash = `mp_male`, name = "Homme", public = true, freemode = true, male = true },
        { hash = `mp_female`, name = "Femme", public = true, freemode = true, female = true }
    }

    WeaponsGroups = {
        ['group_melee'] = { weight = 0.2, noAmmo = true },
        ['group_bow'] = { weight = 0.2 * WEP_WEIGHT_MULT },
        ['group_shotgun'] = { weight = 2.2 * WEP_WEIGHT_MULT },
        ['group_pistol'] = { weight = 0.6 * WEP_WEIGHT_MULT },
        ['group_revolver'] = { weight = 0.8 * WEP_WEIGHT_MULT },
        ['group_repeater'] = { weight = 2.0 * WEP_WEIGHT_MULT },
        ['group_rifle'] = { weight = 2.8 * WEP_WEIGHT_MULT },
        ['group_sniper'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_thrown'] = { weight = 0.1, noAmmo = true },
        ['group_fishingrod'] = { weight = 0.1, noAmmo = true },
        ['group_lasso'] = { weight = 0.1, noAmmo = true },
        ['group_held'] = { weight = 0.4, noAmmo = true },
        ['group_petrolcan'] = { weight = 0.4, noAmmo = true }
    }

    WeaponsClips = {
        ['pistol_clip'] = { ammo = 'AMMO_PISTOL', group = 'group_pistol', label = 'Chargeur de pistolet' },
        ['revolver_clip'] = { ammo = 'AMMO_REVOLVER', group = 'group_revolver', label = 'Chargeur de revolver' },
        ['rifle_clip'] = { ammo = 'AMMO_RIFLE', group = 'group_rifle', label = 'Chargeur de fusil' },
        ['repeater_clip'] = { ammo = 'AMMO_REPEATER', group = 'group_repeater', label = 'Chargeur d\'arme à répétition' },
        ['shotgun_clip'] = { ammo = 'AMMO_SHOTGUN', group = 'group_shotgun', label = 'Chargeur de fusil à pompe', icon = 'shotgun_bullet' },
        ['shotgun_slug_explosive_clip'] = { ammo = 'AMMO_SHOTGUN_SLUG_EXPLOSIVE', weapons = { 'weapon_shotgun_sawedoff' }, label = 'Chargeur explosif de fusil à pompe', icon = 'shotgun_bullet' },
        ['arrow_pack'] = { ammo = 'AMMO_ARROW', group = 'group_bow', label = 'Carquois de flèches', icon = 'arrow_pack' },
        ['22_clip'] = { ammo = 'AMMO_22', label = 'Chargeur de fusil .22' },
        ['rifle_elephant_clip'] = { ammo = 'AMMO_RIFLE_ELEPHANT', label = 'Chargeur de fusil éléphant' },
        ['rifle_springfield_clip'] = { ammo = 'AMMO_RIFLE', weapons = { 'weapon_rifle_springfield' }, label = 'Chargeur de fusil springfield' }, -- Can't be removed because of compatibility
    }

    CustomClipSizes = {
        ['weapon_bow'] = 10,
        ['weapon_rifle_springfield'] = 10
    }

    Skills = {
        ['medicine'] = { label = 'Médecine', maximum = 100, description = 'Être expert(e) en médecine vous donne la possibilité de réanimer.' },
        ['logging'] = { label = 'Bûcheronnage', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à obtenir du bois.' },
        ['craft'] = { label = 'Artisanat', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à fabriquer.' },
        ['farmer'] = { label = 'Ferme', maximum = 100, description = 'Plus vous maîtrisez cette compétence et plus vous devenez un(e) fermier/ère performant(e).' },
        ['horse_trainer'] = { label = 'Dressage de chevaux', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à apprivoiser des chevaux.' },
    }
end

SkillsStages = {
    [0] = 'Novice',
    [25] = 'Amateur',
    [50] = 'Intermédiaire',
    [75] = 'Professionnel',
    [100] = 'Expert'
}

Documents = {
    {
        label = 'VISA travail',
        name = 'visa_work',
        icon = 'passport',
        price = 15000,
        duration = 7 * (24 * 60 * 60)
    },
    {
        label = 'VISA touriste/affaires',
        name = 'visa_tourist',
        icon = 'passport',
        price = 15000,
        duration = 1 * (24 * 60 * 60)
    },
    {
        label = 'Carte résident permanent',
        name = 'green_card',
        icon = 'id_card',
        price = 15000
    },
    {
        label = 'Carte d\'identité',
        name = 'id_card',
        icon = 'id_card',
        price = 15000
    },
    {
        label = 'Permis de conduire',
        name = 'driver_license',
        icon = 'id_card',
        disableRemoval = true,
        disableCreation = true
    },
    {
        label = 'Permis port d\'arme',
        name = 'weapon_license',
        icon = 'id_card',
        disableRemoval = true,
        disableCreation = true
    }
}

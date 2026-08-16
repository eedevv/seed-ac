--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@type GovTerritoryGta5 | GovTerritoryLondon | GovTerritoryNinja
local GovTerritory = GovTerritory

Errors = {
    [0x1] = "Une erreur est survenue",
}

if CHECK_SERVER(eServerType.HURRICANE) then
    DayDuration = 2 -- in hours (day + night, 00:00 to 23:59)
else
    DayDuration = 4 -- in hours (day + night, 00:00 to 23:59)
end

MaxMessageRadius = 500

--[[ Weather ]]
WeatherTransitionDuration = 30.0 -- In seconds
WeatherChangeInterval = 30 * (60 * 1000) -- 30 minutes
WeatherChangeChance = 0.4

-- NOTE: The first element of the weathers array will be the default one
if MAP == 'ninja' then
    WeathersWeight = {
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1,
    }

    Zones = {
        -- Konoha
        {
            territoryId = GovTerritory.KONOHA,
            weathers = { `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY` }
        },
        -- Suna
        {
            territoryId = GovTerritory.SUNA,
            weathers = { `EXTRASUNNY`, `CLEAR` }
        }
    }
elseif MAP == 'london' then
    WeathersWeight = {
        [`EXTRASUNNY`] = 0.4,
        [`CLEAR`] = 0.3,
        [`CLOUDS`] = 0.4,
        [`FOGGY`] = 0.1,
        [`OVERCAST`] = 0.3,
        [`CLEARING`] = 0.15,
        [`RAIN`] = 0.1
    }

    Zones = {
        -- London
        {
            territoryId = GovTerritory.LONDON,
            weathers = { `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY`, `OVERCAST`, `CLEARING`, `RAIN` }
        },
    }
elseif CHECK_SERVER_ID("hurricane") then
    WeathersWeight = {
        [`XMAS`] = 3.2,
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1,
        [`RAIN`] = 0.2
    }

    Zones = {
        -- Los Santos
        {
            territoryId = GovTerritory.LOS_SANTOS_COUNTY,
            weathers = { --[[`XMAS`,]] `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY`, `RAIN` }
        },
        -- Blaine County
        {
            territoryId = GovTerritory.BLAINE_COUNTY,
            weathers = { --[[`XMAS`,]] `EXTRASUNNY`, `CLEAR`, `RAIN` }
        },
        -- Cayo perico
        {
            territoryId = GovTerritory.CAYO_PERICO,
            weathers = { --[[`XMAS`,]] `EXTRASUNNY` }
        }
    }
else
    -- forces the game to render the snow pass (side effects such as appearing in shells, modifying cars handling, ..)
    SnowOnGroundByDefault = false

    WeathersWeight = {
        [`XMAS`] = 3.2,
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1
    }

    Zones = {
        -- Los Santos
        {
            territoryId = GovTerritory.LOS_SANTOS_COUNTY,
            weathers = { --[[`XMAS`,]] `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY` }
        },
        -- Blaine County
        {
            territoryId = GovTerritory.BLAINE_COUNTY,
            weathers = { --[[`XMAS`,]] `EXTRASUNNY`, `CLEAR` }
        },
        -- Cayo perico
        {
            territoryId = GovTerritory.CAYO_PERICO,
            weathers = { --[[`XMAS`,]] `EXTRASUNNY` }
        }
    }
end

WeathersHashmap = {
    [`EXTRASUNNY`] = 'EXTRASUNNY',
    [`CLEAR`] = 'CLEAR',
    [`CLOUDS`] = 'CLOUDS',
    [`SMOG`] = 'SMOG',
    [`FOGGY`] = 'FOGGY',
    [`OVERCAST`] = 'OVERCAST',
    [`RAIN`] = 'RAIN',
    [`THUNDER`] = 'THUNDER',
    [`CLEARING`] = 'CLEARING',
    [`NEUTRAL`] = 'NEUTRAL',
    [`SNOW`] = 'SNOW',
    [`BLIZZARD`] = 'BLIZZARD',
    [`SNOWLIGHT`] = 'SNOWLIGHT',
    [`XMAS`] = 'XMAS',
    [`HALLOWEEN`] = 'HALLOWEEN'
}

WeathersLabels = {
    [`EXTRASUNNY`] = 'Très ensoleillé',
    [`CLEAR`] = 'Clair',
    [`CLOUDS`] = 'Nuageux',
    [`SMOG`] = 'Smog',
    [`FOGGY`] = 'Brumeux',
    [`OVERCAST`] = 'Couvert',
    [`RAIN`] = 'Pluie',
    [`THUNDER`] = 'Orage',
    [`CLEARING`] = 'Dégagé',
    [`NEUTRAL`] = 'Neutre',
    [`SNOW`] = 'Neige',
    [`BLIZZARD`] = 'Blizzard',
    [`SNOWLIGHT`] = 'Légère neige',
    [`XMAS`] = 'Noël',
    [`HALLOWEEN`] = 'Halloween'
}

InteriorsPresets = {
    {
        id = 'mazebank_arena',
        ipl = 'gabz_mba_milo_',
        coords = vec3(-324.22030000, -1968.49300000, 20.60336000),
        defaultPreset = 'fame_or_shame',
        presets = {
            ['basketball'] = {
                ipls = { 'gabz_ipl_mba_sign_basketball' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_basketball',
                    'mba_jumbotron'
                }
            },
            ['derby'] = {
                ipls = { 'gabz_ipl_mba_sign_derby' },
                entitySets = {
                    'mba_cover',
                    'mba_terrain',
                    'mba_derby',
                    'mba_ring_of_fire'
                }
            },
            ['paintball'] = {
                ipls = { 'gabz_ipl_mba_sign_paintball' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_paintball',
                    'mba_jumbotron'
                }
            },
            ['concert'] = {
                ipls = { 'gabz_ipl_mba_sign_concert' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_concert',
                    'mba_jumbotron'
                }
            },
            ['fashion'] = {
                ipls = { 'gabz_ipl_mba_sign_fashion' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_fashion',
                    'mba_jumbotron'
                }
            },
            ['fame_or_shame'] = {
                ipls = { 'gabz_ipl_mba_sign_fameorshame' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_fameorshame',
                    'mba_jumbotron'
                }
            },
            ['wrestling'] = {
                ipls = { 'gabz_ipl_mba_sign_wrestling' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_wrestling',
                    'mba_jumbotron'
                }
            },
            ['mma'] = {
                ipls = { 'gabz_ipl_mba_sign_mma' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_mma',
                    'mba_jumbotron'
                }
            },
            ['boxing'] = {
                ipls = { 'gabz_ipl_mba_sign_boxing' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_boxing',
                    'mba_jumbotron'
                }
            },
            ['curling'] = {
                ipls = { 'gabz_ipl_mba_sign_curling' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_curling'
                }
            },
            ['rocket_league'] = {
                ipls = { 'gabz_ipl_mba_sign_banditoleague' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_rocketleague'
                }
            },
            ['soccer'] = {
                ipls = { 'gabz_ipl_mba_sign_soccer' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_field',
                    'mba_soccer'
                }
            },
            ['ice_hockey'] = {
                ipls = { 'gabz_ipl_mba_sign_icehockey' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_field',
                    'mba_hockey'
                }
            },
            ['gokart_track_1'] = {
                ipls = { 'gabz_ipl_mba_sign_gokart' },
                entitySets = {
                    'mba_cover',
                    'mba_gokart_01'
                }
            },
            ['gokart_track_2'] = {
                ipls = { 'gabz_ipl_mba_sign_gokart' },
                entitySets = {
                    'mba_cover',
                    'mba_gokart_02'
                }
            },
            ['trackmania_track_1'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_01'
                }
            },
            ['trackmania_track_2'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_02'
                }
            },
            ['trackmania_track_3'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_03'
                }
            },
            ['trackmania_track_4'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_04'
                }
            }
        }
    }
}

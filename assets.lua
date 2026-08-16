--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local asset = asset
local assets = assets

-- In SEED context
local IN_SEED = GetCurrentResourceName ~= nil

if IN_SEED then
    local _assets = {}

    function HAS_ASSET(name)
        return _assets[name] == true
    end

    asset = function(name)
        if type(name) == 'table' then
            for i = 1, #name do
                _assets[name[i]] = true
            end
        else
            _assets[name] = true
        end
    end

    assets = asset
end

local function mapAsset(name)
    asset(name)
end

local mapAssets = mapAsset

local function pedAsset(name)
    asset(name)
end

local function gta5Maps()
    if MAP == 'london' then
        mapAsset 'bigben'
        mapAsset 'brixton'
        mapAsset 'Buckingham'
        mapAsset 'chantier_01'
        mapAsset 'chantier_02'
        mapAsset 'cimetiere'
        mapAsset 'depot_bus'
        mapAsset 'Furtzon'
        mapAsset 'lambeth_tower'
        mapAsset 'London_Bat'
        mapAsset 'london_mlo'
        mapAsset 'Parking_lc'
        mapAsset 'place_triangle'
        mapAsset 'props_londres'
        mapAsset 'quartier3_2'
        mapAsset 'quartier4'
        mapAsset 'routes_londres'
        mapAsset 'sd_industry'
        mapAsset 'sd_park'
        mapAsset 'sd_parking'
        mapAsset 'sd_pont'
        mapAsset 'sd_school'
        mapAsset 'tamiseetcontour'
        mapAsset 'wembley'

        -- Escrowed maps
        mapAsset 'housing_pack'

        return
    end

    mapAsset 'map_gta5'
    mapAsset 'map_paletostore'
    mapAsset 'map_hub'
    mapAsset 'map_bollingbroke'
    mapAsset 'map_fib'

    -- Escrowed maps
    mapAsset '1nhsaloon'
    mapAsset 'brnx_asylum_island'
    mapAsset 'brnx_torturehideout'
    mapAsset 'dolu_altruists'
    mapAsset 'ids_garagepaleto'
    mapAsset 'int_bullhead'
    mapAsset 'jr_postop_warehouse'
    mapAsset 'utm_flightschool'
    mapAsset 'meffle_yellowjack2'
    mapAsset 'rfc_los_santos_customs'
    mapAsset 'rfc_los_santos_airport_fix'
    mapAsset 'rfc_paleto_medical_center'
    mapAsset 'map4all-ron'
    mapAsset 'clubhouse_harmony'
    mapAsset 'richards_maps_cottage_v3'
    mapAsset 'rfc_luxury_autos'
    mapAsset 'molo_narcos_island'
    mapAsset 'map_lks_black_bunker'

    -- Shell
    mapAssets {
        'modern_hs_7',
        'modern_hs_2',
        'modern_hs_3',
        'furnished_solo_shell_01',
        'furnished_solo_shell_02',
        'unfurnished_solo_shell_01',
        'unfurnished_solo_shell_02',
        'housing_pack_v2',
        'housing_pack',
        'max_shellspack',
        'envi_starter_shell_pack',
        'k4mb1-premiumhousing',
        'k4mb1-furnishedhousing'
    }

    -- G&N's Studio
    mapAssets {
        'cfx_gn_collection',
        'cfx_gn_burgershot2_dlc'
    }

    -- Brofx
    mapAssets {
        'brofx_audio',
        'brofx_kkangpae',
        'brofx_mansion_10',
        'brofx_mansion_06'
    }

    -- Gabz
    mapAssets {
        'cfx-gabz-mba',
        'cfx-gabz-paletobank',
        'cfx-gabz-pdprops',
        'cfx-gabz-records',
        'cfx-gabz-bowling',
        'cfx-gabz-bennys',
    }

    -- Fiv3devs
    mapAssets {
        'fiv3devs_bahamamamas',
        'fiv3devs_bahamamamas_addon'
    }

    -- Molo
    mapAssets {
        'molo_fishhut',
        'molo_mountchilliad',
        'molo_ballas',
        'molo_gang_props'
    }

    -- Uncle Just
    mapAssets {
        --'uj_army_v2',
        'uj_autoscool',
        'uj_balisticshield',
        'uj_bandmarabunte',
        'uj_casino',
        'uj_casino_ipl',
        'uj_cayoPerico',
        'uj_cloth_medrobe',
        'uj_doomsday',
        'uj_doomsday_ipl',
        'uj_mafiahotel',
        'uj_rancho_v2',
        --'uj_sewer_ipl',
        --'uj_sewer_tunnels',
        'uj_wnews_v3'
    }

    -- Roxwood
    mapAssets {
        'amb-roxwood-patches',
        'amb-roxwood-interiors',
        'amb-roxwood-interiors2',
        'amb-roxwood-map',
        'amb-roxwood-map2',
        'amb-roxwood-map3',
        'amb-roxwood-enviro',
        'amb-roxwood-mapdata',
        'amb-roxwood-peds',
        'amb-roxwood-traffic',
        'amb-roxwood-vehicles',
        'amb-roxwood-props',
        'amb-roxwood-ycd-anims',
        'amb-roxwood-map-unlocked',
        --'amb-roxwood-trains',
        --'amb-roxwood-clothing', -- Only for Freemode MP peds, so it's useless
    }

    -- Sandy Shores
    mapAssets {
        'cfx_gn_sandy',
        'cfx_gn_sandy_mapdata',
        'cfx_gn_bc_firestation',
        'cfx_gn_burgershot_sandy',
        'cfx_gn_clinic_dlc',
        'cfx_gn_ambulance_garage',
        'cfx_gn_clinic_sandy',
        'cfx_gn_house_dlc',
        'cfx_gn_illegal_dlc',
        'cfx_gn_laundry_dlc',
        'cfx_gn_sandy_laundry',
        'cfx_gn_sheriff_dlc',
        'cfx_gn_sheriff_sandyshores',
        'cfx_gn_sandy_cardealer',
        'cfx_gn_sandy_liquorbar',
        'cfx_gn_sandy_motel',
        'cfx_gn_sandy_stripmall',
        'cfx_gn_sandy_ipl_loader',
        'cfx_gn_superlab_ipl_script',
        'prompt_sandy_beaches'
    }

    -- Route 68
    mapAssets {
        'kiiya_r68_bank_p',
        'kiiya_r68_diner_p',
        'kiiya_r68_mall_p',
        --'kiiya_r68_ipl_motor_motel_p',
        'kiiya_r68_motor_motel_p',
        'kiiya_r68_pawnshop_p',
        'kiiya_r68_p',
        'kiiya_r68_repair_p'
    }

    mapAssets {
        'fenix_swsurf',
        'fenix_waterbikesound',
        'fenix_surf',
        'fenix_kayak',
        'fenix_swimingring'
    }

    mapAsset 'lewall_easter_map'

    mapAsset 'cfx_gn_von_hotel_rockford'
    mapAsset 'cfx_gn_von_hotel_rockford_casino'

    mapAsset 'hn_pb_sheriff_meta'
    mapAsset 'hn_pb_sheriff'

    if CHECK_SERVER_ID('unity_legacy') then
        mapAsset 'cfx-fm-ponsonbys'
        mapAsset 'cfx-fm-suburban'
        mapAsset 'tstudio_audioocclusion'
        mapAsset 'lokas_cranberry_bar_FM'
        mapAsset 'grs_golf_club'
        mapAsset 'cult_nami'
        mapAsset 'as_mapdata'
        mapAsset 'as_luxpdm'
        mapAsset 'mc_la_puerta'
        mapAsset 'chuz_abandoned_theater'
        mapAsset 'cfx-mxc-drivein'
        mapAsset 'kiiya_fightclub'
        mapAsset 'mwppenthouse'
        mapAsset 'agea59_archippelles'
        mapAsset 'rfc_mapping_western_motorcycle'
        mapAsset 'brnx_lighthousehouse'
        mapAsset 'subway_nunker_motors'
        mapAsset 'map_japrest'
        mapAsset 'tm_g6'
        mapAsset 'dks_sewer_bunker'
        mapAsset 'soloty-long-beach'
        mapAsset 'soloty-minimap-longbeach'
        mapAsset 'kiiya_palace'
        mapAsset 'soloty-barrio-del-este'
        mapAsset 'soloty-compton3'
        mapAsset 'uj_hl_ipl'
        mapAsset 'uj_humanlabs'
        mapAsset 'uj_labsstorage'
        mapAsset 'western_rockfordbunker'
        mapAsset 'molo_gang_props'
        mapAsset 'molo_hacker_compound'
        mapAsset 'molo_italian_compound'
        mapAsset 'molo_lustresort_compound'
        mapAsset 'molo_marabunta'
        mapAsset 'cfx_chuz_sandy_shores_boat_house'
        mapAsset 'RM-MirrorParkHood'
        mapAsset 'cfx_gn_boxing2'
        mapAsset 'cfx-mxc-pizzathis'
        mapAsset 'brofx_villa05'
        mapAsset 'uj_svalka'
        mapAsset 'cfx-gabz-lost'
        mapAsset 'cinema'
        mapAsset 'sandy_speedtune'
        mapAsset 'soloty-abandoned-hospital'
        mapAsset 'soloty-illegal-well'
        mapAsset 'tstudio_cayo_bridge'
        mapAsset 'cfx-nteam-hideout'
        mapAsset 'ls_mafia'
        mapAsset 'blockz_weedfactory'
        mapAsset 'masi_bobcat'
        mapAsset 'soloty-florence-district'
        mapAsset 'origen_burritohouse'
        mapAsset 'cfx_gn_vespucci_pd'
        mapAsset 'cfx_gn_pd_props_dlc'
        mapAsset 'cfx_gn_vespucci_elevator_script'
        mapAsset 'cfx-gabz-vagos'
        mapAsset 'cfx-gabz-triads'
        mapAsset 'cfx-gabz-families'
        mapAsset 'cfx-gabz-ballas'
        mapAsset 'cfx-gabz-aztecas'
        mapAsset 'tstudio_burgershot'
        mapAsset 'richards_dynasty_8_mlo'
        mapAsset 'dept_of_justice'
        mapAsset 'agea59_murrieta_hood'
        mapAsset 'brofx_mansion_12'
        mapAsset 'energy_lostranch'
        mapAsset 'energy_vinehousev2'
        mapAsset 'octavista_viceroyhospital'
        mapAsset 'octavista_lift_prop'
        mapAsset 'inn_out_motel'
        mapAsset 'patochevillage'
        mapAsset 'uaf_jaxx_mafiamansion_v2'
        mapAsset 'griz_cayo_perico_pack_v3'
        mapAsset 'favela_barrage'
        mapAsset 'cfx-gabz-ottos'
        mapAsset 'aquabar'
        mapAsset 'aura_lunabeach'
        mapAsset 'brofx_mansion_20'
        mapAsset 'ds_bush_planet_v3'
        mapAsset 'energy_marlowe'
        mapAsset 'energy_oneilranch'
        mapAsset 'fix7_medicalcliniccayoperico'
        mapAsset 'lokas_marble_house'
        mapAsset 'mt_house'
        mapAsset 'mt3d_gopostal'
        mapAsset 'pr_cayoperico'
        mapAsset 'ykn_casa_valeria2'
        mapAsset 'soloty-american-house'
        mapAsset 'brnx_galileo'
        mapAsset 'energy_odriscollranch'
        mapAsset 'patoche_stock'
        mapAsset 'tlux_hideout'
        mapAsset 'tstudio_ushero_nightclub'
        mapAsset 'fr_mrpd'
        mapAsset 'hane_pinkcage_enhanced'
        mapAsset 'map2372_gta5'
        mapAsset 'cfx-mb3d_borders'
        mapAsset 'mz3d_highwaypatrol'
        mapAsset 'eclipse_hospital'
        mapAsset 'energy_galaxy'
        mapAsset 'hane_data_vinewood'

        -- NOTE(YANN): must stay last as it fixes map conflicts
        mapAsset 'z_sjstudio_fix_map_legacy'
    else
        mapAsset 'map2372_gta5'
        mapAsset 'molo_triad'
        mapAsset 'int_dynasty8'
        mapAsset 'schoolipmx_main_mlo'
        mapAsset 'schoolipmx_extension_mlo'
        mapAsset 'cfx-gabz-ponsonbys'
        mapAsset 'cfx-gabz-suburban'
        mapAsset 'cfx-gabz-pdm'
        mapAsset 'cfx-gabz-ammunation'
        mapAsset 'autoexotic_car'
        mapAsset 'fiv3devs_thehole'
        mapAsset 'map_hayes_nadir'
        mapAsset 'map_familiesint'
        mapAsset 'ocean_hospital'
        mapAsset 'blockz_money_laundry'
        mapAsset 'grs_vagos'
        mapAsset 'cfx-gabz-catcafe'
        mapAsset 'tstudio_pillbox_md'
        mapAsset 'cfx-mb3d_flywheels_audio_occlusion'
        mapAsset 'cfx-mb3d_flywheels'
        mapAsset 'as_bobcat'
        mapAsset 'dept_of_justice'
        mapAsset 'soloty-forest-bar'
        mapAsset 'cfx-nteam-taxi'
        mapAsset 'retro_motormx'
        mapAsset 'vd_oilrig'
        mapAsset 'fiv3devs_asgard'
        mapAsset 'tstudio_burgershot'
        mapAsset 'tstudio_zmapdata'
        mapAsset 'cfx-nteam-broders'
        mapAsset 'sc_illegal_island'
        mapAsset 'lodstudios_lighthouse_estate_v2'
        mapAsset 'mb-marabunta'
        mapAsset 'cfx-mxc-realestateagency'
        mapAsset 'shmann_vpd_fivem'
        mapAsset 'cfx-mxc-fib'
        mapAsset 'cfx_chuz_sandy_shores_boat_house'
        mapAsset 'cfx_blaine_county_city_hall'
        mapAsset 'cfx_gn_burgershot_mirorpark'
        mapAsset 'kiiya_r68_p'
        mapAsset 'kiiya_r68_diner_p'
        mapAsset 'sj_sab'
        mapAsset 'map_sj_sabp_east'
        mapAsset 'map_concess_util'
        mapAsset 'patoche_shadow_complex'
        mapAsset 'hane_data_vinewood'
        mapAsset 'hane_pinkcage_enhanced'
        mapAsset 'm3d_beanmachine'
        mapAsset 'rfc_courthouse_mlo'
        mapAsset 'rjz_treehouse'
        mapAsset 'soloty-american-house'
        mapAsset 'tstudio_mrpd'
        mapAsset 'kiiya_autoshop'
        mapAsset 'sc_c_island'
        mapAsset 'fiv3devs_pacificbluffs'
        mapAsset 'brofx_vineyard'
        mapAsset 'fiv3devs_vunicorn'
        mapAsset 'brofx_mansion_14'
        mapAsset 'tstudio_audioocclusion'
        mapAsset 'shmann_audio_occl'
        mapAsset 'cfx_gn_audio'

        -- NOTE(YANN): must stay last as it fixes map conflicts
        mapAsset 'z_sjstudio_fix_map_unity'
    end
end

local function gta5Peds()
    if not DEV or DEV_RC then
        if CHECK_SERVER_ID('unity') then
            pedAsset 'ped_unity_gta5'
            pedAsset 'ped_unity2_gta5'
            pedAsset 'ped_unity3_gta5'
            pedAsset 'ped_unity4_gta5'
            pedAsset 'ped_unity5_gta5'
        elseif CHECK_SERVER_ID('unity_legacy') then
            pedAsset 'ped_unity_gta5'
            pedAsset 'ped_unity2_gta5'
            pedAsset 'ped_unity3_gta5'
            pedAsset 'ped_unity4_gta5'
            pedAsset 'ped_unity5_gta5'
            --pedAsset 'ped_unitylegacy_gta5'
            pedAsset 'ped_womensplus_gta5'
        end

        if MAP == 'london' then
            pedAsset 'ped_london_gta5'
        end
    end

    -- Escrowed peds
    pedAsset 'ft_animals_gta5'
end

local function gta5Vehicles()
    asset 'vehicle_gta5'

    -- Escrowed vehicles
    asset 'SASP'
    asset 'nksamspack'
    asset 'killerpolicepack'

    -- Jakers
    assets {
        'cfx-mvolt-jakers',
        'cfx-fx3r-jakers',
        'cfx-vrunner-jakers',
        'cfx-pdglxjv-jakers',
        'cfx-pvajv-jakers',
        'cfx-pvsjv-jakers',
        'cfx-pvtjv-jakers'
    }

    -- Gabz
    assets {
        'gb_vehicles_audio',
        'gb_vehicles_a_to_m',
        'gb_vehicles_a_to_m2',
        'gb_vehicles_n_to_z',
        'gb_vehicles_n_to_z2',
        'gb_vehicles_pd_ems'
    }

    -- ONX
    assets {
        'onx-cvp-a-shared',
        'onx-cvp-c-pack',

        'onx-evp-a-shared',
        'onx-evp-b-lightbars',
        'onx-evp-b-livery-mods',
        'onx-evp-c-pack'
    }

    -- VD Customs
    asset 'vdcustoms_security'

    -- A19Customs
    assets {
        'A19xUNITYRP',
        'a19_cazador',
        'a19_sanchez_custom',
        'a19_var_x_custom',
        'a19_verus_regen',
        'a19_rammer',
        'a19_eisen',
        'a19_blitz'
    }

    -- GDC Customs
    assets {
        'GDCxUNITYRP',
        'gdc_thraxk',
        'gdc_4x4qsr3'
    }

    -- District
    assets {
        'district_zz10',
        'district_l2mtn'
    }

    -- Lunar
    assets {
        'lunar_cadden'
    }

    -- Pegassi
    assets {
        'pegassi_faggioev'
    }

    -- Rmod Customs
    asset 'rmod_vehs'

    -- SN Studio
    assets {
        'sn-reblarenegade',
        'sn-schwark',
        'sn-seraph'
    }

    asset 'twElecScooter'

    if CHECK_SERVER_ID('unity') then
        -- A19Customs
        asset 'strcoupe'
    end
end

local function gta5Assets()
    asset 'misc_gta5'
    asset 'prop_gta5'

    if NO_ASSETS then
        return
    end

    asset 'police_prop_gta5'
    asset 'anim_gta5'
    asset 'ENDA_01'

    gta5Vehicles()
    gta5Maps()
    gta5Peds()

    if CHECK_SERVER_ID('unity') or CHECK_SERVER_ID('unity_legacy') then
        asset 'weapon_gta5'
    end

    if not DEV or DEV_RC then
        asset 'LeoShopAllWeaponsPack'
        asset 'LeoShopAllVipWeaponsPack'
        asset 'LeoShopAllWeaponsPackP2'
        asset 'LeoShopAllWeaponsPackV2'
        asset 'lewallAllWeaponPack'
        asset 'lewallEasterPack'
        asset 'lewallSummerWeaponsV2'
    end
end

local function gta5g9Assets()
    asset 'misc_gta5g9'
    asset 'prop_gta5g9'

    if NO_ASSETS then
        return
    end
end

local function rdr3Assets()
    if NO_ASSETS then
        return
    end

    asset 'spooni_bla-reborn1'
end

if FULL_GAMENAME == 'gta5' then
    if PROJECT == 'squidgame' then
        mapAsset 'squid_mapping'
        pedAsset 'squid_clothes'
        pedAsset 'squid_clothes2'
    elseif PROJECT == 'rp:ninja' then
        asset 'ninja_assets'
        asset 'ninja_anims'
        asset 'ped_ninjaroad_gta5'
        asset 'anim_gta5'
    else
        gta5Assets()
    end
elseif FULL_GAMENAME == 'gta5g9' then
    gta5g9Assets()
elseif FULL_GAMENAME == 'rdr3' then
    rdr3Assets()
end

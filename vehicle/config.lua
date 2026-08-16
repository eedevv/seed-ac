--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RealVehicleHealth = 300.0
EngineSmokePercent = 0.25 -- 25% of health
TyreDamageVelocityLossMultiplier = 1.2

PlateLength = 8

local eVC = rageE.VehicleClass

VehicleClassMaxWeights = {
    [eVC.COMPACT] = 30.0,
    [eVC.SEDAN] = 60.0,
    [eVC.SUV] = 120.0,
    [eVC.COUPE] = 50.0,
    [eVC.MUSCLE] = 80.0,
    [eVC.SPORT_CLASSIC] = 50.0,
    [eVC.SPORT] = 40.0,
    [eVC.SUPER] = 30.0,
    [eVC.MOTORCYCLE] = 10.0,
    [eVC.OFF_ROAD] = 150.0,
    [eVC.INDUSTRIAL] = 120.0,
    [eVC.UTILITY] = 150.0,
    [eVC.VAN] = 150.0,
    [eVC.CYCLE] = 0.0,
    [eVC.BOAT] = 50.0,
    [eVC.HELICOPTER] = 20.0,
    [eVC.PLANE] = 60.0,
    [eVC.SERVICE] = 50.0,
    [eVC.EMERGENCY] = 80.0,
    [eVC.MILITARY] = 80.0,
    [eVC.COMMERCIAL] = 400.0,
    [eVC.RAIL] = 0.0,
    [eVC.OPEN_WHEEL] = 0.0
}

VehicleMaxWeights = {
    [`ambulance`] = 150.0,
    [`streiter`] = 120.0,
    [`boxville`] = 50.0,
    [`taxi`] = 30.0,
    [`policeb`] = 10.0,
    [`riot`] = 500.0,
    [`riot2`] = 1500.0,
    [`vagrant`] = 20.0,
    [`policet`] = 250.0,
    [`barracks`] = 500.0,
    [`barracks3`] = 500.0,
    [`vetir`] = 500.0,
    [`stockade`] = 500.0,
    [`stockade3`] = 500.0,
    [`pounder`] = 1000.0,
    [`pounder2`] = 1000.0,
    [`tug`] = 600.0,
    [`terbyte`] = 800.0,
    [`rubble`] = 300.0,
    [`biff`] = 300.0,
    [`tiptruck`] = 200.0,
    [`tiptruck2`] = 300.0,
    [`cargobob`] = 200.0,
    [`squalo`] = 100.0,
    [`speeder`] = 100.0,
    [`speeder2`] = 100.0,
    [`marquis`] = 125.0,
    [`seashark`] = 5.0,
    [`seashark2`] = 5.0,
    [`packer`] = 200.0,
    [`tractor2`] = 50.0,
    [`scrap`] = 300.0,
    [`swatstoc`] = CHECK_SERVER_ID("unity_legacy") and 500.0 or 200.0,
    [`freightcont2`] = 400.0,
    [`toroslbwk`] = 120.0,
    [`phantom`] = 200.0,
    [`brickadeb`] = 1000.0,
    [`gbvoyagerb`] = 1000.0,
    [`gbvoyagerb2`] = 500.0,
    [`winky`] = 50.0
}

NonPhysicalTrunkVehicles = {
    [`ambulance`] = true,
    [`bison`] = true,
    [`bison2`] = true,
    [`bison3`] = true,
    [`toros`] = true,
    [`bobcatxl`] = true,
    [`boxville`] = true,
    [`boxville2`] = true,
    [`boxville3`] = true,
    [`boxville4`] = true,
    [`boxville5`] = true,
    [`burrito`] = true,
    [`burrito2`] = true,
    [`burrito3`] = true,
    [`burrito4`] = true,
    [`burrito5`] = true,
    [`mule`] = true,
    [`mule2`] = true,
    [`mule3`] = true,
    [`pounder`] = true,
    [`pounder2`] = true,
    [`tug`] = true,
    [`gburrito`] = true,
    [`gbemerussb1`] = true,
    [`gburrito2`] = true,
    [`journey`] = true,
    [`paradise`] = true,
    [`pony`] = true,
    [`pony2`] = true,
    [`rumpo`] = true,
    [`rumpo2`] = true,
    [`rumpo3`] = true,
    [`speedo`] = true,
    [`speedo2`] = true,
    [`surfer`] = true,
    [`surfer2`] = true,
    [`taco`] = true,
    [`youga`] = true,
    [`youga2`] = true,
    [`stockade`] = true,
    [`stockade3`] = true,
    [`terbyte`] = true,
    [`tiptruck`] = true,
    [`tiptruck2`] = true,
    [`rubble`] = true,
    [`biff`] = true,
    [`swatstoc`] = true,
    [`freightcont2`] = true,
    [`toroslbwk`] = true,

    [`jetmax`] = true,
    [`marquis`] = true,
    [`speeder`] = true,
    [`squalo`] = true,
    [`lwscir`] = true,
    [`suntrap`] = true,
    [`tropic`] = true,
    [`bagger`] = true,
    [`faggio`] = true,
    [`faggio2`] = true,
    [`faggio3`] = true,
    [`sovereign`] = true,
    [`policeb`] = true,
    [`policet`] = true,
    [`riot`] = true,
    [`riot2`] = true,
    [`packer`] = true,
    [`tractor2`] = true,
    [`scrap`] = true,
    [`phantom`] = true,
    [`brickadeb`] = true,
    [`gbvoyagerb`] = true,
    [`gbvoyagerb2`] = true,
    [`winky`] = true
}

VehicleRespawnRateLimit = 30 * 1000

Errors = {
    [0x1] = 'generic_error',
    [0x2] = 'respawned_vehicle_too_recently',
    [0x3] = 'do_not_have_key',
    [0x4] = 'vehicle_already_added',
    [0x5] = 'not_enough_perms',
    [0x6] = 'already_have_key'
}

RanksFuelConsumptionMultipliers = {
    ['vip'] = 1.0,
    ['vip+'] = 0.9,
    ['mvp'] = 0.7,
    ['elite'] = 0.5,
    ['prestige'] = 0.5
}

RanksVehicleMaxWeightMultipliers = {
    ['vip'] = 1.5,
    ['vip+'] = 2.0,
    ['mvp'] = 2.0,
    ['elite'] = 2.0,
    ['prestige'] = 2.0
}

VehicleCategories = {
    ['compacts'] = { label = i18n('compacts_cat') },
    ['sedans'] = { label = i18n('sedans_cat') },
    ['suvs'] = { label = i18n('suvs_cat') },
    ['coupes'] = { label = i18n('coupes_cat') },
    ['muscle'] = { label = i18n('muscle_cat') },
    ['sportsclassics'] = { label = i18n('sportsclassics_cat') },
    ['sports'] = { label = i18n('sports_cat') },
    ['super'] = { label = i18n('super_cat') },
    ['motorcycles'] = { label = i18n('motorcycles_cat') },
    ['offroad'] = { label = i18n('offroad_cat') },
    ['industrial'] = { label = i18n('industrial_cat') },
    ['utility'] = { label = i18n('utility_cat') },
    ['vans'] = { label = i18n('vans_cat') },
    ['cycles'] = { label = i18n('cycles_cat') },
    ['boats'] = { label = i18n('boats_cat') },
    ['helicopters'] = { label = i18n('helicopters_cat') },
    ['planes'] = { label = i18n('planes_cat') },
    ['service'] = { label = i18n('service_cat') },
    ['emergency'] = { label = i18n('emergency_cat') },
    ['military'] = { label = i18n('military_cat') },
    ['commercials'] = { label = i18n('commercials_cat') },
    ['cayo'] = { label = i18n('cayo_cat') },
    ['sandy'] = { label = i18n('sandy_cat') }
}

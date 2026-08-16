--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Errors = {
    [0x1] = "Une erreur est survenue",
    [0x2] = "Vous avez déjà une partie active !",
    [0x3] = "Le joueur est déjà dans une partie !",
    [0x4] = "Le joueur a déjà été invité !",
}

-- Max distance in which the party menu stay opened
CFG.MaxDistanceMenu = 4.0

Modules.Get("player-parties"):CFG(CFG)
--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if GAMENAME == 'gta5' then
    DefaultBlip = {
        Sprite = 0,
        Scale = 0.8,
        Colour = 0,
        Alpha = 255,
        Display = 4,
        Name = "UNKNOWN",
        RadiusSize = 350.0
    }
else
    DefaultBlip = {
        Sprite = `blip_ambient_companion`,
        Scale = 0.8,
        Name = 'Inconnu',
        RadiusSize = 350.0
    }
end

DefaultSoundsPreferences = {
    [1] = 1.0, -- E.SoundTypes.MUSIC
    [2] = 1.0  -- E.SoundTypes.EFFECT
}

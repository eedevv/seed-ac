--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RegisterNuiCallback('phone_rtc:iceGatheringStateComplete', function(data, cb)
    TriggerEvent('seed:phone_rtc:iceGatheringStateComplete', data.encodedCandidates)
    cb('ok')
end)

RegisterNuiCallback('phone_rtc:createdCallOffer', function(data, cb)
    TriggerEvent('seed:phone_rtc:createdCallOffer', data.encodedOffer)
    cb('ok')
end)

RegisterNuiCallback('phone_rtc:createdCallAnswer', function(data, cb)
    TriggerEvent('seed:phone_rtc:createdCallAnswer', data.encodedAnswer)
    cb('ok')
end)

RegisterNuiCallback('phone_rtc:connectionClosed', function(data, cb)
    TriggerEvent('seed:phone_rtc:connectionClosed')
    cb('ok')
end)

CreateThread(function()
    local isTalking = false

    while true do
        if MumbleIsPlayerTalking(PlayerId()) then
            if not isTalking then
                isTalking = true
                SendNUIMessage({ action = "phone_rtc:setTalking", talking = true })
            end
        else
            if isTalking then
                isTalking = false
                SendNUIMessage({ action = "phone_rtc:setTalking", talking = false })
            end
        end

        Wait(0)
    end
end)

exports('phone_rtc_createCallOffer', function()
    SendNUIMessage({ action = "phone_rtc:createCallOffer" })
end)

exports('phone_rtc_createCallAnswer', function(encodedOffer)
    SendNUIMessage({ action = "phone_rtc:createCallAnswer", encodedOffer = encodedOffer })
end)

exports('phone_rtc_receivedAnswer', function(encodedAnswer)
    SendNUIMessage({ action = "phone_rtc:receivedAnswer", encodedAnswer = encodedAnswer })
end)

exports('phone_rtc_addIceCandidates', function(encodedCandidates)
    SendNUIMessage({ action = "phone_rtc:addIceCandidates", encodedCandidates = encodedCandidates })
end)

exports('phone_rtc_addIceCandidate', function(encodedCandidate)
    SendNUIMessage({ action = "phone_rtc:addIceCandidate", encodedCandidate = encodedCandidate })
end)

exports('phone_rtc_toggleMute', function()
    SendNUIMessage({ action = "phone_rtc:toggleMute" })
end)

exports('phone_rtc_closeConnection', function()
    SendNUIMessage({ action = "phone_rtc:closeConnection" })
end)
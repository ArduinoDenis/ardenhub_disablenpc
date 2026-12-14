DisableNPC = DisableNPC or {}

local function openDashboard(settings)
    DisableNPC.SetSettings(settings)
    local zoneState = DisableNPC.GetZoneState()
    DisableNPC.UIOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        data = {
            settings = DisableNPC.Settings,
            effective = zoneState.effective,
            zone = zoneState,
            zones = Config.zones.definitions
        }
    })
    DisableNPC.Performance.Start()
end

RegisterNetEvent('ardenhub_disablenpc:client:open', openDashboard)

local function sendRuntimeToDashboard()
    if not DisableNPC.UIOpen then
        return
    end

    local zoneState = DisableNPC.GetZoneState()
    SendNUIMessage({
        action = 'runtime',
        data = {
            settings = DisableNPC.Settings,
            effective = zoneState.effective,
            zone = zoneState,
            zones = Config.zones.definitions
        }
    })
end

RegisterNetEvent('ardenhub_disablenpc:client:environment', function(settings)
    DisableNPC.SetEnvironmentSettings(settings)
    sendRuntimeToDashboard()
end)

RegisterNetEvent('ardenhub_disablenpc:client:adminState', function(settings)
    DisableNPC.SetSettings(settings)
    sendRuntimeToDashboard()
end)

RegisterNetEvent('ardenhub_disablenpc:client:adminRevoked', function()
    DisableNPC.UIOpen = false
    DisableNPC.Performance.Stop()
    DisableNPC.SetSettings(DisableNPC.EnvironmentSettings)
    SetNuiFocus(false, false)
end)

RegisterNetEvent('ardenhub_disablenpc:client:denied', function()
    DisableNPC.UIOpen = false
    DisableNPC.Performance.Stop()
    SetNuiFocus(false, false)

    TriggerEvent('chat:addMessage', {
        color = { 180, 90, 255 },
        args = { 'ArDenHub DisableNPC', 'Non hai i permessi ACE o framework richiesti.' }
    })
end)

RegisterNetEvent('ardenhub_disablenpc:client:cleanup', function()
    DisableNPC.CleanupNearby(true)
end)

RegisterNetEvent('ardenhub_disablenpc:client:zoneChanged', function(zoneState)
    sendRuntimeToDashboard()
end)

RegisterNUICallback('close', function(_, callback)
    DisableNPC.UIOpen = false
    DisableNPC.Performance.Stop()
    SetNuiFocus(false, false)
    callback({ ok = true })
end)

RegisterNUICallback('updateSetting', function(payload, callback)
    if type(payload) ~= 'table' or type(payload.key) ~= 'string' then
        callback({ ok = false })
        return
    end

    TriggerServerEvent('ardenhub_disablenpc:server:updateSetting', payload)
    callback({ ok = true })
end)

RegisterNUICallback('cleanupNow', function(_, callback)
    TriggerServerEvent('ardenhub_disablenpc:server:cleanupRequest')
    callback({ ok = true })
end)

exports('SetEnabled', function(enabled)
    if type(enabled) ~= 'boolean' then
        return false
    end

    TriggerServerEvent('ardenhub_disablenpc:server:updateSetting', {
        key = 'enabled',
        value = enabled
    })
    return true
end)

exports('IsEnabled', function()
    return DisableNPC.EnvironmentSettings.enabled == true
end)

local lastSyncRequest = -1000
local function requestServerState()
    local now = GetGameTimer()
    if now - lastSyncRequest < 1000 then
        return
    end

    lastSyncRequest = now
    TriggerServerEvent('ardenhub_disablenpc:server:syncRequest')
end

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        SetTimeout(250, requestServerState)
    end
end)

AddEventHandler('playerSpawned', requestServerState)

CreateThread(function()
    Wait(500)
    requestServerState()
end)

DisableNPC = DisableNPC or {}

local function buildDashboardPayload()
    local zoneState = DisableNPC.GetZoneState()
    local persistence = type(Config.persistence) == 'table' and Config.persistence or {}
    return {
        settings = DisableNPC.Settings,
        defaults = Config.settings,
        effective = zoneState.effective,
        zone = zoneState,
        zones = Config.zones.definitions,
        zonesEnabled = Config.zones.enabled == true,
        persistence = {
            enabled = persistence.enabled == true,
            file = type(persistence.file) == 'string' and persistence.file ~= '' and persistence.file or 'settings.json'
        }
    }
end

local function openDashboard(settings)
    DisableNPC.SetSettings(settings)
    DisableNPC.UIOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        data = buildDashboardPayload()
    })
    DisableNPC.Performance.Start()
end

RegisterNetEvent('ardenhub_disablenpc:client:open', openDashboard)

local function sendRuntimeToDashboard()
    if not DisableNPC.UIOpen then
        return
    end

    SendNUIMessage({
        action = 'runtime',
        data = buildDashboardPayload()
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
    SendNUIMessage({ action = 'close' })
end)

RegisterNetEvent('ardenhub_disablenpc:client:denied', function()
    DisableNPC.UIOpen = false
    DisableNPC.Performance.Stop()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })

    TriggerEvent('chat:addMessage', {
        color = { 250, 204, 21 },
        args = { 'ArDenHub DisableNPC', 'Non hai i permessi ACE o framework richiesti.' }
    })
end)

RegisterNetEvent('ardenhub_disablenpc:client:cleanup', function()
    local removedPeds, removedVehicles = DisableNPC.CleanupNearby(true)
    if DisableNPC.UIOpen then
        SendNUIMessage({
            action = 'cleanupResult',
            data = {
                peds = removedPeds or 0,
                vehicles = removedVehicles or 0
            }
        })
    end
end)

RegisterNetEvent('ardenhub_disablenpc:client:cleanupCooldown', function(remaining)
    if DisableNPC.UIOpen then
        SendNUIMessage({
            action = 'cleanupCooldown',
            data = {
                remaining = remaining or 1
            }
        })
    end
end)

RegisterNetEvent('ardenhub_disablenpc:client:saveResult', function(saved, fileName)
    if DisableNPC.UIOpen then
        SendNUIMessage({
            action = 'saveResult',
            data = {
                saved = saved == true,
                file = fileName or 'settings.json'
            }
        })
    end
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

RegisterNUICallback('updateSettings', function(payload, callback)
    if type(payload) ~= 'table' then
        callback({ ok = false })
        return
    end

    TriggerServerEvent('ardenhub_disablenpc:server:updateSettings', payload)
    callback({ ok = true })
end)

RegisterNUICallback('resetSettings', function(_, callback)
    TriggerServerEvent('ardenhub_disablenpc:server:resetSettings')
    callback({ ok = true })
end)

RegisterNUICallback('saveSettings', function(_, callback)
    TriggerServerEvent('ardenhub_disablenpc:server:saveSettings')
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

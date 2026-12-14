DisableNPC = DisableNPC or {}

local settings = {}
local lastCleanupRequest = {}
local lastUpdateRequest = {}
local adminRecipients = {}
local booleanSettings = {
    enabled = true,
    pedsEnabled = true,
    trafficEnabled = true,
    disableCops = true,
    disableDispatch = true,
    disableWantedLevel = true,
    disableRandomBoats = true,
    disableGarbageTrucks = true,
    cleanupEnabled = true,
    cleanupPeds = true,
    cleanupVehicles = true
}
local numberSettings = {
    pedDensity = { min = 0.0, max = 1.0 },
    scenarioDensity = { min = 0.0, max = 1.0 },
    vehicleDensity = { min = 0.0, max = 1.0 },
    randomVehicleDensity = { min = 0.0, max = 1.0 },
    parkedVehicleDensity = { min = 0.0, max = 1.0 },
    cleanupRadius = { min = 25.0, max = 500.0 }
}
local environmentKeys = {
    'enabled',
    'pedsEnabled',
    'pedDensity',
    'scenarioDensity',
    'trafficEnabled',
    'vehicleDensity',
    'randomVehicleDensity',
    'parkedVehicleDensity',
    'disableCops',
    'disableDispatch',
    'disableWantedLevel',
    'disableRandomBoats',
    'disableGarbageTrucks',
    'cleanupEnabled',
    'cleanupPeds',
    'cleanupVehicles',
    'cleanupRadius'
}

for key, value in pairs(Config.settings) do
    settings[key] = value
end

local function cloneSettings()
    local copy = {}
    for key, value in pairs(settings) do
        copy[key] = value
    end
    return copy
end

local function cloneEnvironmentSettings()
    local copy = {}
    for _, key in ipairs(environmentKeys) do
        copy[key] = settings[key]
    end
    return copy
end

local function notifyDenied(playerId)
    TriggerClientEvent('ardenhub_disablenpc:client:denied', playerId)
end

local function authorize(playerId)
    if DisableNPC.HasPermission(playerId) then
        return true
    end

    notifyDenied(playerId)
    return false
end

local function sendEnvironment(playerId)
    TriggerClientEvent('ardenhub_disablenpc:client:environment', playerId, cloneEnvironmentSettings())
end

local function sendAdminState(playerId)
    if DisableNPC.HasPermission(playerId) then
        adminRecipients[playerId] = true
        TriggerClientEvent('ardenhub_disablenpc:client:adminState', playerId, cloneSettings())
    elseif adminRecipients[playerId] then
        adminRecipients[playerId] = nil
        TriggerClientEvent('ardenhub_disablenpc:client:adminRevoked', playerId)
    end
end

local function broadcastEnvironment()
    for _, player in ipairs(GetPlayers()) do
        local playerId = tonumber(player)
        if playerId then
            sendEnvironment(playerId)
        end
    end
end

local function broadcastAdminState()
    for _, player in ipairs(GetPlayers()) do
        local playerId = tonumber(player)
        if playerId then
            sendAdminState(playerId)
        end
    end
end

local function broadcastAdminRevocation()
    for _, player in ipairs(GetPlayers()) do
        local playerId = tonumber(player)
        if playerId then
            adminRecipients[playerId] = nil
            TriggerClientEvent('ardenhub_disablenpc:client:adminRevoked', playerId)
        end
    end
end

local function synchronizePlayer(playerId)
    if not playerId or playerId <= 0 then
        return
    end

    sendEnvironment(playerId)
    sendAdminState(playerId)
end

RegisterNetEvent('ardenhub_disablenpc:server:syncRequest', function()
    synchronizePlayer(source)
end)

RegisterNetEvent('ardenhub_disablenpc:server:openRequest', function()
    local playerId = source
    if not authorize(playerId) then
        return
    end

    sendEnvironment(playerId)
    TriggerClientEvent('ardenhub_disablenpc:client:open', playerId, cloneSettings())
end)

RegisterNetEvent('ardenhub_disablenpc:server:updateSetting', function(payload)
    local playerId = source
    if not authorize(playerId) or type(payload) ~= 'table' then
        return
    end

    local now = GetGameTimer()
    if lastUpdateRequest[playerId] and now - lastUpdateRequest[playerId] < 75 then
        sendAdminState(playerId)
        return
    end
    lastUpdateRequest[playerId] = now

    local key = payload.key
    local value = payload.value
    if booleanSettings[key] then
        if type(value) ~= 'boolean' then
            sendAdminState(playerId)
            return
        end
    elseif numberSettings[key] then
        local bounds = numberSettings[key]
        if type(value) ~= 'number' or value ~= value or value < bounds.min or value > bounds.max then
            sendAdminState(playerId)
            return
        end
    else
        sendAdminState(playerId)
        return
    end

    settings[key] = value
    broadcastEnvironment()
    broadcastAdminState()
end)

RegisterNetEvent('ardenhub_disablenpc:server:cleanupRequest', function()
    local playerId = source
    if not authorize(playerId) then
        return
    end

    local now = GetGameTimer()
    if lastCleanupRequest[playerId] and now - lastCleanupRequest[playerId] < 5000 then
        return
    end
    lastCleanupRequest[playerId] = now

    TriggerClientEvent('ardenhub_disablenpc:client:cleanup', playerId)
end)

RegisterCommand(Config.command.name, function(playerId)
    if playerId == 0 then
        print(('[ardenhub_disablenpc] Run /%s in-game to open the dashboard.'):format(Config.command.name))
        return
    end

    if authorize(playerId) then
        sendEnvironment(playerId)
        TriggerClientEvent('ardenhub_disablenpc:client:open', playerId, cloneSettings())
    end
end, false)

exports('SetEnabled', function(enabled)
    local caller = source or 0
    if type(enabled) ~= 'boolean' or not DisableNPC.HasPermission(caller) then
        return false
    end

    settings.enabled = enabled
    broadcastEnvironment()
    broadcastAdminState()
    return true
end)

exports('IsEnabled', function()
    return settings.enabled
end)

AddEventHandler('playerDropped', function()
    lastCleanupRequest[source] = nil
    lastUpdateRequest[source] = nil
    adminRecipients[source] = nil
end)

AddEventHandler('playerJoining', function()
    local playerId = source
    SetTimeout(1000, function()
        if GetPlayerName(playerId) then
            synchronizePlayer(playerId)
        end
    end)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    SetTimeout(250, function()
        broadcastEnvironment()
        broadcastAdminRevocation()
        broadcastAdminState()
    end)
end)

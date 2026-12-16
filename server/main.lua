DisableNPC = DisableNPC or {}

local settings = {}
local lastCleanupRequest = {}
local lastUpdateRequest = {}
local adminRecipients = {}
local pendingSaveToken = 0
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

local function isValidSetting(key, value)
    if booleanSettings[key] then
        return type(value) == 'boolean'
    end

    local bounds = numberSettings[key]
    if bounds then
        return type(value) == 'number' and value == value and value >= bounds.min and value <= bounds.max
    end

    return false
end

local function isPersistenceEnabled()
    return type(Config.persistence) == 'table' and Config.persistence.enabled == true
end

local function getPersistenceFile()
    if type(Config.persistence) == 'table' and type(Config.persistence.file) == 'string' and Config.persistence.file ~= '' then
        return Config.persistence.file
    end
    return 'settings.json'
end

local function saveSettingsNow()
    if not isPersistenceEnabled() then
        return false
    end

    local payload = cloneEnvironmentSettings()
    local ok, encoded = pcall(json.encode, payload, { indent = true })
    if not ok or type(encoded) ~= 'string' then
        ok, encoded = pcall(json.encode, payload)
    end
    if not ok or type(encoded) ~= 'string' then
        return false
    end

    local result = SaveResourceFile(GetCurrentResourceName(), getPersistenceFile(), encoded, -1)
    return result == true or (type(result) == 'number' and result > 0)
end

local function scheduleSave()
    if not isPersistenceEnabled() then
        return
    end

    pendingSaveToken = pendingSaveToken + 1
    local token = pendingSaveToken
    SetTimeout(300, function()
        if pendingSaveToken == token then
            saveSettingsNow()
        end
    end)
end

local function loadSettings()
    for key, value in pairs(Config.settings) do
        settings[key] = value
    end

    if not isPersistenceEnabled() then
        return
    end

    local raw = LoadResourceFile(GetCurrentResourceName(), getPersistenceFile())
    if type(raw) ~= 'string' or raw == '' then
        return
    end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= 'table' then
        return
    end

    for key, value in pairs(decoded) do
        if isValidSetting(key, value) then
            settings[key] = value
        end
    end
end

loadSettings()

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
    if not isValidSetting(key, value) then
        sendAdminState(playerId)
        return
    end

    settings[key] = value
    scheduleSave()
    broadcastEnvironment()
    broadcastAdminState()
end)

RegisterNetEvent('ardenhub_disablenpc:server:updateSettings', function(payload)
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

    local updates = {}
    for key, value in pairs(payload) do
        if not isValidSetting(key, value) then
            sendAdminState(playerId)
            return
        end
        updates[key] = value
    end

    for key, value in pairs(updates) do
        settings[key] = value
    end

    scheduleSave()
    broadcastEnvironment()
    broadcastAdminState()
end)

RegisterNetEvent('ardenhub_disablenpc:server:resetSettings', function()
    local playerId = source
    if not authorize(playerId) then
        return
    end

    local now = GetGameTimer()
    if lastUpdateRequest[playerId] and now - lastUpdateRequest[playerId] < 250 then
        sendAdminState(playerId)
        return
    end
    lastUpdateRequest[playerId] = now

    for key, value in pairs(Config.settings) do
        settings[key] = value
    end

    scheduleSave()
    broadcastEnvironment()
    broadcastAdminState()
end)

RegisterNetEvent('ardenhub_disablenpc:server:saveSettings', function()
    local playerId = source
    if not authorize(playerId) then
        return
    end

    local saved = saveSettingsNow()
    TriggerClientEvent('ardenhub_disablenpc:client:saveResult', playerId, saved, getPersistenceFile())
end)

RegisterNetEvent('ardenhub_disablenpc:server:cleanupRequest', function()
    local playerId = source
    if not authorize(playerId) then
        return
    end

    local now = GetGameTimer()
    if lastCleanupRequest[playerId] and now - lastCleanupRequest[playerId] < 5000 then
        local remaining = math.ceil((5000 - (now - lastCleanupRequest[playerId])) / 1000)
        TriggerClientEvent('ardenhub_disablenpc:client:cleanupCooldown', playerId, math.max(1, remaining))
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
    scheduleSave()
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

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    if isPersistenceEnabled() then
        saveSettingsNow()
    end
end)

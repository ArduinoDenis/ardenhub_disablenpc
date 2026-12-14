DisableNPC = DisableNPC or {}

local function applyPersistentSettings(settings)
    local playerId = PlayerId()

    SetCreateRandomCops(not settings.disableCops)
    SetCreateRandomCopsNotOnScenarios(not settings.disableCops)
    SetCreateRandomCopsOnScenarios(not settings.disableCops)
    SetRandomBoats(not settings.disableRandomBoats)
    SetGarbageTrucks(not settings.disableGarbageTrucks)
    SetDispatchCopsForPlayer(playerId, not settings.disableDispatch)
    SetMaxWantedLevel(settings.disableWantedLevel and 0 or 5)

    if settings.disableWantedLevel then
        ClearPlayerWantedLevel(playerId)
    end
end

local function restoreDefaults()
    local playerId = PlayerId()
    SetPedDensityMultiplierThisFrame(1.0)
    SetScenarioPedDensityMultiplierThisFrame(1.0, 1.0)
    SetVehicleDensityMultiplierThisFrame(1.0)
    SetRandomVehicleDensityMultiplierThisFrame(1.0)
    SetParkedVehicleDensityMultiplierThisFrame(1.0)
    SetCreateRandomCops(true)
    SetCreateRandomCopsNotOnScenarios(true)
    SetCreateRandomCopsOnScenarios(true)
    SetRandomBoats(true)
    SetGarbageTrucks(true)
    SetDispatchCopsForPlayer(playerId, true)
    SetMaxWantedLevel(5)
end

local function persistentKey(settings)
    return table.concat({
        tostring(settings.disableCops),
        tostring(settings.disableDispatch),
        tostring(settings.disableWantedLevel),
        tostring(settings.disableRandomBoats),
        tostring(settings.disableGarbageTrucks)
    }, ':')
end

CreateThread(function()
    local lastZone
    local lastPersistentKey
    local restored = false

    while true do
        if not DisableNPC.EnvironmentSynced then
            Wait(250)
        else
            local settings = DisableNPC.GetEffectiveSettings()
            if settings.enabled then
                restored = false

                local currentPersistentKey = persistentKey(settings)
                if lastZone ~= DisableNPC.ActiveZone or lastPersistentKey ~= currentPersistentKey then
                    applyPersistentSettings(settings)
                    lastZone = DisableNPC.ActiveZone
                    lastPersistentKey = currentPersistentKey
                end

                SetPedDensityMultiplierThisFrame(settings.pedsEnabled and settings.pedDensity or 0.0)
                local scenarioDensity = settings.pedsEnabled and settings.scenarioDensity or 0.0
                SetScenarioPedDensityMultiplierThisFrame(scenarioDensity, scenarioDensity)

                local trafficDensity = settings.trafficEnabled and settings.vehicleDensity or 0.0
                SetVehicleDensityMultiplierThisFrame(trafficDensity)
                SetRandomVehicleDensityMultiplierThisFrame(settings.trafficEnabled and settings.randomVehicleDensity or 0.0)
                SetParkedVehicleDensityMultiplierThisFrame(settings.trafficEnabled and settings.parkedVehicleDensity or 0.0)

                DisableNPC.Performance.RecordFrame(GetFrameTime())
                Wait(0)
            else
                if not restored then
                    restoreDefaults()
                    restored = true
                    lastZone = nil
                    lastPersistentKey = nil
                end
                Wait(1000)
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        restoreDefaults()
    end
end)

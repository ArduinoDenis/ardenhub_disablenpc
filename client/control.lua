DisableNPC = DisableNPC or {}

local function setDispatchServices(enabled)
    for serviceId = 1, 15 do
        EnableDispatchService(serviceId, enabled)
    end
end

local function applyPersistentSettings(settings)
    local playerId = PlayerId()

    SetCreateRandomCops(not settings.disableCops)
    SetCreateRandomCopsNotOnScenarios(not settings.disableCops)
    SetCreateRandomCopsOnScenarios(not settings.disableCops)
    SetRandomBoats(not settings.disableRandomBoats)
    SetGarbageTrucks(not settings.disableGarbageTrucks)
    SetDispatchCopsForPlayer(playerId, not settings.disableDispatch)
    setDispatchServices(not settings.disableDispatch)
    SetMaxWantedLevel(settings.disableWantedLevel and 0 or 5)

    if settings.disableWantedLevel then
        ClearPlayerWantedLevel(playerId)
    end

    local zeroPeds = not settings.pedsEnabled or (settings.pedDensity <= 0.0 and settings.scenarioDensity <= 0.0)
    local zeroTraffic = not settings.trafficEnabled or (
        settings.vehicleDensity <= 0.0
        and settings.randomVehicleDensity <= 0.0
        and settings.parkedVehicleDensity <= 0.0
    )

    SetPedPopulationBudget(zeroPeds and 0 or 3)
    SetVehiclePopulationBudget(zeroTraffic and 0 or 3)
end

local function restoreDefaults()
    local playerId = PlayerId()
    SetPedPopulationBudget(3)
    SetVehiclePopulationBudget(3)
    SetPedDensityMultiplierThisFrame(1.0)
    SetScenarioPedDensityMultiplierThisFrame(1.0, 1.0)
    SetVehicleDensityMultiplierThisFrame(1.0)
    SetRandomVehicleDensityMultiplierThisFrame(1.0)
    SetParkedVehicleDensityMultiplierThisFrame(1.0)
    SetAmbientVehicleRangeMultiplierThisFrame(1.0)
    SetCreateRandomCops(true)
    SetCreateRandomCopsNotOnScenarios(true)
    SetCreateRandomCopsOnScenarios(true)
    SetRandomBoats(true)
    SetGarbageTrucks(true)
    SetDispatchCopsForPlayer(playerId, true)
    setDispatchServices(true)
    SetMaxWantedLevel(5)
end

local function persistentKey(settings)
    return table.concat({
        tostring(settings.pedsEnabled),
        tostring(settings.pedDensity <= 0.0 and settings.scenarioDensity <= 0.0),
        tostring(settings.trafficEnabled),
        tostring(settings.vehicleDensity <= 0.0 and settings.randomVehicleDensity <= 0.0 and settings.parkedVehicleDensity <= 0.0),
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

                local pedDensity = settings.pedsEnabled and settings.pedDensity or 0.0
                local scenarioDensity = settings.pedsEnabled and settings.scenarioDensity or 0.0
                SetPedDensityMultiplierThisFrame(pedDensity)
                SetScenarioPedDensityMultiplierThisFrame(scenarioDensity, scenarioDensity)

                local trafficDensity = settings.trafficEnabled and settings.vehicleDensity or 0.0
                local randomDensity = settings.trafficEnabled and settings.randomVehicleDensity or 0.0
                local parkedDensity = settings.trafficEnabled and settings.parkedVehicleDensity or 0.0
                SetVehicleDensityMultiplierThisFrame(trafficDensity)
                SetRandomVehicleDensityMultiplierThisFrame(randomDensity)
                SetParkedVehicleDensityMultiplierThisFrame(parkedDensity)

                if trafficDensity <= 0.0 and randomDensity <= 0.0 and parkedDensity <= 0.0 then
                    SetAmbientVehicleRangeMultiplierThisFrame(0.0)
                end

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

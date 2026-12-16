DisableNPC = DisableNPC or {}

local modelWhitelist = {}
for _, model in ipairs(Config.cleanup.whitelistModels or {}) do
    modelWhitelist[GetHashKey(model)] = true
end

local function isAmbientPopulation(entity)
    local popType = GetEntityPopulationType(entity)
    return popType >= 1 and popType <= 5
end

local function isProtected(entity)
    if not DoesEntityExist(entity) or modelWhitelist[GetEntityModel(entity)] then
        return true
    end

    if Config.cleanup.skipMissionEntities ~= false and IsEntityAMissionEntity(entity) then
        return true
    end

    if NetworkGetEntityIsNetworked(entity) then
        if not isAmbientPopulation(entity) and Config.cleanup.ignoreNetworked ~= false then
            return true
        end
        if not NetworkHasControlOfEntity(entity) then
            return true
        end
    end

    return false
end

local function hasPlayerPassenger(vehicle)
    local maxSeats = GetVehicleMaxNumberOfPassengers(vehicle)
    for seat = -1, maxSeats - 1 do
        local occupant = GetPedInVehicleSeat(vehicle, seat)
        if occupant ~= 0 and DoesEntityExist(occupant) and IsPedAPlayer(occupant) then
            return true
        end
    end
    return false
end

local function withinRadius(entity, origin, radiusSquared)
    local coords = GetEntityCoords(entity)
    local dx = coords.x - origin.x
    local dy = coords.y - origin.y
    local dz = coords.z - origin.z
    return (dx * dx) + (dy * dy) + (dz * dz) <= radiusSquared
end

function DisableNPC.CleanupNearby(manual)
    local settings = DisableNPC.GetEffectiveSettings()
    if not manual and (not settings.enabled or not settings.cleanupEnabled) then
        return 0, 0
    end

    local playerPed = PlayerPedId()
    local origin = GetEntityCoords(playerPed)
    local radius = tonumber(settings.cleanupRadius) or 150.0
    local radiusSquared = radius * radius
    local removedPeds = 0
    local removedVehicles = 0

    if settings.cleanupPeds then
        for _, ped in ipairs(GetGamePool('CPed')) do
            if ped ~= playerPed and not IsPedAPlayer(ped) and not IsPedInAnyVehicle(ped, false)
                and not isProtected(ped) and withinRadius(ped, origin, radiusSquared) then
                SetEntityAsMissionEntity(ped, true, true)
                DeleteEntity(ped)
                removedPeds = removedPeds + 1
            end
        end
    end

    if settings.cleanupVehicles then
        for _, vehicle in ipairs(GetGamePool('CVehicle')) do
            if not isProtected(vehicle) and withinRadius(vehicle, origin, radiusSquared)
                and not hasPlayerPassenger(vehicle) then
                local driver = GetPedInVehicleSeat(vehicle, -1)
                local canRemove = driver == 0 or not DoesEntityExist(driver)
                if not canRemove and not IsPedAPlayer(driver) and not isProtected(driver) and isAmbientPopulation(driver) then
                    SetEntityAsMissionEntity(driver, true, true)
                    DeleteEntity(driver)
                    removedPeds = removedPeds + 1
                    canRemove = true
                end

                if canRemove and GetVehicleNumberOfPassengers(vehicle) == 0 then
                    SetEntityAsMissionEntity(vehicle, true, true)
                    DeleteVehicle(vehicle)
                    removedVehicles = removedVehicles + 1
                end
            end
        end
    end

    return removedPeds, removedVehicles
end

CreateThread(function()
    while true do
        Wait(math.max(5000, tonumber(Config.cleanup.interval) or 30000))
        local settings = DisableNPC.GetEffectiveSettings()
        if settings.enabled and settings.cleanupEnabled then
            DisableNPC.CleanupNearby(false)
        end
    end
end)

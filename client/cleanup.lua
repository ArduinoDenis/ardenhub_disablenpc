DisableNPC = DisableNPC or {}

local modelWhitelist = {}
for _, model in ipairs(Config.cleanup.whitelistModels or {}) do
    modelWhitelist[GetHashKey(model)] = true
end

local function isProtected(entity)
    if not DoesEntityExist(entity) or modelWhitelist[GetEntityModel(entity)] then
        return true
    end

    if NetworkGetEntityIsNetworked(entity) then
        return true
    end

    return IsEntityAMissionEntity(entity)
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
        return
    end

    local playerPed = PlayerPedId()
    local origin = GetEntityCoords(playerPed)
    local radius = tonumber(settings.cleanupRadius) or 150.0
    local radiusSquared = radius * radius

    if settings.cleanupPeds then
        for _, ped in ipairs(GetGamePool('CPed')) do
            if ped ~= playerPed and not IsPedAPlayer(ped) and not IsPedInAnyVehicle(ped, false)
                and not isProtected(ped) and withinRadius(ped, origin, radiusSquared) then
                SetEntityAsMissionEntity(ped, true, true)
                DeleteEntity(ped)
            end
        end
    end

    if settings.cleanupVehicles then
        for _, vehicle in ipairs(GetGamePool('CVehicle')) do
            if not isProtected(vehicle) and withinRadius(vehicle, origin, radiusSquared)
                and GetVehicleNumberOfPassengers(vehicle) == 0 then
                local driver = GetPedInVehicleSeat(vehicle, -1)
                if driver == 0 or not DoesEntityExist(driver) then
                    SetEntityAsMissionEntity(vehicle, true, true)
                    DeleteVehicle(vehicle)
                end
            end
        end
    end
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

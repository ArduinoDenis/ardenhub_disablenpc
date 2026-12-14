DisableNPC = DisableNPC or {}

local activeZone
local activeZoneDefinition

local function getZoneProfile()
    if not Config.zones.enabled then
        return nil, Config.zones.defaultSettings or {}
    end

    local playerCoords = GetEntityCoords(PlayerPedId())
    local selected

    for _, zone in ipairs(Config.zones.definitions or {}) do
        local center = zone.center
        if type(center) == 'table' and type(center.x) == 'number' and type(center.y) == 'number'
            and type(zone.radius) == 'number' and zone.radius > 0 then
            local dx = playerCoords.x - center.x
            local dy = playerCoords.y - center.y
            if (dx * dx) + (dy * dy) <= (zone.radius * zone.radius) then
                local priority = tonumber(zone.priority) or 0
                local selectedPriority = selected and (tonumber(selected.priority) or 0) or -math.huge
                if not selected or priority > selectedPriority
                    or (priority == selectedPriority and tostring(zone.name) < tostring(selected.name)) then
                    selected = zone
                end
            end
        end
    end

    return selected, selected and selected.settings or Config.zones.defaultSettings or {}
end

function DisableNPC.GetEffectiveSettings()
    local result = {}
    for key, value in pairs(DisableNPC.EnvironmentSettings) do
        result[key] = value
    end

    local _, zoneSettings = getZoneProfile()
    for key, value in pairs(zoneSettings) do
        result[key] = value
    end

    return result
end

function DisableNPC.GetZoneState()
    local zone, zoneSettings = getZoneProfile()
    local effective = {}

    for key, value in pairs(DisableNPC.EnvironmentSettings) do
        effective[key] = value
    end
    for key, value in pairs(zoneSettings) do
        effective[key] = value
    end

    return {
        name = zone and zone.name or nil,
        priority = zone and (tonumber(zone.priority) or 0) or nil,
        settings = zoneSettings,
        effective = effective
    }
end

CreateThread(function()
    while true do
        local zone = getZoneProfile()
        local zoneName = zone and zone.name or nil
        local priority = zone and (tonumber(zone.priority) or 0) or nil
        local definitionChanged = zoneName ~= activeZone
            or priority ~= (activeZoneDefinition and (tonumber(activeZoneDefinition.priority) or 0) or nil)
            or (zone and zone.settings) ~= (activeZoneDefinition and activeZoneDefinition.settings)

        if definitionChanged then
            activeZone = zoneName
            activeZoneDefinition = zone
            DisableNPC.ActiveZone = zone
            TriggerEvent('ardenhub_disablenpc:client:zoneChanged', DisableNPC.GetZoneState())
        end

        Wait(math.max(250, tonumber(Config.zones.checkInterval) or 1000))
    end
end)

DisableNPC = DisableNPC or {}
DisableNPC.Settings = {}
DisableNPC.EnvironmentSettings = {}
DisableNPC.EnvironmentSynced = false
DisableNPC.ActiveZone = nil
DisableNPC.UIOpen = false

for key, value in pairs(Config.settings) do
    DisableNPC.Settings[key] = value
    DisableNPC.EnvironmentSettings[key] = value
end

function DisableNPC.SetSettings(settings)
    if type(settings) ~= 'table' then
        return
    end

    local copy = {}
    for key, value in pairs(settings) do
        copy[key] = value
    end
    DisableNPC.Settings = copy
end

function DisableNPC.SetEnvironmentSettings(settings)
    if type(settings) ~= 'table' then
        return
    end

    for key, value in pairs(settings) do
        DisableNPC.EnvironmentSettings[key] = value
    end
    DisableNPC.EnvironmentSynced = true
end

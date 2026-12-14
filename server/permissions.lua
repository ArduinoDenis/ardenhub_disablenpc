DisableNPC = DisableNPC or {}

local ESX
local QBCore

local function getFramework()
    local configured = string.lower(Config.permissions.framework or 'auto')
    if configured == 'esx' or configured == 'qbcore' then
        return configured
    end

    if GetResourceState('es_extended') == 'started' then
        return 'esx'
    end

    if GetResourceState('qb-core') == 'started' then
        return 'qbcore'
    end

    return 'standalone'
end

local function getESX()
    if ESX then
        return ESX
    end

    if GetResourceState('es_extended') ~= 'started' then
        return nil
    end

    local ok, sharedObject = pcall(function()
        return exports['es_extended']:getSharedObject()
    end)

    if ok then
        ESX = sharedObject
    end

    return ESX
end

local function getQBCore()
    if QBCore then
        return QBCore
    end

    if GetResourceState('qb-core') ~= 'started' then
        return nil
    end

    local ok, coreObject = pcall(function()
        return exports['qb-core']:GetCoreObject()
    end)

    if ok then
        QBCore = coreObject
    end

    return QBCore
end

local function groupAllowed(group)
    if type(group) ~= 'string' then
        return false
    end

    local normalized = string.lower(group)
    for _, allowedGroup in ipairs(Config.permissions.allowedGroups or {}) do
        if normalized == string.lower(allowedGroup) then
            return true
        end
    end

    return false
end

local function hasFrameworkPermission(playerId)
    local framework = getFramework()

    if framework == 'esx' then
        local esx = getESX()
        local xPlayer = esx and esx.GetPlayerFromId(playerId)
        if not xPlayer then
            return false
        end

        local group = type(xPlayer.getGroup) == 'function' and xPlayer.getGroup() or xPlayer.group
        return groupAllowed(group)
    end

    if framework == 'qbcore' then
        local qb = getQBCore()
        if not qb or type(qb.Functions) ~= 'table' or type(qb.Functions.HasPermission) ~= 'function' then
            return false
        end

        for _, group in ipairs(Config.permissions.allowedGroups or {}) do
            if qb.Functions.HasPermission(playerId, group) then
                return true
            end
        end
    end

    return false
end

function DisableNPC.HasPermission(playerId)
    if playerId == 0 then
        return true
    end

    if IsPlayerAceAllowed(playerId, Config.permissions.ace) then
        return true
    end

    return Config.permissions.frameworkFallback == true and hasFrameworkPermission(playerId)
end

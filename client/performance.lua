DisableNPC = DisableNPC or {}
DisableNPC.Performance = {}

local sampleCount = 0
local frameTimeTotal = 0.0
local frameTimeSamples = {}
local sampleIndex = 0
local sampleCapacity = 60
local monitorGeneration = 0

function DisableNPC.Performance.RecordFrame(frameTime)
    sampleIndex = (sampleIndex % sampleCapacity) + 1
    if sampleCount == sampleCapacity then
        frameTimeTotal = frameTimeTotal - frameTimeSamples[sampleIndex]
    else
        sampleCount = sampleCount + 1
    end

    frameTimeSamples[sampleIndex] = frameTime
    frameTimeTotal = frameTimeTotal + frameTime
end

function DisableNPC.Performance.GetSnapshot()
    local averageFrameTime = sampleCount > 0 and frameTimeTotal / sampleCount or 0.0
    local zoneState = DisableNPC.GetZoneState()
    return {
        fps = averageFrameTime > 0 and math.floor(1.0 / averageFrameTime + 0.5) or 0,
        frameTime = averageFrameTime * 1000.0,
        peds = #GetGamePool('CPed'),
        vehicles = #GetGamePool('CVehicle'),
        zone = zoneState.name or 'Nessuna zona'
    }
end

function DisableNPC.Performance.Start()
    monitorGeneration = monitorGeneration + 1
    local generation = monitorGeneration

    CreateThread(function()
        while DisableNPC.UIOpen and monitorGeneration == generation do
            SendNUIMessage({
                action = 'performance',
                data = DisableNPC.Performance.GetSnapshot()
            })
            Wait(1000)
        end
    end)
end

function DisableNPC.Performance.Stop()
    monitorGeneration = monitorGeneration + 1
end

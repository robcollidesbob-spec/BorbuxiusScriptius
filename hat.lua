
-- Ultimate Hat Orbit FE
-- ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local event = ReplicatedStorage:WaitForChild("HatOrbitEvent")

local active = {}

local MODES = {
    Circular = true,
    Wave = true,
    Spiral = true,
    Helix = true,
    Bounce = true,
    ["Figure 8"] = true,
    Random = true
}

local function stopOrbit(player)
    local data = active[player]
    if not data then return end

    for handle, original in pairs(data.originals) do
        if handle.Parent then
            local weld = data.welds[handle]
            if weld and weld.Parent then
                weld.C0 = original
            end
        end
    end

    active[player] = nil
end

event.OnServerEvent:Connect(function(player, action, settings)
    if action == "Stop" then
        stopOrbit(player)
        return
    end

    if action ~= "Start" or typeof(settings) ~= "table" then
        return
    end

    local mode = settings.mode
    if not MODES[mode] then return end

    local speed = math.clamp(tonumber(settings.speed) or 2, 0.2, 8)
    local radius = math.clamp(tonumber(settings.radius) or 5, 2, 12)
    local height = math.clamp(tonumber(settings.height) or 3, -5, 12)

    stopOrbit(player)

    local character = player.Character
    if not character then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local data = {
        mode = mode,
        speed = speed,
        radius = radius,
        height = height,
        angle = 0,
        originals = {},
        welds = {}
    }

    for _, accessory in ipairs(character:GetChildren()) do
        if accessory:IsA("Accessory") then
            local handle = accessory:FindFirstChild("Handle")

            if handle and handle:IsA("BasePart") then
                local weld = handle:FindFirstChildWhichIsA("Weld")
                    or handle:FindFirstChildWhichIsA("Motor6D")

                if weld and weld.Part1 == handle then
                    data.originals[handle] = weld.C0
                    data.welds[handle] = weld
                end
            end
        end
    end

    active[player] = data
end)

RunService.Heartbeat:Connect(function(dt)
    for player, data in pairs(active) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")

        if not root then
            stopOrbit(player)
            continue
        end

        data.angle += data.speed * dt

        local count = 0
        for _ in pairs(data.originals) do
            count += 1
        end

        local index = 0

        for handle, original in pairs(data.originals) do
            local weld = data.welds[handle]

            if not handle.Parent or not weld or not weld.Parent then
                continue
            end

            index += 1

            local a = data.angle + (index - 1) * math.pi * 2 / math.max(count, 1)

            local x = math.cos(a) * data.radius
            local z = math.sin(a) * data.radius
            local y = data.height

            if data.mode == "Wave" then
                y += math.sin(a * 2) * 2
            elseif data.mode == "Spiral" then
                y += (a % (math.pi * 4)) * 0.3
            elseif data.mode == "Helix" then
                y += math.sin(a * 2) * 3
            elseif data.mode == "Bounce" then
                y += math.abs(math.sin(a * 2)) * 3
            elseif data.mode == "Figure 8" then
                x = math.sin(a) * data.radius
                z = math.sin(a * 2) * data.radius
            elseif data.mode == "Random" then
                y += math.sin(a * 3 + index) * 2
            end

            -- Apply offset through the accessory weld.
            local originalPosition = original.Position

            weld.C0 = CFrame.new(x, y, z)
                * original.Rotation
        end
    end
end)

Players.PlayerRemoving:Connect(stopOrbit)

Players.PlayerAdded:Connect(function(player)
    player.CharacterRemoving:Connect(function()
        stopOrbit(player)
    end)
end)

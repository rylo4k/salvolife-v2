-- salvolife.lua
-- Executor-side client GUI for Roblox Prison Life.
-- Client-side features only: soft aim, fly, and low graphics.
-- Executor APIs vary; the GUI falls back to CoreGui when gethui() is unavailable.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local CONFIG = {
    Key = "rylo4k",
    AimKey = Enum.KeyCode.Q,
    FlyKey = Enum.KeyCode.F,
    AimFOV = 120,
    AimSmoothness = 0.16, -- lower = smoother/slower; higher = snappier
    FlySpeed = 65,
    TeamCheck = true,
    VisibleCheck = true,
}

local function getGuiParent()
    if typeof(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    return game:GetService("CoreGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "salvolife"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local guiParent = getGuiParent()
pcall(function() gui.Parent = guiParent end)
if not gui.Parent then
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local panel = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(270, 360),
    Position = UDim2.new(0, 30, 0.5, -150),
    BackgroundColor3 = Color3.fromRGB(16, 17, 22),
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, panel)
make("UIStroke", {Color = Color3.fromRGB(75, 78, 95), Thickness = 1}, panel)

local title = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 38),
    Position = UDim2.fromOffset(10, 4),
    BackgroundTransparency = 1,
    Text = "salvolife",
    TextColor3 = Color3.fromRGB(235, 235, 245),
    Font = Enum.Font.GothamBold,
    TextSize = 19,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local subtitle = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 20),
    Position = UDim2.fromOffset(10, 35),
    BackgroundTransparency = 1,
    Text = "PRISON LIFE  /  CLIENT",
    TextColor3 = Color3.fromRGB(130, 135, 155),
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local content = make("Frame", {
    Size = UDim2.new(1, -20, 1, -68),
    Position = UDim2.fromOffset(10, 60),
    BackgroundTransparency = 1,
}, panel)
make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, content)

local status = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundTransparency = 1,
    Text = "Enter key to unlock",
    TextColor3 = Color3.fromRGB(170, 175, 190),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    LayoutOrder = 0,
}, content)

local keyBox = make("TextBox", {
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundColor3 = Color3.fromRGB(29, 31, 40),
    BorderSizePixel = 0,
    PlaceholderText = "Access key",
    Text = "",
    TextColor3 = Color3.fromRGB(240, 240, 245),
    PlaceholderColor3 = Color3.fromRGB(115, 120, 135),
    Font = Enum.Font.Gotham,
    TextSize = 13,
    ClearTextOnFocus = false,
    LayoutOrder = 1,
}, content)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, keyBox)

local unlock = make("TextButton", {
    Size = UDim2.new(1, 0, 0, 32),
    BackgroundColor3 = Color3.fromRGB(83, 87, 135),
    BorderSizePixel = 0,
    Text = "UNLOCK",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    LayoutOrder = 2,
}, content)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, unlock)

local controls = {}
local unlocked = false
local aimEnabled = false
local flyEnabled = false
local lowGfxEnabled = false
local teamCheckEnabled = CONFIG.TeamCheck
local fovCircle
local graphicsSnapshot = nil

-- Forward declarations: callbacks below must close over these locals.
local aimButton, flyButton, gfxButton, teamButton
local startFly, stopFly

local function setStatus(text, color)
    status.Text = text
    status.TextColor3 = color or Color3.fromRGB(170, 175, 190)
end

local function addButton(label, order, callback)
    local button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Color3.fromRGB(34, 36, 47),
        BorderSizePixel = 0,
        Text = label,
        TextColor3 = Color3.fromRGB(220, 222, 235),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        LayoutOrder = order,
        Visible = false,
    }, content)
    make("UICorner", {CornerRadius = UDim.new(0, 6)}, button)
    button.MouseButton1Click:Connect(callback)
    table.insert(controls, button)
    return button
end

local function updateButton(button, label, enabled)
    button.Text = label .. (enabled and "  [ON]" or "  [OFF]")
    button.BackgroundColor3 = enabled and Color3.fromRGB(54, 91, 77) or Color3.fromRGB(34, 36, 47)
end

aimButton = addButton("Soft Aim", 3, function()
    aimEnabled = not aimEnabled
    updateButton(aimButton, "Soft Aim", aimEnabled)
end)
flyButton = addButton("Super Fly  (F)", 4, function()
    flyEnabled = not flyEnabled
    if flyEnabled then
        startFly()
    else
        stopFly()
    end
    updateButton(flyButton, "Super Fly  (F)", flyEnabled)
end)
local function applyLowGraphics()
    if not graphicsSnapshot then
        graphicsSnapshot = {
            parts = {},
            images = {},
            globalShadows = Lighting.GlobalShadows,
            fogEnd = Lighting.FogEnd,
        }
    end

    for _, item in ipairs(Workspace:GetDescendants()) do
        if item:IsA("BasePart") then
            if graphicsSnapshot.parts[item] == nil then
                graphicsSnapshot.parts[item] = {
                    material = item.Material,
                    castShadow = item.CastShadow,
                }
            end
            item.Material = Enum.Material.SmoothPlastic
            item.CastShadow = false
        elseif item:IsA("Decal") or item:IsA("Texture") then
            if graphicsSnapshot.images[item] == nil then
                graphicsSnapshot.images[item] = item.Transparency
            end
            item.Transparency = 1
        end
    end

    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1e9
end

local function restoreGraphics()
    if not graphicsSnapshot then return end

    for item, old in pairs(graphicsSnapshot.parts) do
        if item and item.Parent then
            item.Material = old.material
            item.CastShadow = old.castShadow
        end
    end

    for item, oldTransparency in pairs(graphicsSnapshot.images) do
        if item and item.Parent then
            item.Transparency = oldTransparency
        end
    end

    Lighting.GlobalShadows = graphicsSnapshot.globalShadows
    Lighting.FogEnd = graphicsSnapshot.fogEnd
    graphicsSnapshot = nil
end

gfxButton = addButton("Low Graphics", 5, function()
    lowGfxEnabled = not lowGfxEnabled
    if lowGfxEnabled then
        applyLowGraphics()
    else
        restoreGraphics()
    end
    updateButton(gfxButton, "Low Graphics", lowGfxEnabled)
end)
teamButton = addButton("Team Check", 6, function()
    teamCheckEnabled = not teamCheckEnabled
    updateButton(teamButton, "Team Check", teamCheckEnabled)
end)

unlock.MouseButton1Click:Connect(function()
    if keyBox.Text ~= CONFIG.Key then
        setStatus("Incorrect key", Color3.fromRGB(230, 105, 105))
        return
    end
    unlocked = true
    keyBox.Visible = false
    unlock.Visible = false
    setStatus("Loaded  |  Q: Soft Aim  /  F: Fly", Color3.fromRGB(115, 210, 155))
    for _, button in ipairs(controls) do button.Visible = true end
    updateButton(aimButton, "Soft Aim", aimEnabled)
    updateButton(flyButton, "Super Fly  (F)", flyEnabled)
    updateButton(gfxButton, "Low Graphics", lowGfxEnabled)
    updateButton(teamButton, "Team Check", teamCheckEnabled)
end)

-- Optional FOV ring, using the executor Drawing API when available.
if Drawing and typeof(Drawing.new) == "function" then
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Radius = CONFIG.AimFOV
        fovCircle.Thickness = 1
        fovCircle.NumSides = 64
        fovCircle.Filled = false
        fovCircle.Color = Color3.fromRGB(150, 155, 220)
        fovCircle.Transparency = 0.8
        fovCircle.Visible = false
    end)
end

local function getCharacterParts(player)
    local character = player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local part = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not part then return end
    return character, humanoid, part
end

local function isVisible(character, part)
    if not CONFIG.VisibleCheck then return true end
    local origin = Camera.CFrame.Position
    local direction = part.Position - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
    local result = Workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(character)
end

local function getClosestTarget()
    local mousePos = UserInputService:GetMouseLocation()
    local bestPlayer, bestPart, bestDistance = nil, nil, CONFIG.AimFOV

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if not teamCheckEnabled or player.Team ~= LocalPlayer.Team then
                local character, _, part = getCharacterParts(player)
                if character and isVisible(character, part) then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                    if onScreen then
                        local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                        if distance < bestDistance then
                            bestDistance = distance
                            bestPlayer = player
                            bestPart = part
                        end
                    end
                end
            end
        end
    end
    return bestPlayer, bestPart
end

-- Fly uses client-side body movers; movement may be limited by server ownership.
local bodyVelocity, bodyGyro
stopFly = function()
    if bodyVelocity then bodyVelocity:Destroy(); bodyVelocity = nil end
    if bodyGyro then bodyGyro:Destroy(); bodyGyro = nil end
end

startFly = function()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    stopFly()
    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bodyVelocity.Velocity = Vector3.zero
    bodyVelocity.Parent = root
    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    bodyGyro.P = 90000
    bodyGyro.CFrame = Camera.CFrame
    bodyGyro.Parent = root
end

local function setFly(enabled)
    flyEnabled = enabled
    if flyEnabled then startFly() else stopFly() end
    if unlocked then updateButton(flyButton, "Super Fly  (F)", flyEnabled) end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not unlocked then return end
    if input.KeyCode == CONFIG.AimKey then
        aimEnabled = not aimEnabled
        updateButton(aimButton, "Soft Aim", aimEnabled)
    elseif input.KeyCode == CONFIG.FlyKey then
        setFly(not flyEnabled)
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    if flyEnabled then startFly() end
end)

RunService.RenderStepped:Connect(function()
    if fovCircle then
        local mouse = UserInputService:GetMouseLocation()
        fovCircle.Position = Vector2.new(mouse.X, mouse.Y)
        fovCircle.Radius = CONFIG.AimFOV
        fovCircle.Visible = unlocked and aimEnabled
    end

    if aimEnabled and unlocked then
        local _, targetPart = getClosestTarget()
        if targetPart then
            local desired = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
            Camera.CFrame = Camera.CFrame:Lerp(desired, math.clamp(CONFIG.AimSmoothness, 0.01, 1))
        end
    end

    if flyEnabled and bodyVelocity and bodyGyro then
        local direction = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end
        bodyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * CONFIG.FlySpeed or Vector3.zero
        bodyGyro.CFrame = Camera.CFrame
    end
end)

gui.Destroying:Connect(function()
    stopFly()
    if lowGfxEnabled then
        restoreGraphics()
        lowGfxEnabled = false
    end
    if fovCircle then pcall(function() fovCircle:Remove() end) end
end)

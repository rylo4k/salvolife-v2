-- salvolife.lua
-- Executor-side client GUI for Roblox Prison Life.
-- Client-side features only: soft aim, fly, and low graphics.
-- Executor APIs vary; the GUI falls back to CoreGui when gethui() is unavailable.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local CONFIG = {
    Key = "rylo4k",
    -- Place salvolife_bg.png in the executor's asset/workspace folder,
    -- or replace this with an uploaded Roblox image asset ID.
    BackgroundAssetId = "rbxassetid://0",
    AimKey = Enum.KeyCode.Q,
    FlyKey = Enum.KeyCode.F,
    AimFOV = 120,
    AimSmoothness = 0.16, -- lower = smoother/slower; higher = snappier
    AimTargetPart = "Head", -- "Head" or "HumanoidRootPart"
    AimLockPadding = 1.35, -- keeps the current target from flickering near the FOV edge
    FlySpeed = 65,
    VehicleFlySpeed = 90,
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
    Size = UDim2.fromOffset(340, 540),
    Position = UDim2.new(0, 30, 0.5, -270),
    BackgroundColor3 = Color3.fromRGB(12, 13, 18),
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
    ClipsDescendants = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, panel)
make("UIStroke", {Color = Color3.fromRGB(91, 94, 132), Thickness = 1.2, Transparency = 0.12}, panel)

-- Smooth panel open/close motion. The ScreenGui stays enabled so RightShift
-- can reopen the panel after it has been hidden.
local panelScale = make("UIScale", {Scale = 0.94}, panel)
local panelOpen = true
local panelAnimationId = 0
local panelHomePosition = panel.Position
panel.Position = panelHomePosition + UDim2.fromOffset(0, 14)

local function setPanelOpen(shouldOpen)
    panelOpen = shouldOpen
    panelAnimationId += 1
    local thisAnimation = panelAnimationId
    local duration = shouldOpen and 0.22 or 0.16
    local easing = shouldOpen and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad
    local direction = shouldOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In

    if shouldOpen then
        panel.Visible = true
        panelScale.Scale = 0.94
        panel.Position = panelHomePosition + UDim2.fromOffset(0, 14)
    end

    local tweenInfo = TweenInfo.new(duration, easing, direction)
    local scaleTween = TweenService:Create(panelScale, tweenInfo, {
        Scale = shouldOpen and 1 or 0.94,
    })
    local positionTween = TweenService:Create(panel, tweenInfo, {
        Position = shouldOpen and panelHomePosition or (panelHomePosition + UDim2.fromOffset(0, 14)),
    })
    scaleTween:Play()
    positionTween:Play()

    if not shouldOpen then
        scaleTween.Completed:Connect(function()
            if panelAnimationId == thisAnimation and not panelOpen then
                panel.Visible = false
            end
        end)
    end
end

task.defer(function()
    setPanelOpen(true)
end)

local backgroundImage = ""
if typeof(getcustomasset) == "function" then
    local ok, result = pcall(getcustomasset, "salvolife_bg.png")
    if ok and type(result) == "string" then backgroundImage = result end
end
if backgroundImage == "" then backgroundImage = CONFIG.BackgroundAssetId end

local backdrop = make("ImageLabel", {
    Name = "Backdrop",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundTransparency = 1,
    Image = backgroundImage,
    ImageColor3 = Color3.fromRGB(205, 205, 220),
    ImageTransparency = 0.34,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 0,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, backdrop)

local backdropShade = make("Frame", {
    Name = "BackdropShade",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(8, 9, 14),
    BackgroundTransparency = 0.20,
    BorderSizePixel = 0,
    ZIndex = 1,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, backdropShade)
make("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 25, 38)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 11, 17)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 6, 10)),
    }),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(1, 0.02),
    }),
}, backdropShade)

local accent = make("Frame", {
    Name = "AccentLine",
    Size = UDim2.new(1, -28, 0, 2),
    Position = UDim2.fromOffset(14, 88),
    BackgroundColor3 = Color3.fromRGB(132, 137, 218),
    BorderSizePixel = 0,
    ZIndex = 3,
}, panel)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, accent)

local title = make("TextLabel", {
    Size = UDim2.new(1, -28, 0, 34),
    Position = UDim2.fromOffset(14, 10),
    BackgroundTransparency = 1,
    Text = "SALVO  /  LIFE",
    TextColor3 = Color3.fromRGB(247, 247, 255),
    Font = Enum.Font.GothamBlack,
    TextSize = 21,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, panel)

local subtitle = make("TextLabel", {
    Size = UDim2.new(1, -28, 0, 18),
    Position = UDim2.fromOffset(15, 43),
    BackgroundTransparency = 1,
    Text = "PRISON LIFE  /  CLIENT HUB",
    TextColor3 = Color3.fromRGB(166, 169, 195),
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, panel)

local profileLine = make("TextLabel", {
    Size = UDim2.new(1, -28, 0, 17),
    Position = UDim2.fromOffset(15, 64),
    BackgroundTransparency = 1,
    Text = "SESSION  /  " .. string.upper(LocalPlayer.DisplayName),
    TextColor3 = Color3.fromRGB(133, 139, 165),
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, panel)

local livePill = make("TextLabel", {
    Size = UDim2.fromOffset(54, 20),
    Position = UDim2.new(1, -68, 0, 15),
    BackgroundColor3 = Color3.fromRGB(37, 65, 58),
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    Text = "READY",
    TextColor3 = Color3.fromRGB(160, 235, 197),
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    ZIndex = 3,
}, panel)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, livePill)

local content = make("ScrollingFrame", {
    Size = UDim2.new(1, -24, 1, -130),
    Position = UDim2.fromOffset(12, 102),
    BackgroundColor3 = Color3.fromRGB(12, 13, 20),
    BackgroundTransparency = 0.20,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ZIndex = 2,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, content)
make("UIStroke", {Color = Color3.fromRGB(82, 86, 117), Transparency = 0.72, Thickness = 1}, content)
make("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingBottom = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
}, content)
make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, content)

local footer = make("TextLabel", {
    Name = "Footer",
    Size = UDim2.new(1, -28, 0, 18),
    Position = UDim2.new(0, 14, 1, -23),
    BackgroundTransparency = 1,
    Text = "Q  AIM     F  FLY     RIGHTSHIFT  HIDE",
    TextColor3 = Color3.fromRGB(137, 141, 166),
    Font = Enum.Font.GothamMedium,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 3,
}, panel)

local status = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundTransparency = 1,
    Text = "ACCESS KEY REQUIRED",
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
local controlsByTab = {Aim = {}, Player = {}, Movement = {}, Visuals = {}, Misc = {}}
local unlocked = false
local aimEnabled = false
local flyEnabled = false
local vehicleFlyEnabled = false
local lowGfxEnabled = false
local savedPosition = nil
local previousPosition = nil
local teamCheckEnabled = CONFIG.TeamCheck
local fovCircle
local graphicsSnapshot = nil
local lockedAimTarget = nil
local speedEnabled = false
local jumpEnabled = false
local noclipEnabled = false
local infiniteJumpEnabled = false
local playerEspEnabled = false
local savedWalkSpeed = nil
local savedWalkHumanoid = nil
local savedJumpPower = nil
local savedJumpHeight = nil
local savedUseJumpPower = nil
local savedJumpHumanoid = nil
local collisionSnapshot = {}
local espObjects = {}

-- Forward declarations: callbacks below must close over these locals.
local aimButton, flyButton, vehicleFlyButton, savePositionButton, returnPositionButton, gfxButton, teamButton
local speedButton, jumpButton, noclipButton, infiniteJumpButton, espButton, teleportButton
local startFly, stopFly, startVehicleFly, stopVehicleFly, setFly

local function setStatus(text, color)
    status.Text = text
    status.TextColor3 = color or Color3.fromRGB(170, 175, 190)
end

local function getTabForControl(label)
    if label == "Soft Aim" or label == "Team Check" then return "Aim" end
    if label == "Player ESP" or label == "Teleport to Nearest Player" then return "Player" end
    if label == "Low Graphics" then return "Visuals" end
    if label == "Super Fly  (F)" or label == "Vehicle Fly" or label == "Speed Boost"
        or label == "Jump Boost" or label == "Noclip" or label == "Infinite Jump"
        or label == "Save Position" or label == "Return to Saved Position" then
        return "Movement"
    end
    return "Misc"
end

local function addButton(label, order, callback)
    local button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Color3.fromRGB(31, 33, 47),
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
        Text = label,
        TextColor3 = Color3.fromRGB(220, 222, 235),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        LayoutOrder = order,
        Visible = false,
    }, content)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, button)
    make("UIStroke", {Color = Color3.fromRGB(92, 96, 132), Transparency = 0.76, Thickness = 1}, button)
    button.MouseButton1Click:Connect(callback)
    table.insert(controls, button)
    table.insert(controlsByTab[getTabForControl(label)], button)
    return button
end

local function updateButton(button, label, enabled)
    button.Text = label .. (enabled and "  [ON]" or "  [OFF]")
    button.BackgroundColor3 = enabled and Color3.fromRGB(47, 82, 73) or Color3.fromRGB(31, 33, 47)
end

-- Adjustable aim FOV control (mouse and touch).
local FOV_MIN, FOV_MAX = 40, 400
local fovDragging = false
local fovLabel = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 20),
    BackgroundTransparency = 1,
    Text = "Aim FOV: " .. tostring(CONFIG.AimFOV),
    TextColor3 = Color3.fromRGB(190, 193, 210),
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    LayoutOrder = 4,
    Visible = false,
}, content)
local fovBar = make("TextButton", {
    Size = UDim2.new(1, 0, 0, 18),
    BackgroundColor3 = Color3.fromRGB(38, 40, 52),
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    LayoutOrder = 5,
    Visible = false,
}, content)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, fovBar)
local fovFill = make("Frame", {
    Size = UDim2.new((CONFIG.AimFOV - FOV_MIN) / (FOV_MAX - FOV_MIN), 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(111, 117, 185),
    BorderSizePixel = 0,
}, fovBar)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, fovFill)
local fovKnob = make("Frame", {
    Size = UDim2.fromOffset(12, 12),
    Position = UDim2.new((CONFIG.AimFOV - FOV_MIN) / (FOV_MAX - FOV_MIN), -6, 0.5, -6),
    BackgroundColor3 = Color3.fromRGB(238, 239, 248),
    BorderSizePixel = 0,
    ZIndex = 2,
}, fovBar)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, fovKnob)

local function setAimFOV(value)
    CONFIG.AimFOV = math.clamp(math.floor(value + 0.5), FOV_MIN, FOV_MAX)
    local scale = (CONFIG.AimFOV - FOV_MIN) / (FOV_MAX - FOV_MIN)
    fovLabel.Text = "Aim FOV: " .. tostring(CONFIG.AimFOV)
    fovFill.Size = UDim2.new(scale, 0, 1, 0)
    fovKnob.Position = UDim2.new(scale, -6, 0.5, -6)
    if fovCircle then fovCircle.Radius = CONFIG.AimFOV end
end

local function setAimFOVFromInput(input)
    local width = math.max(fovBar.AbsoluteSize.X, 1)
    local scale = math.clamp((input.Position.X - fovBar.AbsolutePosition.X) / width, 0, 1)
    setAimFOV(FOV_MIN + scale * (FOV_MAX - FOV_MIN))
end

fovBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fovDragging = true
        setAimFOVFromInput(input)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if fovDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        setAimFOVFromInput(input)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fovDragging = false
    end
end)

-- Category tabs: controls remain alive while their page is hidden.
local tabBar = make("Frame", {
    Name = "TabBar",
    Size = UDim2.new(1, 0, 0, 30),
    BackgroundTransparency = 1,
    LayoutOrder = 3,
    Visible = false,
}, content)
local tabLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)
local tabButtons = {}
local activeTab = nil
local tabNames = {"Aim", "Player", "Movement", "Visuals"}

local function tweenTabItem(item)
    if not item then return end
    local goals = {}
    if item:IsA("TextButton") or item:IsA("TextLabel") or item:IsA("TextBox") then
        local targetTextTransparency = item.TextTransparency
        item.TextTransparency = 1
        goals.TextTransparency = targetTextTransparency
    end
    if item:IsA("GuiObject") then
        local targetBackgroundTransparency = item.BackgroundTransparency
        item.BackgroundTransparency = 1
        goals.BackgroundTransparency = targetBackgroundTransparency
    end
    if next(goals) then
        TweenService:Create(item, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
    end
end

local function selectTab(tabName)
    if activeTab == tabName then return end
    activeTab = tabName
    for name, list in pairs(controlsByTab) do
        for _, control in ipairs(list) do
            local show = name == tabName
            control.Visible = show
            if show then tweenTabItem(control) end
        end
    end

    local showAimControls = tabName == "Aim"
    fovLabel.Visible = showAimControls
    fovBar.Visible = showAimControls
    if showAimControls then
        tweenTabItem(fovLabel)
        tweenTabItem(fovBar)
        fovFill.BackgroundTransparency = 1
        fovKnob.BackgroundTransparency = 1
        TweenService:Create(fovFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
        TweenService:Create(fovKnob, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
    end

    for name, button in pairs(tabButtons) do
        local selected = name == tabName
        TweenService:Create(button, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = selected and Color3.fromRGB(83, 87, 135) or Color3.fromRGB(34, 36, 47),
            TextColor3 = selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 193, 210),
        }):Play()
    end
end

for index, tabName in ipairs(tabNames) do
    local tabButton = make("TextButton", {
        Name = tabName .. "Tab",
        Size = UDim2.new(0, 70, 1, 0),
        BackgroundColor3 = Color3.fromRGB(34, 36, 47),
        BorderSizePixel = 0,
        Text = tabName,
        TextColor3 = Color3.fromRGB(190, 193, 210),
        Font = Enum.Font.GothamMedium,
        TextSize = 9,
        LayoutOrder = index,
        AutoButtonColor = true,
    }, tabBar)
    make("UICorner", {CornerRadius = UDim.new(0, 5)}, tabButton)
    tabButton.MouseButton1Click:Connect(function() selectTab(tabName) end)
    tabButtons[tabName] = tabButton
end

aimButton = addButton("Soft Aim", 5, function()
    aimEnabled = not aimEnabled
    lockedAimTarget = nil
    updateButton(aimButton, "Soft Aim", aimEnabled)
end)
flyButton = addButton("Super Fly  (F)", 6, function()
    setFly(not flyEnabled)
end)

vehicleFlyButton = addButton("Vehicle Fly", 7, function()
    vehicleFlyEnabled = not vehicleFlyEnabled
    if vehicleFlyEnabled then
        startVehicleFly()
    else
        stopVehicleFly()
    end
    updateButton(vehicleFlyButton, "Vehicle Fly", vehicleFlyEnabled)
end)

savePositionButton = addButton("Save Position", 8, function()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then
        savedPosition = root.CFrame
        setStatus("Position saved", Color3.fromRGB(115, 210, 155))
    else
        setStatus("Character not ready", Color3.fromRGB(230, 175, 105))
    end
end)

returnPositionButton = addButton("Return to Saved Position", 9, function()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and savedPosition then
        previousPosition = root.CFrame
        root.CFrame = savedPosition
        setStatus("Returned to saved position", Color3.fromRGB(115, 210, 155))
    elseif not savedPosition then
        setStatus("No saved position", Color3.fromRGB(230, 175, 105))
    end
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

gfxButton = addButton("Low Graphics", 10, function()
    lowGfxEnabled = not lowGfxEnabled
    if lowGfxEnabled then
        applyLowGraphics()
    else
        restoreGraphics()
    end
    updateButton(gfxButton, "Low Graphics", lowGfxEnabled)
end)
teamButton = addButton("Team Check", 11, function()
    teamCheckEnabled = not teamCheckEnabled
    updateButton(teamButton, "Team Check", teamCheckEnabled)
end)

local function getLocalHumanoid()
    local character = LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function setSpeed(enabled)
    speedEnabled = enabled
    local humanoid = getLocalHumanoid()
    if humanoid then
        if enabled then
            if savedWalkHumanoid ~= humanoid then
                savedWalkHumanoid = humanoid
                savedWalkSpeed = humanoid.WalkSpeed
            end
            humanoid.WalkSpeed = 32
        else
            if savedWalkHumanoid and savedWalkHumanoid.Parent then
                savedWalkHumanoid.WalkSpeed = savedWalkSpeed or 16
            end
            savedWalkSpeed = nil
            savedWalkHumanoid = nil
        end
    end
    if speedButton then updateButton(speedButton, "Speed Boost", speedEnabled) end
end

local function setJump(enabled)
    jumpEnabled = enabled
    local humanoid = getLocalHumanoid()
    if humanoid then
        if enabled then
            if savedJumpHumanoid ~= humanoid then
                savedJumpHumanoid = humanoid
                savedUseJumpPower = humanoid.UseJumpPower
                savedJumpPower = humanoid.JumpPower
                savedJumpHeight = humanoid.JumpHeight
            end
            humanoid.UseJumpPower = true
            humanoid.JumpPower = 85
        else
            if savedJumpHumanoid and savedJumpHumanoid.Parent then
                savedJumpHumanoid.UseJumpPower = savedUseJumpPower
                savedJumpHumanoid.JumpPower = savedJumpPower or 50
                savedJumpHumanoid.JumpHeight = savedJumpHeight or 7.2
            end
            savedJumpPower = nil
            savedJumpHeight = nil
            savedUseJumpPower = nil
            savedJumpHumanoid = nil
        end
    end
    if jumpButton then updateButton(jumpButton, "Jump Boost", jumpEnabled) end
end

local function clearEsp()
    for player, billboard in pairs(espObjects) do
        if billboard then billboard:Destroy() end
        espObjects[player] = nil
    end
end

local function addEsp(player)
    if player == LocalPlayer or espObjects[player] then return end
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head then return end
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "SalvoPlayerESP"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(150, 30)
    billboard.StudsOffset = Vector3.new(0, 2.4, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = head
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextStrokeTransparency = 0.35
    label.Text = player.DisplayName .. "  [" .. player.Name .. "]"
    label.TextColor3 = (player.Team and player.Team.TeamColor.Color) or Color3.fromRGB(235, 235, 235)
    label.Parent = billboard
    espObjects[player] = billboard
end

local function setEsp(enabled)
    playerEspEnabled = enabled
    if enabled then
        for _, player in ipairs(Players:GetPlayers()) do addEsp(player) end
    else
        clearEsp()
    end
    if espButton then updateButton(espButton, "Player ESP", playerEspEnabled) end
end

speedButton = addButton("Speed Boost", 12, function() setSpeed(not speedEnabled) end)
jumpButton = addButton("Jump Boost", 13, function() setJump(not jumpEnabled) end)
noclipButton = addButton("Noclip", 14, function()
    noclipEnabled = not noclipEnabled
    if not noclipEnabled then
        for part, oldValue in pairs(collisionSnapshot) do
            if part and part.Parent then part.CanCollide = oldValue end
        end
        table.clear(collisionSnapshot)
    end
    updateButton(noclipButton, "Noclip", noclipEnabled)
end)
infiniteJumpButton = addButton("Infinite Jump", 15, function()
    infiniteJumpEnabled = not infiniteJumpEnabled
    updateButton(infiniteJumpButton, "Infinite Jump", infiniteJumpEnabled)
end)
espButton = addButton("Player ESP", 16, function() setEsp(not playerEspEnabled) end)
teleportButton = addButton("Teleport to Nearest Player", 17, function()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then setStatus("Character not ready", Color3.fromRGB(230, 175, 105)); return end
    local nearestRoot, nearestDistance
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local targetCharacter = player.Character
            local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
            local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
            if targetRoot and targetHumanoid and targetHumanoid.Health > 0 then
                local distance = (targetRoot.Position - root.Position).Magnitude
                if not nearestDistance or distance < nearestDistance then
                    nearestRoot, nearestDistance = targetRoot, distance
                end
            end
        end
    end
    if nearestRoot then
        root.CFrame = nearestRoot.CFrame * CFrame.new(0, 0, 4)
        setStatus("Teleported near " .. nearestRoot.Parent.Name, Color3.fromRGB(115, 210, 155))
    else
        setStatus("No available players", Color3.fromRGB(230, 175, 105))
    end
end)

unlock.MouseButton1Click:Connect(function()
    if keyBox.Text ~= CONFIG.Key then
        setStatus("Incorrect key", Color3.fromRGB(230, 105, 105))
        return
    end
    unlocked = true
    livePill.Text = "ONLINE"
    livePill.BackgroundColor3 = Color3.fromRGB(37, 65, 58)
    keyBox.Visible = false
    unlock.Visible = false
    setStatus("Loaded  |  RightShift: Toggle GUI", Color3.fromRGB(115, 210, 155))
    tabBar.Visible = true
    selectTab("Aim")
    updateButton(aimButton, "Soft Aim", aimEnabled)
    updateButton(flyButton, "Super Fly  (F)", flyEnabled)
    updateButton(vehicleFlyButton, "Vehicle Fly", vehicleFlyEnabled)
    updateButton(gfxButton, "Low Graphics", lowGfxEnabled)
    updateButton(teamButton, "Team Check", teamCheckEnabled)
    updateButton(speedButton, "Speed Boost", speedEnabled)
    updateButton(jumpButton, "Jump Boost", jumpEnabled)
    updateButton(noclipButton, "Noclip", noclipEnabled)
    updateButton(infiniteJumpButton, "Infinite Jump", infiniteJumpEnabled)
    updateButton(espButton, "Player ESP", playerEspEnabled)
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
    local partName = CONFIG.AimTargetPart
    local part = character:FindFirstChild(partName)
        or character:FindFirstChild("Head")
        or character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not part then return end
    return character, humanoid, part
end

local function isVisible(character, part)
    if not CONFIG.VisibleCheck then return true end
    local camera = Workspace.CurrentCamera
    if not camera then return false end

    local origin = camera.CFrame.Position
    local direction = part.Position - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character, camera}
    local result = Workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(character)
end

local function isEligibleTarget(player, fovMultiplier)
    if not player or player == LocalPlayer then return false end
    if teamCheckEnabled and player.Team == LocalPlayer.Team then return false end

    local character, _, part = getCharacterParts(player)
    if not character or not isVisible(character, part) then return false end

    local camera = Workspace.CurrentCamera
    if not camera then return false end
    local screenPos, onScreen = camera:WorldToScreenPoint(part.Position)
    if not onScreen or screenPos.Z <= 0 then return false end

    local mousePos = UserInputService:GetMouseLocation()
    local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
    local limit = CONFIG.AimFOV * (fovMultiplier or 1)
    if distance > limit then return false end
    return true, part, distance
end

local function getClosestTarget()
    local bestPlayer, bestPart, bestDistance = nil, nil, CONFIG.AimFOV

    for _, player in ipairs(Players:GetPlayers()) do
        local valid, part, distance = isEligibleTarget(player, 1)
        if valid and distance < bestDistance then
            bestDistance = distance
            bestPlayer = player
            bestPart = part
        end
    end
    return bestPlayer, bestPart
end

local function getLockedTarget()
    -- Keep the current target while it remains valid, preventing rapid switching
    -- when two players are close together or the mouse jitters around the FOV edge.
    if lockedAimTarget then
        local valid, part = isEligibleTarget(lockedAimTarget, CONFIG.AimLockPadding)
        if valid then
            return lockedAimTarget, part
        end
        lockedAimTarget = nil
    end

    local player, part = getClosestTarget()
    lockedAimTarget = player
    return player, part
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
    if not root then return false end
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
    return true
end

-- Vehicle flight applies movement to the assembly of the vehicle currently occupied.
local vehicleVelocity, vehicleGyro
local function getCurrentVehicleRoot()
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local seat = humanoid and humanoid.SeatPart
    if not seat or not seat:IsA("BasePart") then return nil end
    local model = seat:FindFirstAncestorOfClass("Model")
    if model then
        return model.PrimaryPart or seat.AssemblyRootPart or seat
    end
    return seat.AssemblyRootPart or seat
end

stopVehicleFly = function()
    if vehicleVelocity then vehicleVelocity:Destroy(); vehicleVelocity = nil end
    if vehicleGyro then vehicleGyro:Destroy(); vehicleGyro = nil end
end

startVehicleFly = function()
    local root = getCurrentVehicleRoot()
    if not root then
        vehicleFlyEnabled = false
        setStatus("Sit in a vehicle first", Color3.fromRGB(230, 175, 105))
        return
    end
    stopVehicleFly()
    vehicleVelocity = Instance.new("BodyVelocity")
    vehicleVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    vehicleVelocity.Velocity = Vector3.zero
    vehicleVelocity.Parent = root

    vehicleGyro = Instance.new("BodyGyro")
    vehicleGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    vehicleGyro.P = 90000
    vehicleGyro.CFrame = Camera.CFrame
    vehicleGyro.Parent = root
end

setFly = function(enabled)
    if enabled then
        flyEnabled = startFly() == true
        if not flyEnabled then
            setStatus("Character not ready", Color3.fromRGB(230, 175, 105))
        end
    else
        flyEnabled = false
        stopFly()
    end
    if unlocked then updateButton(flyButton, "Super Fly  (F)", flyEnabled) end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if input.KeyCode == Enum.KeyCode.RightShift then
        if unlocked then setPanelOpen(not panelOpen) end
        return
    end
    if processed or not unlocked then return end
    if input.KeyCode == CONFIG.AimKey then
        aimEnabled = not aimEnabled
        lockedAimTarget = nil
            updateButton(aimButton, "Soft Aim", aimEnabled)
    elseif input.KeyCode == CONFIG.FlyKey then
        setFly(not flyEnabled)
    end
end)

UserInputService.JumpRequest:Connect(function()
    if infiniteJumpEnabled and unlocked then
        local humanoid = getLocalHumanoid()
        if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

local espCharacterConnections = {}
local function watchPlayerForEsp(player)
    if player == LocalPlayer or espCharacterConnections[player] then return end
    espCharacterConnections[player] = player.CharacterAdded:Connect(function()
        if espObjects[player] then espObjects[player]:Destroy(); espObjects[player] = nil end
        if playerEspEnabled then task.wait(0.25); addEsp(player) end
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    watchPlayerForEsp(player)
end
Players.PlayerAdded:Connect(watchPlayerForEsp)
Players.PlayerRemoving:Connect(function(player)
    if espCharacterConnections[player] then
        espCharacterConnections[player]:Disconnect()
        espCharacterConnections[player] = nil
    end
    if espObjects[player] then espObjects[player]:Destroy(); espObjects[player] = nil end
end)

LocalPlayer.CharacterAdded:Connect(function()
    stopVehicleFly()
    for part, oldValue in pairs(collisionSnapshot) do
        if part and part.Parent then part.CanCollide = oldValue end
    end
    table.clear(collisionSnapshot)
    task.wait(0.5)
    if flyEnabled and not startFly() then
        flyEnabled = false
        if unlocked then updateButton(flyButton, "Super Fly  (F)", false) end
    end
    if speedEnabled then setSpeed(true) end
    if jumpEnabled then setJump(true) end
    if playerEspEnabled then
        for _, player in ipairs(Players:GetPlayers()) do addEsp(player) end
    end
end)

RunService.RenderStepped:Connect(function(deltaTime)
    Camera = Workspace.CurrentCamera or Camera
    if fovCircle then
        local mouse = UserInputService:GetMouseLocation()
        fovCircle.Position = Vector2.new(mouse.X, mouse.Y)
        fovCircle.Radius = CONFIG.AimFOV
        fovCircle.Visible = unlocked and aimEnabled
    end

    if aimEnabled and unlocked and Camera then
        local _, targetPart = getLockedTarget()
        if targetPart then
            local desired = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
            -- Frame-rate-independent smoothing; larger values track more aggressively.
            local response = math.clamp(CONFIG.AimSmoothness, 0.01, 1) * 60
            local alpha = 1 - math.exp(-response * deltaTime)
            Camera.CFrame = Camera.CFrame:Lerp(desired, alpha)
        end
    else
        lockedAimTarget = nil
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

    if noclipEnabled and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                if collisionSnapshot[part] == nil then collisionSnapshot[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
    end

    if vehicleFlyEnabled then
        local currentRoot = getCurrentVehicleRoot()
        if not currentRoot then
            stopVehicleFly()
            vehicleFlyEnabled = false
            if unlocked and vehicleFlyButton then
                updateButton(vehicleFlyButton, "Vehicle Fly", false)
            end
        else
            if not vehicleVelocity or vehicleVelocity.Parent ~= currentRoot then
                startVehicleFly()
            end
            if vehicleVelocity and vehicleGyro then
                local direction = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += Camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= Camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += Camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= Camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end
                vehicleVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * CONFIG.VehicleFlySpeed or Vector3.zero
                vehicleGyro.CFrame = Camera.CFrame
            end
        end
    end
end)

gui.Destroying:Connect(function()
    stopFly()
    stopVehicleFly()
    if speedEnabled then setSpeed(false) end
    if jumpEnabled then setJump(false) end
    noclipEnabled = false
    for part, oldValue in pairs(collisionSnapshot) do
        if part and part.Parent then part.CanCollide = oldValue end
    end
    table.clear(collisionSnapshot)
    setEsp(false)
    if lowGfxEnabled then
        restoreGraphics()
        lowGfxEnabled = false
    end
    if fovCircle then pcall(function() fovCircle:Remove() end) end
end)

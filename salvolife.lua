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
    Size = UDim2.fromOffset(290, 470),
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
local vehicleFlyEnabled = false
local lowGfxEnabled = false
local savedPosition = nil
local previousPosition = nil
local teamCheckEnabled = CONFIG.TeamCheck
local fovCircle
local graphicsSnapshot = nil

-- Forward declarations: callbacks below must close over these locals.
local aimButton, flyButton, vehicleFlyButton, savePositionButton, returnPositionButton, gfxButton, teamButton
local startFly, stopFly, startVehicleFly, stopVehicleFly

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

vehicleFlyButton = addButton("Vehicle Fly", 5, function()
    vehicleFlyEnabled = not vehicleFlyEnabled
    if vehicleFlyEnabled then
        startVehicleFly()
    else
        stopVehicleFly()
    end
    updateButton(vehicleFlyButton, "Vehicle Fly", vehicleFlyEnabled)
end)

savePositionButton = addButton("Save Position", 6, function()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then
        savedPosition = root.CFrame
        setStatus("Position saved", Color3.fromRGB(115, 210, 155))
    else
        setStatus("Character not ready", Color3.fromRGB(230, 175, 105))
    end
end)

returnPositionButton = addButton("Return to Saved Position", 7, function()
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

    for _,

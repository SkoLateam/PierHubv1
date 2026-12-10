
-- GREAT HUB | ANIMATED MANGA EDITION
-- Place this LocalScript in StarterPlayerScripts
-- Designed for your own Roblox experience.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local KEYS = {
    "GRE4THUB-ABCD-1234-WXYZ",
    "GRE4THUB-EFGH-5678-QWER",
    "GRE4THUB-IJKL-9012-ASDF",
    "GRE4THUB-MNOP-3456-ZXCV"
}

local GETKEY_URL = "https://your-getkey-page.example"
local KEY_DURATION = 24 * 60 * 60

local COLORS = {
    Background = Color3.fromRGB(10, 12, 20),
    Panel = Color3.fromRGB(22, 26, 40),
    Panel2 = Color3.fromRGB(32, 39, 58),
    White = Color3.fromRGB(245, 247, 255),
    Blue = Color3.fromRGB(125, 155, 255),
    Cyan = Color3.fromRGB(100, 220, 255),
    Red = Color3.fromRGB(255, 83, 105),
    Green = Color3.fromRGB(100, 235, 155)
}

local function tween(object, duration, properties)
    local info = TweenInfo.new(
        duration,
        Enum.EasingStyle.Quint,
        Enum.EasingDirection.Out
    )
    local animation = TweenService:Create(object, info, properties)
    animation:Play()
    return animation
end

local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
end

local function stroke(object, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 2
    s.Parent = object
    return s
end

local function label(parent, text, size, position, font, color)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size = size
    t.Position = position
    t.Font = font or Enum.Font.GothamBold
    t.Text = text
    t.TextColor3 = color or COLORS.White
    t.TextSize = 14
    t.TextWrapped = true
    t.Parent = parent
    return t
end

local function button(parent, text, position, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -30, 0, 43)
    b.Position = position
    b.BackgroundColor3 = color or COLORS.Blue
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBlack
    b.TextSize = 13
    b.AutoButtonColor = false
    b.Parent = parent

    corner(b, 9)
    stroke(b, Color3.fromRGB(255, 255, 255), 1)

    b.MouseEnter:Connect(function()
        tween(b, 0.18, {
            BackgroundColor3 = Color3.fromRGB(155, 180, 255)
        })
    end)

    b.MouseLeave:Connect(function()
        tween(b, 0.18, {
            BackgroundColor3 = color or COLORS.Blue
        })
    end)

    return b
end

-- Main GUI
local Gui = Instance.new("ScreenGui")
Gui.Name = "GreatHubManga"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(360, 420)
Main.Position = UDim2.new(0.5, -180, 0.5, -210)
Main.BackgroundColor3 = COLORS.Background
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Parent = Gui

corner(Main, 14)
stroke(Main, COLORS.Blue, 2)

local Scale = Instance.new("UIScale")
Scale.Scale = 0.85
Scale.Parent = Main

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 54)
Header.BackgroundColor3 = COLORS.Panel2
Header.BorderSizePixel = 0
Header.Parent = Main

label(Header, "✦ GREAT HUB", UDim2.new(0.65, 0, 1, 0),
    UDim2.fromOffset(15, 0), Enum.Font.GothamBlack, COLORS.White)

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(35, 35)
Close.Position = UDim2.new(1, -43, 0, 9)
Close.BackgroundColor3 = COLORS.Red
Close.Text = "X"
Close.TextColor3 = COLORS.White
Close.Font = Enum.Font.GothamBlack
Close.TextSize = 17
Close.Parent = Header
corner(Close, 8)

local Minimize = Instance.new("TextButton")
Minimize.Size = UDim2.fromOffset(35, 35)
Minimize.Position = UDim2.new(1, -84, 0, 9)
Minimize.BackgroundColor3 = COLORS.Panel
Minimize.Text = "−"
Minimize.TextColor3 = COLORS.White
Minimize.Font = Enum.Font.GothamBlack
Minimize.TextSize = 22
Minimize.Parent = Header
corner(Minimize, 8)

-- Animated background decoration
local Decoration = Instance.new("Frame")
Decoration.Size = UDim2.fromOffset(100, 100)
Decoration.Position = UDim2.new(1, -45, 1, -45)
Decoration.BackgroundColor3 = COLORS.Blue
Decoration.BackgroundTransparency = 0.85
Decoration.Rotation = 45
Decoration.Parent = Main
corner(Decoration, 15)

task.spawn(function()
    while Gui.Parent do
        tween(Decoration, 2, {Rotation = Decoration.Rotation + 90})
        task.wait(2)
    end
end)

-- Loading panel
local Loading = Instance.new("Frame")
Loading.Size = UDim2.new(1, 0, 1, -54)
Loading.Position = UDim2.fromOffset(0, 54)
Loading.BackgroundColor3 = COLORS.Background
Loading.Parent = Main

local LoadingTitle = label(
    Loading, "SYSTEM INITIALIZING",
    UDim2.new(1, -30, 0, 40),
    UDim2.fromOffset(15, 110),
    Enum.Font.GothamBlack, COLORS.Cyan
)
LoadingTitle.TextSize = 20

local LoadingBar = Instance.new("Frame")
LoadingBar.Size = UDim2.new(1, -50, 0, 9)
LoadingBar.Position = UDim2.fromOffset(25, 190)
LoadingBar.BackgroundColor3 = COLORS.Panel2
LoadingBar.Parent = Loading
corner(LoadingBar, 10)

local Fill = Instance.new("Frame")
Fill.Size = UDim2.new(0, 0, 1, 0)
Fill.BackgroundColor3 = COLORS.Blue
Fill.Parent = LoadingBar
corner(Fill, 10)

local LoadingText = label(
    Loading, "Preparing GreatHub...",
    UDim2.new(1, -30, 0, 25),
    UDim2.fromOffset(15, 215),
    Enum.Font.Gotham, COLORS.White
)

-- Key panel
local KeyPanel = Instance.new("Frame")
KeyPanel.Size = UDim2.new(1, 0, 1, -54)
KeyPanel.Position = UDim2.fromOffset(0, 54)
KeyPanel.BackgroundTransparency = 1
KeyPanel.Visible = false
KeyPanel.Parent = Main

label(KeyPanel, "WELCOME TO THE NEXT LEVEL",
    UDim2.new(1, -30, 0, 34),
    UDim2.fromOffset(15, 18),
    Enum.Font.GothamBlack, COLORS.Cyan)

local Subtitle = label(KeyPanel,
    "Complete your access verification.",
    UDim2.new(1, -30, 0, 25),
    UDim2.fromOffset(15, 53),
    Enum.Font.Gotham, COLORS.White)

local KeyBox = Instance.new("TextBox")
KeyBox.Size = UDim2.new(1, -30, 0, 45)
KeyBox.Position = UDim2.fromOffset(15, 100)
KeyBox.BackgroundColor3 = COLORS.Panel
KeyBox.TextColor3 = COLORS.White
KeyBox.PlaceholderText = "Enter your GreatHub key..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(140, 145, 160)
KeyBox.Text = ""
KeyBox.ClearTextOnFocus = false
KeyBox.Font = Enum.Font.GothamBold
KeyBox.TextSize = 12
KeyBox.Parent = KeyPanel
corner(KeyBox, 8)
stroke(KeyBox, COLORS.Blue, 1)

local GetKey = button(KeyPanel, "↗  GET ACCESS KEY",
    UDim2.fromOffset(15, 160), COLORS.Panel2)

local Verify = button(KeyPanel, "✓  VERIFY KEY",
    UDim2.fromOffset(15, 212), COLORS.Blue)

local Message = label(KeyPanel, "SYSTEM READY",
    UDim2.new(1, -30, 0, 30),
    UDim2.fromOffset(15, 268),
    Enum.Font.GothamBold, COLORS.Cyan)

Message.TextSize = 11

-- Dashboard
local Dashboard = Instance.new("Frame")
Dashboard.Size = UDim2.new(1, 0, 1, -54)
Dashboard.Position = UDim2.fromOffset(0, 54)
Dashboard.BackgroundTransparency = 1
Dashboard.Visible = false
Dashboard.Parent = Main

label(Dashboard, "ACCESS GRANTED ✦",
    UDim2.new(1, -30, 0, 40),
    UDim2.fromOffset(15, 25),
    Enum.Font.GothamBlack, COLORS.Green).TextSize = 22

label(Dashboard, "Welcome to GreatHub.",
    UDim2.new(1, -30, 0, 25),
    UDim2.fromOffset(15, 68),
    Enum.Font.Gotham, COLORS.White)

local Status = label(Dashboard, "● SYSTEM ONLINE",
    UDim2.new(1, -30, 0, 25),
    UDim2.fromOffset(15, 120),
    Enum.Font.GothamBold, COLORS.Cyan)

local TimerLabel = label(Dashboard, "KEY TIME: 24:00:00",
    UDim2.new(1, -30, 0, 30),
    UDim2.fromOffset(15, 155),
    Enum.Font.GothamBlack, COLORS.White)
TimerLabel.TextSize = 17

local FeaturePanel = Instance.new("Frame")
FeaturePanel.Size = UDim2.new(1, -30, 0, 100)
FeaturePanel.Position = UDim2.fromOffset(15, 200)
FeaturePanel.BackgroundColor3 = COLORS.Panel
FeaturePanel.Parent = Dashboard
corner(FeaturePanel, 10)
stroke(FeaturePanel, COLORS.Blue, 1)

label(FeaturePanel, "MANGA SYSTEM",
    UDim2.new(1, -20, 0, 25),
    UDim2.fromOffset(10, 10),
    Enum.Font.GothamBlack, COLORS.Cyan)

label(FeaturePanel, "Animated interface loaded.\nGreatHub access session is active.",
    UDim2.new(1, -20, 0, 48),
    UDim2.fromOffset(10, 38),
    Enum.Font.Gotham, COLORS.White)

-- Intro animation
tween(Scale, 0.5, {Scale = 1})

task.spawn(function()
    for i = 1, 100 do
        Fill.Size = UDim2.new(i / 100, 0, 1, 0)
        LoadingText.Text = "Loading modules... " .. i .. "%"
        task.wait(0.018)
    end

    Loading.Visible = false
    KeyPanel.Visible = true
    KeyPanel.Position = UDim2.fromOffset(0, 75)
    tween(KeyPanel, 0.4, {
        Position = UDim2.fromOffset(0, 54)
    })
end)

-- Key verification
local sessionExpiry = nil
local function verifyKey()
    local input = string.upper(KeyBox.Text:gsub("%s+", ""))
    local valid = false

    for _, key in ipairs(KEYS) do
        if input == key then
            valid = true
            break
        end
    end

    if not valid then
        Message.Text = "✕ INVALID ACCESS KEY"
        Message.TextColor3 = COLORS.Red
        tween(KeyBox, 0.1, {BackgroundColor3 = Color3.fromRGB(75, 25, 35)})
        task.wait(0.2)
        tween(KeyBox, 0.2, {BackgroundColor3 = COLORS.Panel})
        return
    end

    sessionExpiry = os.time() + KEY_DURATION
    Message.Text = "✓ ACCESS VERIFIED"
    Message.TextColor3 = COLORS.Green

    task.wait(0.4)
    KeyPanel.Visible = false
    Dashboard.Visible = true
    Dashboard.Position = UDim2.fromOffset(0, 75)
    tween(Dashboard, 0.45, {
        Position = UDim2.fromOffset(0, 54)
    })
end

Verify.MouseButton1Click:Connect(verifyKey)

GetKey.MouseButton1Click:Connect(function()
    Message.Text = "Get your key from the GreatHub website."
    Message.TextColor3 = COLORS.Cyan
    KeyBox.Text = GETKEY_URL
end)

-- Session countdown
RunService.Heartbeat:Connect(function()
    if not sessionExpiry or not Dashboard.Visible then
        return
    end

    local remaining = math.max(0, sessionExpiry - os.time())
    local hours = math.floor(remaining / 3600)
    local minutes = math.floor((remaining % 3600) / 60)
    local seconds = remaining % 60

    TimerLabel.Text = string.format(
        "KEY TIME: %02d:%02d:%02d",
        hours, minutes, seconds
    )

    if remaining <= 0 then
        Dashboard.Visible = false
        KeyPanel.Visible = true
        sessionExpiry = nil
        Message.Text = "KEY EXPIRED — VERIFY AGAIN"
        Message.TextColor3 = COLORS.Red
    end
end)

-- Minimize and restore
local minimized = false
Minimize.MouseButton1Click:Connect(function()
    minimized = not minimized

    if minimized then
        tween(Main, 0.3, {Size = UDim2.fromOffset(210, 54)})
        Minimize.Text = "+"
    else
        tween(Main, 0.3, {Size = UDim2.fromOffset(360, 420)})
        Minimize.Text = "−"
    end
end)

Close.MouseButton1Click:Connect(function()
    tween(Scale, 0.2, {Scale = 0.7})
    tween(Main, 0.2, {BackgroundTransparency = 1})
    task.wait(0.22)
    Gui:Destroy()
end)

print("[GreatHub] Animated Manga UI loaded.")

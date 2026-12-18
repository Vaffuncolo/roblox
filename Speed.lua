--[[
    Unified Utility Hub
    WalkSpeed / Freeze / Anti-AFK / AutoClicker
    Infinite Jump / Locations / Noclip
]]

local Players             = game:GetService("Players")
local UserInputService    = game:GetService("UserInputService")
local RunService          = game:GetService("RunService")
local TweenService        = game:GetService("TweenService")
local StarterGui          = game:GetService("StarterGui")
local VirtualUser         = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService          = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("UnifiedUtilityHub")
if old then
    old:Destroy()
end

--=============================
-- الألوان
--=============================

local COLORS = {
    Main        = Color3.fromRGB(22, 24, 32),
    TopBar      = Color3.fromRGB(32, 35, 46),
    Button      = Color3.fromRGB(48, 52, 68),
    ButtonHover = Color3.fromRGB(65, 72, 92),
    Text        = Color3.fromRGB(240, 242, 248),
    Green       = Color3.fromRGB(48, 190, 100),
    Red         = Color3.fromRGB(210, 60, 70),
    Accent      = Color3.fromRGB(90, 140, 255),
    Stroke      = Color3.fromRGB(70, 78, 100),
}

local BASE_TIME = 120
local VARIATION = 5

--=============================
-- الحالات
--=============================

local humanoid
local speedBox

local number = 16
local originalSpeed = 16

local isPersisting = false
local antiAfkEnabled = false
local freezeEnabled = false

local frozenPosition

local walkSpeedConn
local freezeConn
local antiAfkLoop
local idledConn

-- AutoClicker
local clickState = "off" -- off / armed / running
local clickCPS = 1
local clickThread
local clickMarker

local clickMarkerDragging = false
local clickMarkerDragInput
local clickMarkerDragStart
local clickMarkerStartPosition
local clickMarkerDragConnection
local clickMarkerReleaseConnection

-- Infinite Jump / Locations / Noclip
local infiniteJumpEnabled = false
local noclipEnabled = false
local noclipConn
local noclipChanged = {}

local MAX_LOCATIONS = 5
local savedLocations = {}
local locSlots = {}

local globalConnections = {}

--=============================
-- دوال مساعدة
--=============================

local function Notify(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = duration or 2
        })
    end)
end

local function SmoothColor(obj, color, duration)
    if obj and obj.Parent then
        TweenService:Create(
            obj,
            TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quint),
            {
                BackgroundColor3 = color
            }
        ):Play()
    end
end

local function SmoothSize(obj, size, duration)
    if obj and obj.Parent then
        TweenService:Create(
            obj,
            TweenInfo.new(duration or 0.25, Enum.EasingStyle.Quint),
            {
                Size = size
            }
        ):Play()
    end
end

local function AddCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = parent
    return corner
end

local function AddStroke(parent)
    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.Stroke
    stroke.Thickness = 1.1
    stroke.Transparency = 0.3
    stroke.Parent = parent
    return stroke
end

--=============================
-- WalkSpeed
--=============================

local function UpdateSpeed()
    if number == nil then
        number = 16
    end

    number = math.clamp(number, 0, 500)

    if humanoid and humanoid.Parent then
        humanoid.WalkSpeed = number
    end
end

local function onCharacterAdded(char)
    humanoid = char:WaitForChild("Humanoid", 8)

    if not humanoid then
        return
    end

    if walkSpeedConn then
        walkSpeedConn:Disconnect()
        walkSpeedConn = nil
    end

    if isPersisting then
        humanoid.WalkSpeed = number
    else
        number = humanoid.WalkSpeed
        originalSpeed = number
    end

    walkSpeedConn = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if isPersisting
            and humanoid
            and humanoid.Parent
            and humanoid.WalkSpeed ~= number then

            humanoid.WalkSpeed = number
        end
    end)

    if speedBox and speedBox.Parent then
        speedBox.Text = tostring(math.floor(number))
    end
end

--=============================
-- Freeze
--=============================

local function setupFreeze()
    if freezeConn then
        freezeConn:Disconnect()
        freezeConn = nil
    end

    if freezeEnabled then
        local char = LocalPlayer.Character

        if char then
            local root = char:FindFirstChild("HumanoidRootPart")

            if root then
                frozenPosition = root.CFrame

                freezeConn = RunService.Heartbeat:Connect(function()
                    local currentChar = LocalPlayer.Character

                    if currentChar and frozenPosition then
                        local currentRoot =
                            currentChar:FindFirstChild("HumanoidRootPart")

                        if currentRoot
                            and (currentRoot.Position - frozenPosition.Position).Magnitude > 0.1 then
                            currentRoot.CFrame = frozenPosition
                            currentRoot.AssemblyLinearVelocity = Vector3.zero
                            currentRoot.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end)
            end
        end
    else
        frozenPosition = nil
    end
end

--=============================
-- Anti-AFK
--=============================

local function stopAntiAFK()
    if idledConn then
        idledConn:Disconnect()
        idledConn = nil
    end

    if antiAfkLoop then
        task.cancel(antiAfkLoop)
        antiAfkLoop = nil
    end
end

local function startAntiAFK()
    stopAntiAFK()

    idledConn = LocalPlayer.Idled:Connect(function()
        task.wait(math.random(30, 120) / 100)

        local camera = workspace.CurrentCamera

        if camera then
            VirtualUser:Button2Down(
                Vector2.new(0, 0),
                camera.CFrame
            )

            task.wait(0.1 + math.random() * 0.35)

            VirtualUser:Button2Up(
                Vector2.new(0, 0),
                camera.CFrame
            )
        end
    end)

    antiAfkLoop = task.spawn(function()
        while antiAfkEnabled do
            local waitTime = math.max(
                10,
                BASE_TIME + math.random(-VARIATION, VARIATION)
            )

            VirtualInputManager:SendKeyEvent(
                true,
                Enum.KeyCode.Space,
                false,
                game
            )

            task.wait(0.08 + math.random() * 0.25)

            VirtualInputManager:SendKeyEvent(
                false,
                Enum.KeyCode.Space,
                false,
                game
            )

            task.wait(waitTime)
        end
    end)
end

--=============================
-- ScreenGui
--=============================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UnifiedUtilityHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = false
ScreenGui.Parent = PlayerGui

--=============================
-- MainFrame
--=============================

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 250, 0, 0)
MainFrame.Position = UDim2.new(0.5, -125, 0.5, -46)
MainFrame.BackgroundColor3 = COLORS.Main
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = false
MainFrame.Active = true
MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui

AddCorner(MainFrame, 10)
AddStroke(MainFrame)

task.delay(0.04, function()
    SmoothSize(
        MainFrame,
        UDim2.new(0, 250, 0, 92),
        0.3
    )
end)

--=============================
-- TopBar
--=============================

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 32)
TopBar.Position = UDim2.new(0, 0, 0, 0)
TopBar.BackgroundColor3 = COLORS.TopBar
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.ZIndex = 20
TopBar.Parent = MainFrame

AddCorner(TopBar, 10)

local TitleFix = Instance.new("Frame")
TitleFix.Name = "TitleFix"
TitleFix.Size = UDim2.new(1, 0, 0, 10)
TitleFix.Position = UDim2.new(0, 0, 1, -10)
TitleFix.BackgroundColor3 = COLORS.TopBar
TitleFix.BorderSizePixel = 0
TitleFix.Active = false
TitleFix.ZIndex = 20
TitleFix.Parent = TopBar

local DropdownArea = Instance.new("Frame")
DropdownArea.Name = "DropdownArea"
DropdownArea.Size = UDim2.new(0, 100, 1, 0)
DropdownArea.Position = UDim2.new(0, 0, 0, 0)
DropdownArea.BackgroundTransparency = 1
DropdownArea.BorderSizePixel = 0
DropdownArea.Active = true
DropdownArea.ZIndex = 21
DropdownArea.Parent = TopBar

local DragArea = Instance.new("Frame")
DragArea.Name = "DragArea"
DragArea.Size = UDim2.new(1, -172, 1, 0)
DragArea.Position = UDim2.new(0, 100, 0, 0)
DragArea.BackgroundTransparency = 1
DragArea.BorderSizePixel = 0
DragArea.Active = true
DragArea.ZIndex = 21
DragArea.Parent = TopBar

local ControlArea = Instance.new("Frame")
ControlArea.Name = "ControlArea"
ControlArea.Size = UDim2.new(0, 72, 1, 0)
ControlArea.Position = UDim2.new(1, -72, 0, 0)
ControlArea.BackgroundTransparency = 1
ControlArea.BorderSizePixel = 0
ControlArea.Active = true
ControlArea.ZIndex = 22
ControlArea.Parent = TopBar

--=============================
-- زر القائمة
--=============================

local DropdownBtn = Instance.new("TextButton")
DropdownBtn.Name = "DropdownButton"
DropdownBtn.Size = UDim2.new(1, -8, 1, 0)
DropdownBtn.Position = UDim2.new(0, 4, 0, 0)
DropdownBtn.BackgroundTransparency = 1
DropdownBtn.Text = "WalkSpeed  ▾"
DropdownBtn.TextColor3 = COLORS.Accent
DropdownBtn.Font = Enum.Font.GothamBold
DropdownBtn.TextSize = 13
DropdownBtn.TextXAlignment = Enum.TextXAlignment.Left
DropdownBtn.AutoButtonColor = false
DropdownBtn.Active = true
DropdownBtn.ZIndex = 22
DropdownBtn.Parent = DropdownArea

--=============================
-- القائمة المنسدلة
--=============================

local DropdownList = Instance.new("Frame")
DropdownList.Name = "DropdownList"
DropdownList.Size = UDim2.new(0, 140, 0, 0)
DropdownList.Position = UDim2.new(0, 6, 0, 30)
DropdownList.BackgroundColor3 = COLORS.TopBar
DropdownList.BorderSizePixel = 0
DropdownList.Visible = false
DropdownList.ClipsDescendants = true
DropdownList.Active = true
DropdownList.ZIndex = 100
DropdownList.Parent = MainFrame

AddCorner(DropdownList, 7)
AddStroke(DropdownList)

local options = {
    "WalkSpeed",
    "Freeze",
    "Anti-AFK",
    "AutoClicker",
    "Infinite Jump",
    "Locations",
    "Noclip"
}

local optionButtons = {}

for i, name in ipairs(options) do
    local button = Instance.new("TextButton")

    button.Name = name .. "Option"
    button.Size = UDim2.new(1, -6, 0, 26)
    button.Position = UDim2.new(0, 3, 0, 3 + (i - 1) * 28)
    button.BackgroundColor3 = COLORS.Button
    button.BorderSizePixel = 0
    button.Text = name
    button.TextColor3 = COLORS.Text
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 12
    button.AutoButtonColor = false
    button.Active = true
    button.ZIndex = 101
    button.Parent = DropdownList

    AddCorner(button, 5)

    optionButtons[name] = button

    button.MouseEnter:Connect(function()
        SmoothColor(button, COLORS.ButtonHover, 0.12)
    end)

    button.MouseLeave:Connect(function()
        SmoothColor(button, COLORS.Button, 0.12)
    end)
end

--=============================
-- أزرار التحكم
--=============================

local MinBtn = Instance.new("TextButton")
MinBtn.Name = "MinimizeButton"
MinBtn.Size = UDim2.new(0, 32, 0, 28)
MinBtn.Position = UDim2.new(0, 0, 0, 2)
MinBtn.BackgroundColor3 = COLORS.Button
MinBtn.Text = "—"
MinBtn.TextColor3 = COLORS.Text
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.AutoButtonColor = false
MinBtn.Active = true
MinBtn.ZIndex = 23
MinBtn.Parent = ControlArea

AddCorner(MinBtn, 5)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseButton"
CloseBtn.Size = UDim2.new(0, 32, 0, 28)
CloseBtn.Position = UDim2.new(0, 38, 0, 2)
CloseBtn.BackgroundColor3 = COLORS.Red
CloseBtn.Text = "×"
CloseBtn.TextColor3 = COLORS.Text
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.AutoButtonColor = false
CloseBtn.Active = true
CloseBtn.ZIndex = 23
CloseBtn.Parent = ControlArea

AddCorner(CloseBtn, 5)

--=============================
-- Content
--=============================

local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Size = UDim2.new(1, -12, 0, 50)
Content.Position = UDim2.new(0, 6, 0, 36)
Content.BackgroundTransparency = 1
Content.Active = false
Content.ZIndex = 10
Content.Parent = MainFrame

--=============================
-- WalkSpeed Page
--=============================

local SpeedPage = Instance.new("Frame")
SpeedPage.Name = "SpeedPage"
SpeedPage.Size = UDim2.new(1, 0, 1, 0)
SpeedPage.BackgroundTransparency = 1
SpeedPage.Visible = true
SpeedPage.ZIndex = 10
SpeedPage.Parent = Content

local Minus = Instance.new("TextButton")
Minus.Size = UDim2.new(0, 36, 0, 32)
Minus.Position = UDim2.new(0, 0, 0, 9)
Minus.BackgroundColor3 = COLORS.Button
Minus.Text = "−"
Minus.TextColor3 = COLORS.Text
Minus.Font = Enum.Font.GothamBold
Minus.TextSize = 18
Minus.AutoButtonColor = false
Minus.ZIndex = 11
Minus.Parent = SpeedPage

AddCorner(Minus, 6)

speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(0, 80, 0, 32)
speedBox.Position = UDim2.new(0, 42, 0, 9)
speedBox.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
speedBox.TextColor3 = COLORS.Text
speedBox.Text = "16"
speedBox.Font = Enum.Font.GothamBold
speedBox.TextSize = 15
speedBox.ClearTextOnFocus = true
speedBox.TextXAlignment = Enum.TextXAlignment.Center
speedBox.ZIndex = 11
speedBox.Parent = SpeedPage

AddCorner(speedBox, 6)
AddStroke(speedBox)

local Plus = Instance.new("TextButton")
Plus.Size = UDim2.new(0, 36, 0, 32)
Plus.Position = UDim2.new(0, 128, 0, 9)
Plus.BackgroundColor3 = COLORS.Button
Plus.Text = "+"
Plus.TextColor3 = COLORS.Text
Plus.Font = Enum.Font.GothamBold
Plus.TextSize = 16
Plus.AutoButtonColor = false
Plus.ZIndex = 11
Plus.Parent = SpeedPage

AddCorner(Plus, 6)

local PersistBtn = Instance.new("TextButton")
PersistBtn.Size = UDim2.new(0, 42, 0, 32)
PersistBtn.Position = UDim2.new(1, -42, 0, 9)
PersistBtn.BackgroundColor3 = COLORS.Button
PersistBtn.Text = "P"
PersistBtn.TextColor3 = COLORS.Text
PersistBtn.Font = Enum.Font.GothamBold
PersistBtn.TextSize = 14
PersistBtn.AutoButtonColor = false
PersistBtn.ZIndex = 11
PersistBtn.Parent = SpeedPage

AddCorner(PersistBtn, 6)

--=============================
-- Freeze Page
--=============================

local FreezePage = Instance.new("Frame")
FreezePage.Name = "FreezePage"
FreezePage.Size = UDim2.new(1, 0, 1, 0)
FreezePage.BackgroundTransparency = 1
FreezePage.Visible = false
FreezePage.ZIndex = 10
FreezePage.Parent = Content

local FreezeBtn = Instance.new("TextButton")
FreezeBtn.Size = UDim2.new(1, 0, 0, 36)
FreezeBtn.Position = UDim2.new(0, 0, 0, 7)
FreezeBtn.BackgroundColor3 = COLORS.Button
FreezeBtn.Text = "Freeze"
FreezeBtn.TextColor3 = COLORS.Text
FreezeBtn.Font = Enum.Font.GothamBold
FreezeBtn.TextSize = 14
FreezeBtn.AutoButtonColor = false
FreezeBtn.ZIndex = 11
FreezeBtn.Parent = FreezePage

AddCorner(FreezeBtn, 8)

--=============================
-- Anti-AFK Page
--=============================

local AfkPage = Instance.new("Frame")
AfkPage.Name = "AfkPage"
AfkPage.Size = UDim2.new(1, 0, 1, 0)
AfkPage.BackgroundTransparency = 1
AfkPage.Visible = false
AfkPage.ZIndex = 10
AfkPage.Parent = Content

local AfkBtn = Instance.new("TextButton")
AfkBtn.Size = UDim2.new(1, 0, 0, 36)
AfkBtn.Position = UDim2.new(0, 0, 0, 7)
AfkBtn.BackgroundColor3 = COLORS.Button
AfkBtn.Text = "Anti-AFK"
AfkBtn.TextColor3 = COLORS.Text
AfkBtn.Font = Enum.Font.GothamBold
AfkBtn.TextSize = 14
AfkBtn.AutoButtonColor = false
AfkBtn.ZIndex = 11
AfkBtn.Parent = AfkPage

AddCorner(AfkBtn, 8)

--=============================
-- AutoClicker Page
--=============================

local ClickPage = Instance.new("Frame")
ClickPage.Name = "ClickPage"
ClickPage.Size = UDim2.new(1, 0, 1, 0)
ClickPage.BackgroundTransparency = 1
ClickPage.Visible = false
ClickPage.ZIndex = 10
ClickPage.Parent = Content

local ClickBtn = Instance.new("TextButton")
ClickBtn.Name = "ClickButton"
ClickBtn.Size = UDim2.new(0, 110, 0, 32)
ClickBtn.Position = UDim2.new(0, 0, 0, 9)
ClickBtn.BackgroundColor3 = COLORS.Button
ClickBtn.Text = "OFF"
ClickBtn.TextColor3 = COLORS.Text
ClickBtn.Font = Enum.Font.GothamBold
ClickBtn.TextSize = 14
ClickBtn.AutoButtonColor = false
ClickBtn.ZIndex = 11
ClickBtn.Parent = ClickPage

AddCorner(ClickBtn, 6)

local CpsBox = Instance.new("TextBox")
CpsBox.Name = "CpsBox"
CpsBox.Size = UDim2.new(0, 80, 0, 32)
CpsBox.Position = UDim2.new(0, 118, 0, 9)
CpsBox.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
CpsBox.TextColor3 = COLORS.Text
CpsBox.Text = "1"
CpsBox.Font = Enum.Font.GothamBold
CpsBox.TextSize = 15
CpsBox.ClearTextOnFocus = true
CpsBox.TextXAlignment = Enum.TextXAlignment.Center
CpsBox.ZIndex = 11
CpsBox.Parent = ClickPage

AddCorner(CpsBox, 6)
AddStroke(CpsBox)

local CpsLabel = Instance.new("TextLabel")
CpsLabel.Size = UDim2.new(0, 36, 0, 32)
CpsLabel.Position = UDim2.new(1, -36, 0, 9)
CpsLabel.BackgroundTransparency = 1
CpsLabel.Text = "CPS"
CpsLabel.TextColor3 = COLORS.Accent
CpsLabel.Font = Enum.Font.GothamBold
CpsLabel.TextSize = 12
CpsLabel.ZIndex = 11
CpsLabel.Parent = ClickPage

--=============================
-- Infinite Jump Page
--=============================

local JumpPage = Instance.new("Frame")
JumpPage.Name = "JumpPage"
JumpPage.Size = UDim2.new(1, 0, 1, 0)
JumpPage.BackgroundTransparency = 1
JumpPage.Visible = false
JumpPage.ZIndex = 10
JumpPage.Parent = Content

local JumpBtn = Instance.new("TextButton")
JumpBtn.Size = UDim2.new(1, 0, 0, 36)
JumpBtn.Position = UDim2.new(0, 0, 0, 7)
JumpBtn.BackgroundColor3 = COLORS.Button
JumpBtn.Text = "Infinite Jump"
JumpBtn.TextColor3 = COLORS.Text
JumpBtn.Font = Enum.Font.GothamBold
JumpBtn.TextSize = 14
JumpBtn.AutoButtonColor = false
JumpBtn.ZIndex = 11
JumpBtn.Parent = JumpPage

AddCorner(JumpBtn, 8)

--=============================
-- Locations Page
--=============================

local LocPage = Instance.new("Frame")
LocPage.Name = "LocPage"
LocPage.Size = UDim2.new(1, 0, 1, 0)
LocPage.BackgroundTransparency = 1
LocPage.Visible = false
LocPage.ZIndex = 10
LocPage.Parent = Content

for i = 1, MAX_LOCATIONS do
    local slot = Instance.new("TextButton")
    slot.Name = "Slot" .. i
    slot.Size = UDim2.new(0, 42, 0, 36)
    slot.Position = UDim2.new(0, (i - 1) * 49, 0, 7)
    slot.BackgroundColor3 = COLORS.Button
    slot.Text = "+"
    slot.TextColor3 = COLORS.Text
    slot.Font = Enum.Font.GothamBold
    slot.TextSize = 16
    slot.AutoButtonColor = false
    slot.ZIndex = 11
    slot.Parent = LocPage

    AddCorner(slot, 8)
    locSlots[i] = slot
end

--=============================
-- Noclip Page
--=============================

local NoclipPage = Instance.new("Frame")
NoclipPage.Name = "NoclipPage"
NoclipPage.Size = UDim2.new(1, 0, 1, 0)
NoclipPage.BackgroundTransparency = 1
NoclipPage.Visible = false
NoclipPage.ZIndex = 10
NoclipPage.Parent = Content

local NoclipBtn = Instance.new("TextButton")
NoclipBtn.Size = UDim2.new(1, 0, 0, 36)
NoclipBtn.Position = UDim2.new(0, 0, 0, 7)
NoclipBtn.BackgroundColor3 = COLORS.Button
NoclipBtn.Text = "Noclip"
NoclipBtn.TextColor3 = COLORS.Text
NoclipBtn.Font = Enum.Font.GothamBold
NoclipBtn.TextSize = 14
NoclipBtn.AutoButtonColor = false
NoclipBtn.ZIndex = 11
NoclipBtn.Parent = NoclipPage

AddCorner(NoclipBtn, 8)

--=============================
-- Pages
--=============================

local pages = {
    ["WalkSpeed"] = SpeedPage,
    ["Freeze"] = FreezePage,
    ["Anti-AFK"] = AfkPage,
    ["AutoClicker"] = ClickPage,
    ["Infinite Jump"] = JumpPage,
    ["Locations"] = LocPage,
    ["Noclip"] = NoclipPage
}

local dropdownOpen = false
local dropdownRevision = 0

local function closeDropdown()
    dropdownOpen = false
    dropdownRevision += 1
    local revision = dropdownRevision

    SmoothSize(
        DropdownList,
        UDim2.new(0, 140, 0, 0),
        0.15
    )

    task.delay(0.16, function()
        if revision == dropdownRevision and DropdownList.Parent then
            DropdownList.Visible = false
        end
    end)
end

local function showPage(name)
    for pageName, page in pairs(pages) do
        page.Visible = (pageName == name)
    end

    DropdownBtn.Text = name .. "  ▾"
    closeDropdown()
end

for name, button in pairs(optionButtons) do
    button.MouseButton1Click:Connect(function()
        showPage(name)
    end)
end

DropdownBtn.Activated:Connect(function()
    if not dropdownOpen then
        MainFrame.ClipsDescendants = false
        dropdownOpen = true
        dropdownRevision += 1
        DropdownList.Visible = true

        SmoothSize(
            DropdownList,
            UDim2.new(0, 140, 0, 202),
            0.18
        )
    else
        closeDropdown()
    end
end)

--=============================
-- WalkSpeed Events
--=============================

PersistBtn.MouseButton1Click:Connect(function()
    isPersisting = not isPersisting

    if isPersisting then
        if humanoid then
            number = humanoid.WalkSpeed
        end

        SmoothColor(PersistBtn, COLORS.Green, 0.18)
    else
        SmoothColor(PersistBtn, COLORS.Button, 0.18)
    end

    UpdateSpeed()
    speedBox.Text = tostring(math.floor(number))
end)

Plus.MouseButton1Click:Connect(function()
    number = number + 1
    UpdateSpeed()
    speedBox.Text = tostring(math.floor(number))
end)

Minus.MouseButton1Click:Connect(function()
    number = number - 1
    UpdateSpeed()
    speedBox.Text = tostring(math.floor(number))
end)

speedBox.FocusLost:Connect(function()
    local value = tonumber(speedBox.Text)

    if value then
        number = value
        UpdateSpeed()
    end

    speedBox.Text = tostring(math.floor(number or 16))
end)

--=============================
-- Freeze Events
--=============================

FreezeBtn.MouseButton1Click:Connect(function()
    freezeEnabled = not freezeEnabled
    setupFreeze()

    if freezeEnabled then
        FreezeBtn.Text = "FROZEN"
        SmoothColor(FreezeBtn, COLORS.Green, 0.18)
    else
        FreezeBtn.Text = "Freeze"
        SmoothColor(FreezeBtn, COLORS.Button, 0.18)
    end
end)

--=============================
-- Anti-AFK Events
--=============================

AfkBtn.MouseButton1Click:Connect(function()
    antiAfkEnabled = not antiAfkEnabled

    if antiAfkEnabled then
        startAntiAFK()
        AfkBtn.Text = "Anti-AFK ON"
        SmoothColor(AfkBtn, COLORS.Green, 0.18)
    else
        stopAntiAFK()
        AfkBtn.Text = "Anti-AFK"
        SmoothColor(AfkBtn, COLORS.Button, 0.18)
    end
end)

--=============================
-- Infinite Jump Events
--=============================

table.insert(
    globalConnections,
    UserInputService.JumpRequest:Connect(function()
        if infiniteJumpEnabled and humanoid and humanoid.Parent then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
)

JumpBtn.MouseButton1Click:Connect(function()
    infiniteJumpEnabled = not infiniteJumpEnabled

    if infiniteJumpEnabled then
        JumpBtn.Text = "Infinite Jump ON"
        SmoothColor(JumpBtn, COLORS.Green, 0.18)
    else
        JumpBtn.Text = "Infinite Jump"
        SmoothColor(JumpBtn, COLORS.Button, 0.18)
    end
end)

--=============================
-- Locations Events
-- ضغطة: حفظ (فارغ) / انتقال (ممتلئ)
-- ضغطة مطولة: حذف
--=============================

local function refreshSlot(i)
    local slot = locSlots[i]

    if savedLocations[i] then
        slot.Text = tostring(i)
        SmoothColor(slot, COLORS.Accent, 0.15)
    else
        slot.Text = "+"
        SmoothColor(slot, COLORS.Button, 0.15)
    end
end

local function getRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

for i, slot in ipairs(locSlots) do
    local pressId = 0
    local held = false
    local longDone = false

    slot.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        pressId += 1
        local id = pressId
        held = true
        longDone = false

        task.delay(0.6, function()
            if held and pressId == id and savedLocations[i] then
                longDone = true
                savedLocations[i] = nil
                refreshSlot(i)
            end
        end)
    end)

    slot.InputEnded:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if not held then
            return
        end

        held = false

        if longDone then
            return
        end

        local root = getRoot()

        if not root then
            return
        end

        if savedLocations[i] then
            local target = savedLocations[i] + Vector3.new(0, 3, 0)
            root.CFrame = target
            root.AssemblyLinearVelocity = Vector3.zero

            if freezeEnabled then
                frozenPosition = target
            end
        else
            savedLocations[i] = root.CFrame
            refreshSlot(i)
        end
    end)
end

--=============================
-- Noclip Events
--=============================

local function stopNoclip()
    if noclipConn then
        noclipConn:Disconnect()
        noclipConn = nil
    end

    for part in pairs(noclipChanged) do
        if part.Parent then
            part.CanCollide = true
        end
    end

    noclipChanged = {}
end

local function startNoclip()
    stopNoclip()

    noclipConn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character

        if not char then
            return
        end

        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                noclipChanged[part] = true
                part.CanCollide = false
            end
        end
    end)
end

NoclipBtn.MouseButton1Click:Connect(function()
    noclipEnabled = not noclipEnabled

    if noclipEnabled then
        startNoclip()
        NoclipBtn.Text = "Noclip ON"
        SmoothColor(NoclipBtn, COLORS.Green, 0.18)
    else
        stopNoclip()
        NoclipBtn.Text = "Noclip"
        SmoothColor(NoclipBtn, COLORS.Button, 0.18)
    end
end)

--=============================
-- AutoClicker Marker
--=============================

local function setClickUI(state)
    clickState = state

    if state == "off" then
        ClickBtn.Text = "OFF"
        SmoothColor(ClickBtn, COLORS.Button, 0.18)

    elseif state == "armed" then
        ClickBtn.Text = "MOVE X"
        SmoothColor(ClickBtn, COLORS.Accent, 0.18)

    elseif state == "running" then
        ClickBtn.Text = "ON"
        SmoothColor(ClickBtn, COLORS.Green, 0.18)
    end
end

local function destroyClickMarker()
    clickMarkerDragging = false
    clickMarkerDragInput = nil

    if clickMarkerDragConnection then
        clickMarkerDragConnection:Disconnect()
        clickMarkerDragConnection = nil
    end

    if clickMarkerReleaseConnection then
        clickMarkerReleaseConnection:Disconnect()
        clickMarkerReleaseConnection = nil
    end

    if clickMarker and clickMarker.Parent then
        clickMarker:Destroy()
    end

    clickMarker = nil
end

local function getMarkerPosition()
    if not clickMarker or not clickMarker.Parent then
        return nil
    end

    local center =
        clickMarker.AbsolutePosition
        + clickMarker.AbsoluteSize / 2

    return Vector2.new(center.X, center.Y)
end

local function startClickLoop()
    if clickThread then
        task.cancel(clickThread)
        clickThread = nil
    end

    clickThread = task.spawn(function()
        while clickState == "running" do
            local position = getMarkerPosition()

            if not position then
                break
            end

            local inset = GuiService:GetGuiInset()

            local x = math.floor(position.X + inset.X)
            local y = math.floor(position.Y + inset.Y)

            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(
                    x,
                    y,
                    0,
                    true,
                    game,
                    0
                )

                VirtualInputManager:SendMouseButtonEvent(
                    x,
                    y,
                    0,
                    false,
                    game,
                    0
                )
            end)

            task.wait(1 / clickCPS)
        end
    end)
end

local function stopAutoClicker()
    if clickThread then
        task.cancel(clickThread)
        clickThread = nil
    end

    destroyClickMarker()
    setClickUI("off")
end

local function createClickMarker()
    destroyClickMarker()

    clickMarker = Instance.new("TextButton")
    clickMarker.Name = "AutoClickMarker"
    clickMarker.Size = UDim2.new(0, 42, 0, 42)
    clickMarker.AnchorPoint = Vector2.new(0.5, 0.5)
    clickMarker.Position = UDim2.new(0.5, 0, 0.5, 0)
    clickMarker.BackgroundColor3 = COLORS.Red
    clickMarker.BackgroundTransparency = 0.08
    clickMarker.BorderSizePixel = 0
    clickMarker.Text = "X"
    clickMarker.TextColor3 = COLORS.Text
    clickMarker.TextSize = 18
    clickMarker.Font = Enum.Font.GothamBold
    clickMarker.AutoButtonColor = false
    clickMarker.Active = true
    clickMarker.ZIndex = 200
    clickMarker.Parent = ScreenGui

    AddCorner(clickMarker, 21)
    AddStroke(clickMarker)

    clickMarker.MouseEnter:Connect(function()
        SmoothColor(clickMarker, COLORS.ButtonHover, 0.12)
    end)

    clickMarker.MouseLeave:Connect(function()
        if clickMarker and clickMarker.Parent then
            SmoothColor(clickMarker, COLORS.Red, 0.12)
        end
    end)

    clickMarker.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        clickMarkerDragging = true
        clickMarkerDragInput = input
        clickMarkerDragStart = input.Position
        clickMarkerStartPosition = clickMarker.Position

        if clickMarkerDragConnection then
            clickMarkerDragConnection:Disconnect()
        end

        clickMarkerDragConnection =
            UserInputService.InputChanged:Connect(function(changedInput)
                if not clickMarkerDragging then
                    return
                end

                local mouseMove =
                    clickMarkerDragInput.UserInputType
                        == Enum.UserInputType.MouseButton1
                    and changedInput.UserInputType
                        == Enum.UserInputType.MouseMovement

                local touchMove =
                    clickMarkerDragInput.UserInputType
                        == Enum.UserInputType.Touch
                    and changedInput == clickMarkerDragInput

                if not mouseMove and not touchMove then
                    return
                end

                local delta =
                    changedInput.Position - clickMarkerDragStart

                clickMarker.Position = UDim2.new(
                    clickMarkerStartPosition.X.Scale,
                    clickMarkerStartPosition.X.Offset + delta.X,
                    clickMarkerStartPosition.Y.Scale,
                    clickMarkerStartPosition.Y.Offset + delta.Y
                )
            end)

        if clickMarkerReleaseConnection then
            clickMarkerReleaseConnection:Disconnect()
        end

        clickMarkerReleaseConnection =
            UserInputService.InputEnded:Connect(function(releasedInput)
                if not clickMarkerDragging then
                    return
                end

                local mouseRelease =
                    clickMarkerDragInput.UserInputType
                        == Enum.UserInputType.MouseButton1
                    and releasedInput.UserInputType
                        == Enum.UserInputType.MouseButton1

                local touchRelease =
                    clickMarkerDragInput.UserInputType
                        == Enum.UserInputType.Touch
                    and releasedInput == clickMarkerDragInput

                if mouseRelease or touchRelease then
                    clickMarkerDragging = false
                    clickMarkerDragInput = nil
                end
            end)
    end)
end

ClickBtn.MouseButton1Click:Connect(function()
    if clickState == "off" then
        createClickMarker()
        setClickUI("armed")

    elseif clickState == "armed" then
        if not clickMarker then
            return
        end

        setClickUI("running")
        startClickLoop()

    elseif clickState == "running" then
        stopAutoClicker()
    end
end)

CpsBox.FocusLost:Connect(function()
    local value = tonumber(CpsBox.Text)

    if value and value > 0 then
        clickCPS = math.clamp(value, 0.1, 30)
    end

    CpsBox.Text = tostring(clickCPS)
end)

--=============================
-- Hover
--=============================

local function hover(button, normalColor)
    button.MouseEnter:Connect(function()
        if button == PersistBtn and isPersisting then
            return
        end

        if button == FreezeBtn and freezeEnabled then
            return
        end

        if button == AfkBtn and antiAfkEnabled then
            return
        end

        if button == ClickBtn and clickState ~= "off" then
            return
        end

        if button == JumpBtn and infiniteJumpEnabled then
            return
        end

        if button == NoclipBtn and noclipEnabled then
            return
        end

        SmoothColor(button, COLORS.ButtonHover, 0.12)
    end)

    button.MouseLeave:Connect(function()
        if button == PersistBtn and isPersisting then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == FreezeBtn and freezeEnabled then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == AfkBtn and antiAfkEnabled then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == JumpBtn and infiniteJumpEnabled then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == NoclipBtn and noclipEnabled then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == ClickBtn and clickState == "running" then
            SmoothColor(button, COLORS.Green, 0.12)

        elseif button == ClickBtn and clickState == "armed" then
            SmoothColor(button, COLORS.Accent, 0.12)

        else
            SmoothColor(button, normalColor, 0.12)
        end
    end)
end

hover(Plus, COLORS.Button)
hover(Minus, COLORS.Button)
hover(PersistBtn, COLORS.Button)
hover(MinBtn, COLORS.Button)
hover(CloseBtn, COLORS.Red)
hover(FreezeBtn, COLORS.Button)
hover(AfkBtn, COLORS.Button)
hover(ClickBtn, COLORS.Button)
hover(JumpBtn, COLORS.Button)
hover(NoclipBtn, COLORS.Button)

--=============================
-- تأثير الضغط (لمس / ماوس)
--=============================

local function pressFeedback(button)
    local scale = Instance.new("UIScale")
    scale.Parent = button

    local function to(value, duration)
        TweenService:Create(
            scale,
            TweenInfo.new(duration, Enum.EasingStyle.Quint),
            { Scale = value }
        ):Play()
    end

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            to(0.94, 0.06)
        end
    end)

    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            to(1, 0.12)
        end
    end)
end

for _, button in ipairs({
    MinBtn, CloseBtn, Plus, Minus, PersistBtn,
    FreezeBtn, AfkBtn, ClickBtn, JumpBtn, NoclipBtn
}) do
    pressFeedback(button)
end

for _, slot in ipairs(locSlots) do
    pressFeedback(slot)
end

--=============================
-- سحب MainFrame و MiniBar
-- اتصال عام واحد
--=============================

local activeDrag
local activeInput
local dragStart
local startPosition
local dragMoved = false
local dragCallback

local function RegisterDrag(dragHandle, targetFrame, onBegin, onMove)
    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if activeInput then return end
        activeDrag = targetFrame
        if onBegin then onBegin() end
        activeInput = input
        dragStart = input.Position
        startPosition = targetFrame.Position
        dragMoved = false
        dragCallback = onMove
    end)
end

table.insert(
    globalConnections,
    UserInputService.InputChanged:Connect(function(input)
        if not activeDrag or not activeInput then
            return
        end

        local mouseMove =
            activeInput.UserInputType
                == Enum.UserInputType.MouseButton1
            and input.UserInputType
                == Enum.UserInputType.MouseMovement

        local touchMove =
            activeInput.UserInputType
                == Enum.UserInputType.Touch
            and input == activeInput

        if not mouseMove and not touchMove then
            return
        end

        local delta = input.Position - dragStart

        if not dragMoved and delta.Magnitude < 6 then return end
        dragMoved = true

        activeDrag.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
        if dragCallback then dragCallback() end
    end)
)

table.insert(
    globalConnections,
    UserInputService.InputEnded:Connect(function(input)
        if not activeInput then
            return
        end

        local mouseRelease =
            activeInput.UserInputType
                == Enum.UserInputType.MouseButton1
            and input.UserInputType
                == Enum.UserInputType.MouseButton1

        local touchRelease =
            activeInput.UserInputType
                == Enum.UserInputType.Touch
            and input == activeInput

        if mouseRelease or touchRelease then
            activeDrag = nil
            activeInput = nil
            dragStart = nil
            startPosition = nil
            dragCallback = nil
        end
    end)
)

RegisterDrag(DragArea, MainFrame)

--=============================
-- MiniBar
--=============================

local miniBar

local mainOrigin
local miniOrigin
local mainSize = UDim2.fromOffset(250, 92)

local function createMiniBar()
    if miniBar then
        miniBar:Destroy()
        miniBar = nil
    end

    local miniSize = 42
    local p = mainOrigin
    miniBar = Instance.new("Frame")
    miniBar.Name = "MiniBar"
    miniBar.Size = UDim2.fromOffset(miniSize, miniSize)
    -- Both frames share the same ScreenGui coordinate space.
    miniBar.Position = p + UDim2.fromOffset(194 - miniSize / 2, 16 - miniSize / 2)
    miniOrigin = miniBar.Position
    miniBar.BackgroundColor3 = COLORS.TopBar
    miniBar.BorderSizePixel = 0
    miniBar.Active = true
    miniBar.ZIndex = 50
    miniBar.Parent = ScreenGui

    AddCorner(miniBar, miniSize / 2)
    AddStroke(miniBar)

    local icon = Instance.new("TextButton")
    icon.Name = "MiniIcon"
    icon.Size = UDim2.new(1, 0, 1, 0)
    icon.Position = UDim2.new(0, 0, 0, 0)
    icon.BackgroundTransparency = 1
    icon.Text = "⚡"
    icon.TextSize = 16
    icon.TextColor3 = COLORS.Accent
    icon.Font = Enum.Font.GothamBold
    icon.AutoButtonColor = false
    icon.Active = true
    icon.ZIndex = 51
    icon.Parent = miniBar

    local moved = false
    RegisterDrag(icon, miniBar, function()
        moved = false
    end, function()
        moved = true
    end)

    local scale = Instance.new("UIScale")
    scale.Scale = 0.88
    scale.Parent = icon
    TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Scale = 1 }):Play()

    icon.Activated:Connect(function()
        if moved or not miniBar then return end
        MainFrame.Position = mainOrigin + (miniBar.Position - miniOrigin)
        miniBar:Destroy()
        miniBar = nil
        MainFrame.ClipsDescendants = true
        MainFrame.Size = UDim2.fromOffset(250, 32)
        MainFrame.Visible = true
        local tween = TweenService:Create(MainFrame,
            TweenInfo.new(0.24, Enum.EasingStyle.Quint), { Size = mainSize })
        tween.Completed:Once(function(state)
            if state == Enum.PlaybackState.Completed and MainFrame.Parent then
                MainFrame.ClipsDescendants = false
            end
        end)
        tween:Play()
    end)
end

MinBtn.Activated:Connect(function()
    if miniBar then return end
    mainOrigin = MainFrame.Position
    closeDropdown()
    createMiniBar()
    MainFrame.Visible = false
end)

--=============================
-- الإغلاق
--=============================

CloseBtn.MouseButton1Click:Connect(function()
    isPersisting = false
    antiAfkEnabled = false
    freezeEnabled = false
    infiniteJumpEnabled = false
    noclipEnabled = false

    stopAntiAFK()
    stopAutoClicker()
    stopNoclip()

    if freezeConn then
        freezeConn:Disconnect()
        freezeConn = nil
    end

    if walkSpeedConn then
        walkSpeedConn:Disconnect()
        walkSpeedConn = nil
    end

    for _, connection in ipairs(globalConnections) do
        connection:Disconnect()
    end

    globalConnections = {}

    if humanoid and humanoid.Parent then
        humanoid.WalkSpeed = originalSpeed
    end

    SmoothSize(
        MainFrame,
        UDim2.new(0, 0, 0, 0),
        0.2
    )

    task.delay(0.22, function()
        if miniBar then
            miniBar:Destroy()
            miniBar = nil
        end

        if ScreenGui and ScreenGui.Parent then
            ScreenGui:Destroy()
        end
    end)
end)

--=============================
-- Character
--=============================

table.insert(
    globalConnections,
    LocalPlayer.CharacterAdded:Connect(function(char)
        onCharacterAdded(char)

        if freezeEnabled then
            task.wait(0.25)
            setupFreeze()
        end
    end)
)

if LocalPlayer.Character then
    task.spawn(onCharacterAdded, LocalPlayer.Character)
end

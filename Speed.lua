--[[
    Unified Utility Hub - Ultra Compact
    TopBar Divided:
    Left   = Dropdown
    Center = Drag Area
    Right  = Minimize / Close
]]

local Players             = game:GetService("Players")
local UserInputService    = game:GetService("UserInputService")
local RunService          = game:GetService("RunService")
local TweenService        = game:GetService("TweenService")
local StarterGui          = game:GetService("StarterGui")
local VirtualUser         = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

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
-- الوظائف
--=============================

local function UpdateSpeed()
    if number == nil then
        number = 16
    end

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
                        local currentRoot = currentChar:FindFirstChild("HumanoidRootPart")

                        if currentRoot then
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

local function startAntiAFK()
    if idledConn then
        idledConn:Disconnect()
        idledConn = nil
    end

    if antiAfkLoop then
        task.cancel(antiAfkLoop)
        antiAfkLoop = nil
    end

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

--=============================
-- ScreenGui
--=============================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UnifiedUtilityHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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

--=============================
-- تقسيم TopBar
--=============================

-- المنطقة اليسرى للقائمة
local DropdownArea = Instance.new("Frame")
DropdownArea.Name = "DropdownArea"
DropdownArea.Size = UDim2.new(0, 100, 1, 0)
DropdownArea.Position = UDim2.new(0, 0, 0, 0)
DropdownArea.BackgroundTransparency = 1
DropdownArea.BorderSizePixel = 0
DropdownArea.Active = true
DropdownArea.ZIndex = 21
DropdownArea.Parent = TopBar

-- المنطقة الوسطى للسحب
local DragArea = Instance.new("Frame")
DragArea.Name = "DragArea"
DragArea.Size = UDim2.new(1, -156, 1, 0)
DragArea.Position = UDim2.new(0, 100, 0, 0)
DragArea.BackgroundTransparency = 1
DragArea.BorderSizePixel = 0
DragArea.Active = true
DragArea.ZIndex = 21
DragArea.Parent = TopBar

-- المنطقة اليمنى للأزرار
local ControlArea = Instance.new("Frame")
ControlArea.Name = "ControlArea"
ControlArea.Size = UDim2.new(0, 56, 1, 0)
ControlArea.Position = UDim2.new(1, -56, 0, 0)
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
    "Anti-AFK"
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
MinBtn.Size = UDim2.new(0, 24, 0, 24)
MinBtn.Position = UDim2.new(0, 0, 0, 4)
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
CloseBtn.Size = UDim2.new(0, 24, 0, 24)
CloseBtn.Position = UDim2.new(0, 28, 0, 4)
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
-- المحتوى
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
-- صفحة WalkSpeed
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

local speedBox = Instance.new("TextBox")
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
-- صفحة Freeze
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
-- صفحة Anti-AFK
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
-- تبديل الصفحات
--=============================

local pages = {
    ["WalkSpeed"] = SpeedPage,
    ["Freeze"] = FreezePage,
    ["Anti-AFK"] = AfkPage
}

local function closeDropdown()
    SmoothSize(
        DropdownList,
        UDim2.new(0, 140, 0, 0),
        0.15
    )

    task.delay(0.16, function()
        if DropdownList and DropdownList.Parent then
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

DropdownBtn.MouseButton1Click:Connect(function()
    local isOpening = not DropdownList.Visible

    if isOpening then
        DropdownList.Visible = true
        DropdownList.Size = UDim2.new(0, 140, 0, 0)

        SmoothSize(
            DropdownList,
            UDim2.new(0, 140, 0, 92),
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
    if number > 0 then
        number = number - 1
        UpdateSpeed()
        speedBox.Text = tostring(math.floor(number))
    end
end)

speedBox.FocusLost:Connect(function()
    local value = tonumber(speedBox.Text)

    if value and value >= 0 then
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

        SmoothColor(button, COLORS.ButtonHover, 0.12)
    end)

    button.MouseLeave:Connect(function()
        if button == PersistBtn and isPersisting then
            SmoothColor(button, COLORS.Green, 0.12)
        elseif button == FreezeBtn and freezeEnabled then
            SmoothColor(button, COLORS.Green, 0.12)
        elseif button == AfkBtn and antiAfkEnabled then
            SmoothColor(button, COLORS.Green, 0.12)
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

--=============================
-- سحب MainFrame
--=============================

local dragging = false
local dragStart
local startPosition
local dragInput
local dragConnection

local function stopMainDrag()
    dragging = false
    dragInput = nil

    if dragConnection then
        dragConnection:Disconnect()
        dragConnection = nil
    end
end

local function updateMainDrag(input)
    if not dragging then
        return
    end

    local delta = input.Position - dragStart

    MainFrame.Position = UDim2.new(
        startPosition.X.Scale,
        startPosition.X.Offset + delta.X,
        startPosition.Y.Scale,
        startPosition.Y.Offset + delta.Y
    )
end

DragArea.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then

        return
    end

    dragging = true
    dragStart = input.Position
    startPosition = MainFrame.Position

    if input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    else
        dragInput = nil
    end

    if dragConnection then
        dragConnection:Disconnect()
    end

    dragConnection = UserInputService.InputChanged:Connect(function(changedInput)
        if not dragging then
            return
        end

        if changedInput.UserInputType == Enum.UserInputType.MouseMovement then
            updateMainDrag(changedInput)
        elseif changedInput.UserInputType == Enum.UserInputType.Touch
            and changedInput == dragInput then

            updateMainDrag(changedInput)
        end
    end)
end)

DragArea.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        stopMainDrag()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if dragging then
            stopMainDrag()
        end
    end
end)

--=============================
-- MiniBar
--=============================

local miniBar

local function createMiniBar()
    if miniBar then
        miniBar:Destroy()
        miniBar = nil
    end

    miniBar = Instance.new("Frame")
    miniBar.Name = "MiniBar"
    miniBar.Size = UDim2.new(0, 42, 0, 42)
    miniBar.Position = UDim2.new(0, 10, 0.5, -21)
    miniBar.BackgroundColor3 = COLORS.TopBar
    miniBar.BorderSizePixel = 0
    miniBar.Active = true
    miniBar.ZIndex = 50
    miniBar.Parent = ScreenGui

    AddCorner(miniBar, 21)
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

    --=============================
    -- سحب MiniBar
    --=============================

    local miniDragging = false
    local miniDragStart
    local miniStartPosition
    local miniDragInput
    local miniDragConnection

    local function stopMiniDrag()
        miniDragging = false
        miniDragInput = nil

        if miniDragConnection then
            miniDragConnection:Disconnect()
            miniDragConnection = nil
        end
    end

    local function updateMiniDrag(input)
        if not miniDragging then
            return
        end

        local delta = input.Position - miniDragStart

        miniBar.Position = UDim2.new(
            miniStartPosition.X.Scale,
            miniStartPosition.X.Offset + delta.X,
            miniStartPosition.Y.Scale,
            miniStartPosition.Y.Offset + delta.Y
        )
    end

    miniBar.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then

            return
        end

        miniDragging = true
        miniDragStart = input.Position
        miniStartPosition = miniBar.Position

        if input.UserInputType == Enum.UserInputType.Touch then
            miniDragInput = input
        else
            miniDragInput = nil
        end

        if miniDragConnection then
            miniDragConnection:Disconnect()
        end

        miniDragConnection = UserInputService.InputChanged:Connect(function(changedInput)
            if not miniDragging then
                return
            end

            if changedInput.UserInputType == Enum.UserInputType.MouseMovement then
                updateMiniDrag(changedInput)
            elseif changedInput.UserInputType == Enum.UserInputType.Touch
                and changedInput == miniDragInput then

                updateMiniDrag(changedInput)
            end
        end)
    end)

    miniBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            stopMiniDrag()
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            if miniDragging then
                stopMiniDrag()
            end
        end
    end)

    icon.MouseButton1Click:Connect(function()
        MainFrame.Visible = true
        MainFrame.Size = UDim2.new(0, 0, 0, 0)

        SmoothSize(
            MainFrame,
            UDim2.new(0, 250, 0, 92),
            0.3
        )

        if miniBar then
            miniBar:Destroy()
            miniBar = nil
        end
    end)
end

--=============================
-- التصغير
--=============================

MinBtn.MouseButton1Click:Connect(function()
    SmoothSize(
        MainFrame,
        UDim2.new(0, 0, 0, 0),
        0.22
    )

    task.delay(0.24, function()
        if MainFrame and MainFrame.Parent then
            MainFrame.Visible = false
        end

        createMiniBar()
    end)
end)

--=============================
-- الإغلاق
--=============================

CloseBtn.MouseButton1Click:Connect(function()
    isPersisting = false
    antiAfkEnabled = false
    freezeEnabled = false

    stopAntiAFK()

    if freezeConn then
        freezeConn:Disconnect()
        freezeConn = nil
    end

    if walkSpeedConn then
        walkSpeedConn:Disconnect()
        walkSpeedConn = nil
    end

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

LocalPlayer.CharacterAdded:Connect(function(char)
    onCharacterAdded(char)

    if freezeEnabled then
        task.wait(0.25)
        setupFreeze()
    end
end)

if LocalPlayer.Character then
    task.spawn(onCharacterAdded, LocalPlayer.Character)
end

--// WalkSpeed GUI مع Persist
--// LocalScript

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- منع إنشاء أكثر من واجهة إذا تم تشغيل السكربت مرة ثانية
local oldGui = playerGui:FindFirstChild("WalkSpeedGui")
if oldGui then
    oldGui:Destroy()
end

--==================================================
-- إعدادات الألوان
--==================================================

local COLORS = {
    Main = Color3.fromRGB(32, 35, 42),
    TopBar = Color3.fromRGB(44, 48, 58),
    Button = Color3.fromRGB(58, 63, 75),
    ButtonHover = Color3.fromRGB(75, 82, 98),
    Text = Color3.fromRGB(245, 245, 245),
    SubText = Color3.fromRGB(180, 185, 195),
    Red = Color3.fromRGB(210, 65, 65),
    RedHover = Color3.fromRGB(235, 80, 80),
    Green = Color3.fromRGB(45, 185, 90),
    GreenHover = Color3.fromRGB(60, 210, 105),
    Stroke = Color3.fromRGB(90, 98, 115)
}

--==================================================
-- إنشاء الواجهة
--==================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WalkSpeedGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = playerGui

local Frame = Instance.new("Frame")
Frame.Name = "MainFrame"
Frame.Size = UDim2.new(0, 200, 0, 58)
Frame.Position = UDim2.new(0.5, -100, 0.5, -29)
Frame.BackgroundColor3 = COLORS.Main
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui

local FrameCorner = Instance.new("UICorner")
FrameCorner.CornerRadius = UDim.new(0, 9)
FrameCorner.Parent = Frame

local FrameStroke = Instance.new("UIStroke")
FrameStroke.Color = COLORS.Stroke
FrameStroke.Thickness = 1.2
FrameStroke.Transparency = 0.25
FrameStroke.Parent = Frame

-- شريط علوي صغير
local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 20)
TopBar.Position = UDim2.new(0, 0, 0, 0)
TopBar.BackgroundColor3 = COLORS.TopBar
TopBar.BorderSizePixel = 0
TopBar.Parent = Frame

local TopBarCorner = Instance.new("UICorner")
TopBarCorner.CornerRadius = UDim.new(0, 9)
TopBarCorner.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.Size = UDim2.new(1, -55, 1, 0)
Title.Position = UDim2.new(0, 8, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "WalkSpeed"
Title.TextColor3 = COLORS.Text
Title.TextSize = 12
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local CloseButton = Instance.new("TextButton")
CloseButton.Name = "CloseButton"
CloseButton.Size = UDim2.new(0, 20, 0, 20)
CloseButton.Position = UDim2.new(1, -20, 0, 0)
CloseButton.BackgroundColor3 = COLORS.Red
CloseButton.BorderSizePixel = 0
CloseButton.Text = "×"
CloseButton.TextColor3 = COLORS.Text
CloseButton.TextSize = 16
CloseButton.Font = Enum.Font.GothamBold
CloseButton.AutoButtonColor = false
CloseButton.Parent = TopBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 5)
CloseCorner.Parent = CloseButton

local PersistButton = Instance.new("TextButton")
PersistButton.Name = "PersistButton"
PersistButton.Size = UDim2.new(0, 20, 0, 20)
PersistButton.Position = UDim2.new(1, -43, 0, 0)
PersistButton.BackgroundColor3 = COLORS.Button
PersistButton.BorderSizePixel = 0
PersistButton.Text = "P"
PersistButton.TextColor3 = COLORS.Text
PersistButton.TextSize = 12
PersistButton.Font = Enum.Font.GothamBold
PersistButton.AutoButtonColor = false
PersistButton.Parent = TopBar

local PersistCorner = Instance.new("UICorner")
PersistCorner.CornerRadius = UDim.new(0, 5)
PersistCorner.Parent = PersistButton

-- زر الناقص
local Minus = Instance.new("TextButton")
Minus.Name = "Minus"
Minus.Size = UDim2.new(0, 34, 0, 26)
Minus.Position = UDim2.new(0, 5, 0, 26)
Minus.BackgroundColor3 = COLORS.Button
Minus.BorderSizePixel = 0
Minus.Text = "−"
Minus.TextColor3 = COLORS.Text
Minus.TextSize = 22
Minus.Font = Enum.Font.GothamBold
Minus.AutoButtonColor = false
Minus.Parent = Frame

local MinusCorner = Instance.new("UICorner")
MinusCorner.CornerRadius = UDim.new(0, 6)
MinusCorner.Parent = Minus

-- مربع الرقم
local Num = Instance.new("TextBox")
Num.Name = "Number"
Num.Size = UDim2.new(0, 114, 0, 26)
Num.Position = UDim2.new(0, 43, 0, 26)
Num.BackgroundColor3 = Color3.fromRGB(24, 27, 33)
Num.BorderSizePixel = 0
Num.TextColor3 = COLORS.Text
Num.PlaceholderText = "Speed"
Num.PlaceholderColor3 = COLORS.SubText
Num.Text = "16"
Num.TextSize = 16
Num.Font = Enum.Font.GothamBold
Num.TextScaled = false
Num.ClearTextOnFocus = true
Num.TextXAlignment = Enum.TextXAlignment.Center
Num.Parent = Frame

local NumCorner = Instance.new("UICorner")
NumCorner.CornerRadius = UDim.new(0, 6)
NumCorner.Parent = Num

local NumStroke = Instance.new("UIStroke")
NumStroke.Color = COLORS.Stroke
NumStroke.Thickness = 1
NumStroke.Transparency = 0.35
NumStroke.Parent = Num

-- زر الزائد
local Plus = Instance.new("TextButton")
Plus.Name = "Plus"
Plus.Size = UDim2.new(0, 34, 0, 26)
Plus.Position = UDim2.new(1, -39, 0, 26)
Plus.BackgroundColor3 = COLORS.Button
Plus.BorderSizePixel = 0
Plus.Text = "+"
Plus.TextColor3 = COLORS.Text
Plus.TextSize = 20
Plus.Font = Enum.Font.GothamBold
Plus.AutoButtonColor = false
Plus.Parent = Frame

local PlusCorner = Instance.new("UICorner")
PlusCorner.CornerRadius = UDim.new(0, 6)
PlusCorner.Parent = Plus

--==================================================
-- المتغيرات
--==================================================

local humanoid = nil
local number = 16
local originalSpeed = 16
local isPersisting = false
local editingNumber = false

local characterConnection
local walkSpeedConnection

local plusConnection
local minusConnection
local closeConnection
local persistConnection
local focusedConnection
local focusLostConnection

--==================================================
-- وظائف مساعدة
--==================================================

local function Notify(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = duration or 2
        })
    end)
end

local function SetPersistButtonColor()
    if isPersisting then
        PersistButton.BackgroundColor3 = COLORS.Green
    else
        PersistButton.BackgroundColor3 = COLORS.Button
    end
end

local function UpdateNum()
    if number == nil then
        number = 16
    end

    Num.Text = tostring(number)

    if humanoid and humanoid.Parent then
        humanoid.WalkSpeed = number
    end
end

--==================================================
-- عند ظهور شخصية جديدة
--==================================================

local function onCharacterAdded(character)
    humanoid = character:WaitForChild("Humanoid", 10)

    if not humanoid then
        return
    end

    -- حذف اتصال الشخصية القديمة
    if walkSpeedConnection then
        walkSpeedConnection:Disconnect()
        walkSpeedConnection = nil
    end

    if isPersisting then
        -- الحفاظ على السرعة المحفوظة بعد تغيير الشخصية
        humanoid.WalkSpeed = number
    else
        -- عند عدم تفعيل Persist، استعمال السرعة الجديدة
        number = humanoid.WalkSpeed
        originalSpeed = number
    end

    -- مراقبة أي تغيير خارجي في السرعة
    walkSpeedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if isPersisting and humanoid and humanoid.Parent then
            if humanoid.WalkSpeed ~= number then
                humanoid.WalkSpeed = number
            end
        end
    end)

    UpdateNum()
end

--==================================================
-- زر Persist
--==================================================

local function TogglePersist()
    isPersisting = not isPersisting

    if isPersisting then
        if humanoid and humanoid.Parent then
            number = humanoid.WalkSpeed
        end

        SetPersistButtonColor()

        Notify(
            "[Persist] ON",
            "السرعة المحفوظة: " .. tostring(number),
            2
        )
    else
        SetPersistButtonColor()

        Notify(
            "[Persist] OFF",
            "تم إلغاء حفظ السرعة",
            2
        )
    end

    UpdateNum()
end

--==================================================
-- تنظيف الاتصالات
--==================================================

local function DisconnectConnection(connection)
    if connection then
        connection:Disconnect()
    end
end

--==================================================
-- إغلاق السكريبت
--==================================================

local function CloseScript()
    isPersisting = false

    -- إرجاع السرعة الأصلية
    if humanoid and humanoid.Parent then
        humanoid.WalkSpeed = originalSpeed
    end

    DisconnectConnection(plusConnection)
    DisconnectConnection(minusConnection)
    DisconnectConnection(closeConnection)
    DisconnectConnection(persistConnection)
    DisconnectConnection(focusedConnection)
    DisconnectConnection(focusLostConnection)
    DisconnectConnection(characterConnection)
    DisconnectConnection(walkSpeedConnection)

    if ScreenGui then
        ScreenGui:Destroy()
    end

    Notify(
        "[WalkSpeed]",
        "تم إغلاق الواجهة وإرجاع السرعة",
        3
    )
end

--==================================================
-- تأثيرات مرور الماوس
--==================================================

local function AddHoverEffect(button, normalColor, hoverColor)
    button.MouseEnter:Connect(function()
        button.BackgroundColor3 = hoverColor
    end)

    button.MouseLeave:Connect(function()
        if button == PersistButton and isPersisting then
            button.BackgroundColor3 = COLORS.Green
        else
            button.BackgroundColor3 = normalColor
        end
    end)
end

AddHoverEffect(Plus, COLORS.Button, COLORS.ButtonHover)
AddHoverEffect(Minus, COLORS.Button, COLORS.ButtonHover)
AddHoverEffect(CloseButton, COLORS.Red, COLORS.RedHover)
AddHoverEffect(PersistButton, COLORS.Button, COLORS.GreenHover)

--==================================================
-- ربط الأحداث
--==================================================

characterConnection = player.CharacterAdded:Connect(onCharacterAdded)

if player.Character then
    task.spawn(function()
        onCharacterAdded(player.Character)
    end)
end

plusConnection = Plus.MouseButton1Click:Connect(function()
    number = number + 1
    UpdateNum()
end)

minusConnection = Minus.MouseButton1Click:Connect(function()
    if number > 0 then
        number = number - 1
        UpdateNum()
    end
end)

persistConnection = PersistButton.MouseButton1Click:Connect(TogglePersist)

closeConnection = CloseButton.MouseButton1Click:Connect(CloseScript)

focusedConnection = Num.Focused:Connect(function()
    editingNumber = true
end)

focusLostConnection = Num.FocusLost:Connect(function(enterPressed)
    editingNumber = false

    local value = tonumber(Num.Text)

    if value and value >= 0 then
        number = value
        UpdateNum()
    else
        UpdateNum()
    end
end)

--==================================================
-- التشغيل الأولي
--==================================================

SetPersistButtonColor()

Notify(
    "WalkSpeed GUI",
    "اضغط P لحفظ السرعة بعد تغيير الشخصية",
    5
)

if humanoid then
    UpdateNum()
end

-- Respect PVP [BETA] - ESP & Aimbot
-- Среда: Xeno LuaExecutor
-- Игра: Respect PVP [BETA] (PlaceId: 103921126484906)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- Настройки
local Settings = {
    ESP = {
        Enabled = true,
        Color = Color3.fromRGB(255, 0, 0), -- Красный цвет
        Transparency = 0.5,
        ShowDistance = true,
    },
    Aimbot = {
        Enabled = true,
        FOV = 120, -- Радиус поиска цели (в пикселях)
        Smoothness = 0.15, -- Плавность наведения (0.01 - мгновенно, 1 - очень плавно)
        TargetPart = "Head", -- Куда целимся: "Head" или "HumanoidRootPart"
        TeamCheck = false, -- Игнорировать союзников (если в игре есть команды)
    }
}

-- Хранилища
local ESPObjects = {}
local FOVCircle = nil
local Connections = {}

-- ==========================================
-- ESP (Highlight)
-- ==========================================
local function CreateESP(player)
    if player == LocalPlayer then return end
    if ESPObjects[player] then return end

    local function AddHighlight(character)
        if not character then return end
        -- Удаляем старый, если есть
        local existing = character:FindFirstChild("XenoESP")
        if existing then existing:Destroy() end

        local highlight = Instance.new("Highlight")
        highlight.Name = "XenoESP"
        highlight.Adornee = character
        highlight.FillColor = Settings.ESP.Color
        highlight.OutlineColor = Settings.ESP.Color
        highlight.FillTransparency = Settings.ESP.Transparency
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = character

        -- Добавляем имя и дистанцию
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "XenoESPInfo"
        billboard.Adornee = character:WaitForChild("Head", 2)
        if not billboard.Adornee then
            billboard.Adornee = character:FindFirstChild("HumanoidRootPart")
        end
        billboard.Size = UDim2.new(0, 200, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 2.5, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = character

        local label = Instance.new("TextLabel")
        label.Name = "InfoLabel"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = Settings.ESP.Color
        label.TextStrokeTransparency = 0
        label.TextScaled = true
        label.Font = Enum.Font.SourceSansBold
        label.Text = player.Name
        label.Parent = billboard

        ESPObjects[player] = {Highlight = highlight, Billboard = billboard, Label = label}
    end

    if player.Character then
        AddHighlight(player.Character)
    end
    table.insert(Connections, player.CharacterAdded:Connect(AddHighlight))
end

local function RemoveESP(player)
    if ESPObjects[player] then
        if ESPObjects[player].Highlight then ESPObjects[player].Highlight:Destroy() end
        if ESPObjects[player].Billboard then ESPObjects[player].Billboard:Destroy() end
        ESPObjects[player] = nil
    end
end

local function UpdateESP()
    for player, data in pairs(ESPObjects) do
        if player.Character and data.Label then
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            local head = player.Character:FindFirstChild("Head")
            if hrp and head then
                local distance = math.floor((LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and (LocalPlayer.Character.HumanoidRootPart.Position - hrp.Position).Magnitude) or 0)
                data.Label.Text = string.format("%s [%d studs]", player.Name, distance)
            end
        end
    end
end-- ==========================================
-- Aimbot
-- ==========================================
local function GetClosestTarget()
    local closest = nil
    local shortestDist = Settings.Aimbot.FOV
    local mousePos = UserInputService:GetMouseLocation()

    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if Settings.Aimbot.TeamCheck and player.Team == LocalPlayer.Team then continue end

        local character = player.Character
        if not character then continue end

        local targetPart = character:FindFirstChild(Settings.Aimbot.TargetPart)
        local humanoid = character:FindFirstChildOfClass("Humanoid")

        if targetPart and humanoid and humanoid.Health > 0 then
            local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
            if onScreen then
                local distToMouse = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                if distToMouse < shortestDist then
                    shortestDist = distToMouse
                    closest = targetPart
                end
            end
        end
    end
    return closest
end

local function AimAt(target)
    if not target then return end
    local targetPos = target.Position
    local currentCF = Camera.CFrame
    local targetCF = CFrame.new(currentCF.Position, targetPos)
    Camera.CFrame = currentCF:Lerp(targetCF, Settings.Aimbot.Smoothness)
end

-- ==========================================
-- FOV Circle
-- ==========================================
local function CreateFOVCircle()
    if FOVCircle then FOVCircle:Remove() end
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Visible = Settings.Aimbot.Enabled
    FOVCircle.Radius = Settings.Aimbot.FOV
    FOVCircle.Thickness = 2
    FOVCircle.Color = Color3.fromRGB(255, 255, 255)
    FOVCircle.Transparency = 0.8
    FOVCircle.Filled = false
    FOVCircle.Position = UserInputService:GetMouseLocation()
end

-- ==========================================
-- Инициализация
-- ==========================================
-- Подключаем существующих игроков
for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        CreateESP(player)
    end
end

-- Обработчики событий
Players.PlayerAdded:Connect(function(player)
    if Settings.ESP.Enabled and player ~= LocalPlayer then
        CreateESP(player)
    end
end)

Players.PlayerRemoving:Connect(RemoveESP)

-- Основной цикл
RunService.RenderStepped:Connect(function()
    -- Обновление FOV круга
    if FOVCircle then
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Radius = Settings.Aimbot.FOV
        FOVCircle.Visible = Settings.Aimbot.Enabled
    end

    -- ESP обновление
    if Settings.ESP.Enabled then
        UpdateESP()
    end

    -- Aimbot логика (работает при зажатой правой кнопке мыши)
    if Settings.Aimbot.Enabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local target = GetClosestTarget()
        if target then
            AimAt(target)
        end
    end
end)

-- Создаём FOV круг
CreateFOVCircle()

print("Respect PVP Script Loaded | ESP: ON | Aimbot: Hold RMB")

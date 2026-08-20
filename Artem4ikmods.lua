-- ==========================================
-- Artem4ikMods — FINAL CLEAN CODE (LOST FRONT)
-- ==========================================
local VISIBLE_COLOR, HIDDEN_COLOR = Color3.fromRGB(0, 255, 120), Color3.fromRGB(255, 70, 70)
local espEnabled, silentAimEnabled, fovRadius = true, false, 100

local Players, Camera = game:GetService("Players"), workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local CoreGui, UserInputService, RunService = game:GetService("CoreGui"), game:GetService("UserInputService"), game:GetService("RunService")

-- Очистка памяти при перезапуске скрипта
if shared.ArtemFov then shared.ArtemFov.Visible = false shared.ArtemFov:Remove() end
if shared.ArtemConns then for _, c in ipairs(shared.ArtemConns) do if c.Connected then c:Disconnect() end end end
shared.ArtemConns = {}
local conns = shared.ArtemConns

local ignoreCache = {LocalPlayer.Character, Camera, workspace.Terrain}

-- ==========================================
-- УЛЬТРА-ЛЕГКАЯ ПРОВЕРКА СТЕН (WALL CHECK)
-- ==========================================
local function isPlayerVisible(targetChar)
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("Head") or not targetChar:FindFirstChild("Head") then return false end
    local startPos = Camera.CFrame.Position
    local endPos = targetChar.Head.Position
    local direction = endPos - startPos
    
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    
    local currentIgnore = {unpack(ignoreCache), targetChar}
    raycastParams.FilterIgnoreList = currentIgnore
    
    local hit = workspace:Raycast(startPos, direction, raycastParams)
    local loops = 0 
    
    while hit and loops < 4 do
        loops = loops + 1
        local name = hit.Instance.Name:lower()
        -- Пропускаем траву, кусты, листья, сетки и прозрачный декор
        if name:find("leaf") or name:find("leave") or name:find("bush") or name:find("tree") or name:find("grass") or 
           name:find("wire") or name:find("net") or name:find("mesh") or name:find("glass") or 
           not hit.Instance.CanCollide or hit.Instance.Transparency > 0.4 then
            table.insert(currentIgnore, hit.Instance)
            raycastParams.FilterIgnoreList = currentIgnore
            local newStart = hit.Position + (direction.Unit * 0.1)
            hit = workspace:Raycast(newStart, endPos - newStart, raycastParams)
        else
            return false -- Уперлись в забор или стену
        end
    end
    return true
end

-- ==========================================
-- СТАБИЛЬНЫЙ ESP И НАВОДКА (AIM)
-- ==========================================
local function removeESP(char)
    if char and char:FindFirstChild("PlayerESP") then char.PlayerESP:Destroy() end
end

table.insert(conns, RunService.RenderStepped:Connect(function()
    if not espEnabled then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Head") then
            local char = p.Character
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local distance = myRoot and (char.HumanoidRootPart.Position - myRoot.Position).Magnitude or 9999
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            local _, onScreen = Camera:WorldToViewportPoint(char.Head.Position)
            
            if distance <= 300 and humanoid and humanoid.Health > 0 and onScreen then
                local highlight = char:FindFirstChild("PlayerESP") or Instance.new("Highlight")
                if not highlight.Parent then
                    highlight.Name = "PlayerESP"
                    highlight.OutlineColor = Color3.new(1,1,1)
                    highlight.FillTransparency = 0.5
                    highlight.OutlineTransparency = 0
                    highlight.Adornee = char
                    highlight.Parent = char
                end
                highlight.FillColor = isPlayerVisible(char) and VISIBLE_COLOR or HIDDEN_COLOR
            else
                removeESP(char)
            end
        end
    end
end))

local FovCircle = Drawing.new("Circle")
FovCircle.Thickness, FovCircle.NumSides, FovCircle.Filled, FovCircle.Color, FovCircle.Transparency, FovCircle.Visible = 1, 60, false, Color3.new(1,1,1), 0.6, false
shared.ArtemFov = FovCircle

table.insert(conns, RunService.RenderStepped:Connect(function()
    FovCircle.Radius = fovRadius
    if silentAimEnabled then
        local mousePos = UserInputService:GetMouseLocation()
        FovCircle.Position = Vector2.new(mousePos.X, mousePos.Y)
        FovCircle.Visible = true
    else
        FovCircle.Visible = false
    end
end))

local function getClosestValidPlayer()
    local closest, shortestDistance = nil, fovRadius
    local mousePos = UserInputService:GetMouseLocation()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") and p.Character:FindFirstChild("HumanoidRootPart") then
            local char = p.Character
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and (char.HumanoidRootPart.Position - myRoot.Position).Magnitude <= 300 then
                local screenPos, onScreen = Camera:WorldToViewportPoint(char.Head.Position)
                if onScreen then
                    local mouseDistance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                    if mouseDistance < shortestDistance and isPlayerVisible(char) then
                        shortestDistance = mouseDistance
                        closest = p
                    end
                end
            end
        end
    end
    return closest
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method, args = getnamecallmethod(), {...}
    if silentAimEnabled and not checkcaller() and method == "Raycast" and self == workspace then
        local target = getClosestValidPlayer()
        if target and target.Character and target.Character:FindFirstChild("Head") then
            local origin, originalDirection = args[1], args[2]
            if typeof(origin) == "Vector3" and typeof(originalDirection) == "Vector3" then
                args[2] = (target.Character.Head.Position - origin).Unit * originalDirection.Magnitude
                return oldNamecall(self, unpack(args))
            end
        end
    end
    return oldNamecall(self, ...)
end)

-- ==========================================
-- МИНИМАЛИСТИЧНЫЙ ИНТЕРФЕЙС GUI
-- ==========================================
if CoreGui:FindFirstChild("LostFrontCheatGUI") then CoreGui.LostFrontCheatGUI:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name, ScreenGui.ResetOnSpawn, ScreenGui.Parent = "LostFrontCheatGUI", false, CoreGui

local MainFrame = Instance.new("Frame")
MainFrame.Name, MainFrame.Size, MainFrame.Position, MainFrame.BackgroundColor3, MainFrame.BackgroundTransparency, MainFrame.Active, MainFrame.Parent = "MainFrame", UDim2.new(0, 240, 0, 95), UDim2.new(0, 40, 1, -150) , Color3.fromRGB(15, 15, 15), 0.2, true, ScreenGui

-- Логика перетаскивания (Drag)
local dragging, dragInput, dragStart, startPos
table.insert(conns, MainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging, dragStart, startPos = true, input.Position, MainFrame.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end))
table.insert(conns, MainFrame.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end end))
table.insert(conns, UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 6)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color, MainStroke.Transparency = Color3.fromRGB(255, 255, 255), 0.8

local TitleLabel = Instance.new("TextLabel", MainFrame)
TitleLabel.Size, TitleLabel.Position, TitleLabel.BackgroundTransparency, TitleLabel.Text, TitleLabel.TextColor3, TitleLabel.Font, TitleLabel.TextSize, TitleLabel.TextXAlignment = UDim2.new(1, -40, 0, 25), UDim2.new(0, 10, 0, 2), 1, "Artem4ikMods", Color3.fromRGB(255, 180, 0), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left

local ToggleESP = Instance.new("TextButton", MainFrame)
ToggleESP.Size, ToggleESP.Position, ToggleESP.BackgroundColor3, ToggleESP.Text, ToggleESP.TextColor3, ToggleESP.Font, ToggleESP.TextSize = UDim2.new(0, 95, 0, 30), UDim2.new(0, 10, 0, 30), Color3.fromRGB(25, 25, 25), "ESP: ON", Color3.fromRGB(0, 255, 120), Enum.Font.GothamBold, 12
Instance.new("UICorner", ToggleESP).CornerRadius = UDim.new(0, 4)
ToggleESP.MouseButton1Click:Connect(function()
    espEnabled = not espEnabled
    if espEnabled then ToggleESP.Text, ToggleESP.TextColor3 = "ESP: ON", Color3.fromRGB(0, 255, 120)
    else for _, p in ipairs(Players:GetPlayers()) do if p.Character then removeESP(p.Character) end end ToggleESP.Text, ToggleESP.TextColor3 = "ESP: OFF", Color3.fromRGB(255, 70, 70) end
end)

local ToggleAim = Instance.new("TextButton", MainFrame)
ToggleAim.Size, ToggleAim.Position, ToggleAim.BackgroundColor3, ToggleAim.Text, ToggleAim.TextColor3, ToggleAim.Font, ToggleAim.TextSize = UDim2.new(0, 95, 0, 30), UDim2.new(0, 110, 0, 30), Color3.fromRGB(25, 25, 25), "AIM: OFF", Color3.fromRGB(255, 70, 70), Enum.Font.GothamBold, 12Instance.new("UICorner", ToggleAim).CornerRadius = UDim.new(0, 4)ToggleAim.MouseButton1Click:Connect(function()silentAimEnabled = not silentAimEnabledToggleAim.Text, ToggleAim.TextColor3 = silentAimEnabled and "AIM: ON" or "AIM: OFF", silentAimEnabled and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 70, 70)end)local CloseButton = Instance.new("TextButton", MainFrame)CloseButton.Size, CloseButton.Position, CloseButton.BackgroundTransparency, CloseButton.Text, CloseButton.TextColor3, CloseButton.Font, CloseButton.TextSize = UDim2.new(0, 20, 0, 20), UDim2.new(1, -25, 0, 5), 1, "✕", Color3.fromRGB(150, 150, 150), Enum.Font.GothamBold, 14CloseButton.MouseButton1Click:Connect(function() MainFrame.Visible = false end)local FovLabel = Instance.new("TextLabel", MainFrame)FovLabel.Size, FovLabel.Position, FovLabel.BackgroundTransparency, FovLabel.Text, FovLabel.TextColor3, FovLabel.Font, FovLabel.TextSize, FovLabel.TextXAlignment = UDim2.new(0, 120, 0, 25), UDim2.new(0, 10, 0, 65), 1, "FOV Radius: " .. fovRadius, Color3.fromRGB(200, 200, 200), Enum.Font.Gotham, 12, Enum.TextXAlignment.Leftlocal BtnMinus = Instance.new("TextButton", MainFrame)BtnMinus.Size, BtnMinus.Position, BtnMinus.BackgroundColor3, BtnMinus.Text, BtnMinus.TextColor3, BtnMinus.Font, BtnMinus.TextSize = UDim2.new(0, 25, 0, 20), UDim2.new(0, 140, 0, 67), Color3.fromRGB(30, 30, 30), "-", Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold, 14Instance.new("UICorner", BtnMinus).CornerRadius = UDim.new(0, 4)BtnMinus.MouseButton1Click:Connect(function() if fovRadius > 20 then fovRadius = fovRadius - 20 FovLabel.Text = "FOV Radius: " .. fovRadius end end)local BtnPlus = Instance.new("TextButton", MainFrame)BtnPlus.Size, BtnPlus.Position, BtnPlus.BackgroundColor3, BtnPlus.Text, BtnPlus.TextColor3, BtnPlus.Font, BtnPlus.TextSize = UDim2.new(0, 25, 0, 20), UDim2.new(0, 170, 0, 67), Color3.fromRGB(30, 30, 30), "+", Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold, 14Instance.new("UICorner", BtnPlus).CornerRadius = UDim.new(0, 4)BtnPlus.MouseButton1Click:Connect(function() if fovRadius < 600 then fovRadius = fovRadius + 20 FovLabel.Text = "FOV Radius: " .. fovRadius end end)

table.insert(conns, UserInputService.InputBegan:Connect(function(i, p)if not p and i.KeyCode == Enum.KeyCode.K then MainFrame.Visible = not MainFrame.Visible endend))

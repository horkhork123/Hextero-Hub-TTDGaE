local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local AllEggTypes = {
    "BasicEgg", "RareEgg", "EpicEgg", "LegendaryEgg",
    "DarknessEgg", "AstroEgg", "OverloadEgg"
}

local AutoBuyEnabled, BuyAllEggs = false, false
local SelectedEggs = table.clone(AllEggTypes)

local AutoHatchEnabled, HatchAllEggs = false, false
local SelectedHatchEggs = table.clone(AllEggTypes)

local AutoPlaceEnabled, PlaceGridSpacing, PlaceMargin = false, 6, 10
local OccupiedCells = {}

local AutoPickupEnabled = false
local MyPlotCFrame = nil

-- Функция поиска плота (строго по табличкам и владельцу)
local function FindPlot()
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    local myName = LocalPlayer.Name:lower()
    local myDisplay = LocalPlayer.DisplayName:lower()

    for _, plot in ipairs(plots:GetChildren()) do
        for _, desc in ipairs(plot:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Text ~= "" then
                local t = desc.Text:lower()
                if string.find(t, "my plot", 1, true) or string.find(t, myName, 1, true) or string.find(t, myDisplay, 1, true) then
                    return plot:GetPivot()
                end
            end
            if desc:IsA("ObjectValue") and desc.Value == LocalPlayer then
                return plot:GetPivot()
            end
        end
    end
    return nil
end

-- Функция сохранения (запоминает в память и в файл)
local function SaveMyPlot()
    local pos = FindPlot()
    if pos then
        MyPlotCFrame = pos
        local file = io.open("hextero_plot.txt", "w")
        if file then
            file:write(tostring(pos.Position.X) .. "," .. tostring(pos.Position.Y) .. "," .. tostring(pos.Position.Z))
            file:close()
        end
        return true
    end
    return false
end

-- Загружаем координаты из файла при старте (если есть)
local file = io.open("hextero_plot.txt", "r")
if file then
    local content = file:read("*a")
    file:close()
    local x, y, z = string.match(content, "([^,]+),([^,]+),([^,]+)")
    if x and y and z then
        MyPlotCFrame = CFrame.new(tonumber(x), tonumber(y), tonumber(z))
    end
end

local function GetChar()
    local c = LocalPlayer.Character
    if not c or not c.Parent then return nil, nil, nil end
    local root = c:FindFirstChild("HumanoidRootPart")
    local hum = c:FindFirstChildWhichIsA("Humanoid")
    if not root or not hum or hum.Health <= 0 then return nil, nil, nil end
    return c, root, hum
end

local function GetPromptWorldPosition(prompt)
    local p = prompt.Parent
    if not p then return nil end
    if p:IsA("Attachment") then return p.WorldCFrame.Position end
    if p:IsA("BasePart") then return p.Position end
    if p:IsA("Model") then return p:GetPivot().Position end
    local part = prompt:FindFirstAncestorWhichIsA("BasePart")
    if part then return part.Position end
    local model = prompt:FindFirstAncestorWhichIsA("Model")
    if model then return model:GetPivot().Position end
    return nil
end

local function TriggerPrompt(prompt, targetPos)
    local _, root = GetChar()
    if not root or not prompt or not prompt.Parent then return end
    root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 2), targetPos)
    task.wait(0.15)
    if typeof(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, prompt)
        return
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait((prompt.HoldDuration or 0) + 0.08)
        prompt:InputHoldEnd()
    end)
end

local function HatchEggStep()
    if not AutoHatchEnabled then return end
    if not MyPlotCFrame then
        MyPlotCFrame = FindPlot() -- Ищем только если изначально пусто
    end
    if not MyPlotCFrame then return end

    local placedItems = workspace:FindFirstChild("PlacedItems") or workspace
    for _, obj in ipairs(placedItems:GetDescendants()) do
        if not AutoHatchEnabled then return end
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local act = (obj.ActionText or ""):lower()
            local obt = (obj.ObjectText or ""):lower()
            local isDonate = string.find(act, "robux", 1, true) or string.find(act, "instantly", 1, true)
            if not isDonate then
                local isHatch = string.find(act, "hatch", 1, true) or string.find(act, "open", 1, true) or string.find(act, "grow", 1, true)
                if isHatch then
                    local model = obj:FindFirstAncestorWhichIsA("Model")
                    local modelName = ((model and model.Name) or ""):gsub("%s+", ""):lower()
                    local allowed = HatchAllEggs
                    if not allowed then
                        for _, sel in ipairs(SelectedHatchEggs) do
                            local s = sel:lower()
                            if string.find(obt:gsub("%s+", ""), s, 1, true) or string.find(modelName, s, 1, true) then
                                allowed = true; break
                            end
                        end
                    end
                    if allowed then
                        local p = GetPromptWorldPosition(obj)
                        if p and (p - MyPlotCFrame.Position).Magnitude < 70 then
                            TriggerPrompt(obj, p)
                            task.wait(0.35)
                            return
                        end
                    end
                end
            end
        end
    end
end

local function PickupToiletStep()
    if not AutoPickupEnabled then return end
    if not MyPlotCFrame then
        MyPlotCFrame = FindPlot() -- Ищем только если изначально пусто
    end
    if not MyPlotCFrame then return end

    local placedItems = workspace:FindFirstChild("PlacedItems")
    if not placedItems then return end

    for _, obj in ipairs(placedItems:GetDescendants()) do
        if not AutoPickupEnabled then return end
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local act = (obj.ActionText or ""):lower()
            local obt = (obj.ObjectText or ""):lower()
            local isEgg = string.find(obt, "egg", 1, true) or string.find(act, "hatch", 1, true)
            local isPickup = string.find(act, "pick", 1, true) or string.find(act, "take", 1, true) or string.find(act, "grab", 1, true)
            
            if not isEgg and isPickup then
                local p = GetPromptWorldPosition(obj)
                if p and (p - MyPlotCFrame.Position).Magnitude < 60 then
                    TriggerPrompt(obj, p)
                    task.wait(0.3)
                    return
                end
            end
        end
    end
end

local function BuyEggStep()
    if not AutoBuyEnabled then return end
    local searchRoot = workspace:FindFirstChild("ConveyorEggs") or workspace
    for _, obj in ipairs(searchRoot:GetDescendants()) do
        if not AutoBuyEnabled then break end
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local model = obj.Parent
            while model and model ~= searchRoot and not model:IsA("Model") do model = model.Parent end
            local name = ((model and model.Name) or obj.ObjectText or ""):gsub("%s+", ""):lower()
            local isEgg = string.find(name, "egg", 1, true) or string.find((obj.ObjectText or ""):lower(), "egg", 1, true)
            if isEgg then
                local allowed = BuyAllEggs
                if not allowed then
                    for _, sel in ipairs(SelectedEggs) do
                        if string.find(name, sel:lower(), 1, true) then allowed = true; break end
                    end
                end
                if allowed then
                    local p = GetPromptWorldPosition(obj)
                    if p then
                        TriggerPrompt(obj, p)
                        task.wait(0.25)
                        break
                    end
                end
            end
        end
    end
end

local function GetMyPlot()
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    local _, root = GetChar()
    if root then
        local closest, minD = nil, math.huge
        for _, p in ipairs(plots:GetChildren()) do
            local d = (p:GetPivot().Position - root.Position).Magnitude
            if d < minD then minD, closest = d, p end
        end
        return closest
    end
end

local function GetPlotFloor(plot)
    if plot:IsA("BasePart") then return plot end
    local best, maxA = nil, 0
    for _, d in ipairs(plot:GetDescendants()) do
        if d:IsA("BasePart") and d.CanCollide then
            local a = d.Size.X * d.Size.Z
            if a > maxA then maxA, best = a, d end
        end
    end
    return best
end

local function GetEggTool()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if char then
        for _, it in ipairs(char:GetChildren()) do
            if it:IsA("Tool") and string.find(it.Name:lower(), "egg") then return it end
        end
    end
    if bp then
        for _, it in ipairs(bp:GetChildren()) do
            if it:IsA("Tool") and string.find(it.Name:lower(), "egg") then return it end
        end
    end
    return nil
end

local function IsSpotFree(pos, floor)
    local params = OverlapParams.new()
    local fl = { floor }
    if LocalPlayer.Character then table.insert(fl, LocalPlayer.Character) end
    params.FilterDescendantsInstances = fl
    params.FilterType = Enum.RaycastFilterType.Exclude
    return #workspace:GetPartBoundsInRadius(pos + Vector3.new(0, 2.5, 0), 2.5, params) == 0
end

local function FindNextFreeSpot(floor)
    local cf, size = floor.CFrame, floor.Size
    local hx, hz = size.X/2 - PlaceMargin, size.Z/2 - PlaceMargin
    if hx <= 0 or hz <= 0 then return nil end
    for x = -hx, hx, PlaceGridSpacing do
        for z = -hz, hz, PlaceGridSpacing do
            local key = math.round(x) .. "_" .. math.round(z)
            if not OccupiedCells[key] then
                local wp = cf:PointToWorldSpace(Vector3.new(x, size.Y/2, z))
                if IsSpotFree(wp, floor) then return wp, key end
                OccupiedCells[key] = true
            end
        end
    end
    return nil
end

local function PlaceEggStep()
    local _, root, hum = GetChar()
    if not root or not hum then return end
    local plot = GetMyPlot()
    if not plot then return end
    local floor = GetPlotFloor(plot)
    if not floor then return end
    local tool = GetEggTool()
    if not tool then return end
    if tool.Parent ~= LocalPlayer.Character then
        hum:EquipTool(tool)
        task.wait(0.2)
    end
    local pos, key = FindNextFreeSpot(floor)
    if not pos then return end
    local rel = floor.CFrame:PointToObjectSpace(pos)
    if math.abs(rel.X) > floor.Size.X/2 or math.abs(rel.Z) > floor.Size.Z/2 then return end

    root.CFrame = CFrame.lookAt(pos + Vector3.new(0, 3, 3), pos + Vector3.new(0, 3, 0))
    task.wait(0.12)
    local cam = workspace.CurrentCamera
    local oldType, oldCF = cam.CameraType, cam.CFrame
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 12, 0.1), pos)
    task.wait(0.1)
    local vp = cam.ViewportSize
    local cx, cy = math.floor(vp.X/2), math.floor(vp.Y/2)
    VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
    task.wait(0.05)
    tool:Activate()
    if typeof(mouse1click) == "function" then pcall(mouse1click) end
    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
    task.wait(0.1)
    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
    task.wait(0.12)
    cam.CameraType, cam.CFrame = oldType, oldCF
    if not tool.Parent or not IsSpotFree(pos, floor) then
        OccupiedCells[key] = true
    end
end

task.spawn(function() while task.wait(0.55) do if AutoPlaceEnabled then pcall(PlaceEggStep) end end end)
task.spawn(function() while task.wait(0.50) do if AutoBuyEnabled  then pcall(BuyEggStep)  end end end)
task.spawn(function() while task.wait(0.50) do if AutoHatchEnabled then pcall(HatchEggStep) end end end)
task.spawn(function() while task.wait(0.50) do if AutoPickupEnabled then pcall(PickupToiletStep) end end end)

local Window = Rayfield:CreateWindow({
    Name = "Hextero Hub",
    LoadingTitle = "Loading Hextero Hub",
    LoadingSubtitle = "by RALZZ_BOT",
    ConfigurationSaving = { Enabled = false }
})

local MainTab = Window:CreateTab("Main", 4483362458)
local BuyTab = Window:CreateTab("Buy", 4483362458)
local PlaceTab = Window:CreateTab("Place", 4483362458)
local HatchTab = Window:CreateTab("Hatch", 4483362458)
local SellTab = Window:CreateTab("Pickup", 4483362458)

-- Лейбл статуса
local plotStatus = MainTab:CreateLabel("Plot: " .. (MyPlotCFrame and "Loaded from file" or "Not saved yet"))

MainTab:CreateButton({
    Name = "Save My Plot (Stand on it)",
    Callback = function()
        if SaveMyPlot() then
            plotStatus:Set("Plot: Saved to file successfully")
            Rayfield:Notify({ Title = "Success", Content = "Plot coordinates saved. Will remember until script restart.", Duration = 5 })
        else
            Rayfield:Notify({ Title = "Error", Content = "Could not find your plot. Make sure you are standing on it.", Duration = 5 })
        end
    end
})

MainTab:CreateButton({
    Name = "Teleport to Base",
    Callback = function() 
        if MyPlotCFrame then 
            local _, root = GetChar()
            if root then root.CFrame = MyPlotCFrame + Vector3.new(0, 3, 0) end
        else
            Rayfield:Notify({ Title = "Error", Content = "No saved plot coordinates found.", Duration = 3 })
        end
    end
})

BuyTab:CreateToggle({ Name = "Auto Buy", CurrentValue = false, Callback = function(v) AutoBuyEnabled = v end })
BuyTab:CreateToggle({ Name = "Buy All", CurrentValue = false, Callback = function(v) BuyAllEggs = v end })
BuyTab:CreateDropdown({ Name = "Select Eggs", Options = AllEggTypes, CurrentOption = SelectedEggs, MultipleOptions = true, Callback = function(o) SelectedEggs = o end })

PlaceTab:CreateToggle({ Name = "Auto Place", CurrentValue = false, Callback = function(v) AutoPlaceEnabled = v end })
PlaceTab:CreateSlider({ Name = "Spacing", Range = { 3, 15 }, Increment = 1, CurrentValue = 6, Callback = function(v) PlaceGridSpacing = v; table.clear(OccupiedCells) end })

HatchTab:CreateToggle({ Name = "Auto Hatch", CurrentValue = false, Callback = function(v) AutoHatchEnabled = v end })
HatchTab:CreateToggle({ Name = "Hatch All", CurrentValue = true, Callback = function(v) HatchAllEggs = v end })
HatchTab:CreateDropdown({ Name = "Select Eggs", Options = AllEggTypes, CurrentOption = SelectedHatchEggs, MultipleOptions = true, Callback = function(o) SelectedHatchEggs = o end })

SellTab:CreateToggle({
    Name = "Auto Pickup (Near Base)",
    CurrentValue = false,
    Callback = function(v) 
        AutoPickupEnabled = v 
        if v and not MyPlotCFrame then
            MyPlotCFrame = FindPlot()
        end
    end
})

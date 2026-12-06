--[[
    Basketball Duels - Client-Side Visual Unlock (with UI)
    CLIENT-SIDE ONLY VISUAL SCRIPT
    
    This script ONLY changes what YOU see on your screen.
    The server does NOT see these changes, so you won't
    actually own these items. This is for visual testing only.
    
    WARNING: Using this in public games may violate ToS.
    Use only in private testing environments.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui") or game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- CONFIGURATION
-- ============================================================
local CONFIG = {
    DataPaths = {
        "PlayerData", "Data", "Inventory", "Cosmetics", 
        "Balls", "Effects", "UnlockedItems"
    },
    AttributeNames = {
        "Unlocked", "Owned", "Equipped", "HasBall", "HasEffect"
    }
}

local Stats = {
    ItemsSpoofed = 0,
    IsActive = true
}

-- ============================================================
-- HELPER: Safely wait for an object
-- ============================================================
local function waitForChildSafe(parent, name, timeout)
    local success, result = pcall(function()
        return parent:WaitForChild(name, timeout or 10)
    end)
    return success and result or nil
end

-- ============================================================
-- CORE: Hook RemoteFunctions/Events
-- ============================================================
local function hookOwnershipChecks()
    for _, remote in pairs(ReplicatedStorage:GetDescendants()) do
        if remote:IsA("RemoteFunction") then
            local name = remote.Name:lower()
            if name:find("unlock") or name:find("own") or 
               name:find("has") or name:find("check") then
                local oldInvoke = remote.InvokeServer
                remote.InvokeServer = function(self, ...)
                    local success, result = pcall(oldInvoke, self, ...)
                    if success then
                        if type(result) == "boolean" then
                            return true
                        elseif type(result) == "table" then
                            for k, v in pairs(result) do
                                if type(v) == "boolean" then
                                    result[k] = true
                                end
                            end
                            return result
                        end
                    end
                    return success and result or true
                end
            end
        end
    end
end

-- ============================================================
-- CLIENT-SIDE: Force inventory to show unlocked
-- ============================================================
local function spoofLocalInventory()
    if not Stats.IsActive then return end
    local count = 0
    
    for _, path in ipairs(CONFIG.DataPaths) do
        local container = LocalPlayer:FindFirstChild(path, true)
        if container then
            for _, item in pairs(container:GetDescendants()) do
                if item:IsA("BoolValue") and item.Value == false then
                    item.Value = true
                    count = count + 1
                end
                if item:IsA("StringValue") or item:IsA("NumberValue") then
                    if item.Value ~= "Unlocked" then
                        pcall(function() item.Value = "Unlocked" end)
                        count = count + 1
                    end
                end
            end
        end
    end
    
    for _, attr in ipairs(CONFIG.AttributeNames) do
        pcall(function()
            if not LocalPlayer:GetAttribute(attr) then
                LocalPlayer:SetAttribute(attr, true)
                count = count + 1
            end
        end)
    end
    
    Stats.ItemsSpoofed = Stats.ItemsSpoofed + count
end

-- ============================================================
-- CLIENT-SIDE: Patch Equip Remotes
-- ============================================================
local function patchEquipRemotes()
    for _, remote in pairs(ReplicatedStorage:GetDescendants()) do
        if remote:IsA("RemoteEvent") then
            local name = remote.Name:lower()
            if name:find("equip") or name:find("select") or 
               name:find("choose") or name:find("ball") then
                local oldFire = remote.FireServer
                remote.FireServer = function(self, ...)
                    return oldFire(self, ...)
                end
            end
        end
    end
end

-- ============================================================
-- CLIENT-SIDE UI PATCH
-- ============================================================
local function patchUnlockUI()
    if not Stats.IsActive then return end
    local function patchGui(gui)
        for _, obj in pairs(gui:GetDescendants()) do
            if obj:IsA("TextButton") or obj:IsA("ImageButton") then
                local txt = (obj.Text or ""):lower()
                if txt:find("locked") or txt:find("buy") or 
                   txt:find("unlock") or txt:find("purchase") then
                    obj.Active = true
                    obj.Interactable = true
                    obj.Text = "EQUIP" 
                    obj.TextColor3 = Color3.fromRGB(0, 255, 0)
                end
            end
            if obj:IsA("ImageLabel") and 
               (obj.Name:lower():find("lock") or 
                (obj.Image and obj.Image:lower():find("lock"))) then
                obj.Visible = false
            end
        end
    end
    
    for _, gui in pairs(LocalPlayer.PlayerGui:GetChildren()) do
        pcall(patchGui, gui)
    end
end

-- ============================================================
-- WATCHDOG
-- ============================================================
local function startWatchdog()
    task.spawn(function()
        while task.wait(1) do
            if Stats.IsActive then
                pcall(spoofLocalInventory)
                pcall(patchUnlockUI)
            end
        end
    end)
end

-- ============================================================
-- NEW: USER INTERFACE (UI)
-- ============================================================
local function createUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "VisualUnlockUI"
    ScreenGui.ResetOnSpawn = false
    
    -- Try to put in CoreGui to hide from game, fallback to PlayerGui
    local success = pcall(function()
        ScreenGui.Parent = CoreGui
    end)
    if not success then
        ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end

    local MainFrame = Instance.new("Frame")
    MainFrame.Size = UDim2.new(0, 220, 0, 130)
    MainFrame.Position = UDim2.new(0.5, -110, 0.5, -65)
    MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = ScreenGui
    
    local UICorner = Instance.new("UICorner")
    UICorner.CornerRadius = UDim.new(0, 8)
    UICorner.Parent = MainFrame

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, 0, 0, 30)
    Title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    Title.Text = "  Visual Unlocker"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 14
    Title.Parent = MainFrame
    
    local TitleCorner = Instance.new("UICorner")
    TitleCorner.CornerRadius = UDim.new(0, 8)
    TitleCorner.Parent = Title
    
    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Size = UDim2.new(1, -20, 0, 20)
    StatusLabel.Position = UDim2.new(0, 10, 0, 40)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Text = "Status: ACTIVE"
    StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
    StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = 12
    StatusLabel.Parent = MainFrame

    local SpoofedLabel = Instance.new("TextLabel")
    SpoofedLabel.Size = UDim2.new(1, -20, 0, 20)
    SpoofedLabel.Position = UDim2.new(0, 10, 0, 60)
    SpoofedLabel.BackgroundTransparency = 1
    SpoofedLabel.Text = "Items Spoofed: 0"
    SpoofedLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    SpoofedLabel.TextXAlignment = Enum.TextXAlignment.Left
    SpoofedLabel.Font = Enum.Font.Gotham
    SpoofedLabel.TextSize = 12
    SpoofedLabel.Parent = MainFrame

    local ToggleBtn = Instance.new("TextButton")
    ToggleBtn.Size = UDim2.new(0.45, 0, 0, 25)
    ToggleBtn.Position = UDim2.new(0, 10, 1, -35)
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    ToggleBtn.Text = "Disable"
    ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    ToggleBtn.Font = Enum.Font.GothamBold
    ToggleBtn.TextSize = 12
    ToggleBtn.Parent = MainFrame
    
    local BtnCorner = Instance.new("UICorner")
    BtnCorner.CornerRadius = UDim.new(0, 4)
    BtnCorner.Parent = ToggleBtn

    local RefreshBtn = Instance.new("TextButton")
    RefreshBtn.Size = UDim2.new(0.45, 0, 0, 25)
    RefreshBtn.Position = UDim2.new(0.5, 5, 1, -35)
    RefreshBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
    RefreshBtn.Text = "Force Refresh"
    RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    RefreshBtn.Font = Enum.Font.GothamBold
    RefreshBtn.TextSize = 12
    RefreshBtn.Parent = MainFrame
    
    local RefreshCorner = Instance.new("UICorner")
    RefreshCorner.CornerRadius = UDim.new(0, 4)
    RefreshCorner.Parent = RefreshBtn

    -- UI Logic
    ToggleBtn.MouseButton1Click:Connect(function()
        Stats.IsActive = not Stats.IsActive
        if Stats.IsActive then
            ToggleBtn.Text = "Disable"
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
            StatusLabel.Text = "Status: ACTIVE"
            StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
        else
            ToggleBtn.Text = "Enable"
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
            StatusLabel.Text = "Status: PAUSED"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 150, 0)
        end
    end)

    RefreshBtn.MouseButton1Click:Connect(function()
        pcall(spoofLocalInventory)
        pcall(patchUnlockUI)
        RefreshBtn.Text = "Refreshed!"
        task.wait(1)
        RefreshBtn.Text = "Force Refresh"
    end)

    -- Update counter
    task.spawn(function()
        while task.wait(1) do
            SpoofedLabel.Text = "Items Spoofed: " .. Stats.ItemsSpoofed
        end
    end)
end

-- ============================================================
-- BOOTSTRAP
-- ============================================================
local function init()
    print("[Visual Unlock] Initializing client-side spoof...")
    
    hookOwnershipChecks()
    patchEquipRemotes()
    spoofLocalInventory()
    patchUnlockUI()
    startWatchdog()
    createUI()
    
    print("[Visual Unlock] Done. NOTE: Server still sees your REAL inventory.")
end

if game:IsLoaded() then
    init()
else
    game.Loaded:Connect(init)
end

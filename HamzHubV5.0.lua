-- HamzHub v5.0 FIXED | Fish It! Roblox
-- Catatan: Ini versi debug, JALANKAN DULU buat detect remote sebelum aktifin fitur

local Player = game.Players.LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

-- =====================================
-- STEP 1: DETECT REMOTE EVENT (HARUS JALANIN INI DULU)
-- =====================================
local RemoteDatabase = {
    Cast = {},
    Reel = {},
    Sell = {},
    Upgrade = {},
    Quest = {}
}

print("=== HAMZHUB REMOTE DETECTOR ===")
print("Mencari remote events di ReplicatedStorage...")

-- Cari di ReplicatedStorage
for _, v in pairs(RS:GetDescendants()) do
    if v:IsA("RemoteEvent") then
        local name = v.Name:lower()
        print(string.format("DITEMUKAN: %s - %s", v:GetFullName(), v.ClassName))
        
        -- Klasifikasi berdasarkan nama
        if name:find("cast") or name:find("throw") or name:find("startfishing") then
            table.insert(RemoteDatabase.Cast, v:GetFullName())
        elseif name:find("reel") or name:find("catch") or name:find("collect") or name:find("endfishing") then
            table.insert(RemoteDatabase.Reel, v:GetFullName())
        elseif name:find("sell") or name:find("merchant") or name:find("inventory:sell") then
            table.insert(RemoteDatabase.Sell, v:GetFullName())
        elseif name:find("upgrade") or name:find("purchase") then
            table.insert(RemoteDatabase.Upgrade, v:GetFullName())
        elseif name:find("quest") or name:find("claim") or name:find("reward") then
            table.insert(RemoteDatabase.Quest, v:GetFullName())
        end
    end
end

-- Cek folder Events kalau ada
local EventsFolder = RS:FindFirstChild("Events")
if EventsFolder then
    for _, v in pairs(EventsFolder:GetDescendants()) do
        if v:IsA("RemoteEvent") then
            local name = v.Name:lower()
            print(string.format("DITEMUKAN di Events: %s", v:GetFullName()))
            -- Masukin ke database juga
        end
    end
end

-- Tampilkan hasil
print("\n=== HASIL DETEKSI REMOTE ===")
print("CAST REMOTES:")
for i, v in ipairs(RemoteDatabase.Cast) do print(i .. ". " .. v) end
print("\nREEL REMOTES:")
for i, v in ipairs(RemoteDatabase.Reel) do print(i .. ". " .. v) end
print("\nSELL REMOTES:")
for i, v in ipairs(RemoteDatabase.Sell) do print(i .. ". " .. v) end

-- =====================================
-- STEP 2: FUNGSI FIREREMOTE YANG FIX
-- =====================================
local function GetRemoteFromPath(path)
    local parts = string.split(path, ".")
    local current = game
    for _, part in ipairs(parts) do
        current = current:FindFirstChild(part)
        if not current then return nil end
    end
    return current
end

local function FireDetectedRemote(category, ...)
    if #RemoteDatabase[category] == 0 then 
        warn("No remote found for category: " .. category)
        return false 
    end
    
    -- Coba semua remote yang ditemukan
    for _, path in ipairs(RemoteDatabase[category]) do
        local remote = GetRemoteFromPath(path)
        if remote then
            pcall(function()
                remote:FireServer(...)
            end)
            return true
        end
    end
    return false
end

-- =====================================
-- STEP 3: INSTANT CATCH YANG LEBIH AMAN (SPOOF ARGS)
-- =====================================
local InstantCatch = {
    Enabled = false,
    LastCast = 0
}

-- Hook yang lebih subtle (gak block total)
if hookmetamethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local args = {...}
        local method = getnamecallmethod()
        
        if InstantCatch.Enabled and method == "FireServer" then
            local remotePath = tostring(self)
            local remoteName = self.Name:lower()
            
            -- Log remote yang dipanggil (debug)
            if remoteName:find("fish") or remoteName:find("reel") or remoteName:find("cast") then
                print(string.format("🔥 REMOTE CALLED: %s", remotePath))
            end
            
            -- SPOOF ARGS buat reel/catch (bukan block total)
            if remoteName:find("reel") or remoteName:find("catch") or remoteName:find("collect") then
                -- Coba ubah args biar keliatan perfect
                if #args >= 1 then 
                    if type(args[1]) == "boolean" then
                        args[1] = true -- success true
                    end
                end
                if #args >= 2 then
                    if type(args[2]) == "number" then
                        args[2] = 100 -- perfect score
                    end
                end
                return oldNamecall(self, unpack(args))
            end
            
            -- Untuk cast, biarin normal
        end
        
        return oldNamecall(self, ...)
    end))
end

-- =====================================
-- STEP 4: AUTO FISH LOOP DENGAN DELAY REALISTIS
-- =====================================
local AutoFish = {
    Enabled = false,
    MinDelay = 3,  -- Minimal 3 detik (biar gak curiga)
    MaxDelay = 6    -- Maksimal 6 detik
}

local function StartAutoFish()
    while AutoFish.Enabled do
        pcall(function()
            -- Cast dulu
            FireDetectedRemote("Cast")
            InstantCatch.LastCast = tick()
            
            -- Tunggu realistic delay
            local waitTime = math.random(AutoFish.MinDelay, AutoFish.MaxDelay)
            task.wait(waitTime)
            
            -- Reel (nanti di-instant catch sama hook)
            FireDetectedRemote("Reel")
            
            -- Random jual ga setiap saat (biar gak pattern)
            if math.random(1, 5) == 1 then -- 20% chance
                task.wait(0.5)
                FireDetectedRemote("Sell")
            end
        end)
        task.wait(0.1)
    end
end

-- =====================================
-- STEP 5: PROXIMITY PROMPT AUTO COLLECT (FIX)
-- =====================================
local AutoCollect = {
    Enabled = false,
    Range = 30
}

local function StartAutoCollect()
    while AutoCollect.Enabled do
        pcall(function()
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            
            -- Cari proximity prompts di sekitar
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("ProximityPrompt") and v.Enabled then
                    local part = v.Parent
                    if part and part:IsA("Part") then
                        local dist = (hrp.Position - part.Position).Magnitude
                        if dist <= AutoCollect.Range then
                            -- Trigger prompt
                            fireproximityprompt(v)
                            task.wait(0.1)
                        end
                    end
                end
            end
        end)
        task.wait(0.5)
    end
end

-- =====================================
-- STEP 6: FISH ESP YANG LEBIH OPTIMAL
-- =====================================
local FishESP = {
    Enabled = false,
    Objects = {}
}

local function FindFishModels()
    local fishList = {}
    
    -- Cari di folder tertentu (biasanya fish di bawah folder tertentu)
    local waterFolder = workspace:FindFirstChild("Water") or workspace:FindFirstChild("FishFolder")
    if waterFolder then
        for _, v in pairs(waterFolder:GetChildren()) do
            if v:IsA("Model") and not v:FindFirstChild("Humanoid") then
                table.insert(fishList, v)
            end
        end
    end
    
    -- Cari juga di workspace langsung (tapi filter)
    for _, v in pairs(workspace:GetChildren()) do
        if v:IsA("Model") and v.Name:match("%u") and not v:FindFirstChild("Humanoid") then
            -- Nama yang mulai huruf besar biasanya fish
            if v:GetExtentsSize().Magnitude < 20 then -- Ukuran wajar
                table.insert(fishList, v)
            end
        end
    end
    
    return fishList
end

local function CreateFishESP(fish, color)
    if not fish or not fish.Parent then return end
    
    -- Box
    local box = Instance.new("BoxHandleAdornment")
    box.Name = "FishESP"
    box.Size = fish:GetExtentsSize() * 1.2
    box.Adornee = fish
    box.AlwaysOnTop = true
    box.Color3 = color or Color3.fromRGB(255, 100, 0)
    box.Transparency = 0.4
    box.ZIndex = 5
    box.Parent = fish
    
    -- Name
    local bill = Instance.new("BillboardGui")
    bill.Name = "FishESPName"
    bill.Size = UDim2.new(0, 120, 0, 25)
    bill.StudsOffset = Vector3.new(0, 3, 0)
    bill.AlwaysOnTop = true
    bill.Parent = fish
    
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 1, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = fish.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = bill
    
    return box
end

local function UpdateFishESP()
    while FishESP.Enabled do
        pcall(function()
            local fishList = FindFishModels()
            
            -- Hapus ESP yang udah gak ada
            for obj, box in pairs(FishESP.Objects) do
                if not obj or not obj.Parent then
                    if box then box:Destroy() end
                    FishESP.Objects[obj] = nil
                end
            end
            
            -- Buat ESP buat fish baru
            for _, fish in ipairs(fishList) do
                if not FishESP.Objects[fish] then
                    FishESP.Objects[fish] = CreateFishESP(fish, Color3.fromRGB(255, 100, 0))
                end
            end
        end)
        task.wait(1)
    end
    
    -- Cleanup
    for obj, box in pairs(FishESP.Objects) do
        if box then box:Destroy() end
    end
    FishESP.Objects = {}
end

-- =====================================
-- STEP 7: LOAD UI (PAKE LIBRARY YANG MASIH HIDUP)
-- =====================================
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/YourBunnyWasHere/Roblox/main/Library/Source.lua"))()
local Window = Library:CreateWindow({
    Name = "HamzHub v5.0 - Fish It!",
    Theme = "Dark"
})

-- Buat Tab
local TabMain = Window:CreateTab("Main")
local TabFishing = Window:CreateTab("Fishing")
local TabESP = Window:CreateTab("ESP")
local TabTP = Window:CreateTab("Teleport")
local TabDebug = Window:CreateTab("Debug")

-- Tab Debug (PENTING!)
TabDebug:CreateButton("🔍 DETECT REMOTES", function()
    print("\n=== REMOTE DATABASE ===")
    print("CAST:", #RemoteDatabase.Cast)
    for i, v in ipairs(RemoteDatabase.Cast) do print("  " .. i .. ". " .. v) end
    print("\nREEL:", #RemoteDatabase.Reel)
    for i, v in ipairs(RemoteDatabase.Reel) do print("  " .. i .. ". " .. v) end
    print("\nSELL:", #RemoteDatabase.Sell)
    for i, v in ipairs(RemoteDatabase.Sell) do print("  " .. i .. ". " .. v) end
    print("\nUPGRADE:", #RemoteDatabase.Upgrade)
    for i, v in ipairs(RemoteDatabase.Upgrade) do print("  " .. i .. ". " .. v) end
end)

TabDebug:CreateButton("🧪 TEST CAST REMOTE", function()
    local success = FireDetectedRemote("Cast")
    print("Cast fired:", success)
end)

TabDebug:CreateButton("🧪 TEST REEL REMOTE", function()
    local success = FireDetectedRemote("Reel")
    print("Reel fired:", success)
end)

TabDebug:CreateButton("🧪 TEST SELL REMOTE", function()
    local success = FireDetectedRemote("Sell")
    print("Sell fired:", success)
end)

-- Tab Fishing
TabFishing:CreateToggle("Instant Catch", false, function(state)
    InstantCatch.Enabled = state
    Library:Notify(state and "Instant Catch ON" or "Instant Catch OFF")
end)

TabFishing:CreateToggle("Auto Fish", false, function(state)
    AutoFish.Enabled = state
    if state then
        task.spawn(StartAutoFish)
    end
    Library:Notify(state and "Auto Fish ON" or "Auto Fish OFF")
end)

TabFishing:CreateSlider("Min Delay (detik)", 1, 10, 3, function(value)
    AutoFish.MinDelay = value
end)

TabFishing:CreateSlider("Max Delay (detik)", 2, 15, 6, function(value)
    AutoFish.MaxDelay = value
end)

TabFishing:CreateButton("Sell All Now", function()
    FireDetectedRemote("Sell")
end)

-- Tab ESP
TabESP:CreateToggle("Fish ESP", false, function(state)
    FishESP.Enabled = state
    if state then
        task.spawn(UpdateFishESP)
    else
        -- Cleanup
        for obj, box in pairs(FishESP.Objects) do
            if box then box:Destroy() end
        end
        FishESP.Objects = {}
    end
end)

TabESP:CreateToggle("Auto Collect (Proximity)", false, function(state)
    AutoCollect.Enabled = state
    if state then
        task.spawn(StartAutoCollect)
    end
end)

-- Tab Teleport (isi pake coordinate valid nanti)
TabTP:CreateButton("Spawn Area", function()
    -- Ganti pake coordinate beneran
    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = CFrame.new(0, 10, 0)
    end
end)

-- =====================================
-- WATERMARK & INFO
-- =====================================
local Watermark = Instance.new("ScreenGui")
Watermark.Name = "HamzHubWatermark"
Watermark.Parent = CoreGui
Watermark.ResetOnSpawn = false

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 220, 0, 30)
Frame.Position = UDim2.new(0, 10, 1, -40)
Frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Frame.BackgroundTransparency = 0.3
Frame.Parent = Watermark

local Text = Instance.new("TextLabel")
Text.Size = UDim2.new(1, 0, 1, 0)
Text.BackgroundTransparency = 1
Text.Text = "⚡ HamzHub v5.0 | DEBUG MODE ⚡"
Text.TextColor3 = Color3.fromRGB(255, 255, 255)
Text.TextScaled = true
Text.Font = Enum.Font.GothamBold
Text.Parent = Frame

print("\n=== HAMZHUB V5.0 FIXED LOADED ===")
print("⚠️ PENTING: Buka tab DEBUG dan deteksi remote DULU sebelum pake fitur!")
print("📊 Remote ditemukan - Cast:", #RemoteDatabase.Cast, "Reel:", #RemoteDatabase.Reel, "Sell:", #RemoteDatabase.Sell)

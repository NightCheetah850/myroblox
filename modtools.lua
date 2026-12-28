-- modtools.lua — Ribbon "General" untuk Milky Menu
-- Fitur: Infinite Jump, Xray, Instant Proximity Prompt, Fullbright, Anti-AFK
-- Di-load oleh menu utama melalui _G.MilkyGeneralRibbon

local ctx = _G.MilkyGeneralRibbon
if not ctx then
    error("Konteks MilkyGeneralRibbon tidak ditemukan. Jalankan menu utama dulu.")
end

local container = ctx.content
local LocalPlayer = ctx.localPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

-- Bersihkan isi container lama (jika ribbon di-reload)
for _, c in ipairs(container:GetChildren()) do
    c:Destroy()
end

-- ==================== VARIABEL STATE ====================
local infJumpEnabled = false
local xrayEnabled = false
local instantPromptEnabled = false
local fullbrightEnabled = false
local antiAfkEnabled = false

local infJumpConn = nil
local xrayParts = {}          -- simpan part & transparency asli
local promptConn = nil
local fullbrightConn = nil
local antiAfkConn = nil

-- ==================== UI HELPER ====================
local function createToggle(labelText, initialState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 310, 0, 34)
    frame.BackgroundTransparency = 1
    frame.ZIndex = 10005
    frame.Parent = container

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 200, 1, 0)
    label.Position = UDim2.new(0, 0, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.Font = Enum.Font.Gotham
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 10005
    label.Parent = frame

    local switch = Instance.new("TextButton")
    switch.Size = UDim2.new(0, 46, 0, 22)
    switch.Position = UDim2.new(1, -46, 0.5, -11)
    switch.Text = ""
    switch.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    switch.ZIndex = 10005
    switch.Parent = frame

    local switchCorner = Instance.new("UICorner")
    switchCorner.CornerRadius = UDim.new(0, 11)
    switchCorner.Parent = switch

    local toggle = Instance.new("Frame")
    toggle.Size = UDim2.new(0, 18, 0, 18)
    toggle.Position = UDim2.new(0, 2, 0.5, -9)
    toggle.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
    toggle.ZIndex = 10006
    toggle.Parent = switch

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 9)
    toggleCorner.Parent = toggle

    local enabled = initialState

    local function applyVisual(state)
        if state then
            toggle.Position = UDim2.new(1, -20, 0.5, -9)
            toggle.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
            switch.BackgroundColor3 = Color3.fromRGB(0, 100, 0)
        else
            toggle.Position = UDim2.new(0, 2, 0.5, -9)
            toggle.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
            switch.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
        end
    end

    if enabled then applyVisual(true) end

    switch.MouseButton1Click:Connect(function()
        enabled = not enabled
        applyVisual(enabled)
        callback(enabled)
    end)

    return frame, switch, toggle
end

-- ==================== 1. INFINITE JUMP ====================
-- Meniru "infinitejump / infjump" dari Infinite Yield:
-- setiap kali pemain menekan Space, karakter langsung melompat lagi
-- meskipun sedang di udara.
local function setInfJump(state)
    infJumpEnabled = state

    if infJumpConn then
        infJumpConn:Disconnect()
        infJumpConn = nil
    end

    if not state then return end

    infJumpConn = UserInputService.InputBegan:Connect(function(input)
        if not infJumpEnabled then return end
        if input.KeyCode ~= Enum.KeyCode.Space then return end

        local char = LocalPlayer.Character
        if not char then return end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end

        -- Paksa humanoid masuk state Jumping berulang kali
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end)
end

-- ==================== 2. X-RAY ====================
-- Meniru "togglexray" dari Infinite Yield:
-- membuat semua BasePart di workspace (kecuali karakter sendiri)
-- menjadi tembus pandang dari sisi client.
local function setXray(state)
    xrayEnabled = state

    if state then
        xrayParts = {}
        for _, part in ipairs(workspace:GetDescendants()) do
            if part:IsA("BasePart") then
                if part:IsDescendantOf(LocalPlayer.Character) then
                    -- jangan ubah karakter sendiri
                elseif part:IsDescendantOf(workspace.Terrain) then
                    -- terrain diabaikan
                else
                    xrayParts[part] = part.LocalTransparencyModifier
                    part.LocalTransparencyModifier = 0.7
                end
            end
        end
    else
        for part, orig in pairs(xrayParts) do
            if part and part.Parent then
                part.LocalTransparencyModifier = orig
            end
        end
        xrayParts = {}
    end
end

-- ==================== 3. INSTANT PROXIMITY PROMPT ====================
-- Meniru "fireproximityprompts" dari Infinite Yield:
-- memicu semua ProximityPrompt yang ada di workspace secara instan.
-- Jika executor menyediakan fireproximityprompt, dipakai langsung;
-- jika tidak, HoldDuration di-set 0 lalu prompt di-trigger manual.
local function fireAllPrompts()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            if fireproximityprompt then
                pcall(function()
                    fireproximityprompt(obj)
                end)
            else
                -- Fallback: set HoldDuration 0 lalu picu PromptButtonHoldBegan
                local oldHold = obj.HoldDuration
                obj.HoldDuration = 0
                pcall(function()
                    obj:PromptButtonHoldBegan()
                end)
                task.delay(0.1, function()
                    if obj and obj.Parent then
                        obj.HoldDuration = oldHold
                    end
                end)
            end
        end
    end
end

local function setInstantPrompt(state)
    instantPromptEnabled = state

    if promptConn then
        promptConn:Disconnect()
        promptConn = nil
    end

    if not state then return end

    -- Saat prompt muncul (pemain mendekat), langsung di-fire
    promptConn = game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt)
        if not instantPromptEnabled then return end
        if fireproximityprompt then
            pcall(function()
                fireproximityprompt(prompt)
            end)
        else
            local oldHold = prompt.HoldDuration
            prompt.HoldDuration = 0
            pcall(function()
                prompt:PromptButtonHoldBegan()
            end)
            task.delay(0.1, function()
                if prompt and prompt.Parent then
                    prompt.HoldDuration = oldHold
                end
            end)
        end
    end)

    -- Juga sediakan tombol manual "Fire All Now"
end

-- ==================== 4. FULLBRIGHT ====================
-- Meniru "fullbright" dari Infinite Yield:
-- mengatur Lighting agar seluruh map terang tanpa bayangan.
local function setFullbright(state)
    fullbrightEnabled = state

    if fullbrightConn then
        fullbrightConn:Disconnect()
        fullbrightConn = nil
    end

    if state then
        Lighting.Brightness = 2
        Lighting.ClockTime = 12
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.FogStart = 1e9
    else
        -- Kembalikan ke nilai default Roblox (bukan nilai asli game)
        Lighting.Brightness = 1
        Lighting.GlobalShadows = true
        Lighting.FogEnd = 100000
        Lighting.FogStart = 0
    end
end

-- ==================== 5. ANTI-AFK ====================
-- Mencegah kick karena AFK dengan simulasi input ringan.
local function setAntiAfk(state)
    antiAfkEnabled = state

    if antiAfkConn then
        antiAfkConn:Disconnect()
        antiAfkConn = nil
    end

    if not state then return end

    antiAfkConn = LocalPlayer.Idled:Connect(function()
        if not antiAfkEnabled then return end
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end

-- ==================== SUSUN UI ====================
local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 310, 0, 28)
title.Position = UDim2.new(0, 20, 0, 10)
title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
title.Text = "General Mod Tools"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.ZIndex = 10005
title.Parent = container

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 6)
titleCorner.Parent = title

-- Scroll frame untuk toggle
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(0, 310, 0, 360)
scroll.Position = UDim2.new(0, 20, 0, 45)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 5
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.ZIndex = 10005
scroll.Parent = container

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = scroll

local function addToggle(label, init, callback)
    return createToggle(label, init, callback)
end

addToggle("Infinite Jump", false, setInfJump)
addToggle("X-Ray", false, setXray)
addToggle("Instant Proximity Prompt", false, setInstantPrompt)
addToggle("Fullbright", false, setFullbright)
addToggle("Anti-AFK", false, setAntiAfk)

-- Tombol tambahan: Fire All Prompts Now
local fireBtn = Instance.new("TextButton")
fireBtn.Size = UDim2.new(0, 310, 0, 32)
fireBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
fireBtn.Text = "Fire Semua ProximityPrompt Sekarang"
fireBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fireBtn.Font = Enum.Font.Gotham
fireBtn.TextSize = 12
fireBtn.ZIndex = 10005
fireBtn.Parent = container
fireBtn.Position = UDim2.new(0, 20, 0, 410)

local fireBtnCorner = Instance.new("UICorner")
fireBtnCorner.CornerRadius = UDim.new(0, 6)
fireBtnCorner.Parent = fireBtn

fireBtn.MouseButton1Click:Connect(function()
    fireAllPrompts()
    fireBtn.Text = "Dipicu!"
    task.wait(1)
    if fireBtn and fireBtn.Parent then
        fireBtn.Text = "Fire Semua ProximityPrompt Sekarang"
    end
end)

-- Hitung tinggi canvas scroll
local function updateCanvas()
    local total = 0
    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("Frame") then
            total = total + child.Size.Y.Offset + layout.Padding.Offset
        end
    end
    scroll.CanvasSize = UDim2.new(0, 0, 0, total)
end

updateCanvas()
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y)
end)

-- ==================== BERSIHKAN SAAT MENU DITUTUP ====================
-- Simpan fungsi cleanup di konteks agar menu utama bisa memanggilnya
ctx.cleanupModTools = function()
    if infJumpConn then infJumpConn:Disconnect() end
    if promptConn then promptConn:Disconnect() end
    if fullbrightConn then fullbrightConn:Disconnect() end
    if antiAfkConn then antiAfkConn:Disconnect() end
    setXray(false)
    setFullbright(false)
end

print("[Milky] modtools.lua (General) loaded.")

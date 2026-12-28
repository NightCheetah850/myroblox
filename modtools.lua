-- modtools.lua — Ribbon "General" untuk Milky Menu
-- Fitur: Infinite Jump, Xray, Instant Proximity Prompt, Fullbright, Anti-AFK
-- Di-load oleh menu utama via _G.MilkyGeneralRibbon

-- ==================== AMBIL KONTEKS ====================
local shared = nil
if type(getgenv) == "function" then
    local ok, env = pcall(getgenv)
    if ok and type(env) == "table" then
        shared = env
    end
end
if not shared and type(_G) == "table" then
    shared = _G
end

local ctx = shared and shared.MilkyGeneralRibbon
if not ctx then
    ctx = _G and _G.MilkyGeneralRibbon
end
if not ctx then
    error("Konteks MilkyGeneralRibbon tidak ditemukan. Jalankan menu utama dulu.")
end

local container = ctx.content
if not container then
    error("ctx.content nil! Frame GeneralContent tidak ditemukan di konteks.")
end

local LocalPlayer = ctx.localPlayer
if not LocalPlayer then
    LocalPlayer = game:GetService("Players").LocalPlayer
end

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")

-- ==================== CLEANUP SEBELUM RELOAD ====================
-- Karena menu utama sekarang selalu menjalankan ulang modtools.lua
-- setiap kali ribbon General diklik, kita harus memutus koneksi lama
-- dulu supaya tidak terjadi callback ganda / memory leak.
if ctx.cleanupModTools then
    pcall(ctx.cleanupModTools)
end

-- Bersihkan isi container lama
for _, c in ipairs(container:GetChildren()) do
    pcall(function() c:Destroy() end)
end

-- ==================== STATE ====================
local infJumpEnabled = false
local xrayEnabled = false
local instantPromptEnabled = false
local fullbrightEnabled = false
local antiAfkEnabled = false

local infJumpConn = nil
local xrayParts = {}
local promptConn = nil
local antiAfkConn = nil

-- ==================== HELPER ====================
local function firePrompt(prompt)
    if type(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, prompt)
        return true
    end
    pcall(function()
        if prompt.PromptButtonHoldBegan then
            prompt:PromptButtonHoldBegan()
        end
    end)
    return true
end

-- ==================== UI: SCROLL + LAYOUT ====================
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

-- ==================== UI: TOGGLE HELPER ====================
local function createToggle(labelText, initialState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 34)
    frame.BackgroundTransparency = 1
    frame.ZIndex = 10005
    frame.Parent = scroll

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -50, 1, 0)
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
        pcall(callback, enabled)
    end)

    return frame
end

-- ==================== FITUR ====================
-- 1. INFINITE JUMP
-- Memakai JumpRequest bila tersedia; fallback ke InputBegan tanpa
-- pemeriksaan gpe (Space dianggap gameProcessed di sebagian konteks).
local function setInfJump(state)
    infJumpEnabled = state
    if infJumpConn then
        infJumpConn:Disconnect()
        infJumpConn = nil
    end
    if not state then return end

    local function tryJump()
        local char = LocalPlayer.Character
        if not char then return end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end

    if UserInputService.JumpRequest then
        infJumpConn = UserInputService.JumpRequest:Connect(tryJump)
    else
        infJumpConn = UserInputService.InputBegan:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Space then
                tryJump()
            end
        end)
    end
end

-- 2. X-RAY
local function setXray(state)
    xrayEnabled = state
    if state then
        xrayParts = {}
        for _, part in ipairs(workspace:GetDescendants()) do
            if part:IsA("BasePart") then
                local skip = false
                if LocalPlayer.Character and part:IsDescendantOf(LocalPlayer.Character) then
                    skip = true
                end
                if not skip and not part:IsDescendantOf(workspace.Terrain) then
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

-- 3. INSTANT PROXIMITY PROMPT
local function fireAllPrompts()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            firePrompt(obj)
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

    if ProximityPromptService and ProximityPromptService.PromptShown then
        promptConn = ProximityPromptService.PromptShown:Connect(function(prompt)
            if not instantPromptEnabled then return end
            firePrompt(prompt)
        end)
    end
end

-- 4. FULLBRIGHT
local function setFullbright(state)
    fullbrightEnabled = state
    if state then
        Lighting.Brightness = 2
        Lighting.ClockTime = 12
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.FogStart = 1e9
    else
        Lighting.Brightness = 1
        Lighting.GlobalShadows = true
        Lighting.FogEnd = 100000
        Lighting.FogStart = 0
    end
end

-- 5. ANTI-AFK
local function setAntiAfk(state)
    antiAfkEnabled = state
    if antiAfkConn then
        antiAfkConn:Disconnect()
        antiAfkConn = nil
    end
    if not state then return end
    antiAfkConn = LocalPlayer.Idled:Connect(function()
        if not antiAfkEnabled then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end

-- ==================== UI: TITLE ====================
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

-- ==================== UI: TOGGLES ====================
createToggle("Infinite Jump", false, setInfJump)
createToggle("X-Ray", false, setXray)
createToggle("Instant Proximity Prompt", false, setInstantPrompt)
createToggle("Fullbright", false, setFullbright)
createToggle("Anti-AFK", false, setAntiAfk)

-- Hitung canvas size manual (tidak memakai AbsoluteContentSize yang
-- bisa error di beberapa executor).
local function recomputeCanvas()
    local total = 0
    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("Frame") then
            total = total + child.Size.Y.Offset + layout.Padding.Offset
        end
    end
    scroll.CanvasSize = UDim2.new(0, 0, 0, total)
end
recomputeCanvas()

-- ==================== UI: TOMBOL FIRE PROMPT ====================
local fireBtn = Instance.new("TextButton")
fireBtn.Size = UDim2.new(0, 310, 0, 32)
fireBtn.Position = UDim2.new(0, 20, 0, 410)
fireBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
fireBtn.Text = "Fire Semua ProximityPrompt Sekarang"
fireBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fireBtn.Font = Enum.Font.Gotham
fireBtn.TextSize = 12
fireBtn.ZIndex = 10005
fireBtn.Parent = container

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

-- ==================== CLEANUP ====================
ctx.cleanupModTools = function()
    if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
    if promptConn then promptConn:Disconnect(); promptConn = nil end
    if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
    setXray(false)
    setFullbright(false)
end

print("[Milky] modtools.lua (General) loaded.")

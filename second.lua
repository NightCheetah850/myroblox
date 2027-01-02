-- Floating Menu Milky dengan Kontrol Tombol untuk Mobile dan Daftar Pemain
local UserInputService=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local LocalPlayer=Players.LocalPlayer
local HttpService=game:GetService("HttpService")
local CoreGui=game:GetService("CoreGui")
local Lighting=game:GetService("Lighting")

-- Reset flag load ribbon eksternal setiap kali script dijalankan ulang
_G.MilkyGeneralRibbonLoaded=false
_G.MilkyExtraRibbonLoaded=false

-- Bersihkan ScreenGui Milky yang tersisa dari eksekusi sebelumnya
for _,gui in ipairs(CoreGui:GetChildren()) do
    if gui:IsA("ScreenGui") and gui.Name:find("MilkyFloatingMenu_") then
        pcall(function() gui:Destroy() end)
    end
end

-- Stop any previous remote loop from earlier execution
if _G.MilkyRemoteRunning then
    _G.MilkyRemoteRunning=false
    task.wait(0.2)
end
_G.MilkyRemoteRunning=false

-- ==================== HELPER: RESPONSIVE SIZE & SCROLLABLE CANVAS ====================
local function computeWindowSize()
    local cam=workspace.CurrentCamera
    local viewport=(cam and cam.ViewportSize) or Vector2.new(1920,1080)
    local w=math.min(350,math.max(280,viewport.X-20))
    local h=math.min(450,math.max(220,viewport.Y-20))
    return UDim2.new(0,w,0,h)
end

local function computeCanvasHeight(scrollingFrame)
    local maxY=0
    for _,child in ipairs(scrollingFrame:GetChildren()) do
        if child:IsA("GuiObject") then
            local bottom=child.Position.Y.Offset+child.Size.Y.Offset
            if bottom>maxY then maxY=bottom end
        end
    end
    return maxY+20
end

local function setupAutoCanvas(scrollingFrame)
    local function recompute()
        scrollingFrame.CanvasSize=UDim2.new(0,0,0,computeCanvasHeight(scrollingFrame))
    end
    scrollingFrame.ChildAdded:Connect(recompute)
    scrollingFrame.ChildRemoved:Connect(recompute)
    recompute()
end

local function makeScrollableContent()
    local sf=Instance.new("ScrollingFrame")
    sf.Size=UDim2.new(1,0,1,0)
    sf.Position=UDim2.new(0,0,0,0)
    sf.BackgroundTransparency=1
    sf.BorderSizePixel=0
    sf.ScrollBarThickness=4
    sf.ScrollBarImageColor3=Color3.fromRGB(100,100,100)
    sf.CanvasSize=UDim2.new(0,0,0,0)
    sf.ZIndex=10001
    return sf
end

-- Main GUI dengan ZIndex tinggi agar tampil di atas UI lain
local ScreenGui=Instance.new("ScreenGui")
ScreenGui.Name="MilkyFloatingMenu_"..HttpService:GenerateGUID(false):sub(1,8)
ScreenGui.Parent=CoreGui
ScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Global
ScreenGui.ResetOnSpawn=false
ScreenGui.DisplayOrder=9999

-- ==================== WINDOWS-LIKE MAIN WINDOW ====================
local MainWindow=Instance.new("Frame")
MainWindow.Size=computeWindowSize()
MainWindow.Position=UDim2.new(0.1,0,0.1,0)
MainWindow.BackgroundColor3=Color3.fromRGB(45,45,45)
MainWindow.BorderSizePixel=1
MainWindow.BorderColor3=Color3.fromRGB(80,80,80)
MainWindow.Active=true
MainWindow.Selectable=true
MainWindow.ClipsDescendants=true
MainWindow.ZIndex=10000
MainWindow.Parent=ScreenGui

local WindowShadow=Instance.new("Frame")
WindowShadow.Size=UDim2.new(1,6,1,6)
WindowShadow.Position=UDim2.new(0,-3,0,-3)
WindowShadow.BackgroundColor3=Color3.fromRGB(0,0,0)
WindowShadow.BackgroundTransparency=0.8
WindowShadow.BorderSizePixel=0
WindowShadow.ZIndex=9999
WindowShadow.Parent=MainWindow

local WindowShadowCorner=Instance.new("UICorner")
WindowShadowCorner.CornerRadius=UDim.new(0,8)
WindowShadowCorner.Parent=WindowShadow

local WindowCorner=Instance.new("UICorner")
WindowCorner.CornerRadius=UDim.new(0,6)
WindowCorner.Parent=MainWindow

local TitleBar=Instance.new("Frame")
TitleBar.Size=UDim2.new(1,0,0,30)
TitleBar.Position=UDim2.new(0,0,0,0)
TitleBar.BackgroundColor3=Color3.fromRGB(35,35,35)
TitleBar.BorderSizePixel=0
TitleBar.ZIndex=10001
TitleBar.Parent=MainWindow

local TitleBarCorner=Instance.new("UICorner")
TitleBarCorner.CornerRadius=UDim.new(0,6)
TitleBarCorner.Parent=TitleBar

local TitleLabel=Instance.new("TextLabel")
TitleLabel.Size=UDim2.new(1,-80,1,0)
TitleLabel.Position=UDim2.new(0,10,0,0)
TitleLabel.BackgroundTransparency=1
TitleLabel.Text="Milky Menu v1.0"
TitleLabel.TextColor3=Color3.fromRGB(255,255,255)
TitleLabel.Font=Enum.Font.GothamBold
TitleLabel.TextSize=14
TitleLabel.TextXAlignment=Enum.TextXAlignment.Left
TitleLabel.ZIndex=10002
TitleLabel.Parent=TitleBar

local WindowControls=Instance.new("Frame")
WindowControls.Size=UDim2.new(0,60,1,0)
WindowControls.Position=UDim2.new(1,-65,0,0)
WindowControls.BackgroundTransparency=1
WindowControls.ZIndex=10002
WindowControls.Parent=TitleBar

local MinimizeButton=Instance.new("TextButton")
MinimizeButton.Size=UDim2.new(0,18,0,18)
MinimizeButton.Position=UDim2.new(0,5,0.5,-9)
MinimizeButton.Text="_"
MinimizeButton.TextColor3=Color3.fromRGB(255,255,255)
MinimizeButton.Font=Enum.Font.GothamBold
MinimizeButton.TextSize=14
MinimizeButton.BackgroundColor3=Color3.fromRGB(80,80,80)
MinimizeButton.BorderSizePixel=0
MinimizeButton.ZIndex=10003
MinimizeButton.Parent=WindowControls

local MinimizeCorner=Instance.new("UICorner")
MinimizeCorner.CornerRadius=UDim.new(0,3)
MinimizeCorner.Parent=MinimizeButton

local CloseButton=Instance.new("TextButton")
CloseButton.Size=UDim2.new(0,18,0,18)
CloseButton.Position=UDim2.new(1,-23,0.5,-9)
CloseButton.Text="×"
CloseButton.TextColor3=Color3.fromRGB(255,255,255)
CloseButton.Font=Enum.Font.GothamBold
CloseButton.TextSize=16
CloseButton.BackgroundColor3=Color3.fromRGB(220,60,60)
CloseButton.BorderSizePixel=0
CloseButton.ZIndex=10003
CloseButton.Parent=WindowControls

local CloseCorner=Instance.new("UICorner")
CloseCorner.CornerRadius=UDim.new(0,3)
CloseCorner.Parent=CloseButton

-- ==================== POPUP KONFIRMASI ====================
local ConfirmPopup=Instance.new("Frame")
ConfirmPopup.Size=UDim2.new(0,300,0,150)
ConfirmPopup.Position=UDim2.new(0.5,-150,0.5,-75)
ConfirmPopup.BackgroundColor3=Color3.fromRGB(50,50,50)
ConfirmPopup.BorderSizePixel=1
ConfirmPopup.BorderColor3=Color3.fromRGB(80,80,80)
ConfirmPopup.Visible=false
ConfirmPopup.ZIndex=10010
ConfirmPopup.Parent=ScreenGui

local ConfirmCorner=Instance.new("UICorner")
ConfirmCorner.CornerRadius=UDim.new(0,8)
ConfirmCorner.Parent=ConfirmPopup

local ConfirmShadow=Instance.new("Frame")
ConfirmShadow.Size=UDim2.new(1,6,1,6)
ConfirmShadow.Position=UDim2.new(0,-3,0,-3)
ConfirmShadow.BackgroundColor3=Color3.fromRGB(0,0,0)
ConfirmShadow.BackgroundTransparency=0.8
ConfirmShadow.BorderSizePixel=0
ConfirmShadow.ZIndex=10009
ConfirmShadow.Parent=ConfirmPopup

local ConfirmShadowCorner=Instance.new("UICorner")
ConfirmShadowCorner.CornerRadius=UDim.new(0,8)
ConfirmShadowCorner.Parent=ConfirmShadow

local ConfirmTitle=Instance.new("TextLabel")
ConfirmTitle.Size=UDim2.new(1,0,0,40)
ConfirmTitle.Position=UDim2.new(0,0,0,0)
ConfirmTitle.BackgroundColor3=Color3.fromRGB(35,35,35)
ConfirmTitle.Text="Konfirmasi Penutupan"
ConfirmTitle.TextColor3=Color3.fromRGB(255,255,255)
ConfirmTitle.Font=Enum.Font.GothamBold
ConfirmTitle.TextSize=16
ConfirmTitle.ZIndex=10011
ConfirmTitle.Parent=ConfirmPopup

local ConfirmTitleCorner=Instance.new("UICorner")
ConfirmTitleCorner.CornerRadius=UDim.new(0,8)
ConfirmTitleCorner.Parent=ConfirmTitle

local ConfirmMessage=Instance.new("TextLabel")
ConfirmMessage.Size=UDim2.new(1,-20,0,50)
ConfirmMessage.Position=UDim2.new(0,10,0,45)
ConfirmMessage.BackgroundTransparency=1
ConfirmMessage.Text="Apakah Anda yakin ingin menutup menu?"
ConfirmMessage.TextColor3=Color3.fromRGB(255,255,255)
ConfirmMessage.Font=Enum.Font.Gotham
ConfirmMessage.TextSize=14
ConfirmMessage.TextWrapped=true
ConfirmMessage.ZIndex=10011
ConfirmMessage.Parent=ConfirmPopup

local ConfirmYesButton=Instance.new("TextButton")
ConfirmYesButton.Size=UDim2.new(0,100,0,35)
ConfirmYesButton.Position=UDim2.new(0,40,1,-50)
ConfirmYesButton.Text="Ya"
ConfirmYesButton.BackgroundColor3=Color3.fromRGB(220,60,60)
ConfirmYesButton.TextColor3=Color3.fromRGB(255,255,255)
ConfirmYesButton.Font=Enum.Font.GothamBold
ConfirmYesButton.TextSize=14
ConfirmYesButton.ZIndex=10011
ConfirmYesButton.Parent=ConfirmPopup

local ConfirmYesCorner=Instance.new("UICorner")
ConfirmYesCorner.CornerRadius=UDim.new(0,6)
ConfirmYesCorner.Parent=ConfirmYesButton

local ConfirmNoButton=Instance.new("TextButton")
ConfirmNoButton.Size=UDim2.new(0,100,0,35)
ConfirmNoButton.Position=UDim2.new(1,-140,1,-50)
ConfirmNoButton.Text="Tidak"
ConfirmNoButton.BackgroundColor3=Color3.fromRGB(60,60,60)
ConfirmNoButton.TextColor3=Color3.fromRGB(255,255,255)
ConfirmNoButton.Font=Enum.Font.GothamBold
ConfirmNoButton.TextSize=14
ConfirmNoButton.ZIndex=10011
ConfirmNoButton.Parent=ConfirmPopup

local ConfirmNoCorner=Instance.new("UICorner")
ConfirmNoCorner.CornerRadius=UDim.new(0,6)
ConfirmNoCorner.Parent=ConfirmNoButton

-- ==================== MAIN CONTENT AREA ====================
local ContentArea=Instance.new("Frame")
ContentArea.Size=UDim2.new(1,0,1,-30)
ContentArea.Position=UDim2.new(0,0,0,30)
ContentArea.BackgroundTransparency=1
ContentArea.ZIndex=10001
ContentArea.Parent=MainWindow

-- Ribbon Navigation (5 ribbon: Utama, General, Extra, Tween, Script)
local RibbonFrame=Instance.new("Frame")
RibbonFrame.Size=UDim2.new(1,0,0,40)
RibbonFrame.Position=UDim2.new(0,0,0,0)
RibbonFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
RibbonFrame.BorderSizePixel=0
RibbonFrame.ZIndex=10001
RibbonFrame.Parent=ContentArea

local RibbonCorner=Instance.new("UICorner")
RibbonCorner.CornerRadius=UDim.new(0,6)
RibbonCorner.Parent=RibbonFrame

local UtamaRibbon=Instance.new("TextButton")
UtamaRibbon.Size=UDim2.new(0.2,0,1,0)
UtamaRibbon.Position=UDim2.new(0,0,0,0)
UtamaRibbon.Text="Utama"
UtamaRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
UtamaRibbon.TextColor3=Color3.fromRGB(255,255,255)
UtamaRibbon.Font=Enum.Font.GothamBold
UtamaRibbon.TextSize=11
UtamaRibbon.ZIndex=10002
UtamaRibbon.Parent=RibbonFrame

local GeneralRibbon=Instance.new("TextButton")
GeneralRibbon.Size=UDim2.new(0.2,0,1,0)
GeneralRibbon.Position=UDim2.new(0.2,0,0,0)
GeneralRibbon.Text="General"
GeneralRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
GeneralRibbon.TextColor3=Color3.fromRGB(200,200,200)
GeneralRibbon.Font=Enum.Font.GothamBold
GeneralRibbon.TextSize=11
GeneralRibbon.ZIndex=10002
GeneralRibbon.Parent=RibbonFrame

local ExtraRibbon=Instance.new("TextButton")
ExtraRibbon.Size=UDim2.new(0.2,0,1,0)
ExtraRibbon.Position=UDim2.new(0.4,0,0,0)
ExtraRibbon.Text="Extra"
ExtraRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
ExtraRibbon.TextColor3=Color3.fromRGB(200,200,200)
ExtraRibbon.Font=Enum.Font.GothamBold
ExtraRibbon.TextSize=11
ExtraRibbon.ZIndex=10002
ExtraRibbon.Parent=RibbonFrame

local TweenRibbon=Instance.new("TextButton")
TweenRibbon.Size=UDim2.new(0.2,0,1,0)
TweenRibbon.Position=UDim2.new(0.6,0,0,0)
TweenRibbon.Text="Tween"
TweenRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
TweenRibbon.TextColor3=Color3.fromRGB(200,200,200)
TweenRibbon.Font=Enum.Font.GothamBold
TweenRibbon.TextSize=11
TweenRibbon.ZIndex=10002
TweenRibbon.Parent=RibbonFrame

local ScriptRibbon=Instance.new("TextButton")
ScriptRibbon.Size=UDim2.new(0.2,0,1,0)
ScriptRibbon.Position=UDim2.new(0.8,0,0,0)
ScriptRibbon.Text="Script"
ScriptRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
ScriptRibbon.TextColor3=Color3.fromRGB(200,200,200)
ScriptRibbon.Font=Enum.Font.GothamBold
ScriptRibbon.TextSize=11
ScriptRibbon.ZIndex=10002
ScriptRibbon.Parent=RibbonFrame

local ContentFrame=Instance.new("Frame")
ContentFrame.Size=UDim2.new(1,0,1,-40)
ContentFrame.Position=UDim2.new(0,0,0,40)
ContentFrame.BackgroundTransparency=1
ContentFrame.ZIndex=10001
ContentFrame.Parent=ContentArea

-- Utama Content (scrollable)
local UtamaContent=makeScrollableContent()
UtamaContent.Visible=true
UtamaContent.Parent=ContentFrame

-- Fly Switch
local FlyFrame=Instance.new("Frame")
FlyFrame.Size=UDim2.new(0,310,0,30)
FlyFrame.Position=UDim2.new(0,20,0,60)
FlyFrame.BackgroundTransparency=1
FlyFrame.ZIndex=10002
FlyFrame.Parent=UtamaContent

local FlyLabel=Instance.new("TextLabel")
FlyLabel.Size=UDim2.new(0,100,1,0)
FlyLabel.Position=UDim2.new(0,0,0,0)
FlyLabel.BackgroundTransparency=1
FlyLabel.Text="Terbang:"
FlyLabel.TextColor3=Color3.fromRGB(255,255,255)
FlyLabel.Font=Enum.Font.Gotham
FlyLabel.TextSize=14
FlyLabel.TextXAlignment=Enum.TextXAlignment.Left
FlyLabel.ZIndex=10002
FlyLabel.Parent=FlyFrame

local FlySwitch=Instance.new("TextButton")
FlySwitch.Size=UDim2.new(0,50,0,25)
FlySwitch.Position=UDim2.new(1,-50,0,2)
FlySwitch.Text=""
FlySwitch.BackgroundColor3=Color3.fromRGB(80,80,80)
FlySwitch.ZIndex=10002
FlySwitch.Parent=FlyFrame

local FlySwitchCorner=Instance.new("UICorner")
FlySwitchCorner.CornerRadius=UDim.new(0,12)
FlySwitchCorner.Parent=FlySwitch

local FlyToggle=Instance.new("Frame")
FlyToggle.Size=UDim2.new(0,21,0,21)
FlyToggle.Position=UDim2.new(0,2,0,2)
FlyToggle.BackgroundColor3=Color3.fromRGB(200,200,200)
FlyToggle.ZIndex=10003
FlyToggle.Parent=FlySwitch

local FlyToggleCorner=Instance.new("UICorner")
FlyToggleCorner.CornerRadius=UDim.new(0,10)
FlyToggleCorner.Parent=FlyToggle

-- Fly Speed Slider (120-700)
local FlySpeedFrame=Instance.new("Frame")
FlySpeedFrame.Size=UDim2.new(0,310,0,30)
FlySpeedFrame.Position=UDim2.new(0,20,0,100)
FlySpeedFrame.BackgroundTransparency=1
FlySpeedFrame.ZIndex=10002
FlySpeedFrame.Parent=UtamaContent

local FlySpeedLabel=Instance.new("TextLabel")
FlySpeedLabel.Size=UDim2.new(0,120,1,0)
FlySpeedLabel.Position=UDim2.new(0,0,0,0)
FlySpeedLabel.BackgroundTransparency=1
FlySpeedLabel.Text="Kecepatan Terbang:"
FlySpeedLabel.TextColor3=Color3.fromRGB(255,255,255)
FlySpeedLabel.Font=Enum.Font.Gotham
FlySpeedLabel.TextSize=14
FlySpeedLabel.TextXAlignment=Enum.TextXAlignment.Left
FlySpeedLabel.ZIndex=10002
FlySpeedLabel.Parent=FlySpeedFrame

local FlySpeedBar=Instance.new("Frame")
FlySpeedBar.Size=UDim2.new(0,120,0,8)
FlySpeedBar.Position=UDim2.new(0,125,0.5,-4)
FlySpeedBar.BackgroundColor3=Color3.fromRGB(80,80,80)
FlySpeedBar.BorderSizePixel=0
FlySpeedBar.ZIndex=10002
FlySpeedBar.Parent=FlySpeedFrame

local FlySpeedBarCorner=Instance.new("UICorner")
FlySpeedBarCorner.CornerRadius=UDim.new(1,0)
FlySpeedBarCorner.Parent=FlySpeedBar

local FlySpeedFill=Instance.new("Frame")
FlySpeedFill.Size=UDim2.new(1,0,1,0)
FlySpeedFill.Position=UDim2.new(0,0,0,0)
FlySpeedFill.BackgroundColor3=Color3.fromRGB(0,120,215)
FlySpeedFill.BorderSizePixel=0
FlySpeedFill.ZIndex=10003
FlySpeedFill.Parent=FlySpeedBar

local FlySpeedFillCorner=Instance.new("UICorner")
FlySpeedFillCorner.CornerRadius=UDim.new(1,0)
FlySpeedFillCorner.Parent=FlySpeedFill

local FlySpeedThumb=Instance.new("Frame")
FlySpeedThumb.Size=UDim2.new(0,18,0,18)
FlySpeedThumb.Position=UDim2.new(1,-9,0.5,-9)
FlySpeedThumb.BackgroundColor3=Color3.fromRGB(255,255,255)
FlySpeedThumb.BorderSizePixel=0
FlySpeedThumb.ZIndex=10004
FlySpeedThumb.Parent=FlySpeedBar

local FlySpeedThumbCorner=Instance.new("UICorner")
FlySpeedThumbCorner.CornerRadius=UDim.new(1,0)
FlySpeedThumbCorner.Parent=FlySpeedThumb

local FlySpeedValueLabel=Instance.new("TextLabel")
FlySpeedValueLabel.Size=UDim2.new(0,30,1,0)
FlySpeedValueLabel.Position=UDim2.new(1,-30,0,0)
FlySpeedValueLabel.BackgroundTransparency=1
FlySpeedValueLabel.Text="700"
FlySpeedValueLabel.TextColor3=Color3.fromRGB(255,255,255)
FlySpeedValueLabel.Font=Enum.Font.Gotham
FlySpeedValueLabel.TextSize=12
FlySpeedValueLabel.ZIndex=10002
FlySpeedValueLabel.Parent=FlySpeedFrame

-- Noclip Switch
local NoclipFrame=Instance.new("Frame")
NoclipFrame.Size=UDim2.new(0,310,0,30)
NoclipFrame.Position=UDim2.new(0,20,0,140)
NoclipFrame.BackgroundTransparency=1
NoclipFrame.ZIndex=10002
NoclipFrame.Parent=UtamaContent

local NoclipLabel=Instance.new("TextLabel")
NoclipLabel.Size=UDim2.new(0,100,1,0)
NoclipLabel.Position=UDim2.new(0,0,0,0)
NoclipLabel.BackgroundTransparency=1
NoclipLabel.Text="Noclip:"
NoclipLabel.TextColor3=Color3.fromRGB(255,255,255)
NoclipLabel.Font=Enum.Font.Gotham
NoclipLabel.TextSize=14
NoclipLabel.TextXAlignment=Enum.TextXAlignment.Left
NoclipLabel.ZIndex=10002
NoclipLabel.Parent=NoclipFrame

local NoclipSwitch=Instance.new("TextButton")
NoclipSwitch.Size=UDim2.new(0,50,0,25)
NoclipSwitch.Position=UDim2.new(1,-50,0,2)
NoclipSwitch.Text=""
NoclipSwitch.BackgroundColor3=Color3.fromRGB(80,80,80)
NoclipSwitch.ZIndex=10002
NoclipSwitch.Parent=NoclipFrame

local NoclipSwitchCorner=Instance.new("UICorner")
NoclipSwitchCorner.CornerRadius=UDim.new(0,12)
NoclipSwitchCorner.Parent=NoclipSwitch

local NoclipToggle=Instance.new("Frame")
NoclipToggle.Size=UDim2.new(0,21,0,21)
NoclipToggle.Position=UDim2.new(0,2,0,2)
NoclipToggle.BackgroundColor3=Color3.fromRGB(200,200,200)
NoclipToggle.ZIndex=10003
NoclipToggle.Parent=NoclipSwitch

local NoclipToggleCorner=Instance.new("UICorner")
NoclipToggleCorner.CornerRadius=UDim.new(0,10)
NoclipToggleCorner.Parent=NoclipToggle

-- Brightness Switch
local BrightnessFrame=Instance.new("Frame")
BrightnessFrame.Size=UDim2.new(0,310,0,30)
BrightnessFrame.Position=UDim2.new(0,20,0,180)
BrightnessFrame.BackgroundTransparency=1
BrightnessFrame.ZIndex=10002
BrightnessFrame.Parent=UtamaContent

local BrightnessLabel=Instance.new("TextLabel")
BrightnessLabel.Size=UDim2.new(0,100,1,0)
BrightnessLabel.Position=UDim2.new(0,0,0,0)
BrightnessLabel.BackgroundTransparency=1
BrightnessLabel.Text="Brightness:"
BrightnessLabel.TextColor3=Color3.fromRGB(255,255,255)
BrightnessLabel.Font=Enum.Font.Gotham
BrightnessLabel.TextSize=14
BrightnessLabel.TextXAlignment=Enum.TextXAlignment.Left
BrightnessLabel.ZIndex=10002
BrightnessLabel.Parent=BrightnessFrame

local BrightnessSwitch=Instance.new("TextButton")
BrightnessSwitch.Size=UDim2.new(0,50,0,25)
BrightnessSwitch.Position=UDim2.new(1,-50,0,2)
BrightnessSwitch.Text=""
BrightnessSwitch.BackgroundColor3=Color3.fromRGB(80,80,80)
BrightnessSwitch.ZIndex=10002
BrightnessSwitch.Parent=BrightnessFrame

local BrightnessSwitchCorner=Instance.new("UICorner")
BrightnessSwitchCorner.CornerRadius=UDim.new(0,12)
BrightnessSwitchCorner.Parent=BrightnessSwitch

local BrightnessToggle=Instance.new("Frame")
BrightnessToggle.Size=UDim2.new(0,21,0,21)
BrightnessToggle.Position=UDim2.new(0,2,0,2)
BrightnessToggle.BackgroundColor3=Color3.fromRGB(200,200,200)
BrightnessToggle.ZIndex=10003
BrightnessToggle.Parent=BrightnessSwitch

local BrightnessToggleCorner=Instance.new("UICorner")
BrightnessToggleCorner.CornerRadius=UDim.new(0,10)
BrightnessToggleCorner.Parent=BrightnessToggle

-- WalkSpeed Input
local WalkSpeedFrame=Instance.new("Frame")
WalkSpeedFrame.Size=UDim2.new(0,310,0,30)
WalkSpeedFrame.Position=UDim2.new(0,20,0,220)
WalkSpeedFrame.BackgroundTransparency=1
WalkSpeedFrame.ZIndex=10002
WalkSpeedFrame.Parent=UtamaContent

local WalkSpeedLabel=Instance.new("TextLabel")
WalkSpeedLabel.Size=UDim2.new(0,100,1,0)
WalkSpeedLabel.Position=UDim2.new(0,0,0,0)
WalkSpeedLabel.BackgroundTransparency=1
WalkSpeedLabel.Text="WalkSpeed:"
WalkSpeedLabel.TextColor3=Color3.fromRGB(255,255,255)
WalkSpeedLabel.Font=Enum.Font.Gotham
WalkSpeedLabel.TextSize=14
WalkSpeedLabel.TextXAlignment=Enum.TextXAlignment.Left
WalkSpeedLabel.ZIndex=10002
WalkSpeedLabel.Parent=WalkSpeedFrame

local WalkSpeedBox=Instance.new("TextBox")
WalkSpeedBox.Size=UDim2.new(0,80,1,0)
WalkSpeedBox.Position=UDim2.new(0,100,0,0)
WalkSpeedBox.BackgroundColor3=Color3.fromRGB(60,60,60)
WalkSpeedBox.TextColor3=Color3.fromRGB(255,255,255)
WalkSpeedBox.Font=Enum.Font.Gotham
WalkSpeedBox.TextSize=14
WalkSpeedBox.Text="16"
WalkSpeedBox.PlaceholderText="Speed"
WalkSpeedBox.ZIndex=10002
WalkSpeedBox.Parent=WalkSpeedFrame

local WalkSpeedCorner=Instance.new("UICorner")
WalkSpeedCorner.CornerRadius=UDim.new(0,6)
WalkSpeedCorner.Parent=WalkSpeedBox

local SetWalkSpeedButton=Instance.new("TextButton")
SetWalkSpeedButton.Size=UDim2.new(0,50,1,0)
SetWalkSpeedButton.Position=UDim2.new(1,-50,0,0)
SetWalkSpeedButton.Text="Set"
SetWalkSpeedButton.BackgroundColor3=Color3.fromRGB(0,120,215)
SetWalkSpeedButton.TextColor3=Color3.fromRGB(255,255,255)
SetWalkSpeedButton.Font=Enum.Font.Gotham
SetWalkSpeedButton.TextSize=14
SetWalkSpeedButton.ZIndex=10002
SetWalkSpeedButton.Parent=WalkSpeedFrame

local SetWalkSpeedCorner=Instance.new("UICorner")
SetWalkSpeedCorner.CornerRadius=UDim.new(0,6)
SetWalkSpeedCorner.Parent=SetWalkSpeedButton

-- Daftar Pemain
local PlayerListFrame=Instance.new("Frame")
PlayerListFrame.Size=UDim2.new(0,310,0,110)
PlayerListFrame.Position=UDim2.new(0,20,0,260)
PlayerListFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
PlayerListFrame.ZIndex=10002
PlayerListFrame.Parent=UtamaContent

local PlayerListCorner=Instance.new("UICorner")
PlayerListCorner.CornerRadius=UDim.new(0,6)
PlayerListCorner.Parent=PlayerListFrame

local PlayerListLabel=Instance.new("TextLabel")
PlayerListLabel.Size=UDim2.new(1,0,0,20)
PlayerListLabel.Position=UDim2.new(0,0,0,0)
PlayerListLabel.BackgroundColor3=Color3.fromRGB(25,25,25)
PlayerListLabel.Text="Daftar Pemain"
PlayerListLabel.TextColor3=Color3.fromRGB(255,255,255)
PlayerListLabel.Font=Enum.Font.Gotham
PlayerListLabel.TextSize=14
PlayerListLabel.ZIndex=10003
PlayerListLabel.Parent=PlayerListFrame

local PlayerListLabelCorner=Instance.new("UICorner")
PlayerListLabelCorner.CornerRadius=UDim.new(0,6)
PlayerListLabelCorner.Parent=PlayerListLabel

local PlayerListScroll=Instance.new("ScrollingFrame")
PlayerListScroll.Size=UDim2.new(1,-10,1,-30)
PlayerListScroll.Position=UDim2.new(0,5,0,25)
PlayerListScroll.BackgroundTransparency=1
PlayerListScroll.ScrollBarThickness=5
PlayerListScroll.CanvasSize=UDim2.new(0,0,0,0)
PlayerListScroll.ZIndex=10002
PlayerListScroll.Parent=PlayerListFrame

local PlayerListLayout=Instance.new("UIListLayout")
PlayerListLayout.Padding=UDim.new(0,5)
PlayerListLayout.Parent=PlayerListScroll

setupAutoCanvas(UtamaContent)

-- ==================== GENERAL CONTENT (dari file eksternal) ====================
local GeneralContent=makeScrollableContent()
GeneralContent.Visible=false
GeneralContent.Parent=ContentFrame
setupAutoCanvas(GeneralContent)

-- ==================== EXTRA CONTENT - REMOTE ====================
local ExtraContent=makeScrollableContent()
ExtraContent.Visible=false
ExtraContent.Parent=ContentFrame

-- Tombol SimpleSpy (di atas placeholder, menggunakan SimpleSpy V3 Infinite Yield)
local SimpleSpyButton=Instance.new("TextButton")
SimpleSpyButton.Size=UDim2.new(0,310,0,30)
SimpleSpyButton.Position=UDim2.new(0,20,0,10)
SimpleSpyButton.Text="SimpleSpy (Infinite Yield)"
SimpleSpyButton.BackgroundColor3=Color3.fromRGB(120,0,215)
SimpleSpyButton.TextColor3=Color3.fromRGB(255,255,255)
SimpleSpyButton.Font=Enum.Font.GothamBold
SimpleSpyButton.TextSize=14
SimpleSpyButton.ZIndex=10002
SimpleSpyButton.Parent=ExtraContent

local SimpleSpyButtonCorner=Instance.new("UICorner")
SimpleSpyButtonCorner.CornerRadius=UDim.new(0,6)
SimpleSpyButtonCorner.Parent=SimpleSpyButton

SimpleSpyButton.MouseButton1Click:Connect(function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/SimpleSpy/main/SimpleSpyV3.lua"))()
end)

SimpleSpyButton.MouseEnter:Connect(function()
    TweenService:Create(SimpleSpyButton,TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundColor3=Color3.fromRGB(140,0,255)}):Play()
end)

SimpleSpyButton.MouseLeave:Connect(function()
    TweenService:Create(SimpleSpyButton,TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundColor3=Color3.fromRGB(120,0,215)}):Play()
end)

-- Remote Code Frame (kode + tombol RUN/STOP disampingnya)
local RemoteCodeFrame=Instance.new("Frame")
RemoteCodeFrame.Size=UDim2.new(0,310,0,150)
RemoteCodeFrame.Position=UDim2.new(0,20,0,50)
RemoteCodeFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
RemoteCodeFrame.ZIndex=10002
RemoteCodeFrame.Parent=ExtraContent

local RemoteCodeCorner=Instance.new("UICorner")
RemoteCodeCorner.CornerRadius=UDim.new(0,6)
RemoteCodeCorner.Parent=RemoteCodeFrame

local RemoteCodeLabel=Instance.new("TextLabel")
RemoteCodeLabel.Size=UDim2.new(1,0,0,22)
RemoteCodeLabel.Position=UDim2.new(0,0,0,0)
RemoteCodeLabel.BackgroundColor3=Color3.fromRGB(25,25,25)
RemoteCodeLabel.Text="Remote Code"
RemoteCodeLabel.TextColor3=Color3.fromRGB(255,255,255)
RemoteCodeLabel.Font=Enum.Font.GothamBold
RemoteCodeLabel.TextSize=14
RemoteCodeLabel.ZIndex=10003
RemoteCodeLabel.Parent=RemoteCodeFrame

local RemoteCodeLabelCorner=Instance.new("UICorner")
RemoteCodeLabelCorner.CornerRadius=UDim.new(0,6)
RemoteCodeLabelCorner.Parent=RemoteCodeLabel

local RemoteCodeBox=Instance.new("TextBox")
RemoteCodeBox.Size=UDim2.new(0,220,0,120)
RemoteCodeBox.Position=UDim2.new(0,5,0,27)
RemoteCodeBox.BackgroundColor3=Color3.fromRGB(50,50,50)
RemoteCodeBox.TextColor3=Color3.fromRGB(255,255,255)
RemoteCodeBox.Font=Enum.Font.Code
RemoteCodeBox.TextSize=12
RemoteCodeBox.Text=""
RemoteCodeBox.PlaceholderText="Tulis kode remote di sini..."
RemoteCodeBox.TextWrapped=true
RemoteCodeBox.TextXAlignment=Enum.TextXAlignment.Left
RemoteCodeBox.TextYAlignment=Enum.TextYAlignment.Top
RemoteCodeBox.ClearTextOnFocus=false
RemoteCodeBox.MultiLine=true
RemoteCodeBox.ZIndex=10002
RemoteCodeBox.Parent=RemoteCodeFrame

local RemoteCodeBoxCorner=Instance.new("UICorner")
RemoteCodeBoxCorner.CornerRadius=UDim.new(0,4)
RemoteCodeBoxCorner.Parent=RemoteCodeBox

local RunButton=Instance.new("TextButton")
RunButton.Size=UDim2.new(0,75,0,120)
RunButton.Position=UDim2.new(0,230,0,27)
RunButton.Text="RUN"
RunButton.BackgroundColor3=Color3.fromRGB(0,180,0)
RunButton.TextColor3=Color3.fromRGB(255,255,255)
RunButton.Font=Enum.Font.GothamBold
RunButton.TextSize=15
RunButton.ZIndex=10002
RunButton.Parent=RemoteCodeFrame

local RunButtonCorner=Instance.new("UICorner")
RunButtonCorner.CornerRadius=UDim.new(0,4)
RunButtonCorner.Parent=RunButton

-- Interval Frame (placeholder kecil untuk angka ms)
local IntervalFrame=Instance.new("Frame")
IntervalFrame.Size=UDim2.new(0,310,0,30)
IntervalFrame.Position=UDim2.new(0,20,0,210)
IntervalFrame.BackgroundTransparency=1
IntervalFrame.ZIndex=10002
IntervalFrame.Parent=ExtraContent

local IntervalLabel=Instance.new("TextLabel")
IntervalLabel.Size=UDim2.new(0,155,1,0)
IntervalLabel.Position=UDim2.new(0,0,0,0)
IntervalLabel.BackgroundTransparency=1
IntervalLabel.Text="Interval Loop (ms):"
IntervalLabel.TextColor3=Color3.fromRGB(255,255,255)
IntervalLabel.Font=Enum.Font.Gotham
IntervalLabel.TextSize=14
IntervalLabel.TextXAlignment=Enum.TextXAlignment.Left
IntervalLabel.ZIndex=10002
IntervalLabel.Parent=IntervalFrame

local IntervalBox=Instance.new("TextBox")
IntervalBox.Size=UDim2.new(0,80,1,0)
IntervalBox.Position=UDim2.new(0,155,0,0)
IntervalBox.BackgroundColor3=Color3.fromRGB(60,60,60)
IntervalBox.TextColor3=Color3.fromRGB(255,255,255)
IntervalBox.Font=Enum.Font.Gotham
IntervalBox.TextSize=14
IntervalBox.Text=""
IntervalBox.PlaceholderText="500"
IntervalBox.ZIndex=10002
IntervalBox.Parent=IntervalFrame

local IntervalBoxCorner=Instance.new("UICorner")
IntervalBoxCorner.CornerRadius=UDim.new(0,6)
IntervalBoxCorner.Parent=IntervalBox

local IntervalHint=Instance.new("TextLabel")
IntervalHint.Size=UDim2.new(0,70,1,0)
IntervalHint.Position=UDim2.new(1,-70,0,0)
IntervalHint.BackgroundTransparency=1
IntervalHint.Text="(min 100)"
IntervalHint.TextColor3=Color3.fromRGB(150,150,150)
IntervalHint.Font=Enum.Font.Gotham
IntervalHint.TextSize=11
IntervalHint.TextXAlignment=Enum.TextXAlignment.Right
IntervalHint.ZIndex=10002
IntervalHint.Parent=IntervalFrame

setupAutoCanvas(ExtraContent)

-- ==================== REMOTE LOOP LOGIC ====================
local remoteRunning=false
local remoteInterval=500
local remoteFunction=nil

local function stopRemoteLoop()
    _G.MilkyRemoteRunning=false
    remoteRunning=false
    if RunButton and RunButton.Parent then
        RunButton.Text="RUN"
        RunButton.BackgroundColor3=Color3.fromRGB(0,180,0)
    end
end

local function getIntervalMs()
    local v=tonumber(IntervalBox.Text)
    if not v then return 500 end
    if v<100 then return 100 end
    return v
end

local function startRemoteLoop()
    local code=RemoteCodeBox.Text
    if not code or code:match("^%s*$") then
        TweenService:Create(RemoteCodeBox,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(150,0,0)}):Play()
        task.wait(0.3)
        TweenService:Create(RemoteCodeBox,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(50,50,50)}):Play()
        return
    end

    local fn,err=loadstring(code,"MilkyRemote")
    if not fn then
        RunButton.Text="ERROR"
        RunButton.BackgroundColor3=Color3.fromRGB(200,0,0)
        task.wait(1)
        if not remoteRunning then
            RunButton.Text="RUN"
            RunButton.BackgroundColor3=Color3.fromRGB(0,180,0)
        end
        warn("[MilkyRemote] Compile error: "..tostring(err))
        return
    end

    remoteFunction=fn
    remoteInterval=getIntervalMs()
    remoteRunning=true
    _G.MilkyRemoteRunning=true

    RunButton.Text="STOP"
    RunButton.BackgroundColor3=Color3.fromRGB(220,60,60)

    task.spawn(function()
        while _G.MilkyRemoteRunning do
            local ok,execErr=pcall(remoteFunction)
            if not ok then
                warn("[MilkyRemote] Runtime error: "..tostring(execErr))
            end
            if not _G.MilkyRemoteRunning then break end
            local start=tick()
            local dur=remoteInterval/1000
            while _G.MilkyRemoteRunning do
                if tick()-start>=dur then break end
                task.wait(0.02)
            end
        end
        remoteRunning=false
    end)
end

RunButton.MouseButton1Click:Connect(function()
    if remoteRunning then
        stopRemoteLoop()
    else
        startRemoteLoop()
    end
end)

IntervalBox.FocusLost:Connect(function()
    local v=tonumber(IntervalBox.Text)
    if not v then
        IntervalBox.Text=""
        IntervalBox.PlaceholderText="500"
    elseif v<100 then
        IntervalBox.Text="100"
    end
end)

RunButton.MouseEnter:Connect(function()
    if remoteRunning then
        TweenService:Create(RunButton,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(255,80,80)}):Play()
    else
        TweenService:Create(RunButton,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(0,150,0)}):Play()
    end
end)

RunButton.MouseLeave:Connect(function()
    if remoteRunning then
        TweenService:Create(RunButton,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(220,60,60)}):Play()
    else
        TweenService:Create(RunButton,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(0,180,0)}):Play()
    end
end)

-- ==================== TWEEN CONTENT (scrollable) ====================
local TweenContent=makeScrollableContent()
TweenContent.Visible=false
TweenContent.Parent=ContentFrame

local WaypointFrame=Instance.new("Frame")
WaypointFrame.Size=UDim2.new(0,310,0,30)
WaypointFrame.Position=UDim2.new(0,20,0,10)
WaypointFrame.BackgroundTransparency=1
WaypointFrame.ZIndex=10002
WaypointFrame.Parent=TweenContent

local WaypointLabel=Instance.new("TextLabel")
WaypointLabel.Size=UDim2.new(0,80,1,0)
WaypointLabel.Position=UDim2.new(0,0,0,0)
WaypointLabel.BackgroundTransparency=1
WaypointLabel.Text="Waypoint:"
WaypointLabel.TextColor3=Color3.fromRGB(255,255,255)
WaypointLabel.Font=Enum.Font.Gotham
WaypointLabel.TextSize=14
WaypointLabel.TextXAlignment=Enum.TextXAlignment.Left
WaypointLabel.ZIndex=10002
WaypointLabel.Parent=WaypointFrame

local WaypointBox=Instance.new("TextBox")
WaypointBox.Size=UDim2.new(0,120,1,0)
WaypointBox.Position=UDim2.new(0,80,0,0)
WaypointBox.BackgroundColor3=Color3.fromRGB(60,60,60)
WaypointBox.TextColor3=Color3.fromRGB(255,255,255)
WaypointBox.Font=Enum.Font.Gotham
WaypointBox.TextSize=14
WaypointBox.Text=""
WaypointBox.PlaceholderText="Nama Waypoint"
WaypointBox.ZIndex=10002
WaypointBox.Parent=WaypointFrame

local WaypointCorner=Instance.new("UICorner")
WaypointCorner.CornerRadius=UDim.new(0,6)
WaypointCorner.Parent=WaypointBox

local SetWaypointButton=Instance.new("TextButton")
SetWaypointButton.Size=UDim2.new(0,50,1,0)
SetWaypointButton.Position=UDim2.new(1,-50,0,0)
SetWaypointButton.Text="Set"
SetWaypointButton.BackgroundColor3=Color3.fromRGB(0,120,215)
SetWaypointButton.TextColor3=Color3.fromRGB(255,255,255)
SetWaypointButton.Font=Enum.Font.Gotham
SetWaypointButton.TextSize=14
SetWaypointButton.ZIndex=10002
SetWaypointButton.Parent=WaypointFrame

local SetWaypointCorner=Instance.new("UICorner")
SetWaypointCorner.CornerRadius=UDim.new(0,6)
SetWaypointCorner.Parent=SetWaypointButton

local WaypointListFrame=Instance.new("Frame")
WaypointListFrame.Size=UDim2.new(0,310,0,330)
WaypointListFrame.Position=UDim2.new(0,20,0,50)
WaypointListFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
WaypointListFrame.ZIndex=10002
WaypointListFrame.Parent=TweenContent

local WaypointListCorner=Instance.new("UICorner")
WaypointListCorner.CornerRadius=UDim.new(0,6)
WaypointListCorner.Parent=WaypointListFrame

local WaypointListLabel=Instance.new("TextLabel")
WaypointListLabel.Size=UDim2.new(1,0,0,20)
WaypointListLabel.Position=UDim2.new(0,0,0,0)
WaypointListLabel.BackgroundColor3=Color3.fromRGB(25,25,25)
WaypointListLabel.Text="Daftar Waypoint"
WaypointListLabel.TextColor3=Color3.fromRGB(255,255,255)
WaypointListLabel.Font=Enum.Font.Gotham
WaypointListLabel.TextSize=14
WaypointListLabel.ZIndex=10003
WaypointListLabel.Parent=WaypointListFrame

local WaypointListLabelCorner=Instance.new("UICorner")
WaypointListLabelCorner.CornerRadius=UDim.new(0,6)
WaypointListLabelCorner.Parent=WaypointListLabel

local WaypointListScroll=Instance.new("ScrollingFrame")
WaypointListScroll.Size=UDim2.new(1,-10,1,-30)
WaypointListScroll.Position=UDim2.new(0,5,0,25)
WaypointListScroll.BackgroundTransparency=1
WaypointListScroll.ScrollBarThickness=5
WaypointListScroll.CanvasSize=UDim2.new(0,0,0,0)
WaypointListScroll.ZIndex=10002
WaypointListScroll.Parent=WaypointListFrame

local WaypointListLayout=Instance.new("UIListLayout")
WaypointListLayout.Padding=UDim.new(0,5)
WaypointListLayout.Parent=WaypointListScroll

setupAutoCanvas(TweenContent)

-- ==================== SCRIPT CONTENT (scrollable) ====================
local ScriptContent=makeScrollableContent()
ScriptContent.Visible=false
ScriptContent.Parent=ContentFrame

local GameInfoFrame=Instance.new("Frame")
GameInfoFrame.Size=UDim2.new(0,310,0,60)
GameInfoFrame.Position=UDim2.new(0,20,0,10)
GameInfoFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
GameInfoFrame.ZIndex=10002
GameInfoFrame.Parent=ScriptContent

local GameInfoCorner=Instance.new("UICorner")
GameInfoCorner.CornerRadius=UDim.new(0,6)
GameInfoCorner.Parent=GameInfoFrame

local GameInfoLabel=Instance.new("TextLabel")
GameInfoLabel.Size=UDim2.new(1,0,0,20)
GameInfoLabel.Position=UDim2.new(0,0,0,0)
GameInfoLabel.BackgroundColor3=Color3.fromRGB(25,25,25)
GameInfoLabel.Text="Info Game"
GameInfoLabel.TextColor3=Color3.fromRGB(255,255,255)
GameInfoLabel.Font=Enum.Font.Gotham
GameInfoLabel.TextSize=14
GameInfoLabel.ZIndex=10003
GameInfoLabel.Parent=GameInfoFrame

local GameInfoLabelCorner=Instance.new("UICorner")
GameInfoLabelCorner.CornerRadius=UDim.new(0,6)
GameInfoLabelCorner.Parent=GameInfoLabel

local GameNameLabel=Instance.new("TextLabel")
GameNameLabel.Size=UDim2.new(1,-10,0,20)
GameNameLabel.Position=UDim2.new(0,5,0,25)
GameNameLabel.BackgroundTransparency=1
GameNameLabel.Text="Game: "..game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
GameNameLabel.TextColor3=Color3.fromRGB(255,255,255)
GameNameLabel.Font=Enum.Font.Gotham
GameNameLabel.TextSize=12
GameNameLabel.TextXAlignment=Enum.TextXAlignment.Left
GameNameLabel.TextTruncate=Enum.TextTruncate.AtEnd
GameNameLabel.ZIndex=10002
GameNameLabel.Parent=GameInfoFrame

local PlaceIdLabel=Instance.new("TextLabel")
PlaceIdLabel.Size=UDim2.new(1,-10,0,20)
PlaceIdLabel.Position=UDim2.new(0,5,0,45)
PlaceIdLabel.BackgroundTransparency=1
PlaceIdLabel.Text="Place ID: "..game.PlaceId
PlaceIdLabel.TextColor3=Color3.fromRGB(200,200,200)
PlaceIdLabel.Font=Enum.Font.Gotham
PlaceIdLabel.TextSize=11
PlaceIdLabel.TextXAlignment=Enum.TextXAlignment.Left
PlaceIdLabel.ZIndex=10002
PlaceIdLabel.Parent=GameInfoFrame

local ScriptSearchFrame=Instance.new("Frame")
ScriptSearchFrame.Size=UDim2.new(0,310,0,30)
ScriptSearchFrame.Position=UDim2.new(0,20,0,80)
ScriptSearchFrame.BackgroundTransparency=1
ScriptSearchFrame.ZIndex=10002
ScriptSearchFrame.Parent=ScriptContent

local ScriptSearchLabel=Instance.new("TextLabel")
ScriptSearchLabel.Size=UDim2.new(0,80,1,0)
ScriptSearchLabel.Position=UDim2.new(0,0,0,0)
ScriptSearchLabel.BackgroundTransparency=1
ScriptSearchLabel.Text="Cari Script:"
ScriptSearchLabel.TextColor3=Color3.fromRGB(255,255,255)
ScriptSearchLabel.Font=Enum.Font.Gotham
ScriptSearchLabel.TextSize=14
ScriptSearchLabel.TextXAlignment=Enum.TextXAlignment.Left
ScriptSearchLabel.ZIndex=10002
ScriptSearchLabel.Parent=ScriptSearchFrame

local ScriptSearchBox=Instance.new("TextBox")
ScriptSearchBox.Size=UDim2.new(0,150,1,0)
ScriptSearchBox.Position=UDim2.new(0,80,0,0)
ScriptSearchBox.BackgroundColor3=Color3.fromRGB(60,60,60)
ScriptSearchBox.TextColor3=Color3.fromRGB(255,255,255)
ScriptSearchBox.Font=Enum.Font.Gotham
ScriptSearchBox.TextSize=14
ScriptSearchBox.Text=""
ScriptSearchBox.PlaceholderText="Kata kunci script"
ScriptSearchBox.ZIndex=10002
ScriptSearchBox.Parent=ScriptSearchFrame

local ScriptSearchCorner=Instance.new("UICorner")
ScriptSearchCorner.CornerRadius=UDim.new(0,6)
ScriptSearchCorner.Parent=ScriptSearchBox

local SearchScriptButton=Instance.new("TextButton")
SearchScriptButton.Size=UDim2.new(0,50,1,0)
SearchScriptButton.Position=UDim2.new(1,-50,0,0)
SearchScriptButton.Text="Cari"
SearchScriptButton.BackgroundColor3=Color3.fromRGB(0,120,215)
SearchScriptButton.TextColor3=Color3.fromRGB(255,255,255)
SearchScriptButton.Font=Enum.Font.Gotham
SearchScriptButton.TextSize=14
SearchScriptButton.ZIndex=10002
SearchScriptButton.Parent=ScriptSearchFrame

local SearchScriptCorner=Instance.new("UICorner")
SearchScriptCorner.CornerRadius=UDim.new(0,6)
SearchScriptCorner.Parent=SearchScriptButton

local FilterFrame=Instance.new("Frame")
FilterFrame.Size=UDim2.new(0,310,0,25)
FilterFrame.Position=UDim2.new(0,20,0,120)
FilterFrame.BackgroundTransparency=1
FilterFrame.ZIndex=10002
FilterFrame.Parent=ScriptContent

local VerifiedFilter=Instance.new("TextButton")
VerifiedFilter.Size=UDim2.new(0,70,1,0)
VerifiedFilter.Position=UDim2.new(0,0,0,0)
VerifiedFilter.Text="Verified"
VerifiedFilter.BackgroundColor3=Color3.fromRGB(0,150,0)
VerifiedFilter.TextColor3=Color3.fromRGB(255,255,255)
VerifiedFilter.Font=Enum.Font.Gotham
VerifiedFilter.TextSize=12
VerifiedFilter.ZIndex=10002
VerifiedFilter.Parent=FilterFrame

local VerifiedFilterCorner=Instance.new("UICorner")
VerifiedFilterCorner.CornerRadius=UDim.new(0,4)
VerifiedFilterCorner.Parent=VerifiedFilter

local FreeFilter=Instance.new("TextButton")
FreeFilter.Size=UDim2.new(0,50,1,0)
FreeFilter.Position=UDim2.new(0,75,0,0)
FreeFilter.Text="Free"
FreeFilter.BackgroundColor3=Color3.fromRGB(0,120,215)
FreeFilter.TextColor3=Color3.fromRGB(255,255,255)
FreeFilter.Font=Enum.Font.Gotham
FreeFilter.TextSize=12
FreeFilter.ZIndex=10002
FreeFilter.Parent=FilterFrame

local FreeFilterCorner=Instance.new("UICorner")
FreeFilterCorner.CornerRadius=UDim.new(0,4)
FreeFilterCorner.Parent=FreeFilter

local UniversalFilter=Instance.new("TextButton")
UniversalFilter.Size=UDim2.new(0,70,1,0)
UniversalFilter.Position=UDim2.new(0,130,0,0)
UniversalFilter.Text="Universal"
UniversalFilter.BackgroundColor3=Color3.fromRGB(120,0,215)
UniversalFilter.TextColor3=Color3.fromRGB(255,255,255)
UniversalFilter.Font=Enum.Font.Gotham
UniversalFilter.TextSize=12
UniversalFilter.ZIndex=10002
UniversalFilter.Parent=FilterFrame

local UniversalFilterCorner=Instance.new("UICorner")
UniversalFilterCorner.CornerRadius=UDim.new(0,4)
UniversalFilterCorner.Parent=UniversalFilter

local SearchStatusLabel=Instance.new("TextLabel")
SearchStatusLabel.Size=UDim2.new(0,310,0,20)
SearchStatusLabel.Position=UDim2.new(0,20,0,150)
SearchStatusLabel.BackgroundTransparency=1
SearchStatusLabel.Text="Tekan 'Cari' untuk memuat script"
SearchStatusLabel.TextColor3=Color3.fromRGB(200,200,200)
SearchStatusLabel.Font=Enum.Font.Gotham
SearchStatusLabel.TextSize=12
SearchStatusLabel.TextXAlignment=Enum.TextXAlignment.Left
SearchStatusLabel.ZIndex=10002
SearchStatusLabel.Parent=ScriptContent

local ScriptListFrame=Instance.new("Frame")
ScriptListFrame.Size=UDim2.new(0,310,0,230)
ScriptListFrame.Position=UDim2.new(0,20,0,175)
ScriptListFrame.BackgroundColor3=Color3.fromRGB(35,35,35)
ScriptListFrame.ZIndex=10002
ScriptListFrame.Parent=ScriptContent

local ScriptListCorner=Instance.new("UICorner")
ScriptListCorner.CornerRadius=UDim.new(0,6)
ScriptListCorner.Parent=ScriptListFrame

local ScriptListLabel=Instance.new("TextLabel")
ScriptListLabel.Size=UDim2.new(1,0,0,20)
ScriptListLabel.Position=UDim2.new(0,0,0,0)
ScriptListLabel.BackgroundColor3=Color3.fromRGB(25,25,25)
ScriptListLabel.Text="Daftar Script ("..game.PlaceId..")"
ScriptListLabel.TextColor3=Color3.fromRGB(255,255,255)
ScriptListLabel.Font=Enum.Font.Gotham
ScriptListLabel.TextSize=14
ScriptListLabel.ZIndex=10003
ScriptListLabel.Parent=ScriptListFrame

local ScriptListLabelCorner=Instance.new("UICorner")
ScriptListLabelCorner.CornerRadius=UDim.new(0,6)
ScriptListLabelCorner.Parent=ScriptListLabel

local ScriptListScroll=Instance.new("ScrollingFrame")
ScriptListScroll.Size=UDim2.new(1,-10,1,-30)
ScriptListScroll.Position=UDim2.new(0,5,0,25)
ScriptListScroll.BackgroundTransparency=1
ScriptListScroll.ScrollBarThickness=5
ScriptListScroll.CanvasSize=UDim2.new(0,0,0,0)
ScriptListScroll.ZIndex=10002
ScriptListScroll.Parent=ScriptListFrame

local ScriptListLayout=Instance.new("UIListLayout")
ScriptListLayout.Padding=UDim.new(0,5)
ScriptListLayout.Parent=ScriptListScroll

setupAutoCanvas(ScriptContent)

-- Tombol untuk naik/turun (mobile)
local UpButton=Instance.new("TextButton")
UpButton.Size=UDim2.new(0,60,0,60)
UpButton.Position=UDim2.new(1,-150,1,-180)
UpButton.Text="↑"
UpButton.TextColor3=Color3.fromRGB(255,255,255)
UpButton.Font=Enum.Font.GothamBold
UpButton.TextSize=24
UpButton.BackgroundColor3=Color3.fromRGB(0,120,215)
UpButton.BackgroundTransparency=0.5
UpButton.Visible=false
UpButton.ZIndex=10001
UpButton.Parent=ScreenGui

local UpButtonCorner=Instance.new("UICorner")
UpButtonCorner.CornerRadius=UDim.new(1,0)
UpButtonCorner.Parent=UpButton

local DownButton=Instance.new("TextButton")
DownButton.Size=UDim2.new(0,60,0,60)
DownButton.Position=UDim2.new(1,-150,1,-100)
DownButton.Text="↓"
DownButton.TextColor3=Color3.fromRGB(255,255,255)
DownButton.Font=Enum.Font.GothamBold
DownButton.TextSize=24
DownButton.BackgroundColor3=Color3.fromRGB(0,120,215)
DownButton.BackgroundTransparency=0.5
DownButton.Visible=false
DownButton.ZIndex=10001
DownButton.Parent=ScreenGui

local DownButtonCorner=Instance.new("UICorner")
DownButtonCorner.CornerRadius=UDim.new(1,0)
DownButtonCorner.Parent=DownButton

-- ==================== VARIABEL GLOBAL ====================
local dragging=false
local dragInput,dragStart,startPos

local isFlying=false
local flyBodyVelocity,flyBodyGyro
local flySpeed=700
local flyConnection

local isNoclipping=false
local noclipConnection=nil
local savedCanCollide={}

local isMinimized=false

local upButtonPressed=false
local downButtonPressed=false

local waypoints={}

local headingPlayer=nil
local headConnection=nil

local scriptBloxAPI="https://scriptblox.com/api/script/search"
local currentScripts={}
local filteredScripts={}
local activeFilters={
    verified=false,
    free=false,
    universal=false
}

local playerAddedConn,playerRemovingConn,characterAddedConn

local isBrightnessEnabled=false
local originalBrightness=Lighting.Brightness
local originalAmbient=Lighting.Ambient
local originalOutdoorAmbient=Lighting.OutdoorAmbient
local originalFogEnd=Lighting.FogEnd

-- ==================== KONTEKS UNTUK FILE EKSTERNAL ====================
_G.MilkyGeneralRibbon = {
    content = GeneralContent,
    screenGui = ScreenGui,
    contentFrame = ContentFrame,
    localPlayer = LocalPlayer,
    flySpeed = function() return flySpeed end,
    setFlySpeed = function(v) flySpeed = v end,
    cleanUpFly = cleanUpFly,
    cleanUpNoclip = cleanUpNoclip,
    cleanUpHead = cleanUpHead,
    walkTo = walkTo,
    waypoints = waypoints,
    updateWaypointList = updateWaypointList,
}

-- ==================== LOADER RIBBON EKSTERNAL ====================
local GENERAL_RIBBON_URL = "https://raw.githubusercontent.com/NightCheetah850/myroblox/refs/heads/main/modtools.lua"

local ribbonCodeCache = {}

local function showExternalError(container, msg)
    local lbl = container:FindFirstChild("MilkyExternalError")
    if not lbl then
        lbl = Instance.new("TextLabel")
        lbl.Name = "MilkyExternalError"
        lbl.Size = UDim2.new(1, -40, 0, 80)
        lbl.Position = UDim2.new(0, 20, 0, 20)
        lbl.BackgroundColor3 = Color3.fromRGB(80, 20, 20)
        lbl.TextColor3 = Color3.fromRGB(255, 200, 200)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13
        lbl.TextWrapped = true
        lbl.ZIndex = 10005
        lbl.Parent = container
    end
    lbl.Text = msg
    lbl.Visible = true
end

local function loadExternalRibbon(url, container, chunkName)
    if not container or not container.Parent then
        return
    end

    local code = ribbonCodeCache[url]
    if not code then
        local ok, result = pcall(function() return game:HttpGet(url) end)
        if not ok or type(result) ~= "string" or #result == 0 then
            showExternalError(container, "Gagal fetch ribbon: " .. tostring(result))
            return
        end
        ribbonCodeCache[url] = result
        code = result
    end

    local fn, err = loadstring(code, chunkName)
    if not fn then
        showExternalError(container, "Error compile: " .. tostring(err))
        return
    end

    local ok2, err2 = pcall(fn)
    if not ok2 then
        showExternalError(container, "Error runtime: " .. tostring(err2))
        return
    end

    local e = container:FindFirstChild("MilkyExternalError")
    if e then e:Destroy() end
end

local function loadGeneralRibbon()
    loadExternalRibbon(GENERAL_RIBBON_URL, GeneralContent, "MilkyGeneralRibbon")
end

-- ==================== FUNGSI UTAMA ====================
local function update(input)
    local delta=input.Position-dragStart
    MainWindow.Position=UDim2.new(
        startPos.X.Scale,
        startPos.X.Offset+delta.X,
        startPos.Y.Scale,
        startPos.Y.Offset+delta.Y
    )
end

local function cleanUpFly()
    if flyBodyVelocity then
        flyBodyVelocity:Destroy()
        flyBodyVelocity=nil
    end
    if flyBodyGyro then
        flyBodyGyro:Destroy()
        flyBodyGyro=nil
    end
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection=nil
    end
    isFlying=false

    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
        LocalPlayer.Character:FindFirstChildOfClass("Humanoid").PlatformStand=false
    end

    UpButton.Visible=false
    DownButton.Visible=false

    if FlyToggle and FlySwitch then
        TweenService:Create(
            FlyToggle,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {Position=UDim2.new(0,2,0,2),BackgroundColor3=Color3.fromRGB(200,200,200)}
        ):Play()
        TweenService:Create(
            FlySwitch,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(80,80,80)}
        ):Play()
    end
end

local function cleanUpNoclip()
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection=nil
    end
    isNoclipping=false

    for part,canCollide in pairs(savedCanCollide) do
        if part and part.Parent then
            part.CanCollide=canCollide
        end
    end
    savedCanCollide={}

    if NoclipToggle and NoclipSwitch then
        TweenService:Create(
            NoclipToggle,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {Position=UDim2.new(0,2,0,2),BackgroundColor3=Color3.fromRGB(200,200,200)}
        ):Play()
        TweenService:Create(
            NoclipSwitch,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(80,80,80)}
        ):Play()
    end
end

local function cleanUpHead()
    if headConnection then
        headConnection:Disconnect()
        headConnection=nil
    end
    headingPlayer=nil
end

local function cleanUpBrightness()
    if isBrightnessEnabled then
        toggleBrightness()
    end
end

local function toggleBrightness()
    if isBrightnessEnabled then
        Lighting.Brightness=originalBrightness
        Lighting.Ambient=originalAmbient
        Lighting.OutdoorAmbient=originalOutdoorAmbient
        Lighting.FogEnd=originalFogEnd

        isBrightnessEnabled=false

        TweenService:Create(
            BrightnessToggle,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {Position=UDim2.new(0,2,0,2),BackgroundColor3=Color3.fromRGB(200,200,200)}
        ):Play()
        TweenService:Create(
            BrightnessSwitch,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(80,80,80)}
        ):Play()
    else
        originalBrightness=Lighting.Brightness
        originalAmbient=Lighting.Ambient
        originalOutdoorAmbient=Lighting.OutdoorAmbient
        originalFogEnd=Lighting.FogEnd

        Lighting.Brightness=2
        Lighting.Ambient=Color3.fromRGB(200,200,200)
        Lighting.OutdoorAmbient=Color3.fromRGB(200,200,200)
        Lighting.FogEnd=100000

        isBrightnessEnabled=true

        TweenService:Create(
            BrightnessToggle,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {Position=UDim2.new(0,27,0,2),BackgroundColor3=Color3.fromRGB(0,200,0)}
        ):Play()
        TweenService:Create(
            BrightnessSwitch,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,100,0)}
        ):Play()
    end
end

local function walkTo(targetPos)
    local character=LocalPlayer.Character
    if not character then return false end
    local humanoid=character:FindFirstChildOfClass("Humanoid")
    local rootPart=character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart then return false end

    cleanUpFly()
    if isNoclipping then cleanUpNoclip() end
    if headingPlayer then cleanUpHead() end

    local originalWalkSpeed=humanoid.WalkSpeed
    humanoid.WalkSpeed=100

    local startTime=tick()
    local timeout=60
    local reached=false

    while character.Parent and tick()-startTime<timeout do
        if (rootPart.Position-targetPos).Magnitude<4 then
            reached=true
            break
        end
        humanoid:MoveTo(targetPos)
        task.wait(0.1)
    end

    humanoid.WalkSpeed=originalWalkSpeed
    return reached
end

-- ==================== FUNGSI SCRIPT BLOX ====================
local function searchScripts(query,filters)
    SearchStatusLabel.Text="Mencari script..."
    SearchStatusLabel.TextColor3=Color3.fromRGB(255,255,0)

    local url=scriptBloxAPI.."?q="..query.."&max=20"

    if filters.verified then
        url=url.."&verified=1"
    end
    if filters.free then
        url=url.."&mode=free"
    end
    if filters.universal then
        url=url.."&universal=1"
    end

    local success,result=pcall(function()
        return game:HttpGet(url)
    end)

    if success then
        local data=game:GetService("HttpService"):JSONDecode(result)
        currentScripts={}

        if data and data.result and data.result.scripts then
            for _,script in ipairs(data.result.scripts) do
                table.insert(currentScripts,{
                    title=script.title or "No Title",
                    game=script.game and script.game.name or "Unknown Game",
                    script=script.script or "",
                    verified=script.verified or false,
                    key=script.key or false,
                    isUniversal=script.isUniversal or false,
                    isPatched=script.isPatched or false,
                    likeCount=script.likeCount or 0,
                    dislikeCount=script.dislikeCount or 0,
                    views=script.views or 0
                })
            end

            SearchStatusLabel.Text="Ditemukan "..#currentScripts.." script"
            SearchStatusLabel.TextColor3=Color3.fromRGB(0,255,0)
            return true
        else
            SearchStatusLabel.Text="Tidak ada script ditemukan"
            SearchStatusLabel.TextColor3=Color3.fromRGB(255,100,100)
            return false
        end
    else
        SearchStatusLabel.Text="Error: Gagal mengambil data"
        SearchStatusLabel.TextColor3=Color3.fromRGB(255,0,0)
        return false
    end
end

local function executeScript(scriptCode,scriptTitle)
    if scriptCode and scriptCode~="" then
        cleanUpFly()
        if isNoclipping then cleanUpNoclip() end
        cleanUpHead()
        cleanUpBrightness()

        local success,errorMessage=pcall(function()
            loadstring(scriptCode)()
        end)

        if success then
            game:GetService("StarterGui"):SetCore("SendNotification",{
                Title="Script Executed",
                Text="Script '"..scriptTitle.."' berhasil dijalankan",
                Duration=5
            })
        else
            game:GetService("StarterGui"):SetCore("SendNotification",{
                Title="Script Error",
                Text="Gagal menjalankan script: "..errorMessage,
                Duration=5
            })
        end
    else
        game:GetService("StarterGui"):SetCore("SendNotification",{
            Title="Script Error",
            Text="Script code kosong",
            Duration=5
        })
    end
end

local function updateScriptList()
    for _,child in ipairs(ScriptListScroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local contentHeight=0

    for _,scriptData in ipairs(currentScripts) do
        local scriptItem=Instance.new("Frame")
        scriptItem.Size=UDim2.new(1,0,0,80)
        scriptItem.BackgroundColor3=Color3.fromRGB(45,45,45)
        scriptItem.ZIndex=10002
        scriptItem.Parent=ScriptListScroll

        local scriptItemCorner=Instance.new("UICorner")
        scriptItemCorner.CornerRadius=UDim.new(0,4)
        scriptItemCorner.Parent=scriptItem

        local scriptTitle=Instance.new("TextLabel")
        scriptTitle.Size=UDim2.new(1,-10,0,20)
        scriptTitle.Position=UDim2.new(0,5,0,0)
        scriptTitle.BackgroundTransparency=1
        scriptTitle.Text=scriptData.title
        scriptTitle.TextColor3=Color3.fromRGB(255,255,255)
        scriptTitle.Font=Enum.Font.GothamBold
        scriptTitle.TextSize=12
        scriptTitle.TextXAlignment=Enum.TextXAlignment.Left
        scriptTitle.TextTruncate=Enum.TextTruncate.AtEnd
        scriptTitle.ZIndex=10002
        scriptTitle.Parent=scriptItem

        local scriptInfo=Instance.new("TextLabel")
        scriptInfo.Size=UDim2.new(1,-10,0,15)
        scriptInfo.Position=UDim2.new(0,5,0,20)
        scriptInfo.BackgroundTransparency=1
        scriptInfo.Text="Game: "..scriptData.game
        scriptInfo.TextColor3=Color3.fromRGB(200,200,200)
        scriptInfo.Font=Enum.Font.Gotham
        scriptInfo.TextSize=10
        scriptInfo.TextXAlignment=Enum.TextXAlignment.Left
        scriptInfo.TextTruncate=Enum.TextTruncate.AtEnd
        scriptInfo.ZIndex=10002
        scriptInfo.Parent=scriptItem

        local scriptStatus=Instance.new("TextLabel")
        scriptStatus.Size=UDim2.new(1,-10,0,15)
        scriptStatus.Position=UDim2.new(0,5,0,35)
        scriptStatus.BackgroundTransparency=1

        local statusText=""
        if scriptData.verified then
            statusText=statusText.."✓ "
        end
        if not scriptData.key then
            statusText=statusText.."Free "
        end
        if scriptData.isUniversal then
            statusText=statusText.."Universal "
        end
        if scriptData.isPatched then
            statusText=statusText.."⚠ Patched "
        end

        scriptStatus.Text=statusText~="" and statusText or "No info"
        scriptStatus.TextColor3=scriptData.isPatched and Color3.fromRGB(255,100,100) or Color3.fromRGB(100,255,100)
        scriptStatus.Font=Enum.Font.Gotham
        scriptStatus.TextSize=10
        scriptStatus.TextXAlignment=Enum.TextXAlignment.Left
        scriptStatus.ZIndex=10002
        scriptStatus.Parent=scriptItem

        local scriptStats=Instance.new("TextLabel")
        scriptStats.Size=UDim2.new(1,-10,0,15)
        scriptStats.Position=UDim2.new(0,5,0,50)
        scriptStats.BackgroundTransparency=1
        scriptStats.Text="👍 "..scriptData.likeCount.." | 👁 "..scriptData.views
        scriptStats.TextColor3=Color3.fromRGB(150,150,150)
        scriptStats.Font=Enum.Font.Gotham
        scriptStats.TextSize=10
        scriptStats.TextXAlignment=Enum.TextXAlignment.Left
        scriptStats.ZIndex=10002
        scriptStats.Parent=scriptItem

        local executeButton=Instance.new("TextButton")
        executeButton.Size=UDim2.new(0,60,0,25)
        executeButton.Position=UDim2.new(1,-65,0,5)
        executeButton.Text="Execute"
        executeButton.BackgroundColor3=scriptData.isPatched and Color3.fromRGB(150,150,150) or Color3.fromRGB(0,180,0)
        executeButton.TextColor3=Color3.fromRGB(255,255,255)
        executeButton.Font=Enum.Font.Gotham
        executeButton.TextSize=11
        executeButton.ZIndex=10002
        executeButton.Parent=scriptItem

        local executeButtonCorner=Instance.new("UICorner")
        executeButtonCorner.CornerRadius=UDim.new(0,4)
        executeButtonCorner.Parent=executeButton

        if scriptData.isPatched then
            executeButton.Active=false
            executeButton.Text="Patched"
        end

        executeButton.MouseButton1Click:Connect(function()
            if not scriptData.isPatched then
                executeButton.Text="Executing..."
                executeButton.BackgroundColor3=Color3.fromRGB(255,165,0)

                executeScript(scriptData.script,scriptData.title)

                wait(2)
                if executeButton then
                    executeButton.Text="Execute"
                    executeButton.BackgroundColor3=Color3.fromRGB(0,180,0)
                end
            end
        end)

        if not scriptData.isPatched then
            executeButton.MouseEnter:Connect(function()
                TweenService:Create(
                    executeButton,
                    TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                    {BackgroundColor3=Color3.fromRGB(0,150,0)}
                ):Play()
            end)

            executeButton.MouseLeave:Connect(function()
                TweenService:Create(
                    executeButton,
                    TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                    {BackgroundColor3=Color3.fromRGB(0,180,0)}
                ):Play()
            end)
        end

        contentHeight=contentHeight+85
    end

    ScriptListScroll.CanvasSize=UDim2.new(0,0,0,contentHeight)
end

-- ==================== FUNGSI LAINNYA ====================
local function updatePlayerList()
    for _,child in ipairs(PlayerListScroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local players=Players:GetPlayers()
    local contentHeight=0

    for _,player in ipairs(players) do
        if player~=LocalPlayer then
            local playerItem=Instance.new("Frame")
            playerItem.Size=UDim2.new(1,0,0,30)
            playerItem.BackgroundColor3=Color3.fromRGB(45,45,45)
            playerItem.ZIndex=10002
            playerItem.Parent=PlayerListScroll

            local playerItemCorner=Instance.new("UICorner")
            playerItemCorner.CornerRadius=UDim.new(0,4)
            playerItemCorner.Parent=playerItem

            local playerName=Instance.new("TextLabel")
            playerName.Size=UDim2.new(0.25,0,1,0)
            playerName.Position=UDim2.new(0,5,0,0)
            playerName.BackgroundTransparency=1
            playerName.Text=player.Name
            playerName.TextColor3=Color3.fromRGB(255,255,255)
            playerName.Font=Enum.Font.Gotham
            playerName.TextSize=12
            playerName.TextTruncate=Enum.TextTruncate.AtEnd
            playerName.ZIndex=10002
            playerName.Parent=playerItem

            local headButton=Instance.new("TextButton")
            headButton.Size=UDim2.new(0.22,0,0.7,0)
            headButton.Position=UDim2.new(0.27,0,0.15,0)
            headButton.Text=headingPlayer==player and "Unhead" or "Head"
            headButton.BackgroundColor3=headingPlayer==player and Color3.fromRGB(200,0,0) or Color3.fromRGB(0,120,215)
            headButton.TextColor3=Color3.fromRGB(255,255,255)
            headButton.Font=Enum.Font.Gotham
            headButton.TextSize=11
            headButton.ZIndex=10002
            headButton.Parent=playerItem

            local headButtonCorner=Instance.new("UICorner")
            headButtonCorner.CornerRadius=UDim.new(0,4)
            headButtonCorner.Parent=headButton

            local tweenButton=Instance.new("TextButton")
            tweenButton.Size=UDim2.new(0.22,0,0.7,0)
            tweenButton.Position=UDim2.new(0.5,0,0.15,0)
            tweenButton.Text="Walk"
            tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
            tweenButton.TextColor3=Color3.fromRGB(255,255,255)
            tweenButton.Font=Enum.Font.Gotham
            tweenButton.TextSize=11
            tweenButton.ZIndex=10002
            tweenButton.Parent=playerItem

            local tweenButtonCorner=Instance.new("UICorner")
            tweenButtonCorner.CornerRadius=UDim.new(0,4)
            tweenButtonCorner.Parent=tweenButton

            local tpButton=Instance.new("TextButton")
            tpButton.Size=UDim2.new(0.22,0,0.7,0)
            tpButton.Position=UDim2.new(0.73,0,0.15,0)
            tpButton.Text="TP"
            tpButton.BackgroundColor3=Color3.fromRGB(0,180,0)
            tpButton.TextColor3=Color3.fromRGB(255,255,255)
            tpButton.Font=Enum.Font.Gotham
            tpButton.TextSize=11
            tpButton.ZIndex=10002
            tpButton.Parent=playerItem

            local tpButtonCorner=Instance.new("UICorner")
            tpButtonCorner.CornerRadius=UDim.new(0,4)
            tpButtonCorner.Parent=tpButton

            headButton.MouseButton1Click:Connect(function()
                if headingPlayer==player then
                    cleanUpHead()
                    headButton.Text="Head"
                    headButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                else
                    cleanUpHead()

                    headingPlayer=player
                    headButton.Text="Unhead"
                    headButton.BackgroundColor3=Color3.fromRGB(200,0,0)

                    for _,item in ipairs(PlayerListScroll:GetChildren()) do
                        if item:IsA("Frame") then
                            local otherHeadButton=item:FindFirstChildWhichIsA("TextButton")
                            local otherPlayerName=item:FindFirstChildWhichIsA("TextLabel")
                            if otherHeadButton and otherPlayerName and otherPlayerName.Text~=player.Name then
                                otherHeadButton.Text="Head"
                                otherHeadButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                            end
                        end
                    end

                    headConnection=RunService.RenderStepped:Connect(function()
                        if not headingPlayer or not headingPlayer.Character or not headingPlayer.Character:FindFirstChild("HumanoidRootPart") then
                            cleanUpHead()
                            updatePlayerList()
                            return
                        end

                        local character=LocalPlayer.Character
                        if character and character:FindFirstChild("HumanoidRootPart") then
                            local rootPart=character.HumanoidRootPart
                            local targetPosition=headingPlayer.Character.HumanoidRootPart.Position

                            rootPart.CFrame=CFrame.new(rootPart.Position,Vector3.new(targetPosition.X,rootPart.Position.Y,targetPosition.Z))
                        end
                    end)
                end
            end)

            tweenButton.MouseButton1Click:Connect(function()
                local character=player.Character
                if character and character:FindFirstChild("HumanoidRootPart") then
                    local humanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    if humanoid then
                        if isFlying then cleanUpFly() end
                        if isNoclipping then cleanUpNoclip() end

                        local rootPart=LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                        if rootPart then
                            local targetPosition=character.HumanoidRootPart.Position
                            tweenButton.Text="Walking..."
                            tweenButton.BackgroundColor3=Color3.fromRGB(0,200,0)

                            local success=walkTo(targetPosition)

                            if success then
                                tweenButton.Text="Walk"
                                tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                            else
                                tweenButton.Text="Failed!"
                                tweenButton.BackgroundColor3=Color3.fromRGB(200,0,0)
                                wait(1)
                                tweenButton.Text="Walk"
                                tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                            end
                        end
                    end
                else
                    tweenButton.Text="No Char!"
                    tweenButton.BackgroundColor3=Color3.fromRGB(200,0,0)
                    wait(1)
                    tweenButton.Text="Walk"
                    tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                end
            end)

            tpButton.MouseButton1Click:Connect(function()
                local targetChar=player.Character
                if targetChar and targetChar:FindFirstChild("HumanoidRootPart") then
                    local localChar=LocalPlayer.Character
                    if localChar and localChar:FindFirstChild("HumanoidRootPart") then
                        if isFlying then cleanUpFly() end
                        if isNoclipping then cleanUpNoclip() end
                        if headingPlayer then cleanUpHead(); updatePlayerList() end

                        localChar.HumanoidRootPart.CFrame=CFrame.new(targetChar.HumanoidRootPart.Position+Vector3.new(0,3,0))
                    end
                else
                    tpButton.Text="No Char!"
                    tpButton.BackgroundColor3=Color3.fromRGB(200,0,0)
                    wait(1)
                    tpButton.Text="TP"
                    tpButton.BackgroundColor3=Color3.fromRGB(0,180,0)
                end
            end)

            contentHeight=contentHeight+35
        end
    end

    PlayerListScroll.CanvasSize=UDim2.new(0,0,0,contentHeight)
end

local function updateWaypointList()
    for _,child in ipairs(WaypointListScroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local contentHeight=0

    for name,position in pairs(waypoints) do
        local waypointItem=Instance.new("Frame")
        waypointItem.Size=UDim2.new(1,0,0,30)
        waypointItem.BackgroundColor3=Color3.fromRGB(45,45,45)
        waypointItem.ZIndex=10002
        waypointItem.Parent=WaypointListScroll

        local waypointItemCorner=Instance.new("UICorner")
        waypointItemCorner.CornerRadius=UDim.new(0,4)
        waypointItemCorner.Parent=waypointItem

        local waypointName=Instance.new("TextLabel")
        waypointName.Size=UDim2.new(0.4,0,1,0)
        waypointName.Position=UDim2.new(0,5,0,0)
        waypointName.BackgroundTransparency=1
        waypointName.Text=name
        waypointName.TextColor3=Color3.fromRGB(255,255,255)
        waypointName.Font=Enum.Font.Gotham
        waypointName.TextSize=12
        waypointName.TextXAlignment=Enum.TextXAlignment.Left
        waypointName.TextTruncate=Enum.TextTruncate.AtEnd
        waypointName.ZIndex=10002
        waypointName.Parent=waypointItem

        local tweenButton=Instance.new("TextButton")
        tweenButton.Size=UDim2.new(0.27,0,0.7,0)
        tweenButton.Position=UDim2.new(0.42,0,0.15,0)
        tweenButton.Text="Walk"
        tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
        tweenButton.TextColor3=Color3.fromRGB(255,255,255)
        tweenButton.Font=Enum.Font.Gotham
        tweenButton.TextSize=11
        tweenButton.ZIndex=10002
        tweenButton.Parent=waypointItem

        local tweenButtonCorner=Instance.new("UICorner")
        tweenButtonCorner.CornerRadius=UDim.new(0,4)
        tweenButtonCorner.Parent=tweenButton

        local tpButton=Instance.new("TextButton")
        tpButton.Size=UDim2.new(0.27,0,0.7,0)
        tpButton.Position=UDim2.new(0.71,0,0.15,0)
        tpButton.Text="TP"
        tpButton.BackgroundColor3=Color3.fromRGB(0,180,0)
        tpButton.TextColor3=Color3.fromRGB(255,255,255)
        tpButton.Font=Enum.Font.Gotham
        tpButton.TextSize=11
        tpButton.ZIndex=10002
        tpButton.Parent=waypointItem

        local tpButtonCorner=Instance.new("UICorner")
        tpButtonCorner.CornerRadius=UDim.new(0,4)
        tpButtonCorner.Parent=tpButton

        tweenButton.MouseButton1Click:Connect(function()
            local humanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                if isFlying then cleanUpFly() end
                if isNoclipping then cleanUpNoclip() end

                local rootPart=LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if rootPart then
                    tweenButton.Text="Walking..."
                    tweenButton.BackgroundColor3=Color3.fromRGB(0,200,0)

                    local success=walkTo(position)

                    if success then
                        tweenButton.Text="Walk"
                        tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                    else
                        tweenButton.Text="Failed!"
                        tweenButton.BackgroundColor3=Color3.fromRGB(200,0,0)
                        wait(1)
                        tweenButton.Text="Walk"
                        tweenButton.BackgroundColor3=Color3.fromRGB(0,120,215)
                    end
                end
            end
        end)

        tpButton.MouseButton1Click:Connect(function()
            local character=LocalPlayer.Character
            if character and character:FindFirstChild("HumanoidRootPart") then
                if isFlying then cleanUpFly() end
                if isNoclipping then cleanUpNoclip() end
                if headingPlayer then cleanUpHead(); updatePlayerList() end

                character.HumanoidRootPart.CFrame=CFrame.new(position)
            end
        end)

        contentHeight=contentHeight+35
    end

    WaypointListScroll.CanvasSize=UDim2.new(0,0,0,contentHeight)
end

local function setWaypoint()
    local name=WaypointBox.Text
    if name and name~="" then
        local character=LocalPlayer.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            waypoints[name]=character.HumanoidRootPart.Position
            updateWaypointList()

            TweenService:Create(
                WaypointBox,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,150,0)}
            ):Play()
            wait(0.3)
            TweenService:Create(
                WaypointBox,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(60,60,60)}
            ):Play()

            WaypointBox.Text=""
        end
    else
        TweenService:Create(
            WaypointBox,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(150,0,0)}
        ):Play()
        wait(0.3)
        TweenService:Create(
            WaypointBox,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(60,60,60)}
        ):Play()
    end
end

-- ==================== FUNGSI WINDOW CONTROLS ====================
local function minimizeWindow()
    isMinimized=true
    local w=computeWindowSize().X.Offset
    TweenService:Create(
        MainWindow,
        TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
        {Size=UDim2.new(0,w,0,30)}
    ):Play()

    ContentArea.Visible=false
    MinimizeButton.Text="+"
end

local function restoreWindow()
    isMinimized=false
    TweenService:Create(
        MainWindow,
        TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
        {Size=computeWindowSize()}
    ):Play()

    ContentArea.Visible=true
    MinimizeButton.Text="_"
end

-- ==================== FUNGSI POPUP KONFIRMASI ====================
local function showConfirmPopup()
    ConfirmPopup.Visible=true
    ConfirmPopup.Size=UDim2.new(0,0,0,0)
    ConfirmPopup.Position=UDim2.new(0.5,0,0.5,0)

    TweenService:Create(
        ConfirmPopup,
        TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
        {Size=UDim2.new(0,300,0,150),Position=UDim2.new(0.5,-150,0.5,-75)}
    ):Play()
end

local function hideConfirmPopup()
    TweenService:Create(
        ConfirmPopup,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
        {Size=UDim2.new(0,0,0,0),Position=UDim2.new(0.5,0,0.5,0)}
    ):Play()

    wait(0.2)
    ConfirmPopup.Visible=false
end

-- ==================== FUNGSI DESTROY SCRIPT ====================
local function destroyScript()
    cleanUpFly()
    if isNoclipping then cleanUpNoclip() end
    cleanUpHead()
    cleanUpBrightness()

    if stopRemoteLoop then
        pcall(stopRemoteLoop)
    end

    if _G.MilkyGeneralRibbon and _G.MilkyGeneralRibbon.cleanupModTools then
        pcall(_G.MilkyGeneralRibbon.cleanupModTools)
    end

    _G.MilkyGeneralRibbon=nil
    _G.MilkyExtraRibbon=nil

    if playerAddedConn then
        playerAddedConn:Disconnect()
    end

    if playerRemovingConn then
        playerRemovingConn:Disconnect()
    end

    if characterAddedConn then
        characterAddedConn:Disconnect()
    end

    if ScreenGui then
        ScreenGui:Destroy()
    end
end

-- ==================== FUNGSI RIBBON SWITCHING ====================
local function switchRibbon(ribbonName)
    UtamaContent.Visible=false
    GeneralContent.Visible=false
    ExtraContent.Visible=false
    TweenContent.Visible=false
    ScriptContent.Visible=false

    UtamaRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
    UtamaRibbon.TextColor3=Color3.fromRGB(200,200,200)
    GeneralRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
    GeneralRibbon.TextColor3=Color3.fromRGB(200,200,200)
    ExtraRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
    ExtraRibbon.TextColor3=Color3.fromRGB(200,200,200)
    TweenRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
    TweenRibbon.TextColor3=Color3.fromRGB(200,200,200)
    ScriptRibbon.BackgroundColor3=Color3.fromRGB(60,60,60)
    ScriptRibbon.TextColor3=Color3.fromRGB(200,200,200)

    if ribbonName=="Utama" then
        UtamaRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
        UtamaRibbon.TextColor3=Color3.fromRGB(255,255,255)
        UtamaContent.Visible=true
        updatePlayerList()
    elseif ribbonName=="General" then
        GeneralRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
        GeneralRibbon.TextColor3=Color3.fromRGB(255,255,255)
        GeneralContent.Visible=true
        loadGeneralRibbon()
    elseif ribbonName=="Extra" then
        ExtraRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
        ExtraRibbon.TextColor3=Color3.fromRGB(255,255,255)
        ExtraContent.Visible=true
    elseif ribbonName=="Tween" then
        TweenRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
        TweenRibbon.TextColor3=Color3.fromRGB(255,255,255)
        TweenContent.Visible=true
        updateWaypointList()
    else
        ScriptRibbon.BackgroundColor3=Color3.fromRGB(0,120,215)
        ScriptRibbon.TextColor3=Color3.fromRGB(255,255,255)
        ScriptContent.Visible=true

        if #currentScripts==0 then
            local gameName=game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
            ScriptSearchBox.Text=gameName
            spawn(function()
                if searchScripts(gameName,activeFilters) then
                    updateScriptList()
                end
            end)
        end
    end
end

-- ==================== FUNGSI FLY ====================
local function toggleFly()
    if isFlying then
        cleanUpFly()
    else
        if headingPlayer then
            cleanUpHead()
            updatePlayerList()
        end

        local character=LocalPlayer.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            cleanUpFly()

            flyBodyVelocity=Instance.new("BodyVelocity")
            flyBodyVelocity.Velocity=Vector3.new(0,0,0)
            flyBodyVelocity.MaxForce=Vector3.new(9e9,9e9,9e9)
            flyBodyVelocity.Parent=character.HumanoidRootPart

            flyBodyGyro=Instance.new("BodyGyro")
            flyBodyGyro.MaxTorque=Vector3.new(9e9,9e9,9e9)
            flyBodyGyro.P=1000
            flyBodyGyro.D=50
            flyBodyGyro.Parent=character.HumanoidRootPart

            if character:FindFirstChildOfClass("Humanoid") then
                character:FindFirstChildOfClass("Humanoid").PlatformStand=true
            end

            UpButton.Visible=true
            DownButton.Visible=true

            isFlying=true

            TweenService:Create(
                FlyToggle,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {Position=UDim2.new(0,27,0,2),BackgroundColor3=Color3.fromRGB(0,200,0)}
            ):Play()
            TweenService:Create(
                FlySwitch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,100,0)}
            ):Play()

            flyConnection=RunService.RenderStepped:Connect(function()
                if not isFlying or not flyBodyGyro or not flyBodyVelocity then
                    if flyConnection then
                        flyConnection:Disconnect()
                        flyConnection=nil
                    end
                    return
                end

                if not character or not character.Parent or not character:FindFirstChild("HumanoidRootPart") then
                    cleanUpFly()
                    return
                end

                local camera=workspace.CurrentCamera
                if camera then
                    flyBodyGyro.CFrame=camera.CFrame

                    local verticalVelocity=0
                    if upButtonPressed then
                        verticalVelocity=flySpeed
                    elseif downButtonPressed then
                        verticalVelocity=-flySpeed
                    end

                    local horizontalVelocity=Vector3.new(0,0,0)
                    if character:FindFirstChildOfClass("Humanoid") then
                        local humanoid=character:FindFirstChildOfClass("Humanoid")
                        horizontalVelocity=Vector3.new(humanoid.MoveDirection.X*flySpeed,0,humanoid.MoveDirection.Z*flySpeed)
                    end

                    flyBodyVelocity.Velocity=horizontalVelocity+Vector3.new(0,verticalVelocity,0)
                end
            end)
        end
    end
end

-- ==================== FUNGSI NOCLIP ====================
local function toggleNoclip()
    if isNoclipping then
        cleanUpNoclip()
    else
        if headingPlayer then
            cleanUpHead()
            updatePlayerList()
        end

        local character=LocalPlayer.Character
        if character then
            savedCanCollide={}
            for _,part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    savedCanCollide[part]=part.CanCollide
                    part.CanCollide=false
                end
            end

            isNoclipping=true

            noclipConnection=RunService.Stepped:Connect(function()
                if not isNoclipping then return end
                local char=LocalPlayer.Character
                if not char then return end
                for _,part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide=false
                    end
                end
            end)

            TweenService:Create(
                NoclipToggle,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {Position=UDim2.new(0,27,0,2),BackgroundColor3=Color3.fromRGB(0,200,0)}
            ):Play()
            TweenService:Create(
                NoclipSwitch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,100,0)}
            ):Play()
        end
    end
end

-- ==================== FUNGSI WALKSPEED ====================
local function setWalkSpeed()
    local speed=tonumber(WalkSpeedBox.Text)
    if speed and speed>0 then
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
            LocalPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed=speed
            TweenService:Create(
                WalkSpeedBox,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,150,0)}
            ):Play()
            wait(0.3)
            TweenService:Create(
                WalkSpeedBox,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(60,60,60)}
            ):Play()
        end
    else
        TweenService:Create(
            WalkSpeedBox,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(150,0,0)}
        ):Play()
        wait(0.3)
        TweenService:Create(
            WalkSpeedBox,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(60,60,60)}
        ):Play()
    end
end

-- ==================== FLY SPEED SLIDER LOGIC ====================
local flySliderDragging=false
local FLY_MIN=120
local FLY_MAX=700

local function updateFlySpeedSlider(percent)
    percent=math.clamp(percent,0,1)
    flySpeed=math.floor(FLY_MIN+(FLY_MAX-FLY_MIN)*percent)
    FlySpeedFill.Size=UDim2.new(percent,0,1,0)
    FlySpeedThumb.Position=UDim2.new(percent,-9,0.5,-9)
    FlySpeedValueLabel.Text=tostring(flySpeed)
end

local function handleFlySliderInput(input)
    local barAbsolutePos=FlySpeedBar.AbsolutePosition.X
    local barWidth=FlySpeedBar.AbsoluteSize.X
    local percent=(input.Position.X-barAbsolutePos)/barWidth
    updateFlySpeedSlider(percent)
end

FlySpeedBar.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        flySliderDragging=true
        handleFlySliderInput(input)
    end
end)

FlySpeedThumb.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        flySliderDragging=true
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if flySliderDragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        handleFlySliderInput(input)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        flySliderDragging=false
    end
end)

updateFlySpeedSlider(1)

-- ==================== EVENT HANDLERS ====================
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        dragging=true
        dragStart=input.Position
        startPos=MainWindow.Position

        input.Changed:Connect(function()
            if input.UserInputState==Enum.UserInputState.End then
                dragging=false
            end
        end)
    end
end)

TitleBar.InputChanged:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
        dragInput=input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input==dragInput and dragging then
        update(input)
    end
end)

MinimizeButton.MouseButton1Click:Connect(function()
    if ContentArea.Visible then
        minimizeWindow()
    else
        restoreWindow()
    end
end)

CloseButton.MouseButton1Click:Connect(showConfirmPopup)

ConfirmYesButton.MouseButton1Click:Connect(function()
    hideConfirmPopup()
    destroyScript()
end)

ConfirmNoButton.MouseButton1Click:Connect(function()
    hideConfirmPopup()
end)

UtamaRibbon.MouseButton1Click:Connect(function()
    switchRibbon("Utama")
end)

GeneralRibbon.MouseButton1Click:Connect(function()
    switchRibbon("General")
end)

ExtraRibbon.MouseButton1Click:Connect(function()
    switchRibbon("Extra")
end)

TweenRibbon.MouseButton1Click:Connect(function()
    switchRibbon("Tween")
end)

ScriptRibbon.MouseButton1Click:Connect(function()
    switchRibbon("Script")
end)

FlySwitch.MouseButton1Click:Connect(toggleFly)
NoclipSwitch.MouseButton1Click:Connect(toggleNoclip)
BrightnessSwitch.MouseButton1Click:Connect(toggleBrightness)

SetWalkSpeedButton.MouseButton1Click:Connect(setWalkSpeed)

WalkSpeedBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        setWalkSpeed()
    end
end)

SetWaypointButton.MouseButton1Click:Connect(setWaypoint)

WaypointBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        setWaypoint()
    end
end)

SearchScriptButton.MouseButton1Click:Connect(function()
    local searchQuery=ScriptSearchBox.Text
    if searchQuery=="" then
        searchQuery=game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
    end

    if searchScripts(searchQuery,activeFilters) then
        updateScriptList()

        TweenService:Create(
            SearchScriptButton,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,150,0)}
        ):Play()
    else
        TweenService:Create(
            SearchScriptButton,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(150,0,0)}
        ):Play()
    end

    wait(0.3)
    TweenService:Create(
        SearchScriptButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,120,215)}
    ):Play()
end)

ScriptSearchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        SearchScriptButton.MouseButton1Click:Wait()
    end
end)

VerifiedFilter.MouseButton1Click:Connect(function()
    activeFilters.verified=not activeFilters.verified
    if activeFilters.verified then
        TweenService:Create(
            VerifiedFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,200,0)}
        ):Play()
    else
        TweenService:Create(
            VerifiedFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,150,0)}
        ):Play()
    end
end)

FreeFilter.MouseButton1Click:Connect(function()
    activeFilters.free=not activeFilters.free
    if activeFilters.free then
        TweenService:Create(
            FreeFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,100,180)}
        ):Play()
    else
        TweenService:Create(
            FreeFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(0,120,215)}
        ):Play()
    end
end)

UniversalFilter.MouseButton1Click:Connect(function()
    activeFilters.universal=not activeFilters.universal
    if activeFilters.universal then
        TweenService:Create(
            UniversalFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(140,0,255)}
        ):Play()
    else
        TweenService:Create(
            UniversalFilter,
            TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundColor3=Color3.fromRGB(120,0,215)}
        ):Play()
    end
end)

UpButton.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        upButtonPressed=true
        TweenService:Create(
            UpButton,
            TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundTransparency=0.2}
        ):Play()
    end
end)

UpButton.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        upButtonPressed=false
        TweenService:Create(
            UpButton,
            TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundTransparency=0.5}
        ):Play()
    end
end)

DownButton.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        downButtonPressed=true
        TweenService:Create(
            DownButton,
            TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundTransparency=0.2}
        ):Play()
    end
end)

DownButton.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        downButtonPressed=false
        TweenService:Create(
            DownButton,
            TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {BackgroundTransparency=0.5}
        ):Play()
    end
end)

playerAddedConn=Players.PlayerAdded:Connect(updatePlayerList)
playerRemovingConn=Players.PlayerRemoving:Connect(updatePlayerList)

local function onCharacterAdded(character)
    local humanoid=character:WaitForChild("Humanoid")
    humanoid.Died:Connect(function()
        cleanUpFly()
        if isNoclipping then cleanUpNoclip() end
        cleanUpHead()
        updatePlayerList()
    end)
end

if LocalPlayer.Character then
    onCharacterAdded(LocalPlayer.Character)
end

characterAddedConn=LocalPlayer.CharacterAdded:Connect(onCharacterAdded)

MinimizeButton.MouseEnter:Connect(function()
    TweenService:Create(
        MinimizeButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(100,100,100)}
    ):Play()
end)

MinimizeButton.MouseLeave:Connect(function()
    TweenService:Create(
        MinimizeButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(80,80,80)}
    ):Play()
end)

CloseButton.MouseEnter:Connect(function()
    TweenService:Create(
        CloseButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(255,80,80)}
    ):Play()
end)

CloseButton.MouseLeave:Connect(function()
    TweenService:Create(
        CloseButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(220,60,60)}
    ):Play()
end)

local function setupRibbonHover(ribbon)
    ribbon.MouseEnter:Connect(function()
        if ribbon.BackgroundColor3~=Color3.fromRGB(0,120,215) then
            TweenService:Create(
                ribbon,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(80,80,80)}
            ):Play()
        end
    end)

    ribbon.MouseLeave:Connect(function()
        if ribbon.BackgroundColor3~=Color3.fromRGB(0,120,215) then
            TweenService:Create(
                ribbon,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(60,60,60)}
            ):Play()
        end
    end)
end

setupRibbonHover(UtamaRibbon)
setupRibbonHover(GeneralRibbon)
setupRibbonHover(ExtraRibbon)
setupRibbonHover(TweenRibbon)
setupRibbonHover(ScriptRibbon)

local function setupSwitchHover(switch,toggle)
    switch.MouseEnter:Connect(function()
        if toggle.Position==UDim2.new(0,27,0,2) then
            TweenService:Create(
                switch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,120,0)}
            ):Play()
        else
            TweenService:Create(
                switch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(100,100,100)}
            ):Play()
        end
    end)

    switch.MouseLeave:Connect(function()
        if toggle.Position==UDim2.new(0,27,0,2) then
            TweenService:Create(
                switch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(0,100,0)}
            ):Play()
        else
            TweenService:Create(
                switch,
                TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {BackgroundColor3=Color3.fromRGB(80,80,80)}
            ):Play()
        end
    end)
end

setupSwitchHover(FlySwitch,FlyToggle)
setupSwitchHover(NoclipSwitch,NoclipToggle)
setupSwitchHover(BrightnessSwitch,BrightnessToggle)

SetWalkSpeedButton.MouseEnter:Connect(function()
    TweenService:Create(
        SetWalkSpeedButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,100,180)}
    ):Play()
end)

SetWalkSpeedButton.MouseLeave:Connect(function()
    TweenService:Create(
        SetWalkSpeedButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,120,215)}
    ):Play()
end)

SetWaypointButton.MouseEnter:Connect(function()
    TweenService:Create(
        SetWaypointButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,100,180)}
    ):Play()
end)

SetWaypointButton.MouseLeave:Connect(function()
    TweenService:Create(
        SetWaypointButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,120,215)}
    ):Play()
end)

SearchScriptButton.MouseEnter:Connect(function()
    TweenService:Create(
        SearchScriptButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,100,180)}
    ):Play()
end)

SearchScriptButton.MouseLeave:Connect(function()
    TweenService:Create(
        SearchScriptButton,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=Color3.fromRGB(0,120,215)}
    ):Play()
end)

VerifiedFilter.MouseEnter:Connect(function()
    TweenService:Create(
        VerifiedFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.verified and Color3.fromRGB(0,180,0) or Color3.fromRGB(0,130,0)}
    ):Play()
end)

VerifiedFilter.MouseLeave:Connect(function()
    TweenService:Create(
        VerifiedFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.verified and Color3.fromRGB(0,200,0) or Color3.fromRGB(0,150,0)}
    ):Play()
end)

FreeFilter.MouseEnter:Connect(function()
    TweenService:Create(
        FreeFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.free and Color3.fromRGB(0,80,160) or Color3.fromRGB(0,100,180)}
    ):Play()
end)

FreeFilter.MouseLeave:Connect(function()
    TweenService:Create(
        FreeFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.free and Color3.fromRGB(0,100,180) or Color3.fromRGB(0,120,215)}
    ):Play()
end)

UniversalFilter.MouseEnter:Connect(function()
    TweenService:Create(
        UniversalFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.universal and Color3.fromRGB(160,0,235) or Color3.fromRGB(140,0,255)}
    ):Play()
end)

UniversalFilter.MouseLeave:Connect(function()
    TweenService:Create(
        UniversalFilter,
        TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
        {BackgroundColor3=activeFilters.universal and Color3.fromRGB(140,0,255) or Color3.fromRGB(120,0,215)}
    ):Play()
end)

-- ==================== VIEWPORT RESIZE LISTENER ====================
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if not isMinimized then
            MainWindow.Size=computeWindowSize()
        end
    end)
end

game:GetService("StarterGui"):SetCore("SendNotification",{
    Title="Milky Windows Menu Loaded",
    Text="Jendela Windows-like telah dimuat! Drag title bar untuk memindahkan.",
    Duration=5
})

game:BindToClose(function()
    destroyScript()
end)

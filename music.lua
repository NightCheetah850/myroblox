-- jangan sesekali menambahkan komentar di kode ini
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local AssetService = game:GetService("AssetService")
local LocalPlayer = Players.LocalPlayer

local currentSound = nil

local function httpGet(url)
    local requestFunc = request or http_request or (syn and syn.request) or (http and http.request)
    local ok, res = pcall(function()
        if requestFunc then
            local response = requestFunc({
                Url = url,
                Method = "GET",
                Headers = {
                    ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                    ["Accept"] = "application/json, text/plain, */*"
                }
            })
            if type(response) == "table" then
                return response.Body or response.body or response
            end
            return response
        end
        return HttpService:GetAsync(url)
    end)
    if ok and type(res) == "string" then
        return res
    end
    return nil
end

local function safeJsonDecode(raw)
    if type(raw) ~= "string" then
        return nil
    end
    local first = string.sub(raw, 1, 1)
    if first ~= "{" and first ~= "[" then
        return nil
    end
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if ok then
        return decoded
    end
    return nil
end

local function searchViaAssetService(keyword, maxResults)
    local params = Instance.new("AudioSearchParams")
    params.SearchKeyword = keyword
    params.AudioSubType = Enum.AudioSubType.Music
    params.MaxPageSize = maxResults or 2
    local ok, result = pcall(function()
        return AssetService:SearchAudioAsync(params)
    end)
    if not ok or not result then
        return {}
    end
    local songs = {}
    local items = result:GetCurrentPage()
    for i = 1, math.min(#items, maxResults or 2) do
        local item = items[i]
        if item.Id then
            table.insert(songs, {
                id = tostring(item.Id),
                name = item.Title or "Unknown",
                artist = item.Artist or "Unknown"
            })
        end
    end
    return songs
end

local function searchViaRblxdb(keyword, limit)
    local encoded = HttpService:UrlEncode(keyword)
    local url = string.format("https://rblxdb.com/api/v1/songs?q=%s&working=true&limit=%d", encoded, limit)
    local raw = httpGet(url)
    if not raw then
        return {}
    end
    local data = safeJsonDecode(raw)
    if not data or not data.songs then
        return {}
    end
    local results = {}
    for i = 1, math.min(limit, #data.songs) do
        local s = data.songs[i]
        if s.id and s.isWorking ~= false then
            table.insert(results, {
                id = tostring(s.id),
                name = s.name or "Unknown",
                artist = s.artist or "Unknown"
            })
        end
    end
    return results
end

local function searchSongs(keyword, limit)
    local results = searchViaAssetService(keyword, limit)
    if #results > 0 then
        return results
    end
    return searchViaRblxdb(keyword, limit)
end

local function getPopularSongs(limit)
    local results = searchViaAssetService("music", limit)
    if #results > 0 then
        return results
    end
    local url = "https://rblxdb.com/api/v1/songs?working=true&limit=50"
    local raw = httpGet(url)
    if raw then
        local data = safeJsonDecode(raw)
        if data and data.songs then
            local working = {}
            for _, s in ipairs(data.songs) do
                if s.isWorking ~= false and s.id then
                    table.insert(working, {
                        id = tostring(s.id),
                        name = s.name or "Unknown",
                        artist = s.artist or "Unknown",
                        upVotes = s.upVotes or 0
                    })
                end
            end
            table.sort(working, function(a, b)
                return a.upVotes > b.upVotes
            end)
            local popular = {}
            for i = 1, math.min(limit, #working) do
                popular[i] = working[i]
            end
            if #popular > 0 then
                return popular
            end
        end
    end
    return {
        {id = "1837879082", name = "Music Track 1", artist = "Roblox"},
        {id = "1839673136", name = "Music Track 2", artist = "Roblox"}
    }
end

local HISTORY_FILE = "soundid_history.json"

local function loadHistory()
    local ok, content = pcall(readfile, HISTORY_FILE)
    if ok and content and #content > 0 then
        local decoded = safeJsonDecode(content)
        if type(decoded) == "table" then
            return decoded
        end
    end
    return {}
end

local function saveHistory(list)
    pcall(writefile, HISTORY_FILE, HttpService:JSONEncode(list))
end

local history = loadHistory()

local function playSong(song)
    if not song or not song.id then
        return
    end
    if currentSound then
        pcall(function()
            currentSound:Stop()
            currentSound:Destroy()
        end)
        currentSound = nil
    end
    local s = Instance.new("Sound")
    s.Name = "MusicSearchSound"
    s.SoundId = "rbxassetid://" .. tostring(song.id)
    s.Volume = 1
    s.Parent = workspace
    local ok, err = pcall(function()
        s:Play()
    end)
    if not ok then
        s:Destroy()
        return
    end
    currentSound = s
end

local function addToHistory(song)
    if not song or not song.id then
        return
    end
    for i, v in ipairs(history) do
        if tostring(v.id) == tostring(song.id) then
            table.remove(history, i)
            break
        end
    end
    table.insert(history, 1, {
        id = tostring(song.id),
        name = song.name or "?",
        artist = song.artist or "?"
    })
    if #history > 20 then
        table.remove(history)
    end
    saveHistory(history)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MusicSearchGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 350, 0, 520)
MainFrame.Position = UDim2.new(0.5, -175, 0.5, -260)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -50, 0, 30)
Title.Position = UDim2.new(0, 10, 0, 5)
Title.Text = "Music Search"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.BackgroundTransparency = 1
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -35, 0, 5)
CloseBtn.Text = "X"
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = MainFrame
CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui.Enabled = false
end)

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -20, 0, 40)
SearchBox.Position = UDim2.new(0, 10, 0, 40)
SearchBox.PlaceholderText = "Ketik nama lagu..."
SearchBox.Text = ""
SearchBox.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
SearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBox.PlaceholderColor3 = Color3.fromRGB(160, 160, 160)
SearchBox.Font = Enum.Font.Gotham
SearchBox.TextSize = 14
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = MainFrame

local SearchCorner = Instance.new("UICorner")
SearchCorner.CornerRadius = UDim.new(0, 6)
SearchCorner.Parent = SearchBox

local DropdownFrame = Instance.new("Frame")
DropdownFrame.Size = UDim2.new(1, -20, 0, 0)
DropdownFrame.Position = UDim2.new(0, 10, 0, 85)
DropdownFrame.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
DropdownFrame.BorderSizePixel = 0
DropdownFrame.Visible = false
DropdownFrame.ZIndex = 5
DropdownFrame.Parent = MainFrame

local DropdownCorner = Instance.new("UICorner")
DropdownCorner.CornerRadius = UDim.new(0, 6)
DropdownCorner.Parent = DropdownFrame

local DropdownLayout = Instance.new("UIListLayout")
DropdownLayout.Padding = UDim.new(0, 2)
DropdownLayout.SortOrder = Enum.SortOrder.LayoutOrder
DropdownLayout.Parent = DropdownFrame

local ForYouLabel = Instance.new("TextLabel")
ForYouLabel.Size = UDim2.new(1, -20, 0, 22)
ForYouLabel.Position = UDim2.new(0, 10, 0, 90)
ForYouLabel.Text = "For You (Populer)"
ForYouLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
ForYouLabel.BackgroundTransparency = 1
ForYouLabel.Font = Enum.Font.GothamBold
ForYouLabel.TextSize = 14
ForYouLabel.TextXAlignment = Enum.TextXAlignment.Left
ForYouLabel.Parent = MainFrame

local ForYouFrame = Instance.new("Frame")
ForYouFrame.Size = UDim2.new(1, -20, 0, 175)
ForYouFrame.Position = UDim2.new(0, 10, 0, 115)
ForYouFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
ForYouFrame.BorderSizePixel = 0
ForYouFrame.Parent = MainFrame

local ForYouCorner = Instance.new("UICorner")
ForYouCorner.CornerRadius = UDim.new(0, 6)
ForYouCorner.Parent = ForYouFrame

local ForYouLayout = Instance.new("UIListLayout")
ForYouLayout.Padding = UDim.new(0, 4)
ForYouLayout.Parent = ForYouFrame

local ForYouPadding = Instance.new("UIPadding")
ForYouPadding.PaddingTop = UDim.new(0, 5)
ForYouPadding.PaddingLeft = UDim.new(0, 5)
ForYouPadding.PaddingRight = UDim.new(0, 5)
ForYouPadding.Parent = ForYouFrame

local HistoryButton = Instance.new("TextButton")
HistoryButton.Size = UDim2.new(1, -20, 0, 38)
HistoryButton.Position = UDim2.new(0, 10, 1, -48)
HistoryButton.Text = "Riwayat Musik"
HistoryButton.BackgroundColor3 = Color3.fromRGB(60, 60, 85)
HistoryButton.TextColor3 = Color3.fromRGB(255, 255, 255)
HistoryButton.Font = Enum.Font.GothamBold
HistoryButton.TextSize = 14
HistoryButton.Parent = MainFrame

local HistoryBtnCorner = Instance.new("UICorner")
HistoryBtnCorner.CornerRadius = UDim.new(0, 6)
HistoryBtnCorner.Parent = HistoryButton

local HistoryFrame = Instance.new("Frame")
HistoryFrame.Size = UDim2.new(1, -20, 0, 200)
HistoryFrame.Position = UDim2.new(0, 10, 1, -255)
HistoryFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
HistoryFrame.BorderSizePixel = 0
HistoryFrame.Visible = false
HistoryFrame.ZIndex = 10
HistoryFrame.Parent = MainFrame

local HistoryCorner = Instance.new("UICorner")
HistoryCorner.CornerRadius = UDim.new(0, 6)
HistoryCorner.Parent = HistoryFrame

local HistoryLayout = Instance.new("UIListLayout")
HistoryLayout.Padding = UDim.new(0, 4)
HistoryLayout.Parent = HistoryFrame

local HistoryPadding = Instance.new("UIPadding")
HistoryPadding.PaddingTop = UDim.new(0, 5)
HistoryPadding.PaddingLeft = UDim.new(0, 5)
HistoryPadding.PaddingRight = UDim.new(0, 5)
HistoryPadding.Parent = HistoryFrame

local function clearChildren(parent)
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function showSearchResults(songs)
    clearChildren(DropdownFrame)
    if #songs == 0 then
        DropdownFrame.Visible = false
        return
    end
    local count = math.min(2, #songs)
    for i = 1, count do
        local song = songs[i]
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Text = string.format("  %s - %s", song.name or "?", song.artist or "?")
        btn.LayoutOrder = i
        btn.Parent = DropdownFrame
        btn.MouseButton1Click:Connect(function()
            addToHistory(song)
            playSong(song)
            DropdownFrame.Visible = false
            SearchBox.Text = song.name or ""
        end)
    end
    DropdownFrame.Size = UDim2.new(1, -20, 0, count * 40 + 4)
    DropdownFrame.Visible = true
end

local function showForYou(songs)
    clearChildren(ForYouFrame)
    if #songs == 0 then
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 25)
        lbl.Text = "Gagal memuat data populer."
        lbl.TextColor3 = Color3.fromRGB(180, 180, 180)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13
        lbl.Parent = ForYouFrame
        return
    end
    for i, song in ipairs(songs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 30)
        btn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Text = string.format("  %d. %s", i, song.name or "?")
        btn.LayoutOrder = i
        btn.Parent = ForYouFrame
        btn.MouseButton1Click:Connect(function()
            addToHistory(song)
            playSong(song)
        end)
    end
end

local function showHistory()
    clearChildren(HistoryFrame)
    if #history == 0 then
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 30)
        lbl.Text = "Belum ada riwayat."
        lbl.TextColor3 = Color3.fromRGB(180, 180, 180)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13
        lbl.Parent = HistoryFrame
    else
        for i, song in ipairs(history) do
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 30)
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.Font = Enum.Font.Gotham
            btn.TextSize = 13
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.Text = string.format("  %s - %s", song.name or "?", song.artist or "?")
            btn.LayoutOrder = i
            btn.Parent = HistoryFrame
            btn.MouseButton1Click:Connect(function()
                playSong(song)
            end)
        end
    end
    HistoryFrame.Visible = not HistoryFrame.Visible
end

local searchGeneration = 0

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    searchGeneration = searchGeneration + 1
    local gen = searchGeneration
    local query = SearchBox.Text

    if #query < 2 then
        DropdownFrame.Visible = false
        return
    end

    task.delay(0.18, function()
        if searchGeneration ~= gen then
            return
        end
        local songs = searchSongs(query, 2)
        if searchGeneration ~= gen then
            return
        end
        showSearchResults(songs)
    end)
end)

HistoryButton.MouseButton1Click:Connect(showHistory)

task.spawn(function()
    local popular = getPopularSongs(5)
    showForYou(popular)
end)

print("[MusicSearchGui] Siap digunakan!")

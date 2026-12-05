--[[
    Flood GUI v3+ (v4 Stability + WindUI + 11 Alert Animations + System Fonts + Visuals + Stats + ScriptBlox + TAS Pad + Real Loader)
    Description: Exploit GUI for Flood Escape 2 providing automation, TAS, visuals, stats, and utilities.
]]

if getgenv().debugmode == nil then
    getgenv().debugmode = false
end

-- // Previous Session Cleanup (v4 Pattern) //
if getgenv().FloodGUISession then
    getgenv().FloodGUISession.Cancelled = true
    if getgenv().FloodGUISession.Cleanup then
        pcall(getgenv().FloodGUISession.Cleanup)
    end
end
if getgenv().FloodGUI_Connections then
    for _, conn in pairs(getgenv().FloodGUI_Connections) do
        if conn then pcall(function() conn:Disconnect() end) end
    end
end

local Session = { Cancelled = false, Cleaned = false }
getgenv().FloodGUISession = Session

local SessionConnections = {}
getgenv().FloodGUI_Connections = SessionConnections
getgenv().IsTASPlaying = false
getgenv().TomatoAutoFarm = false

local function TrackConnection(connection)
    table.insert(SessionConnections, connection)
    return connection
end

-- // Services //
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

-- // Constants & Configuration //
local CONFIG = {
    SCRIPT_VERSION_NAME = "Flood GUI v3+",
    LATEST_BUILD = 65,
    DEFAULT_BRANCH = "testing",
    WINDUI_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    TAS_CREATOR_URL = "https://raw.githubusercontent.com/tomatotxt/Flood-GUI/refs/heads/testing/TAS/CREATOR/creator.luau",
    TAS_PLAYER_URL = "https://raw.githubusercontent.com/tomatotxt/Flood-GUI/refs/heads/testing/TAS/PLAYER/newtasplayer.luau",
    DISCORD_INVITE = "https://discord.gg/8N2M9fHJqa",
    FILES_FOLDER = "Flood-GUI",
    FONTS_SUBFOLDER = "fonts",
    TAS_SUBFOLDER = "TAS FILES",
    AUDIO_SUBFOLDER = "audio",
    CONFIG_FILE = "Flood-GUI/config.json",
    KEY_SYSTEM = {
        ENABLED = true,
        KEYS = { "FLOOD-2026" },
        KEY_LINK = "",
        SAVE_FILE = "Flood-GUI/key.txt",
    },
    DEFAULT_WALKSPEED = 20,
    MAX_WALKSPEED = 100,
    DEFAULT_JUMPPOWER = 50,
    MAX_JUMPPOWER = 200,
    TOGGLE_UI_KEY = Enum.KeyCode.J,
    INFINITE_AIR_KEY = Enum.KeyCode.R,
    NOCLIP_KEY = Enum.KeyCode.G,
    AIR_JUMP_KEY = Enum.KeyCode.M,
    SWIM_TOGGLE_KEY = Enum.KeyCode.T,
    ALERT_COLORS = {
        SUCCESS = Color3.fromRGB(0, 255, 127),
        ERROR   = Color3.fromRGB(255, 60, 60),
        WARNING = Color3.fromRGB(255, 170, 0),
        INFO    = Color3.fromRGB(0, 220, 255),
        WHITE   = Color3.new(1, 1, 1),
        BEHIND  = Color3.new(1, 0.1, 0.1),
        DEBUG   = Color3.new(0, 0, 1),
    },
}

local FONTS_FOLDER = CONFIG.FILES_FOLDER .. "/" .. CONFIG.FONTS_SUBFOLDER

local DIFFICULTY_RANKS = {
    ["None"] = 999, ["Easy"] = 1, ["Normal"] = 2, ["Hard"] = 3, ["Insane"] = 4, ["Crazy"] = 5, ["Crazy+"] = 6,
}

local ALERT_EASINGS = {
    Back        = Enum.EasingStyle.Back,
    Elastic     = Enum.EasingStyle.Elastic,
    Bounce      = Enum.EasingStyle.Bounce,
    Quint       = Enum.EasingStyle.Quint,
    Exponential = Enum.EasingStyle.Exponential,
    Sine        = Enum.EasingStyle.Sine,
}

-- // Local Player & Environment //
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")
local Multiplayer = Workspace:WaitForChild("Multiplayer", 15)
local IsMobileDevice = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Remotes
local RemoteFolder = ReplicatedStorage:WaitForChild("Remote", 15)
if not Multiplayer or not RemoteFolder then
    warn("Flood GUI: Multiplayer or Remote folder not found. This only works in Flood Escape 2.")
    return
end
local ReqPasskey = RemoteFolder:FindFirstChild("ReqPasskey")
local ReqRebirth = RemoteFolder:FindFirstChild("ReqRebirth")
local NewMapVote = RemoteFolder:FindFirstChild("NewMapVote")
local UpdMapVote = RemoteFolder:FindFirstChild("UpdMapVote")
local AddedWaiting = RemoteFolder:FindFirstChild("AddedWaiting")
local PressedMapButton = RemoteFolder:FindFirstChild("PressedMapButton")
local AlertRemote = RemoteFolder:FindFirstChild("Alert")

local OriginalCamera = {
    FieldOfView = Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView or 70,
    MaxZoom = LocalPlayer.CameraMaxZoomDistance,
}

local ClientMainScriptEnv = nil
do
    local clMain = PlayerScripts:FindFirstChild("CL_MAIN_GameScript") or PlayerScripts:WaitForChild("CL_MAIN_GameScript", 10)
    if clMain then
        local ok, env = pcall(getsenv, clMain)
        if ok then
            ClientMainScriptEnv = env
        else
            warn("Flood GUI: Failed to get environment for CL_MAIN_GameScript:", env)
        end
    end
end

-- // Script State //
local branchArg = ...
local State = {
    IsLoaded = false,
    DebugMode = getgenv().debugmode or false,
    Branch = type(branchArg) == "string" and branchArg or CONFIG.DEFAULT_BRANCH,
    Maps = {},
    CatalogMaps = {},
    HighlightOnlyMaps = {},

    -- Automation & Farming
    AutoPlayEnabled = false,
    AutoPlay = false,
    FallbackToFarm = false,
    AutoFarm = false,
    AutoCollect = false,
    AutoJoinLift = true,
    AutoRebirth = false,
    RebirthInterval = 60,
    CurrentlyFarming = false,
    FarmPhase = "Idle",
    PracticeMap = nil,

    -- TAS Options
    PlaybackSpeed = 1,
    SwimSmoothness = 0.04,
    StartDelay = 0,
    ResetDelay = 0,
    ResetAfterEscape = false,
    PlayAfterButtons = false,
    ResettingCharacter = false,
    ResettingForDifficulty = false,
    MobileTASHud = IsMobileDevice,
    CachedTASPlayer = nil,

    -- Voting
    AutoVote = false,
    TargetDifficulty = "Normal",
    EnforceDifficulty = false,
    AllowPaidVotes = true,
    MaxVoteCost = 50,
    VoteMultiplier = 1,

    -- Character Mods & Blatant
    MovementOverrides = false,
    WalkSpeed = CONFIG.DEFAULT_WALKSPEED,
    JumpPower = CONFIG.DEFAULT_JUMPPOWER,
    GodMode = false,
    Noclip = false,
    AirJump = false,
    SwimEnabled = false,
    FlyEnabled = false,
    FlySpeed = 60,
    LowGravityEnabled = false,
    CustomGravity = 60,
    SavedGravity = nil,
    FreezeEnabled = false,
    NoRagdollEnabled = false,
    AutoLeave = false,
    AntiAFK = true,

    -- Visuals & UI Customization
    Fullbright = false,
    CameraFOV = 70,
    MaxZoom = 128,
    UIScale = 1,
    ThemeName = "Abyssal Cyan",
    CustomAccent = "#00D4FF",
    CustomBackground = "#070B14",
    GlassTransparency = true,

    -- Custom Alert UI & System Fonts
    CustomAlertsEnabled = true,
    ListenFE2Alerts = true,
    AlertFont = "Default (GothamBold)",
    AlertAnimation = "Wave Pulse",
    AlertEasing = "Back",
    AlertPosition = "Top",
    AlertDuration = 3.2,
    AlertGui = nil,
    KeyGui = nil,
    SuppressAlerts = false,

    -- Custom Map Audio
    CustomAudioEnabled = false,
    CustomAudioFile = "None",
    CustomAudioVolume = 0.6,

    -- UI
    Notifications = true,
    CustomScriptURL = "",
    FE2Library = nil,
    CurrentBuild = nil,
    WindUI = nil,
    Window = nil,
    MobileHudGui = nil,
    UI = {},
}

getgenv().State = function()
    return State
end

-- // Config Persistence //
local function isValidHex(value)
    return type(value) == "string" and pcall(Color3.fromHex, value)
end

local function loadSavedConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
    if not isfile(CONFIG.CONFIG_FILE) then return end
    local okRead, raw = pcall(readfile, CONFIG.CONFIG_FILE)
    if not okRead or type(raw) ~= "string" then return end
    local okDec, data = pcall(HttpService.JSONDecode, HttpService, raw)
    if not okDec or type(data) ~= "table" then return end

    for _, key in ipairs({
        "ThemeName", "CustomAccent", "CustomBackground", "UIScale",
        "CameraFOV", "MaxZoom", "Fullbright", "Notifications",
        "GlassTransparency", "AlertFont", "CustomAlertsEnabled", "ListenFE2Alerts",
        "AlertAnimation", "AlertEasing", "AlertPosition", "AlertDuration",
        "CustomAudioEnabled", "CustomAudioFile", "CustomAudioVolume",
    }) do
        local value = data[key]
        if value ~= nil and type(value) == type(State[key]) then
            local isColor = key == "CustomAccent" or key == "CustomBackground"
            if not isColor or isValidHex(value) then
                State[key] = value
            end
        end
    end

    State.UIScale = math.clamp(State.UIScale, 0.75, 1.3)
    State.CameraFOV = math.clamp(State.CameraFOV, 50, 120)
    State.MaxZoom = math.clamp(State.MaxZoom, 50, 1000)
    State.AlertDuration = math.clamp(State.AlertDuration, 1.5, 8)
    State.CustomAudioVolume = math.clamp(State.CustomAudioVolume, 0, 1)
    local themes = { "Abyssal Cyan", "Crimson Void", "Emerald Flux", "Midnight Purple", "Sunset Gold", "Dark", "Light", "Custom" }
    if not table.find(themes, State.ThemeName) then
        State.ThemeName = "Abyssal Cyan"
    end
end

-- // System Font Loader (.ttf / .otf in Flood-GUI/fonts) //
local LoadedFontFaces = {}

local function ensureFontsFolder()
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
    if not isfolder(CONFIG.FILES_FOLDER) then
        pcall(makefolder, CONFIG.FILES_FOLDER)
    end
    if not isfolder(FONTS_FOLDER) then
        pcall(makefolder, FONTS_FOLDER)
    end
    return isfolder(FONTS_FOLDER)
end

local function registerCustomFontFile(filePath)
    if type(getcustomasset) ~= "function" or type(writefile) ~= "function" then return nil end
    local fileName = filePath:match("([^/\\]+)$")
    if not fileName then return nil end
    local baseName = fileName:gsub("%.[^%.]+$", "")
    if LoadedFontFaces[baseName] then
        return baseName, LoadedFontFaces[baseName]
    end

    local okAsset, assetId = pcall(getcustomasset, filePath)
    if not okAsset or not assetId then return nil end

    local manifestPath = FONTS_FOLDER .. "/" .. baseName .. ".font"
    local data = {
        name = baseName,
        faces = {
            {
                name = "Normal",
                weight = 400,
                style = "normal",
                assetId = assetId,
            },
        },
    }
    pcall(writefile, manifestPath, HttpService:JSONEncode(data))
    local ok, fontObj = pcall(function()
        return Font.new(getcustomasset(manifestPath), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    end)
    if ok and fontObj then
        LoadedFontFaces[baseName] = fontObj
        return baseName, fontObj
    end
    return nil
end

local function scanInstalledFontFiles()
    local names = { "Default (GothamBold)" }
    if not ensureFontsFolder() or type(listfiles) ~= "function" then
        return names
    end
    local ok, files = pcall(listfiles, FONTS_FOLDER)
    if ok and type(files) == "table" then
        for _, path in ipairs(files) do
            local lower = path:lower()
            if lower:sub(-4) == ".ttf" or lower:sub(-4) == ".otf" then
                local okReg, name = pcall(registerCustomFontFile, path)
                if okReg and name and not table.find(names, name) then
                    table.insert(names, name)
                end
            end
        end
    end
    return names
end

local function getActiveFontFace()
    local custom = LoadedFontFaces[State.AlertFont]
    if custom then return custom end
    return Font.fromEnum(Enum.Font.GothamBold)
end

-- // Custom Animated Alert UI (11 Styles + Easing + Position + Countdown) //
local function applyAlertHolderLayout(holder, layout)
    local pos = State.AlertPosition or "Top"
    if pos == "Bottom" then
        holder.Position = UDim2.new(0.5, -190, 1, -280)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    elseif pos == "TopRight" then
        holder.Position = UDim2.new(1, -396, 0, 16)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
    else
        holder.Position = UDim2.new(0.5, -190, 0, 16)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
    end
end

local function getAlertContainer()
    if State.AlertGui and State.AlertGui.Parent then
        local holder = State.AlertGui:FindFirstChild("Holder")
        local layout = holder and holder:FindFirstChildOfClass("UIListLayout")
        if holder and layout then
            applyAlertHolderLayout(holder, layout)
        end
        return holder
    end

    local parentGui = PlayerGui
    pcall(function()
        if type(gethui) == "function" then
            parentGui = gethui()
        elseif CoreGui then
            parentGui = CoreGui
        end
    end)

    local gui = Instance.new("ScreenGui")
    gui.Name = "FloodGUI_CustomAlerts"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parentGui
    State.AlertGui = gui

    local holder = Instance.new("Frame")
    holder.Name = "Holder"
    holder.Size = UDim2.new(0, 380, 0, 260)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = holder

    applyAlertHolderLayout(holder, layout)
    return holder
end

local function spawnCustomAlert(message, color, duration)
    if Session.Cancelled or State.SuppressAlerts or not State.CustomAlertsEnabled then return end
    local holder = getAlertContainer()
    if not holder then return end

    local stacked = {}
    for _, child in ipairs(holder:GetChildren()) do
        if child:IsA("Frame") then
            table.insert(stacked, child)
        end
    end
    while #stacked >= 6 do
        table.remove(stacked, 1):Destroy()
    end

    local accent = typeof(color) == "Color3" and color or Color3.fromHex(State.CustomAccent or "#00D4FF")
    local life = tonumber(duration) or State.AlertDuration or 3.2
    local anim = State.AlertAnimation or "Wave Pulse"
    local easing = ALERT_EASINGS[State.AlertEasing] or Enum.EasingStyle.Back

    local wrapper = Instance.new("Frame")
    wrapper.Size = UDim2.fromOffset(350, 48)
    wrapper.BackgroundTransparency = 1
    wrapper.Parent = holder

    local banner = Instance.new("Frame")
    banner.Size = UDim2.fromScale(1, 1)
    banner.BackgroundColor3 = Color3.fromHex("#070B14")
    banner.BackgroundTransparency = 0.08
    banner.ClipsDescendants = true
    banner.Parent = wrapper

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = banner

    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = 1.6
    stroke.Transparency = 0.15
    stroke.Parent = banner

    local wave = Instance.new("Frame")
    wave.Size = UDim2.fromScale(1, 1)
    wave.BackgroundColor3 = accent
    wave.BackgroundTransparency = 0.84
    wave.BorderSizePixel = 0
    wave.Parent = banner

    local waveGrad = Instance.new("UIGradient")
    waveGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.2),
        NumberSequenceKeypoint.new(1, 1),
    })
    waveGrad.Offset = Vector2.new(-1, 0)
    waveGrad.Parent = wave

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 4, 1, -14)
    bar.Position = UDim2.fromOffset(8, 6)
    bar.BackgroundColor3 = accent
    bar.BorderSizePixel = 0
    bar.Parent = banner

    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = bar

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -28, 1, -6)
    label.Position = UDim2.fromOffset(20, 0)
    label.BackgroundTransparency = 1
    label.Text = tostring(message)
    label.TextColor3 = Color3.fromHex("#F0F9FF")
    label.FontFace = getActiveFontFace()
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Parent = banner

    local timerTrack = Instance.new("Frame")
    timerTrack.Size = UDim2.new(1, 0, 0, 3)
    timerTrack.Position = UDim2.new(0, 0, 1, -3)
    timerTrack.BackgroundColor3 = Color3.fromHex("#132238")
    timerTrack.BorderSizePixel = 0
    timerTrack.Parent = banner

    local timerFill = Instance.new("Frame")
    timerFill.Size = UDim2.fromScale(1, 1)
    timerFill.BackgroundColor3 = accent
    timerFill.BorderSizePixel = 0
    timerFill.Parent = timerTrack

    local uiScale = Instance.new("UIScale")
    uiScale.Scale = 1
    uiScale.Parent = banner

    local activeTweens = {}
    local running = true

    if anim == "Slide Drop" then
        local startX = (State.AlertPosition == "TopRight") and 80 or 0
        local startY = (State.AlertPosition == "Bottom") and 36 or -36
        banner.Position = UDim2.fromOffset(startX, startY)
        banner.BackgroundTransparency = 1
        label.TextTransparency = 1
        TweenService:Create(banner, TweenInfo.new(0.28, easing, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 0.08,
        }):Play()
        TweenService:Create(label, TweenInfo.new(0.24), { TextTransparency = 0 }):Play()

    elseif anim == "Elastic Bounce" then
        uiScale.Scale = 0.6
        TweenService:Create(uiScale, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
            Scale = 1,
        }):Play()

    elseif anim == "Expand Bar" then
        banner.Size = UDim2.new(0, 12, 1, 0)
        label.TextTransparency = 1
        TweenService:Create(banner, TweenInfo.new(0.28, easing, Enum.EasingDirection.Out), {
            Size = UDim2.fromScale(1, 1),
        }):Play()
        task.delay(0.12, function()
            if label.Parent then
                TweenService:Create(label, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
            end
        end)

    elseif anim == "Cyber Glitch" or anim == "Neon Glitch" then
        uiScale.Scale = 0.92
        TweenService:Create(uiScale, TweenInfo.new(0.18, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()

        local ghost = label:Clone()
        ghost.TextColor3 = Color3.fromHex("#FF0055")
        ghost.TextTransparency = 0.35
        ghost.ZIndex = label.ZIndex - 1
        ghost.Parent = banner

        task.spawn(function()
            for i = 1, 7 do
                if not banner.Parent then break end
                banner.Position = UDim2.fromOffset(math.random(-7, 7), math.random(-3, 3))
                ghost.Position = UDim2.fromOffset(20 + math.random(-6, 6), math.random(-2, 2))
                stroke.Color = (i % 2 == 0) and Color3.fromHex("#FF0055") or Color3.fromHex("#00FFEA")
                task.wait(0.028)
            end
            if ghost.Parent then ghost:Destroy() end
            if banner.Parent then
                banner.Position = UDim2.fromOffset(0, 0)
                stroke.Color = accent
            end
        end)

    elseif anim == "Ripple Shockwave" then
        uiScale.Scale = 0.82
        TweenService:Create(uiScale, TweenInfo.new(0.24, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        local ring = Instance.new("Frame")
        ring.Size = UDim2.fromScale(1, 1)
        ring.Position = UDim2.fromScale(0.5, 0.5)
        ring.AnchorPoint = Vector2.new(0.5, 0.5)
        ring.BackgroundTransparency = 1
        ring.Parent = wrapper
        local ringCorner = Instance.new("UICorner")
        ringCorner.CornerRadius = UDim.new(0, 12)
        ringCorner.Parent = ring
        local ringStroke = Instance.new("UIStroke")
        ringStroke.Color = accent
        ringStroke.Thickness = 2.2
        ringStroke.Parent = ring
        TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 36, 1, 22),
        }):Play()
        local fadeRing = TweenService:Create(ringStroke, TweenInfo.new(0.45), { Transparency = 1 })
        fadeRing:Play()
        fadeRing.Completed:Connect(function() pcall(function() ring:Destroy() end) end)

    elseif anim == "Typewriter" then
        uiScale.Scale = 0.88
        TweenService:Create(uiScale, TweenInfo.new(0.2, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        label.MaxVisibleGraphemes = 0
        local totalChars = utf8.len(label.Text) or #label.Text
        TweenService:Create(label, TweenInfo.new(math.clamp(totalChars * 0.018, 0.2, 0.7), Enum.EasingStyle.Linear), {
            MaxVisibleGraphemes = totalChars,
        }):Play()

    elseif anim == "Shake Impact" then
        uiScale.Scale = 1.08
        TweenService:Create(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        task.spawn(function()
            local offsets = { -10, 9, -7, 5, -3, 2, 0 }
            for _, dx in ipairs(offsets) do
                if not banner.Parent then break end
                banner.Position = UDim2.fromOffset(dx, 0)
                task.wait(0.025)
            end
        end)

    elseif anim == "Rotate Pop" then
        uiScale.Scale = 0.55
        banner.Rotation = -8
        TweenService:Create(uiScale, TweenInfo.new(0.28, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        TweenService:Create(banner, TweenInfo.new(0.28, easing, Enum.EasingDirection.Out), { Rotation = 0 }):Play()

    elseif anim == "Vertical Curtain" then
        banner.Size = UDim2.new(1, 0, 0, 2)
        banner.Position = UDim2.fromScale(0, 0.5)
        banner.AnchorPoint = Vector2.new(0, 0.5)
        TweenService:Create(banner, TweenInfo.new(0.26, easing, Enum.EasingDirection.Out), {
            Size = UDim2.fromScale(1, 1),
        }):Play()

    elseif anim == "Rainbow Shimmer" then
        uiScale.Scale = 0.82
        TweenService:Create(uiScale, TweenInfo.new(0.24, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        task.spawn(function()
            local hue = 0
            while running and banner.Parent do
                hue = (hue + 0.015) % 1
                local c = Color3.fromHSV(hue, 0.85, 1)
                stroke.Color = c
                bar.BackgroundColor3 = c
                timerFill.BackgroundColor3 = c
                wave.BackgroundColor3 = c
                RunService.Heartbeat:Wait()
            end
        end)

    else -- "Wave Pulse"
        uiScale.Scale = 0.82
        TweenService:Create(uiScale, TweenInfo.new(0.24, easing, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end

    local waveTween = TweenService:Create(
        waveGrad,
        TweenInfo.new(1.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false),
        { Offset = Vector2.new(1, 0) }
    )
    waveTween:Play()
    table.insert(activeTweens, waveTween)

    local pulseTween = TweenService:Create(
        stroke,
        TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Transparency = 0.65, Thickness = 2.5 }
    )
    pulseTween:Play()
    table.insert(activeTweens, pulseTween)

    TweenService:Create(
        timerFill,
        TweenInfo.new(life, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
        { Size = UDim2.fromScale(0, 1) }
    ):Play()

    task.delay(life, function()
        running = false
        for _, tw in ipairs(activeTweens) do
            pcall(function() tw:Cancel() end)
        end
        if not banner.Parent then return end
        local out = TweenService:Create(
            uiScale,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Scale = 0.78 }
        )
        TweenService:Create(banner, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(label, TweenInfo.new(0.18), { TextTransparency = 1 }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.18), { Transparency = 1 }):Play()
        TweenService:Create(bar, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(wave, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(timerTrack, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(timerFill, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
        out:Play()
        task.wait(0.2)
        pcall(function() wrapper:Destroy() end)
    end)
end

-- // Utility Functions //
local function showAlert(message, color, duration)
    if State.SuppressAlerts or not State.Notifications then return end
    local text = tostring(message)
    if State.CustomAlertsEnabled then
        task.spawn(spawnCustomAlert, text, color, duration)
    elseif ClientMainScriptEnv and ClientMainScriptEnv.newAlert then
        pcall(ClientMainScriptEnv.newAlert, text, color, duration, nil)
    elseif State.WindUI then
        local title, icon = "Flood GUI", "bell"
        if color == CONFIG.ALERT_COLORS.SUCCESS then
            title, icon = "Success", "check"
        elseif color == CONFIG.ALERT_COLORS.ERROR or color == CONFIG.ALERT_COLORS.BEHIND then
            title, icon = "Error", "x-circle"
        elseif color == CONFIG.ALERT_COLORS.WARNING then
            title, icon = "Warning", "alert-triangle"
        elseif color == CONFIG.ALERT_COLORS.INFO then
            title, icon = "Info", "info"
        end
        pcall(function()
            State.WindUI:Notify({
                Title = title,
                Content = text,
                Icon = icon,
                Duration = tonumber(duration) or 3,
            })
        end)
    end
end

local function safeHttpGet(url)
    local lastErr
    for attempt = 1, 2 do
        local ok, result = pcall(game.HttpGet, game, url)
        if ok and type(result) == "string" and result ~= "" then
            return result
        end
        lastErr = result
        if attempt < 2 then task.wait(0.5) end
    end

    local httpRequest = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (syn and type(syn.request) == "function" and syn.request)
    if httpRequest then
        local ok, res = pcall(httpRequest, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" and res.Body ~= "" then
            return res.Body
        end
    end

    warn("Flood GUI: HTTP GET failed for:", url, "| Error:", lastErr)
    return nil
end

local function runExternalScript(url, label)
    local source = safeHttpGet(url)
    if not source then
        showAlert("Failed to download " .. (label or "script") .. ".", CONFIG.ALERT_COLORS.ERROR)
        return false
    end
    local fn, compileErr = loadstring(source)
    if not fn then
        showAlert("Failed to compile " .. (label or "script") .. ": " .. tostring(compileErr), CONFIG.ALERT_COLORS.ERROR)
        return false
    end
    local ok, runErr = pcall(fn)
    if not ok then
        showAlert((label or "Script") .. " error: " .. tostring(runErr), CONFIG.ALERT_COLORS.ERROR)
        return false
    end
    return true
end

local function getCharParts()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function checkZone(flag)
    local _, hrp = getCharParts()
    if not hrp then return false end
    if flag == "InLift" then
        return hrp.Position.X < 50 and hrp.Position.Z > 70
    elseif flag == "InGame" then
        return hrp.Position.X > 50
    end
    return false
end

local function cleanMapName(name)
    if not name then return "" end
    local cleaned = tostring(name):gsub("\194\160", " ")
    cleaned = cleaned:gsub("^%s*(.-)%s*$", "%1")
    return cleaned
end

local function hasTASFile(rawName)
    if type(isfile) ~= "function" then return false end
    local name = cleanMapName(rawName)
    local base = CONFIG.FILES_FOLDER .. "/" .. CONFIG.TAS_SUBFOLDER .. "/"
    return isfile(base .. name .. ".json") or isfile(base .. name .. ".luau")
end

local function applyNoRagdoll(enabled)
    local _, _, hum = getCharParts()
    if not hum then return end
    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not enabled)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not enabled)
    end)
end

local function isRandomString(str)
    if #str == 0 then return false end
    for i = 1, #str do
        local ltr = str:sub(i, i)
        if ltr:lower() == ltr then return false end
    end
    return true
end

local function getSessionKey()
    if not ReqPasskey or not ReqPasskey:IsA("RemoteFunction") then return nil end
    local ok, key = pcall(ReqPasskey.InvokeServer, ReqPasskey)
    return ok and type(key) == "number" and key == key and math.abs(key) ~= math.huge and -key or nil
end

-- // Visuals Helpers //
local savedLighting = nil
local function applyFullbright(enabled)
    if enabled then
        if not savedLighting then
            savedLighting = {
                Brightness = Lighting.Brightness,
                ClockTime = Lighting.ClockTime,
                FogEnd = Lighting.FogEnd,
                GlobalShadows = Lighting.GlobalShadows,
                Ambient = Lighting.Ambient,
            }
        end
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
    elseif savedLighting then
        for k, v in pairs(savedLighting) do
            pcall(function() Lighting[k] = v end)
        end
        savedLighting = nil
    end
end

-- // Property Override Tracker (v4 Pattern) //
local OriginalProps = setmetatable({}, { __mode = "k" })

local function setOverride(instance, prop, value)
    if not instance or not instance.Parent then return end
    local record = OriginalProps[instance]
    if not record then
        record = {}
        OriginalProps[instance] = record
    end
    if record[prop] == nil then
        record[prop] = instance[prop]
    end
    if instance[prop] ~= value then
        instance[prop] = value
    end
end

local function restoreOverride(instance, prop)
    local record = OriginalProps[instance]
    if not record or record[prop] == nil then return false end
    if instance and instance.Parent then
        instance[prop] = record[prop]
    end
    record[prop] = nil
    return true
end

local function restoreAllOverrides()
    for instance, record in pairs(OriginalProps) do
        if instance and instance.Parent then
            for prop, originalValue in pairs(record) do
                pcall(function() instance[prop] = originalValue end)
            end
        end
    end
    table.clear(OriginalProps)
end

-- // Collision-Safe Noclip (v4 Pattern) //
local CollisionState = setmetatable({}, { __mode = "k" })

local function applyNoclip(enabled)
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            if enabled then
                if CollisionState[part] == nil then
                    CollisionState[part] = part.CanCollide
                end
                part.CanCollide = false
            elseif CollisionState[part] ~= nil then
                part.CanCollide = CollisionState[part]
                CollisionState[part] = nil
            end
        end
    end
end

-- // Initialization Helpers //
local function loadFE2Library()
    local ok, library = pcall(function()
        return require(ReplicatedStorage:FindFirstChild("FE2Library", true))
    end)
    if ok and library then
        State.FE2Library = library
        return true
    end
    showAlert("FE2Library unavailable or require() unsupported.", CONFIG.ALERT_COLORS.WARNING)
    return false
end

local function populateMapsReal(onProgress)
    if not State.FE2Library then return end
    local official = {}
    if type(State.FE2Library.getOfficialMapData) == "function" then
        local okMaps, data = pcall(State.FE2Library.getOfficialMapData)
        if okMaps and type(data) == "table" then
            official = data
        end
    end
    local officialList = {}
    for _, mapData in pairs(official) do
        table.insert(officialList, mapData)
    end

    local highlights = PlayerGui:FindFirstChild("Highlights", true)
    local descendants = highlights and highlights:GetDescendants() or {}

    local totalItems = #officialList + #descendants
    if totalItems == 0 then return end

    local processed = 0
    local officialLookup = {}

    for _, mapData in ipairs(officialList) do
        processed += 1
        if mapData.mapName then
            officialLookup[mapData.mapName] = true
            if not table.find(State.Maps, mapData.mapName) then
                table.insert(State.Maps, mapData.mapName)
                table.insert(State.CatalogMaps, mapData.mapName)
            end
        end
        if processed % 25 == 0 or processed == #officialList then
            onProgress(processed, totalItems, ("Cataloging official maps (%d/%d)..."):format(processed, totalItems))
        end
    end

    for _, frame in ipairs(descendants) do
        processed += 1
        if frame:IsA("Frame") and frame.Name == "HighlightFrame" then
            local label = frame:FindFirstChild("MapName")
            local mapName = label and label:IsA("TextLabel") and string.match(label.Text, "%[(.+)%]")
            if mapName then
                mapName = mapName:gsub("%s*$", "")
                if not officialLookup[mapName] and not table.find(State.HighlightOnlyMaps, mapName) then
                    table.insert(State.HighlightOnlyMaps, mapName)
                end
                if not table.find(State.Maps, mapName) then
                    table.insert(State.Maps, mapName)
                    table.insert(State.CatalogMaps, mapName)
                end
            end
        end
        if processed % 50 == 0 or processed == totalItems then
            onProgress(processed, totalItems, ("Scanning highlights (%d/%d)..."):format(processed, totalItems))
        end
    end

    table.sort(State.Maps)
    table.sort(State.CatalogMaps)
end

local function checkBuildVersion()
    local configInstance = ReplicatedStorage:FindFirstChild("Config")
    if configInstance then
        State.CurrentBuild = tonumber(configInstance:GetAttribute("BuildVersion"))
        if State.CurrentBuild and CONFIG.LATEST_BUILD < State.CurrentBuild then
            local diff = State.CurrentBuild - CONFIG.LATEST_BUILD
            showAlert(("%s is %d build(s) behind!"):format(CONFIG.SCRIPT_VERSION_NAME, diff), CONFIG.ALERT_COLORS.WARNING)
        else
            showAlert(("%s loaded successfully!"):format(CONFIG.SCRIPT_VERSION_NAME), CONFIG.ALERT_COLORS.SUCCESS)
        end
    end
end

local function disableAntiExploit()
    for _, scriptName in ipairs({ "CL_AntiExploit", "FE2_AntiExploit", "ClientAntiCheat" }) do
        local anti = game:FindFirstChild(scriptName, true)
        if anti then
            pcall(function() anti.Disabled = true end)
        end
    end
end

-- // Safe Auto-Collect (v4 Pattern) //
local ActiveCollectionCleanup = nil

local function cancelCollection()
    if ActiveCollectionCleanup then ActiveCollectionCleanup() end
end

local function collectMapItems(map)
    if Session.Cancelled or not State.AutoCollect or ActiveCollectionCleanup then return end
    if getgenv().TAS_Active or getgenv().IsTASPlaying then return end

    local char, root = getCharParts()
    if not char or not root or not checkZone("InGame") then return end

    local originalCFrame = root.CFrame
    local finished = false
    local function release()
        if finished then return end
        finished = true
        if root.Parent and LocalPlayer.Character == char then
            root.CFrame = originalCFrame
        end
        if ActiveCollectionCleanup == release then
            ActiveCollectionCleanup = nil
        end
    end

    ActiveCollectionCleanup = release
    local ok, err = pcall(function()
        local hitbox = char:FindFirstChild("FE2_Hitbox") or root
        local rescue = map:FindFirstChild("_Rescue", true)
        for _, part in pairs({ map:FindFirstChild("_LostPage", true), rescue and rescue:FindFirstChild("Contact") }) do
            if finished or Session.Cancelled or getgenv().TAS_Active or getgenv().IsTASPlaying then return end
            if part and part:IsA("BasePart") then
                root.CFrame = part.CFrame
                if type(firetouchinterest) == "function" then
                    pcall(firetouchinterest, hitbox, part, 0)
                    pcall(firetouchinterest, hitbox, part, 1)
                end
                task.wait()
            end
        end
    end)
    release()
    if not ok then
        showAlert("Auto-Collect stopped: " .. tostring(err), CONFIG.ALERT_COLORS.WARNING)
    end
end

-- // TAS Player Control //
local function stopTASPlayer()
    if getgenv().FloodGUIStopPlayer then
        pcall(getgenv().FloodGUIStopPlayer, false)
    end
    if getgenv().TASConnections then
        for _, conn in pairs(getgenv().TASConnections) do
            pcall(function() conn:Disconnect() end)
        end
    end
    getgenv().IsTASPlaying = false
end

-- // Mobile TAS & Blatant Control Pad //
local function destroyMobileTASHud()
    if State.MobileHudGui then
        pcall(function() State.MobileHudGui:Destroy() end)
        State.MobileHudGui = nil
    end
end

local function updateMobileHudVisuals()
    local activeBg = Color3.fromHex("#00D4FF")
    local idleBg = Color3.fromHex("#132238")
    local activeTxt = Color3.fromHex("#070B14")
    local idleTxt = Color3.fromHex("#F0F9FF")

    local function styleBtn(btn, isOn)
        if not btn then return end
        btn.BackgroundColor3 = isOn and activeBg or idleBg
        btn.TextColor3 = isOn and activeTxt or idleTxt
    end

    styleBtn(State.UI.MobileAutoBtn, State.AutoPlayEnabled)
    styleBtn(State.UI.MobileSwimBtn, State.SwimEnabled)
    styleBtn(State.UI.MobileFlyBtn, State.FlyEnabled)
    styleBtn(State.UI.MobileNoclipBtn, State.Noclip)
    styleBtn(State.UI.MobileAirBtn, State.GodMode)

    if State.UI.MobileSpeedLabel then
        State.UI.MobileSpeedLabel.Text = string.format("%.2fx", State.PlaybackSpeed or 1)
    end
end

local function setPlaybackSpeed(newSpeed)
    local clamped = math.clamp(math.floor(newSpeed * 100 + 0.5) / 100, -3, 3)
    if math.abs(clamped) < 0.25 then
        clamped = clamped < 0 and -0.25 or 0.25
    end
    State.PlaybackSpeed = clamped
    if State.UI.PlaybackSlider and State.UI.PlaybackSlider.Set then
        pcall(function() State.UI.PlaybackSlider:Set(math.abs(clamped)) end)
    end
    updateMobileHudVisuals()
end

local function createMobileTASHud()
    destroyMobileTASHud()
    if Session.Cancelled or not State.MobileTASHud then return end

    local parentGui = PlayerGui
    pcall(function()
        if type(gethui) == "function" then
            parentGui = gethui()
        elseif CoreGui then
            parentGui = CoreGui
        end
    end)

    local gui = Instance.new("ScreenGui")
    gui.Name = "FloodGUI_MobileTASHud"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parentGui
    State.MobileHudGui = gui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(296, 134)
    frame.Position = UDim2.new(0.5, -148, 0, 10)
    frame.BackgroundColor3 = Color3.fromHex("#070B14")
    frame.BackgroundTransparency = 0.12
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromHex("#00D4FF")
    stroke.Thickness = 1.5
    stroke.Transparency = 0.25
    stroke.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -90, 0, 20)
    title.Position = UDim2.fromOffset(10, 4)
    title.BackgroundTransparency = 1
    title.Text = "TAS & BLATANT PAD"
    title.TextColor3 = Color3.fromHex("#38BDF8")
    title.Font = Enum.Font.GothamBold
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = frame

    local speedLabel = Instance.new("TextLabel")
    speedLabel.Size = UDim2.fromOffset(70, 20)
    speedLabel.Position = UDim2.new(1, -80, 0, 4)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Text = "1.00x"
    speedLabel.TextColor3 = Color3.fromHex("#00D4FF")
    speedLabel.Font = Enum.Font.GothamBold
    speedLabel.TextSize = 11
    speedLabel.TextXAlignment = Enum.TextXAlignment.Right
    speedLabel.Parent = frame
    State.UI.MobileSpeedLabel = speedLabel

    local function makeRow(yOffset)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -12, 0, 30)
        row.Position = UDim2.fromOffset(6, yOffset)
        row.BackgroundTransparency = 1
        row.Parent = frame

        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 5)
        layout.Parent = row
        return row
    end

    local function makeBtn(parent, text, widthScale, onTap)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(widthScale, -4, 1, 0)
        btn.BackgroundColor3 = Color3.fromHex("#132238")
        btn.Text = text
        btn.TextColor3 = Color3.fromHex("#F0F9FF")
        btn.Font = Enum.Font.GothamSemibold
        btn.TextSize = 11
        btn.AutoButtonColor = true
        btn.Parent = parent
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = btn
        btn.Activated:Connect(onTap)
        return btn
    end

    -- Row 1: TAS Core
    local row1 = makeRow(26)
    State.UI.MobileAutoBtn = makeBtn(row1, "Auto-TAS", 0.26, function()
        local nextVal = not State.AutoPlayEnabled
        if State.UI.AutoPlayToggle then State.UI.AutoPlayToggle:Set(nextVal) else State.AutoPlayEnabled = nextVal end
        updateMobileHudVisuals()
    end)
    State.UI.MobileSwimBtn = makeBtn(row1, "Swim", 0.22, function()
        local nextVal = not State.SwimEnabled
        if State.UI.SwimToggle then State.UI.SwimToggle:Set(nextVal) else State.SwimEnabled = nextVal end
        updateMobileHudVisuals()
    end)
    makeBtn(row1, "Stop", 0.24, function()
        stopTASPlayer()
        showAlert("TAS Player stopped.", CONFIG.ALERT_COLORS.INFO)
    end)
    makeBtn(row1, "Record", 0.28, function()
        task.spawn(runExternalScript, CONFIG.TAS_CREATOR_URL, "TAS Creator")
    end)

    -- Row 2: Forward / Backward & Speed Up / Down
    local row2 = makeRow(61)
    makeBtn(row2, "◄ Back", 0.23, function()
        setPlaybackSpeed(-math.abs(State.PlaybackSpeed))
    end)
    makeBtn(row2, "↓ Slow", 0.23, function()
        local dir = State.PlaybackSpeed < 0 and -1 or 1
        local mag = math.max(0.25, math.abs(State.PlaybackSpeed) - 0.25)
        setPlaybackSpeed(dir * mag)
    end)
    makeBtn(row2, "↑ Fast", 0.23, function()
        local dir = State.PlaybackSpeed < 0 and -1 or 1
        local mag = math.min(3, math.abs(State.PlaybackSpeed) + 0.25)
        setPlaybackSpeed(dir * mag)
    end)
    makeBtn(row2, "Fwd ►", 0.23, function()
        setPlaybackSpeed(math.abs(State.PlaybackSpeed))
    end)

    -- Row 3: Quick Blatant Toggles
    local row3 = makeRow(96)
    State.UI.MobileFlyBtn = makeBtn(row3, "Fly", 0.33, function()
        local nextVal = not State.FlyEnabled
        if State.UI.FlyToggle then State.UI.FlyToggle:Set(nextVal) else State.FlyEnabled = nextVal end
        updateMobileHudVisuals()
    end)
    State.UI.MobileNoclipBtn = makeBtn(row3, "Noclip", 0.33, function()
        local nextVal = not State.Noclip
        if State.UI.NoclipToggle then State.UI.NoclipToggle:Set(nextVal) else State.Noclip = nextVal end
        updateMobileHudVisuals()
    end)
    State.UI.MobileAirBtn = makeBtn(row3, "Inf Air", 0.33, function()
        local nextVal = not State.GodMode
        if State.UI.GodModeToggle then State.UI.GodModeToggle:Set(nextVal) else State.GodMode = nextVal end
        updateMobileHudVisuals()
    end)

    updateMobileHudVisuals()
end

-- // Auto-Farm Engine (v4 Pattern) //
local CompletedMaps = setmetatable({}, { __mode = "k" })
local ActiveMapTasks = setmetatable({}, { __mode = "k" })

local function zeroVelocity(part)
    if not part then return end
    part.Velocity = Vector3.zero
    pcall(function()
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function randomPointInPart(part)
    if not part.Size or typeof(part.CFrame) ~= "CFrame" then return part.CFrame end
    local s = part.Size
    return part.CFrame * CFrame.new(
        (math.random() - 0.5) * s.X * 0.9,
        (math.random() - 0.5) * s.Y * 0.9,
        (math.random() - 0.5) * s.Z * 0.9
    )
end

local function startAutoFarm(map)
    if State.CurrentlyFarming or State.PracticeMap == map or CompletedMaps[map] then return end
    local function aborted()
        return Session.Cancelled or not map.Parent or getgenv().TAS_Active or not (State.AutoFarm or State.AutoPlayEnabled)
    end

    local enterDeadline = os.clock() + 25
    local lobbyDeadline = os.clock() + 5
    while not checkZone("InGame") do
        if aborted() or os.clock() > enterDeadline then return end
        if checkZone("InLift") then
            State.FarmPhase = "Waiting for teleport"
            lobbyDeadline = os.clock() + 8
        elseif os.clock() > lobbyDeadline then
            CompletedMaps[map] = true
            return
        end
        task.wait(0.03)
    end

    if State.CurrentlyFarming or State.PracticeMap == map or CompletedMaps[map] then return end
    State.CurrentlyFarming = true
    State.FarmPhase = "Waiting for countdown"

    local char, root, hum
    local healthConn
    local function cancelled()
        return aborted() or LocalPlayer.Character ~= char or not root or not root.Parent or not hum or not hum.Parent or hum.Health <= 0
    end

    local ok, err = pcall(function()
        local unanchorDeadline = os.clock() + 25
        repeat
            if aborted() or os.clock() > unanchorDeadline then return end
            char, root, hum = getCharParts()
            if root and not checkZone("InGame") then return end
            if root and not root.Anchored and hum and hum.Health > 0 then break end
            RunService.Heartbeat:Wait()
        until false

        local initialPosition = root.CFrame
        if State.AutoCollect then
            State.FarmPhase = "Collecting items"
            collectMapItems(map)
            if cancelled() or not checkZone("InGame") then return end
            root.CFrame = initialPosition
        end

        if State.StartDelay > 0 then
            local t = os.clock() + State.StartDelay
            while os.clock() < t do
                if cancelled() then return end
                task.wait(0.03)
            end
        end

        local buttons = {}
        for _, obj in ipairs(map:GetDescendants()) do
            if obj:IsA("Model") and (isRandomString(obj.Name) or obj.Name:match("^Button%d*$") ~= nil) then
                for _, part in ipairs(obj:GetChildren()) do
                    if part:IsA("BasePart") and tostring(part.BrickColor) ~= "Medium stone grey" then
                        table.insert(buttons, { model = obj, part = part })
                        break
                    end
                end
            end
        end

        healthConn = hum:GetPropertyChangedSignal("Health"):Connect(function()
            if not State.ResettingCharacter and not State.ResettingForDifficulty and hum.Health > 0 and hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
        end)

        local hitbox = char:FindFirstChild("FE2_Hitbox") or root
        local lastRemotePress = setmetatable({}, { __mode = "k" })
        local function pressButton(targetPart)
            root.Anchored = false
            root.CFrame = randomPointInPart(targetPart)
            zeroVelocity(root)
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
            if type(firetouchinterest) == "function" and hitbox and hitbox.Parent then
                pcall(firetouchinterest, hitbox, targetPart, 0)
                pcall(firetouchinterest, hitbox, targetPart, 1)
            end
            RunService.Heartbeat:Wait()
            if PressedMapButton and PressedMapButton:IsA("RemoteEvent") then
                local now = os.clock()
                if now - (lastRemotePress[targetPart] or -math.huge) >= 0.05 then
                    lastRemotePress[targetPart] = now
                    pcall(PressedMapButton.FireServer, PressedMapButton, targetPart)
                end
            end
        end

        local cachedExit, nextExitScan = nil, 0
        local function getExit()
            if cachedExit and cachedExit.Parent then return cachedExit end
            cachedExit = nil
            local now = os.clock()
            if now >= nextExitScan then
                nextExitScan = now + 0.15
                cachedExit = map:FindFirstChild("ExitRegion", true)
            end
            return cachedExit
        end

        local exitStart = nil
        while not cancelled() and checkZone("InGame") do
            local exit = getExit()
            if exit then
                if State.PlayAfterButtons then
                    root.Anchored = false
                    applyNoclip(State.Noclip)
                    root.CFrame = initialPosition
                    zeroVelocity(root)
                    State.PracticeMap = map
                    CompletedMaps[map] = true
                    State.FarmPhase = "Manual finish"
                    showAlert("Buttons complete. Returned to spawn.", CONFIG.ALERT_COLORS.SUCCESS)
                    return
                end
                State.FarmPhase = "Touching exit"
                applyNoclip(false)
                root.Anchored = false
                exitStart = exitStart or os.clock()
                if os.clock() - exitStart > 15 then
                    CompletedMaps[map] = true
                    State.PracticeMap = map
                    return
                end
                root.CFrame = randomPointInPart(exit)
                zeroVelocity(root)
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                RunService.Heartbeat:Wait()
            else
                applyNoclip(true)
                root.Anchored = true
                zeroVelocity(root)
                local touchedAny = false
                for _, entry in ipairs(buttons) do
                    if cancelled() or getExit() then break end
                    local touch = entry.part.Parent and entry.model:FindFirstChild("TouchInterest", true)
                    if touch then
                        touchedAny = true
                        State.FarmPhase = "Pressing buttons"
                        local target = (touch.Parent and touch.Parent:IsA("BasePart")) and touch.Parent or entry.part
                        pressButton(target)
                    end
                end
                if not touchedAny then
                    State.FarmPhase = "Waiting for button/exit"
                    RunService.Heartbeat:Wait()
                end
            end
        end
        if exitStart then CompletedMaps[map] = true end
    end)

    if healthConn then pcall(function() healthConn:Disconnect() end) end
    if root and root.Parent then root.Anchored = false end
    applyNoclip(State.Noclip)
    State.CurrentlyFarming = false
    State.FarmPhase = (State.AutoFarm or State.AutoPlayEnabled) and "Waiting" or "Idle"
    if not ok then
        showAlert("Auto-Farm stopped: " .. tostring(err), CONFIG.ALERT_COLORS.ERROR)
    end
end

-- // Custom Map Audio //
local AUDIO_FOLDER = CONFIG.FILES_FOLDER .. "/" .. CONFIG.AUDIO_SUBFOLDER
local AudioPaths = {}
local AudioAssets = {}
local ActiveMapAudio = nil

local function isAudioFile(name)
    local ext = tostring(name):lower():match("%.(%w+)$")
    return ext == "mp3" or ext == "ogg"
end

local function ensureAudioFolder()
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
    if not isfolder(CONFIG.FILES_FOLDER) then
        pcall(makefolder, CONFIG.FILES_FOLDER)
    end
    if not isfolder(AUDIO_FOLDER) then
        pcall(makefolder, AUDIO_FOLDER)
    end
    return isfolder(AUDIO_FOLDER)
end

local function scanAudioFiles()
    table.clear(AudioPaths)
    table.clear(AudioAssets)
    local found = {}
    if ensureAudioFolder() and type(listfiles) == "function" then
        local ok, files = pcall(listfiles, AUDIO_FOLDER)
        if ok and type(files) == "table" then
            for _, path in ipairs(files) do
                local fileName = path:match("([^/\\]+)$")
                if fileName and isAudioFile(fileName) then
                    AudioPaths[fileName] = path
                    table.insert(found, fileName)
                end
            end
        end
    end
    table.sort(found)
    table.insert(found, 1, "None")
    return found
end

local function getAudioAsset(fileName)
    if AudioAssets[fileName] then return AudioAssets[fileName] end
    local path = AudioPaths[fileName]
    if not path or type(getcustomasset) ~= "function" then return nil end
    local ok, asset = pcall(getcustomasset, path)
    if ok and asset then
        AudioAssets[fileName] = asset
        return asset
    end
    return nil
end

local function downloadAudio(url)
    local cleanUrl = tostring(url or ""):match("^%s*(.-)%s*$")
    local path = cleanUrl:gsub("[?#].*$", "")
    local fileName = path:match("([^/]+)$")
    if not fileName or not isAudioFile(fileName) then
        return nil, "The link must point to an .mp3 or .ogg file."
    end
    fileName = fileName:gsub("%%20", " "):gsub('[<>:"\\|%?%*]', "_")

    if type(writefile) ~= "function" or not ensureAudioFolder() then
        return nil, "Your executor can't write files."
    end
    local data = safeHttpGet(cleanUrl)
    if not data or #data < 1024 or data:sub(1, 1) == "<" then
        return nil, "Download failed, or the link isn't a direct audio file."
    end
    if not pcall(writefile, AUDIO_FOLDER .. "/" .. fileName, data) then
        return nil, "Couldn't save the file."
    end
    return fileName
end

local function looksLikeMusic(sound)
    local name = sound.Name:lower()
    for _, word in ipairs({ "music", "song", "bgm", "theme", "track" }) do
        if name:find(word, 1, true) then return true end
    end
    return sound.Looped
end

local function stopMapAudio()
    if ActiveMapAudio then
        local stop = ActiveMapAudio
        ActiveMapAudio = nil
        stop()
    end
end

local function startMapAudio(map)
    stopMapAudio()
    if Session.Cancelled or not State.CustomAudioEnabled or State.CustomAudioFile == "None" then return end

    local asset = getAudioAsset(State.CustomAudioFile)
    if not asset then
        showAlert("Could not load custom audio: " .. tostring(State.CustomAudioFile), CONFIG.ALERT_COLORS.WARNING)
        return
    end

    local sound = Instance.new("Sound")
    sound.Name = "FloodGUI_MapAudio"
    sound.SoundId = asset
    sound.Looped = true
    sound.Volume = State.CustomAudioVolume
    sound.Parent = SoundService

    local muted = {}
    local finished = false
    local addedConn

    local function muteIfMusic(obj)
        if obj:IsA("Sound") and obj ~= sound and not muted[obj] and looksLikeMusic(obj) then
            muted[obj] = obj.Volume
            obj.Volume = 0
        end
    end

    local function stop()
        if finished then return end
        finished = true
        if addedConn then addedConn:Disconnect() end
        pcall(function()
            sound:Stop()
            sound:Destroy()
        end)
        for obj, volume in pairs(muted) do
            if obj.Parent then
                pcall(function() obj.Volume = volume end)
            end
        end
        table.clear(muted)
    end

    ActiveMapAudio = stop

    for _, obj in ipairs(map:GetDescendants()) do
        muteIfMusic(obj)
    end
    for _, parent in ipairs({ Workspace, SoundService }) do
        for _, obj in ipairs(parent:GetChildren()) do
            muteIfMusic(obj)
        end
    end
    addedConn = map.DescendantAdded:Connect(muteIfMusic)
    sound:Play()

    task.spawn(function()
        while not finished and not Session.Cancelled and State.CustomAudioEnabled and map.Parent == Multiplayer do
            sound.Volume = State.CustomAudioVolume
            for obj in pairs(muted) do
                if obj.Parent and obj.Volume ~= 0 then
                    obj.Volume = 0
                end
            end
            task.wait(0.25)
        end
        if ActiveMapAudio == stop then
            ActiveMapAudio = nil
        end
        stop()
    end)
end

local function refreshMapAudio()
    stopMapAudio()
    if not State.CustomAudioEnabled then return end
    local map = Multiplayer:FindFirstChild("Map")
    if map then
        task.spawn(startMapAudio, map)
    end
end

-- // Map Processor //
local function processMap(newMap)
    if Session.Cancelled or not newMap or (newMap.Name ~= "NewMap" and newMap.Name ~= "Map") then return end
    if ActiveMapTasks[newMap] or CompletedMaps[newMap] or State.PracticeMap == newMap then return end
    ActiveMapTasks[newMap] = true

    local ok, err = pcall(function()
        local deadline = os.clock() + 120
        while newMap.Name == "NewMap" and newMap.Parent == Multiplayer and not Session.Cancelled and os.clock() < deadline do
            RunService.Heartbeat:Wait()
        end
        if Session.Cancelled or newMap.Parent ~= Multiplayer or newMap.Name ~= "Map" then return end

        task.spawn(startMapAudio, newMap)

        if State.AutoCollect and not State.AutoFarm then
            task.spawn(function()
                local readyDeadline = os.clock() + 30
                while newMap.Parent == Multiplayer and not Session.Cancelled and os.clock() < readyDeadline do
                    if not State.AutoCollect or State.AutoFarm or getgenv().TAS_Active or getgenv().IsTASPlaying then return end
                    local _, root = getCharParts()
                    if checkZone("InGame") and root and not root.Anchored then
                        collectMapItems(newMap)
                        return
                    end
                    task.wait(0.1)
                end
            end)
        end

        if not State.AutoFarm and not State.AutoPlayEnabled then return end

        local settings = newMap:WaitForChild("Settings", 10)
        local mapName = cleanMapName(settings and settings:GetAttribute("MapName") or newMap.Name)

        if State.EnforceDifficulty then
            local diffLabel = nil
            pcall(function()
                diffLabel = Workspace.Lobby.GameInfo.SurfaceGui.Frame.Difficulty.Difficulty.Text:split(":")[1]:gsub("^%s*(.-)%s*$", "%1")
            end)
            local currentRank = (diffLabel and DIFFICULTY_RANKS[diffLabel]) or 0
            local targetRank = DIFFICULTY_RANKS[State.TargetDifficulty] or 999
            if currentRank > targetRank then
                local resetDeadline = os.clock() + 25
                while not Session.Cancelled and newMap.Parent == Multiplayer and os.clock() < resetDeadline do
                    local _, root, hum = getCharParts()
                    if checkZone("InGame") and root and not root.Anchored and hum and hum.Health > 0 then
                        showAlert("Map too hard (" .. tostring(diffLabel) .. "). Resetting...", CONFIG.ALERT_COLORS.WARNING)
                        CompletedMaps[newMap] = true
                        State.ResettingForDifficulty = true
                        hum.Health = 0
                        return
                    end
                    task.wait(0.1)
                end
                return
            end
        end

        if State.AutoPlayEnabled then
            if not hasTASFile(mapName) and State.FallbackToFarm then
                showAlert("No TAS file for " .. mapName .. ". Falling back to Auto-Farm.", CONFIG.ALERT_COLORS.WARNING)
                stopTASPlayer()
                startAutoFarm(newMap)
            end
            return
        end

        if State.AutoFarm then
            startAutoFarm(newMap)
        end
    end)

    ActiveMapTasks[newMap] = nil
    if not ok and not Session.Cancelled then
        showAlert("Map handler error: " .. tostring(err), CONFIG.ALERT_COLORS.ERROR)
    end
end

local function processCurrentMap()
    local current = Multiplayer:FindFirstChild("Map") or Multiplayer:FindFirstChild("NewMap")
    if current then
        task.spawn(processMap, current)
    end
end

-- // Session Cleanup //
Session.Cleanup = function()
    if Session.Cleaned then return end
    Session.Cleaned = true
    Session.Cancelled = true

    cancelCollection()
    stopMapAudio()
    stopTASPlayer()
    destroyMobileTASHud()
    applyFullbright(false)

    if State.AlertGui then
        pcall(function() State.AlertGui:Destroy() end)
        State.AlertGui = nil
    end
    if State.KeyGui then
        pcall(function() State.KeyGui:Destroy() end)
        State.KeyGui = nil
    end

    Session.SpoofRoot = nil
    State.IsLoaded = false

    if Workspace.CurrentCamera then
        pcall(function() Workspace.CurrentCamera.FieldOfView = OriginalCamera.FieldOfView end)
    end
    pcall(function() LocalPlayer.CameraMaxZoomDistance = OriginalCamera.MaxZoom end)

    if State.SavedGravity ~= nil then
        pcall(function() Workspace.Gravity = State.SavedGravity end)
        State.SavedGravity = nil
    end

    local _, root, hum = getCharParts()
    if root then
        local bv = root:FindFirstChild("FloodGUI_FlyVel")
        if bv then pcall(function() bv:Destroy() end) end
        pcall(function() root.Anchored = false end)
    end
    if hum then
        pcall(function() hum.PlatformStand = false end)
    end

    State.AutoPlayEnabled = false
    State.AutoPlay = false
    State.AutoFarm = false
    State.AutoCollect = false
    State.AutoRebirth = false
    State.AutoVote = false
    State.GodMode = false
    State.Noclip = false
    State.AirJump = false
    State.SwimEnabled = false
    State.FlyEnabled = false
    State.LowGravityEnabled = false
    State.FreezeEnabled = false
    State.MovementOverrides = false
    getgenv().TomatoAutoFarm = false

    for _, conn in ipairs(SessionConnections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(SessionConnections)

    pcall(applyNoclip, false)
    pcall(restoreAllOverrides)

    if State.Window and State.Window.Destroy then
        pcall(function() State.Window:Destroy() end)
    end
    State.Window = nil
end

-- // WindUI Setup //
local function initializeUI(onStep)
    if onStep then onStep(0.50, "Downloading WindUI...") end
    local source = safeHttpGet(CONFIG.WINDUI_URL)
    if not source then
        showAlert("Failed to download WindUI!", CONFIG.ALERT_COLORS.ERROR)
        return
    end

    if onStep then onStep(0.62, "Compiling WindUI...") end
    local fn, compileErr = loadstring(source)
    if not fn then
        showAlert("Failed to compile WindUI: " .. tostring(compileErr), CONFIG.ALERT_COLORS.ERROR)
        return
    end
    local ok, WindUI = pcall(fn)
    if not ok or not WindUI then
        showAlert("Failed to initialize WindUI: " .. tostring(WindUI), CONFIG.ALERT_COLORS.ERROR)
        return
    end

    if onStep then onStep(0.72, "Building WindUI window & tabs...") end
    State.WindUI = WindUI

    pcall(function()
        WindUI:AddTheme({
            Name = "Abyssal Cyan",
            Accent = "#00D4FF",
            Dialog = "#0C1422",
            Outline = "#1E3A5F",
            Text = "#F0F9FF",
            Placeholder = "#7DD3FC",
            Background = "#070B14",
            Button = "#132238",
            Icon = "#38BDF8",
        })
        WindUI:AddTheme({
            Name = "Crimson Void",
            Accent = "#FF3B5C",
            Dialog = "#170B12",
            Outline = "#4C1D2E",
            Text = "#FFF1F2",
            Placeholder = "#FDA4AF",
            Background = "#0B0609",
            Button = "#26111B",
            Icon = "#FB7185",
        })
        WindUI:AddTheme({
            Name = "Emerald Flux",
            Accent = "#10B981",
            Dialog = "#081712",
            Outline = "#14533D",
            Text = "#ECFDF5",
            Placeholder = "#6EE7B7",
            Background = "#050D0A",
            Button = "#0F2920",
            Icon = "#34D399",
        })
        WindUI:AddTheme({
            Name = "Midnight Purple",
            Accent = "#A855F7",
            Dialog = "#120B1E",
            Outline = "#3B1D63",
            Text = "#FAF5FF",
            Placeholder = "#D8B4FE",
            Background = "#080510",
            Button = "#1F1233",
            Icon = "#C084FC",
        })
        WindUI:AddTheme({
            Name = "Sunset Gold",
            Accent = "#F59E0B",
            Dialog = "#1A1208",
            Outline = "#573B12",
            Text = "#FFFBEB",
            Placeholder = "#FCD34D",
            Background = "#0D0904",
            Button = "#2B1E0B",
            Icon = "#FBBF24",
        })
        WindUI:AddTheme({
            Name = "Custom",
            Accent = State.CustomAccent,
            Dialog = "#0C1422",
            Outline = State.CustomAccent,
            Text = "#F0F9FF",
            Placeholder = "#94A3B8",
            Background = State.CustomBackground,
            Button = "#132238",
            Icon = State.CustomAccent,
        })
    end)

    State.SuppressAlerts = true

    local winSize = IsMobileDevice and UDim2.fromOffset(470, 340) or UDim2.fromOffset(620, 480)
    local minSize = IsMobileDevice and Vector2.new(380, 280) or Vector2.new(500, 360)
    local sidebarWidth = IsMobileDevice and 140 or 185

    local Window = WindUI:CreateWindow({
        Title = CONFIG.SCRIPT_VERSION_NAME,
        Icon = "waves",
        Author = "Flood Escape 2 • v4 Core",
        Folder = CONFIG.FILES_FOLDER,
        Size = winSize,
        MinSize = minSize,
        MaxSize = Vector2.new(900, 640),
        ToggleKey = CONFIG.TOGGLE_UI_KEY,
        Theme = State.ThemeName,
        Transparent = State.GlassTransparency,
        Acrylic = true,
        HasOutline = true,
        Resizable = true,
        SideBarWidth = sidebarWidth,
        User = {
            Enabled = true,
            Anonymous = false,
        },
    })
    State.Window = Window

    -- FE2-style Zoom-In on Open & Disappear on Close
    pcall(function()
        local mainFrame = Window.UIElements and (Window.UIElements.Main or Window.UIElements.Window)
        if not mainFrame then
            local container = (type(gethui) == "function" and gethui()) or CoreGui or PlayerGui
            for _, gui in ipairs(container:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Name:lower():find("wind") then
                    mainFrame = gui:FindFirstChildWhichIsA("Frame")
                    if mainFrame then break end
                end
            end
        end
        if not mainFrame then return end

        local uiScale = mainFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
        uiScale.Parent = mainFrame
        State.UI.MainScale = uiScale

        local activeTween = nil
        local function playZoomIn()
            if activeTween then activeTween:Cancel() end
            local target = State.UIScale or 1
            uiScale.Scale = target * 0.82
            activeTween = TweenService:Create(
                uiScale,
                TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = target }
            )
            activeTween:Play()
        end

        playZoomIn()

        TrackConnection(mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            if mainFrame.Visible then
                playZoomIn()
            else
                if activeTween then activeTween:Cancel() end
                uiScale.Scale = (State.UIScale or 1) * 0.82
            end
        end))

        if Window.OnOpen then
            Window:OnOpen(playZoomIn)
        end
        if Window.OnClose then
            Window:OnClose(function()
                if activeTween then activeTween:Cancel() end
                uiScale.Scale = (State.UIScale or 1) * 0.82
            end)
        end
    end)

    pcall(function()
        Window:EditOpenButton({
            Title = "Flood GUI",
            Icon = "waves",
            CornerRadius = UDim.new(0, 10),
            StrokeThickness = 2,
            Color = ColorSequence.new(
                Color3.fromHex("#00D4FF"),
                Color3.fromHex("#6366F1")
            ),
            Draggable = true,
        })
    end)

    pcall(function()
        Window:Tag({
            Title = "v3+ • WindUI",
            Icon = "sparkles",
            Color = Color3.fromHex("#00D4FF"),
            Border = true,
        })
    end)

    -- Tabs
    local tabAuto = Window:Tab({ Title = "Auto", Icon = "zap" })
    local tabVote = Window:Tab({ Title = "Voting", Icon = "map" })
    local tabLocalPlayer = Window:Tab({ Title = "Local Player", Icon = "user" })
    local tabBlatant = Window:Tab({ Title = "Blatant", Icon = "shield-alert" })
    local tabTAS = Window:Tab({ Title = "TAS", Icon = "play" })
    local tabVisuals = Window:Tab({ Title = "Visuals", Icon = "eye" })
    local tabAudio = Window:Tab({ Title = "Audio", Icon = "music" })
    local tabStats = Window:Tab({ Title = "Stats", Icon = "bar-chart-2" })
    local tabScriptHub = Window:Tab({ Title = "Script Hub", Icon = "terminal" })
    local tabOther = Window:Tab({ Title = "Other", Icon = "settings" })
    local tabCredits = Window:Tab({ Title = "Credits", Icon = "award" })

    -- == Auto Tab ==
    State.UI.AutoPlayToggle = tabAuto:Toggle({
        Title = "Auto-Play [WIP]",
        Desc = "Requires downloaded TAS files. Uses original v3 TAS player loop.",
        Value = State.AutoPlayEnabled,
        Callback = function(enabled)
            State.AutoPlayEnabled = enabled
            State.AutoPlay = enabled
            if not enabled then
                stopTASPlayer()
            elseif State.FallbackToFarm then
                processCurrentMap()
            end
            updateMobileHudVisuals()
            showAlert("Auto-Play " .. (enabled and "Enabled" or "Disabled"), CONFIG.ALERT_COLORS.INFO)
        end,
    })

    tabAuto:Toggle({
        Title = "Fallback to Auto-Farm",
        Desc = "Auto-Farms if no local TAS file exists for the map.",
        Value = State.FallbackToFarm,
        Callback = function(enabled) State.FallbackToFarm = enabled end,
    })

    tabAuto:Toggle({
        Title = "Auto-Farm",
        Desc = "Automatically presses buttons and touches the exit.",
        Value = State.AutoFarm,
        Callback = function(enabled)
            State.AutoFarm = enabled
            getgenv().TomatoAutoFarm = enabled
            if enabled then processCurrentMap() end
            showAlert("Auto-Farm " .. (enabled and "Enabled" or "Disabled"), CONFIG.ALERT_COLORS.INFO)
        end,
    })

    tabAuto:Toggle({
        Title = "Play After Buttons",
        Desc = "Returns you to spawn after pressing all buttons.",
        Value = State.PlayAfterButtons,
        Callback = function(enabled) State.PlayAfterButtons = enabled end,
    })

    tabAuto:Toggle({
        Title = "Auto Collect (Page / Escapee)",
        Desc = "Collects LostPage and Escapee once the round starts.",
        Value = State.AutoCollect,
        Callback = function(enabled)
            State.AutoCollect = enabled
            if not enabled then cancelCollection() end
        end,
    })

    tabAuto:Toggle({
        Title = "Auto Join Lift",
        Desc = "Automatically enters the lift when in lobby.",
        Value = State.AutoJoinLift,
        Callback = function(enabled) State.AutoJoinLift = enabled end,
    })

    tabAuto:Toggle({
        Title = "Auto Rebirth",
        Desc = "Attempts rebirth in lobby on interval.",
        Value = State.AutoRebirth,
        Callback = function(enabled) State.AutoRebirth = enabled end,
    })

    tabAuto:Slider({
        Title = "Rebirth Interval (s)",
        Step = 5,
        Value = { Min = 15, Max = 300, Default = State.RebirthInterval },
        Callback = function(v) State.RebirthInterval = v end,
    })

    -- == Voting Tab ==
    tabVote:Toggle({
        Title = "Auto Vote",
        Desc = "Automatically votes for the first/lowest-cost map in lobby.",
        Value = State.AutoVote,
        Callback = function(enabled) State.AutoVote = enabled end,
    })

    tabVote:Toggle({
        Title = "Enforce Max Difficulty",
        Desc = "Resets if a map loads above your target difficulty.",
        Value = State.EnforceDifficulty,
        Callback = function(enabled) State.EnforceDifficulty = enabled end,
    })

    tabVote:Dropdown({
        Title = "Max Target Difficulty",
        Values = { "Easy", "Normal", "Hard", "Insane", "Crazy", "Crazy+" },
        Value = State.TargetDifficulty,
        Callback = function(v) State.TargetDifficulty = v end,
    })

    tabVote:Toggle({
        Title = "Allow Paid Votes",
        Value = State.AllowPaidVotes,
        Callback = function(enabled) State.AllowPaidVotes = enabled end,
    })

    tabVote:Slider({
        Title = "Max Vote Cost",
        Step = 5,
        Value = { Min = 0, Max = 200, Default = State.MaxVoteCost },
        Callback = function(v) State.MaxVoteCost = v end,
    })

    -- == Local Player Tab ==
    tabLocalPlayer:Toggle({
        Title = "Movement Overrides",
        Desc = "Enable custom WalkSpeed and JumpPower.",
        Value = State.MovementOverrides,
        Callback = function(enabled)
            State.MovementOverrides = enabled
            if not enabled then
                local _, _, hum = getCharParts()
                if hum then
                    restoreOverride(hum, "WalkSpeed")
                    restoreOverride(hum, "JumpPower")
                end
            end
        end,
    })

    tabLocalPlayer:Slider({
        Title = "WalkSpeed",
        Step = 1,
        Value = { Min = 1, Max = CONFIG.MAX_WALKSPEED, Default = CONFIG.DEFAULT_WALKSPEED },
        Callback = function(value) State.WalkSpeed = math.max(1, value) end,
    })

    tabLocalPlayer:Slider({
        Title = "JumpPower",
        Step = 1,
        Value = { Min = 0, Max = CONFIG.MAX_JUMPPOWER, Default = CONFIG.DEFAULT_JUMPPOWER },
        Callback = function(value) State.JumpPower = math.max(0, value) end,
    })

    -- == Blatant Tab ==
    State.UI.GodModeToggle = tabBlatant:Toggle({
        Title = "Infinite Air / God Mode",
        Desc = "Hotkey: " .. CONFIG.INFINITE_AIR_KEY.Name,
        Value = State.GodMode,
        Callback = function(enabled)
            State.GodMode = enabled
            updateMobileHudVisuals()
            showAlert("Infinite Air " .. (enabled and "Enabled" or "Disabled"), enabled and CONFIG.ALERT_COLORS.SUCCESS or CONFIG.ALERT_COLORS.ERROR)
        end,
    })

    State.UI.NoclipToggle = tabBlatant:Toggle({
        Title = "Noclip",
        Desc = "Walk through walls. Hotkey: " .. CONFIG.NOCLIP_KEY.Name,
        Value = State.Noclip,
        Callback = function(enabled)
            State.Noclip = enabled
            applyNoclip(enabled)
            updateMobileHudVisuals()
            showAlert("Noclip " .. (enabled and "Enabled" or "Disabled"), enabled and CONFIG.ALERT_COLORS.SUCCESS or CONFIG.ALERT_COLORS.ERROR)
        end,
    })

    State.UI.AirJumpToggle = tabBlatant:Toggle({
        Title = "Air Jump",
        Desc = "Jump while mid-air (works with mobile jump button). Hotkey: " .. CONFIG.AIR_JUMP_KEY.Name,
        Value = State.AirJump,
        Callback = function(enabled)
            State.AirJump = enabled
            showAlert("Air Jump " .. (enabled and "Enabled" or "Disabled"), enabled and CONFIG.ALERT_COLORS.SUCCESS or CONFIG.ALERT_COLORS.ERROR)
        end,
    })

    State.UI.FlyToggle = tabBlatant:Toggle({
        Title = "Mobile / Camera Fly",
        Desc = "Fly in the direction you move/look (works with touch thumbstick).",
        Value = State.FlyEnabled,
        Callback = function(enabled)
            State.FlyEnabled = enabled
            local _, root, hum = getCharParts()
            if not enabled and root then
                local bv = root:FindFirstChild("FloodGUI_FlyVel")
                if bv then bv:Destroy() end
                if hum then hum.PlatformStand = false end
            end
            updateMobileHudVisuals()
        end,
    })

    tabBlatant:Slider({
        Title = "Fly Speed",
        Step = 5,
        Value = { Min = 20, Max = 200, Default = State.FlySpeed },
        Callback = function(v) State.FlySpeed = v end,
    })

    tabBlatant:Toggle({
        Title = "Low Gravity",
        Desc = "Applies custom Workspace.Gravity.",
        Value = State.LowGravityEnabled,
        Callback = function(enabled)
            State.LowGravityEnabled = enabled
            if enabled then
                if State.SavedGravity == nil then State.SavedGravity = Workspace.Gravity end
                Workspace.Gravity = State.CustomGravity
            elseif State.SavedGravity ~= nil then
                Workspace.Gravity = State.SavedGravity
                State.SavedGravity = nil
            end
        end,
    })

    tabBlatant:Slider({
        Title = "Gravity",
        Step = 5,
        Value = { Min = 10, Max = 196, Default = State.CustomGravity },
        Callback = function(v)
            State.CustomGravity = v
            if State.LowGravityEnabled then
                Workspace.Gravity = v
            end
        end,
    })

    tabBlatant:Toggle({
        Title = "Freeze Character",
        Desc = "Anchors your HumanoidRootPart in place.",
        Value = State.FreezeEnabled,
        Callback = function(enabled)
            State.FreezeEnabled = enabled
            local _, root = getCharParts()
            if root then root.Anchored = enabled end
        end,
    })

    tabBlatant:Toggle({
        Title = "Anti-Ragdoll / No Fall-Down",
        Desc = "Prevents FallingDown and Ragdoll humanoid states.",
        Value = State.NoRagdollEnabled,
        Callback = function(enabled)
            State.NoRagdollEnabled = enabled
            applyNoRagdoll(enabled)
        end,
    })

    -- == TAS Tab ==
    tabTAS:Toggle({
        Title = "Mobile TAS & Blatant Pad",
        Desc = "Shows a draggable touch bar for TAS speed/direction & quick Blatant toggles.",
        Value = State.MobileTASHud,
        Callback = function(enabled)
            State.MobileTASHud = enabled
            if enabled then
                createMobileTASHud()
            else
                destroyMobileTASHud()
            end
        end,
    })

    State.UI.PlaybackSlider = tabTAS:Slider({
        Title = "TAS Playback Speed",
        Step = 0.05,
        Value = { Min = 0.25, Max = 3, Default = State.PlaybackSpeed },
        Callback = function(v)
            local dir = State.PlaybackSpeed < 0 and -1 or 1
            State.PlaybackSpeed = dir * v
            updateMobileHudVisuals()
        end,
    })

    tabTAS:Button({
        Title = "Launch TAS Creator",
        Desc = "Opens the Flood-GUI TAS recording tool.",
        Callback = function()
            task.spawn(runExternalScript, CONFIG.TAS_CREATOR_URL, "TAS Creator")
        end,
    })

    tabTAS:Button({
        Title = "Stop TAS Player",
        Desc = "Immediately stops any running TAS playback.",
        Callback = function()
            stopTASPlayer()
            showAlert("TAS Player stopped.", CONFIG.ALERT_COLORS.INFO)
        end,
    })

    State.UI.SwimToggle = tabTAS:Toggle({
        Title = "TAS Swim Mode",
        Desc = "Simulates being in water. Hotkey: " .. CONFIG.SWIM_TOGGLE_KEY.Name,
        Value = State.SwimEnabled,
        Callback = function(enabled)
            State.SwimEnabled = enabled
            updateMobileHudVisuals()
            showAlert("TAS Swim Mode " .. (enabled and "Enabled" or "Disabled"), CONFIG.ALERT_COLORS.INFO)
        end,
    })

    -- == Visuals Tab ==
    tabVisuals:Toggle({
        Title = "Fullbright",
        Desc = "Removes dark lighting and fog for better visibility.",
        Value = State.Fullbright,
        Callback = function(enabled)
            State.Fullbright = enabled
            applyFullbright(enabled)
        end,
    })

    tabVisuals:Slider({
        Title = "Camera FOV",
        Desc = "Adjusts field of view (default 70).",
        Step = 1,
        Value = { Min = 50, Max = 120, Default = State.CameraFOV },
        Callback = function(v)
            State.CameraFOV = v
            if Workspace.CurrentCamera then
                Workspace.CurrentCamera.FieldOfView = v
            end
        end,
    })

    tabVisuals:Slider({
        Title = "Max Camera Zoom",
        Desc = "Zoom out further to preview maps.",
        Step = 10,
        Value = { Min = 50, Max = 1000, Default = State.MaxZoom },
        Callback = function(v)
            State.MaxZoom = v
            LocalPlayer.CameraMaxZoomDistance = v
        end,
    })

    tabVisuals:Button({
        Title = "FPS Boost (Low-GFX)",
        Desc = "Disables local particles, trails, and beams to reduce lag.",
        Callback = function()
            local count = 0
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke") or obj:IsA("Fire") then
                    obj.Enabled = false
                    count += 1
                end
            end
            showAlert(("FPS Boost applied (%d effects disabled)."):format(count), CONFIG.ALERT_COLORS.SUCCESS)
        end,
    })

    if State.Fullbright then applyFullbright(true) end
    if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = State.CameraFOV end
    LocalPlayer.CameraMaxZoomDistance = State.MaxZoom

    -- == Audio Tab ==
    local okScan, audioValues = pcall(scanAudioFiles)
    if not okScan then audioValues = { "None" } end
    if not table.find(audioValues, State.CustomAudioFile) then
        State.CustomAudioFile = "None"
    end

    tabAudio:Toggle({
        Title = "Custom Map Audio",
        Desc = "Replaces the map music with the selected file when a map starts.",
        Value = State.CustomAudioEnabled,
        Callback = function(enabled)
            State.CustomAudioEnabled = enabled
            refreshMapAudio()
        end,
    })

    local audioDropdown = tabAudio:Dropdown({
        Title = "Audio File (.mp3 / .ogg)",
        Desc = "Put files in Flood-GUI/audio/ or download one below.",
        Values = audioValues,
        Value = State.CustomAudioFile,
        Callback = function(fileName)
            State.CustomAudioFile = fileName
            refreshMapAudio()
        end,
    })

    tabAudio:Slider({
        Title = "Volume",
        Step = 0.05,
        Value = { Min = 0, Max = 1, Default = State.CustomAudioVolume },
        Callback = function(v) State.CustomAudioVolume = v end,
    })

    tabAudio:Button({
        Title = "Refresh Audio Folder",
        Desc = "Rescans Flood-GUI/audio/ for .mp3 and .ogg files.",
        Callback = function()
            local updated = scanAudioFiles()
            if audioDropdown and audioDropdown.Refresh then
                audioDropdown:Refresh(updated)
            end
            showAlert(("Found %d audio file(s)."):format(#updated - 1), CONFIG.ALERT_COLORS.INFO)
        end,
    })

    local audioUrl = ""
    tabAudio:Input({
        Title = "Audio URL",
        Placeholder = "https://example.com/song.mp3",
        Callback = function(text) audioUrl = text end,
    })

    tabAudio:Button({
        Title = "Download To Audio Folder",
        Desc = "Direct links to .mp3 or .ogg files only.",
        Callback = function()
            task.spawn(function()
                local fileName, err = downloadAudio(audioUrl)
                if not fileName then
                    showAlert(err, CONFIG.ALERT_COLORS.ERROR)
                    return
                end
                local updated = scanAudioFiles()
                if audioDropdown and audioDropdown.Refresh then
                    audioDropdown:Refresh(updated)
                end
                showAlert("Saved " .. fileName, CONFIG.ALERT_COLORS.SUCCESS)
            end)
        end,
    })

    tabAudio:Button({
        Title = "Apply To Current Map",
        Callback = function()
            if not State.CustomAudioEnabled or State.CustomAudioFile == "None" then
                showAlert("Turn on Custom Map Audio and pick a file first.", CONFIG.ALERT_COLORS.WARNING)
                return
            end
            refreshMapAudio()
        end,
    })

    -- == Stats Tab ==
    local statsParagraph = tabStats:Paragraph({
        Title = "Session Statistics",
        Desc = "Collecting initial values...",
    })

    task.spawn(function()
        local startTime = os.time()

        local function findAmountLabel(currencyName)
            local menu = PlayerGui:FindFirstChild("MenuGui", true)
            local shop = menu and menu:FindFirstChild("Shop", true)
            local currencies = shop and shop:FindFirstChild("Currencies", true)
            local currency = currencies and currencies:FindFirstChild(currencyName, true)
            return currency and currency:FindFirstChild("Amount", true)
        end

        local function readAmount(label, fallback)
            if not label or not label.Parent or not label:IsA("TextLabel") then return fallback end
            return tonumber((label.Text:gsub(",", ""))) or fallback
        end

        local coinsLabel = findAmountLabel("Coins")
        local gemsLabel = findAmountLabel("Gems")
        local startCoins = readAmount(coinsLabel, 0)
        local startGems = readAmount(gemsLabel, 0)

        while task.wait(1) do
            if Session.Cancelled then break end
            if not (coinsLabel and coinsLabel.Parent) then coinsLabel = findAmountLabel("Coins") end
            if not (gemsLabel and gemsLabel.Parent) then gemsLabel = findAmountLabel("Gems") end
            local curCoins = readAmount(coinsLabel, startCoins)
            local curGems = readAmount(gemsLabel, startGems)
            local elapsed = os.time() - startTime
            local h = math.floor(elapsed / 3600)
            local m = math.floor((elapsed % 3600) / 60)
            local s = elapsed % 60

            local activeMap = Multiplayer:FindFirstChild("Map")
            local mapSettings = activeMap and activeMap:FindFirstChild("Settings")
            local mapTitle = mapSettings and mapSettings:GetAttribute("MapName") or "Lobby / Waiting"

            pcall(function()
                statsParagraph:SetDesc(table.concat({
                    ("Session Time: %02d:%02d:%02d"):format(h, m, s),
                    ("Current Map: %s"):format(tostring(mapTitle)),
                    ("Coins Earned: +%d"):format(math.floor(math.max(0, curCoins - startCoins))),
                    ("Gems Earned: +%d"):format(math.floor(math.max(0, curGems - startGems))),
                    ("Total Maps Indexed: %d"):format(#State.Maps),
                }, "\n"))
            end)
        end
    end)

    -- == Script Hub Tab (ScriptBlox UI Cards + Quick Utilities) ==
    local hubState = {
        Query = "Flood Escape 2",
        ResultCards = {},
    }

    local function clearResultCards()
        for _, card in ipairs(hubState.ResultCards) do
            pcall(function()
                if card.Destroy then
                    card:Destroy()
                elseif card.Frame then
                    card.Frame:Destroy()
                end
            end)
        end
        table.clear(hubState.ResultCards)
    end

    local function createScriptCard(item)
        local title = tostring(item.title or "Untitled Script")
        local gameName = (item.game and item.game.name) or (item.isUniversal and "Universal" or "Unknown Game")
        local keyTag = item.key and "Key Required" or "Keyless"
        local views = tostring(item.views or 0)

        local card = tabScriptHub:Section({
            Title = title,
            Desc = ("%s  •  %s  •  %s views"):format(tostring(gameName), keyTag, views),
            Box = true,
            Opened = true,
        })
        table.insert(hubState.ResultCards, card)

        local execBtn = card:Button({
            Title = "Execute",
            Icon = "play",
            Callback = function()
                if type(item.script) ~= "string" or item.script == "" then
                    showAlert("No script code found for this entry.", CONFIG.ALERT_COLORS.WARNING)
                    return
                end
                task.spawn(function()
                    local fn, compileErr = loadstring(item.script)
                    if not fn then
                        showAlert("Compile error: " .. tostring(compileErr), CONFIG.ALERT_COLORS.ERROR)
                        return
                    end
                    local okRun, runErr = pcall(fn)
                    if not okRun then
                        showAlert("Runtime error: " .. tostring(runErr), CONFIG.ALERT_COLORS.ERROR)
                    else
                        showAlert("Executed: " .. title, CONFIG.ALERT_COLORS.SUCCESS)
                    end
                end)
            end,
        })
        table.insert(hubState.ResultCards, execBtn)

        local copyBtn = card:Button({
            Title = "Copy Script",
            Icon = "copy",
            Callback = function()
                if type(item.script) ~= "string" then return end
                if type(setclipboard) == "function" then
                    pcall(setclipboard, item.script)
                    showAlert("Copied: " .. title, CONFIG.ALERT_COLORS.SUCCESS)
                else
                    showAlert("Clipboard not supported by your executor.", CONFIG.ALERT_COLORS.WARNING)
                end
            end,
        })
        table.insert(hubState.ResultCards, copyBtn)
    end

    tabScriptHub:Input({
        Title = "Search ScriptBlox",
        Placeholder = "Flood Escape 2, Universal, Admin...",
        Value = hubState.Query,
        Callback = function(text) hubState.Query = text end,
    })

    tabScriptHub:Button({
        Title = "Search Scripts",
        Icon = "search",
        Desc = "Fetches up to 10 free scripts from ScriptBlox as cards.",
        Callback = function()
            local q = tostring(hubState.Query or ""):gsub("^%s*(.-)%s*$", "%1")
            if q == "" then
                showAlert("Enter a search query first.", CONFIG.ALERT_COLORS.WARNING)
                return
            end

            showAlert("Searching ScriptBlox for '" .. q .. "'...", CONFIG.ALERT_COLORS.INFO, 2)
            task.spawn(function()
                local url = ("https://scriptblox.com/api/script/search?q=%s&max=10&mode=free&page=1"):format(
                    HttpService:UrlEncode(q)
                )
                local raw = safeHttpGet(url)
                if not raw then
                    showAlert("ScriptBlox request failed.", CONFIG.ALERT_COLORS.ERROR)
                    return
                end

                local okDecode, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
                local scripts = okDecode and decoded and decoded.result and decoded.result.scripts
                clearResultCards()

                if type(scripts) ~= "table" or #scripts == 0 then
                    showAlert("No scripts found for '" .. q .. "'.", CONFIG.ALERT_COLORS.WARNING)
                    return
                end

                for _, item in ipairs(scripts) do
                    createScriptCard(item)
                end
                showAlert(("Loaded %d script cards."):format(#scripts), CONFIG.ALERT_COLORS.SUCCESS)
            end)
        end,
    })

    local quickSection = tabScriptHub:Section({
        Title = "Quick Utilities",
        Box = true,
        Opened = false,
    })

    local quickScripts = {
        { Title = "Infinite Yield", Desc = "Universal admin commands", Url = "https://raw.githubusercontent.com/edgeiy/infiniteyield/master/source" },
        { Title = "Dex Explorer", Desc = "Inspect game hierarchy", Url = "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua" },
        { Title = "SimpleSpy", Desc = "RemoteEvent / RemoteFunction logger", Url = "https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua" },
    }
    for _, item in ipairs(quickScripts) do
        quickSection:Button({
            Title = item.Title,
            Desc = item.Desc,
            Callback = function()
                task.spawn(runExternalScript, item.Url, item.Title)
            end,
        })
    end

    quickSection:Input({
        Title = "Custom Script URL",
        Placeholder = "https://raw.githubusercontent.com/...",
        Callback = function(text) State.CustomScriptURL = text end,
    })

    quickSection:Button({
        Title = "Execute Custom URL",
        Callback = function()
            if State.CustomScriptURL == "" then
                showAlert("Enter a script URL first.", CONFIG.ALERT_COLORS.WARNING)
                return
            end
            task.spawn(runExternalScript, State.CustomScriptURL, "Custom Script")
        end,
    })

    -- == Other Tab (UI Customization, Alerts, Fonts & General) ==
    local uiSection = tabOther:Section({
        Title = "UI Customization",
        Box = true,
        Opened = true,
    })

    local function applyCustomColors()
        pcall(function()
            WindUI:AddTheme({
                Name = "Custom",
                Accent = State.CustomAccent,
                Dialog = "#0C1422",
                Outline = State.CustomAccent,
                Text = "#F0F9FF",
                Placeholder = "#94A3B8",
                Background = State.CustomBackground,
                Button = "#132238",
                Icon = State.CustomAccent,
            })
            WindUI:SetTheme("Custom")
            State.ThemeName = "Custom"
        end)
    end

    uiSection:Dropdown({
        Title = "Theme Preset",
        Values = { "Abyssal Cyan", "Crimson Void", "Emerald Flux", "Midnight Purple", "Sunset Gold", "Dark", "Light", "Custom" },
        Value = State.ThemeName,
        Callback = function(themeName)
            State.ThemeName = themeName
            pcall(function() WindUI:SetTheme(themeName) end)
        end,
    })

    uiSection:Colorpicker({
        Title = "Custom Accent Color",
        Default = Color3.fromHex(State.CustomAccent),
        Callback = function(color)
            State.CustomAccent = "#" .. color:ToHex()
            applyCustomColors()
        end,
    })

    uiSection:Colorpicker({
        Title = "Custom Background Color",
        Default = Color3.fromHex(State.CustomBackground),
        Callback = function(color)
            State.CustomBackground = "#" .. color:ToHex()
            applyCustomColors()
        end,
    })

    uiSection:Slider({
        Title = "UI Scale",
        Step = 0.05,
        Value = { Min = 0.75, Max = 1.30, Default = State.UIScale },
        Callback = function(v)
            State.UIScale = v
            if State.UI.MainScale then
                State.UI.MainScale.Scale = v
            end
        end,
    })

    uiSection:Toggle({
        Title = "Glass Transparency",
        Value = State.GlassTransparency,
        Callback = function(enabled)
            State.GlassTransparency = enabled
            pcall(function() Window:ToggleTransparency(enabled) end)
        end,
    })

    local fontValues = scanInstalledFontFiles()
    local fontDropdown = uiSection:Dropdown({
        Title = "System Font (.ttf / .otf)",
        Desc = "Drop .ttf or .otf files into Flood-GUI/fonts/",
        Values = fontValues,
        Value = table.find(fontValues, State.AlertFont) and State.AlertFont or fontValues[1],
        Callback = function(fontName)
            State.AlertFont = fontName
            spawnCustomAlert("Font set to: " .. fontName, Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Button({
        Title = "Refresh Font Folder",
        Desc = "Rescans Flood-GUI/fonts/ for .ttf/.otf files.",
        Callback = function()
            local updated = scanInstalledFontFiles()
            if fontDropdown and fontDropdown.Refresh then
                fontDropdown:Refresh(updated)
            end
            spawnCustomAlert(("Found %d custom font(s)."):format(math.max(0, #updated - 1)), Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Dropdown({
        Title = "Alert Animation Style",
        Values = {
            "Wave Pulse",
            "Cyber Glitch",
            "Ripple Shockwave",
            "Elastic Bounce",
            "Slide Drop",
            "Typewriter",
            "Shake Impact",
            "Rotate Pop",
            "Expand Bar",
            "Vertical Curtain",
            "Rainbow Shimmer",
        },
        Value = State.AlertAnimation,
        Callback = function(v)
            State.AlertAnimation = v
            spawnCustomAlert("Animation: " .. v, Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Dropdown({
        Title = "Alert Tween Easing",
        Values = { "Back", "Elastic", "Bounce", "Quint", "Exponential", "Sine" },
        Value = State.AlertEasing,
        Callback = function(v)
            State.AlertEasing = v
            spawnCustomAlert("Easing: " .. v, Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Dropdown({
        Title = "Alert Position",
        Values = { "Top", "Bottom", "TopRight" },
        Value = State.AlertPosition,
        Callback = function(v)
            State.AlertPosition = v
            spawnCustomAlert("Position: " .. v, Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Slider({
        Title = "Alert Duration (s)",
        Step = 0.5,
        Value = { Min = 1.5, Max = 8, Default = State.AlertDuration },
        Callback = function(v) State.AlertDuration = v end,
    })

    uiSection:Toggle({
        Title = "Custom Animated Alerts",
        Value = State.CustomAlertsEnabled,
        Callback = function(enabled) State.CustomAlertsEnabled = enabled end,
    })

    uiSection:Toggle({
        Title = "Mirror FE2 Server Alerts",
        Desc = "Shows game Remote.Alert messages in the custom Alert UI.",
        Value = State.ListenFE2Alerts,
        Callback = function(enabled) State.ListenFE2Alerts = enabled end,
    })

    uiSection:Button({
        Title = "Test Alert Animation",
        Callback = function()
            spawnCustomAlert("Flood GUI • " .. tostring(State.AlertAnimation), Color3.fromHex(State.CustomAccent))
        end,
    })

    uiSection:Button({
        Title = "Save UI Preferences",
        Desc = "Saves theme, colors, font, alert style, scale, and visuals to Flood-GUI/config.json.",
        Callback = function()
            if type(writefile) ~= "function" then
                showAlert("Executor does not support writefile.", CONFIG.ALERT_COLORS.WARNING)
                return
            end
            if type(isfolder) == "function" and not isfolder(CONFIG.FILES_FOLDER) then
                pcall(makefolder, CONFIG.FILES_FOLDER)
            end
            local payload = HttpService:JSONEncode({
                ThemeName = State.ThemeName,
                CustomAccent = State.CustomAccent,
                CustomBackground = State.CustomBackground,
                UIScale = State.UIScale,
                CameraFOV = State.CameraFOV,
                MaxZoom = State.MaxZoom,
                Fullbright = State.Fullbright,
                Notifications = State.Notifications,
                GlassTransparency = State.GlassTransparency,
                AlertFont = State.AlertFont,
                CustomAlertsEnabled = State.CustomAlertsEnabled,
                ListenFE2Alerts = State.ListenFE2Alerts,
                AlertAnimation = State.AlertAnimation,
                AlertEasing = State.AlertEasing,
                AlertPosition = State.AlertPosition,
                AlertDuration = State.AlertDuration,
                CustomAudioEnabled = State.CustomAudioEnabled,
                CustomAudioFile = State.CustomAudioFile,
                CustomAudioVolume = State.CustomAudioVolume,
            })
            local okSave = pcall(writefile, CONFIG.CONFIG_FILE, payload)
            showAlert(okSave and "Preferences saved!" or "Failed to save preferences.", okSave and CONFIG.ALERT_COLORS.SUCCESS or CONFIG.ALERT_COLORS.ERROR)
        end,
    })

    tabOther:Keybind({
        Title = "UI Toggle Keybind",
        Value = CONFIG.TOGGLE_UI_KEY.Name,
        Callback = function(keyName)
            local name = typeof(keyName) == "EnumItem" and keyName.Name or tostring(keyName)
            local okKey, keyCode = pcall(function() return Enum.KeyCode[name] end)
            if okKey and keyCode and Window.SetToggleKey then
                Window:SetToggleKey(keyCode)
            end
        end,
    })

    tabOther:Toggle({
        Title = "Notifications",
        Value = State.Notifications,
        Callback = function(enabled) State.Notifications = enabled end,
    })

    tabOther:Toggle({
        Title = "Anti-AFK",
        Value = State.AntiAFK,
        Callback = function(enabled) State.AntiAFK = enabled end,
    })

    tabOther:Toggle({
        Title = "Auto-Leave",
        Desc = "Leaves automatically if another player joins.",
        Value = State.AutoLeave,
        Callback = function(enabled) State.AutoLeave = enabled end,
    })

    tabOther:Button({
        Title = "Rejoin Server",
        Callback = function()
            showAlert("Attempting to rejoin...", CONFIG.ALERT_COLORS.INFO)
            local okTp, errTp = pcall(TeleportService.Teleport, TeleportService, game.PlaceId, LocalPlayer)
            if not okTp then showAlert("Rejoin failed: " .. tostring(errTp), CONFIG.ALERT_COLORS.ERROR) end
        end,
    })

    tabOther:Button({
        Title = "Unload Flood GUI",
        Desc = "Stops all loops, restores character/visuals, and closes UI.",
        Callback = function() Session.Cleanup() end,
    })

    -- == Credits Tab ==
    tabCredits:Paragraph({
        Title = "Flood GUI v3+ (WindUI)",
        Desc = table.concat({
            "TAS Record/Playback: Voiz#5668 & Tomato",
            "Reverse Engineering / Base GUI: Tomato",
            "Stat Tracker Concept & Misc: Moz",
            "UI Library: Footagesus (WindUI)",
        }, "\n"),
    })

    tabCredits:Button({
        Title = "Copy Support Server Invite",
        Desc = CONFIG.DISCORD_INVITE,
        Callback = function()
            if type(setclipboard) == "function" then
                pcall(setclipboard, CONFIG.DISCORD_INVITE)
                showAlert("Discord invite copied to clipboard!", CONFIG.ALERT_COLORS.SUCCESS)
            else
                showAlert(CONFIG.DISCORD_INVITE, CONFIG.ALERT_COLORS.INFO)
            end
        end,
    })

    if State.MobileTASHud then
        createMobileTASHud()
    end

    task.delay(0.6, function()
        State.SuppressAlerts = false
    end)
end

local function installSwimHook()
    local env = getgenv()
    if env.FloodGUI_IndexHooked then return end
    if type(hookmetamethod) ~= "function" or type(checkcaller) ~= "function" then return end
    env.FloodGUI_IndexHooked = true

    local oldIndex
    local wrap = type(newcclosure) == "function" and newcclosure or function(fn) return fn end
    local ok = pcall(function()
        oldIndex = hookmetamethod(game, "__index", wrap(function(self, index)
            if index == "Position" then
                local current = getgenv().FloodGUISession
                local spoofRoot = current and not current.Cancelled and current.SpoofRoot
                if spoofRoot and self == spoofRoot and not checkcaller() then
                    local okCaller, caller = pcall(getcallingscript)
                    local fromCamera = okCaller and typeof(caller) == "Instance"
                        and (caller.Name == "PlayerModule" or caller:FindFirstAncestor("PlayerModule") ~= nil)
                    if not fromCamera then
                        return Vector3.new(-23, -153, 0)
                    end
                end
            end
            return oldIndex(self, index)
        end))
    end)
    if not ok then
        env.FloodGUI_IndexHooked = nil
    end
end

-- // Event Handlers & Background Loops //
local function setupEventHandlers()
    if VirtualUser then
        TrackConnection(LocalPlayer.Idled:Connect(function()
            if Session.Cancelled or not State.AntiAFK then return end
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end))
    end

    if AlertRemote and AlertRemote:IsA("RemoteEvent") then
        TrackConnection(AlertRemote.OnClientEvent:Connect(function(msg, color, duration)
            if Session.Cancelled or not State.ListenFE2Alerts then return end
            if type(msg) == "string" and msg ~= "" then
                task.spawn(spawnCustomAlert, msg, color, duration)
            end
        end))
    end

    local lastLightingPass = 0

    TrackConnection(RunService.Heartbeat:Connect(function()
        if Session.Cancelled then return end

        if State.SwimEnabled then
            installSwimHook()
            local liveChar = LocalPlayer.Character
            Session.SpoofRoot = liveChar and liveChar:FindFirstChild("HumanoidRootPart") or nil
        else
            Session.SpoofRoot = nil
        end

        if getgenv().IsTASPlaying or getgenv().TAS_Active then return end

        if State.Fullbright then
            local now = os.clock()
            if now - lastLightingPass >= 0.5 then
                lastLightingPass = now
                applyFullbright(true)
            end
        end

        if State.Noclip and not State.CurrentlyFarming then
            applyNoclip(true)
        end

        local _, root, hum = getCharParts()
        if not hum then return end

        if State.MovementOverrides and hum.WalkSpeed > 0 then
            setOverride(hum, "WalkSpeed", State.WalkSpeed)
            setOverride(hum, "UseJumpPower", true)
            setOverride(hum, "JumpPower", State.JumpPower)
        elseif not State.MovementOverrides then
            restoreOverride(hum, "WalkSpeed")
            restoreOverride(hum, "JumpPower")
            restoreOverride(hum, "UseJumpPower")
        end

        if State.GodMode and not State.ResettingCharacter and not State.ResettingForDifficulty then
            if hum.Health > 0 and hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
        end

        if State.FreezeEnabled and root then
            root.Anchored = true
        end

        if State.FlyEnabled and root then
            local cam = Workspace.CurrentCamera
            if cam then
                hum.PlatformStand = true
                local bv = root:FindFirstChild("FloodGUI_FlyVel") or Instance.new("BodyVelocity")
                bv.Name = "FloodGUI_FlyVel"
                bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
                if bv.Parent ~= root then bv.Parent = root end
                local moveDir = hum.MoveDirection
                if moveDir.Magnitude > 0.05 then
                    local camLook = cam.CFrame.LookVector
                    bv.Velocity = (moveDir + Vector3.new(0, camLook.Y * 0.85, 0)).Unit * State.FlySpeed
                else
                    bv.Velocity = Vector3.zero
                end
            end
        end
    end))

    TrackConnection(UserInputService.JumpRequest:Connect(function()
        if Session.Cancelled or not State.AirJump or getgenv().IsTASPlaying or getgenv().TAS_Active then return end
        local _, root, hum = getCharParts()
        if hum and root and hum:GetState() == Enum.HumanoidStateType.Freefall then
            local vel = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(vel.X, State.JumpPower * 0.8, vel.Z)
        end
    end))

    TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if Session.Cancelled or gameProcessed then return end
        if input.KeyCode == CONFIG.INFINITE_AIR_KEY and State.UI.GodModeToggle then
            State.UI.GodModeToggle:Set(not State.GodMode)
        elseif input.KeyCode == CONFIG.NOCLIP_KEY and State.UI.NoclipToggle then
            State.UI.NoclipToggle:Set(not State.Noclip)
        elseif input.KeyCode == CONFIG.AIR_JUMP_KEY and State.UI.AirJumpToggle then
            State.UI.AirJumpToggle:Set(not State.AirJump)
        elseif input.KeyCode == CONFIG.SWIM_TOGGLE_KEY and State.UI.SwimToggle then
            State.UI.SwimToggle:Set(not State.SwimEnabled)
        end
    end))

    TrackConnection(Players.PlayerAdded:Connect(function(player)
        if not Session.Cancelled and State.AutoLeave and player ~= LocalPlayer then
            showAlert(("Player '%s' joined. Auto-leaving."):format(player.Name), CONFIG.ALERT_COLORS.WARNING)
            task.wait(0.5)
            pcall(LocalPlayer.Kick, LocalPlayer, "Flood GUI: Auto-Leave triggered by player joining.")
        end
    end))

    if NewMapVote and UpdMapVote then
        TrackConnection(NewMapVote.OnClientEvent:Connect(function(dataPacket)
            if Session.Cancelled or not State.AutoVote or type(dataPacket) ~= "table" or not dataPacket.mapData then return end
            local key = getSessionKey()
            if not key then return end
            local bestMap = dataPacket.mapData[1]
            if bestMap and bestMap.ID then
                local cost = 0
                if State.AllowPaidVotes and State.MaxVoteCost > 0 then
                    cost = math.min(tonumber(bestMap.cost) or 0, State.MaxVoteCost)
                end
                pcall(UpdMapVote.FireServer, UpdMapVote, key, bestMap.ID, cost)
            end
        end))
    end

    TrackConnection(Multiplayer.ChildAdded:Connect(processMap))
    local existingMap = Multiplayer:FindFirstChild("NewMap") or Multiplayer:FindFirstChild("Map")
    if existingMap then
        task.spawn(processMap, existingMap)
    end

    TrackConnection(LocalPlayer.CharacterAdded:Connect(function(char)
        State.ResettingForDifficulty = false
        if Session.Cancelled then return end
        if State.NoRagdollEnabled and char:WaitForChild("Humanoid", 10) then
            applyNoRagdoll(true)
        end
    end))
end

local function startBackgroundLoops()
    -- Original v3 TAS Auto-Play Loop (uses pre-compiled cache if available)
    task.spawn(function()
        while task.wait(1) do
            if Session.Cancelled then break end
            if State.AutoPlayEnabled then
                local connections = getgenv().TASConnections
                local isRunning = (connections and #connections > 0) or getgenv().IsTASPlaying or getgenv().TAS_Active

                if not isRunning then
                    local taskFunc = State.CachedTASPlayer
                    if not taskFunc then
                        local playerSource = safeHttpGet(CONFIG.TAS_PLAYER_URL)
                        if playerSource then
                            local compiled, err = loadstring(playerSource)
                            if compiled then
                                taskFunc = compiled
                                State.CachedTASPlayer = compiled
                            else
                                warn("Error loading TAS script:", err)
                            end
                        else
                            warn("Failed to download TAS player script.")
                        end
                    end

                    if taskFunc then
                        task.spawn(taskFunc)
                    end
                    task.wait(3)
                end
            end
        end
    end)

    -- Auto-Join Lift Loop
    task.spawn(function()
        local lastLiftFire = -math.huge
        while task.wait(0.25) do
            if Session.Cancelled then break end
            if AddedWaiting and State.AutoJoinLift and (State.AutoFarm or State.AutoPlayEnabled) and not getgenv().TAS_Active then
                local _, root, hum = getCharParts()
                local now = os.clock()
                if root and hum and hum.Health > 0 and not checkZone("InLift") and not checkZone("InGame") and (now - lastLiftFire >= 0.5) then
                    lastLiftFire = now
                    pcall(AddedWaiting.FireServer, AddedWaiting)
                end
            end
        end
    end)

    -- Auto-Rebirth Loop
    task.spawn(function()
        local lastRebirth = -math.huge
        while task.wait(1) do
            if Session.Cancelled then break end
            if ReqRebirth and State.AutoRebirth and not State.CurrentlyFarming and not checkZone("InGame") then
                local now = os.clock()
                if now - lastRebirth >= State.RebirthInterval then
                    local key = getSessionKey()
                    if key then
                        pcall(ReqRebirth.FireServer, ReqRebirth, key)
                        showAlert("Attempted Auto Rebirth", CONFIG.ALERT_COLORS.SUCCESS)
                    end
                    lastRebirth = now
                end
            end
        end
    end)
end

-- // Real-Progress Loading UI //
local function createLoadingUI()
    local parentGui = PlayerGui
    pcall(function()
        if type(gethui) == "function" then
            parentGui = gethui()
        elseif CoreGui then
            parentGui = CoreGui
        end
    end)

    local gui = Instance.new("ScreenGui")
    gui.Name = "FloodGUI_Loader"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parentGui

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(340, 112)
    card.Position = UDim2.new(0.5, -170, 0.5, -56)
    card.BackgroundColor3 = Color3.fromHex("#070B14")
    card.BackgroundTransparency = 0.08
    card.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromHex("#00D4FF")
    stroke.Thickness = 1.5
    stroke.Transparency = 0.2
    stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -80, 0, 24)
    title.Position = UDim2.fromOffset(12, 12)
    title.BackgroundTransparency = 1
    title.Text = CONFIG.SCRIPT_VERSION_NAME
    title.TextColor3 = Color3.fromHex("#F0F9FF")
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local pct = Instance.new("TextLabel")
    pct.Size = UDim2.fromOffset(60, 18)
    pct.Position = UDim2.new(1, -72, 0, 14)
    pct.BackgroundTransparency = 1
    pct.Text = "0%"
    pct.TextColor3 = Color3.fromHex("#38BDF8")
    pct.Font = Enum.Font.GothamSemibold
    pct.TextSize = 12
    pct.TextXAlignment = Enum.TextXAlignment.Right
    pct.Parent = card

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -24, 0, 18)
    status.Position = UDim2.fromOffset(12, 40)
    status.BackgroundTransparency = 1
    status.Text = "Starting..."
    status.TextColor3 = Color3.fromHex("#7DD3FC")
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextTruncate = Enum.TextTruncate.AtEnd
    status.Parent = card

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -24, 0, 8)
    track.Position = UDim2.fromOffset(12, 74)
    track.BackgroundColor3 = Color3.fromHex("#132238")
    track.BorderSizePixel = 0
    track.Parent = card

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromHex("#00D4FF")
    fill.BorderSizePixel = 0
    fill.Parent = track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local loader = {}
    local lastPct = 0

    function loader.set(progress, text)
        local clamped = math.clamp(progress, lastPct, 1)
        lastPct = clamped
        status.Text = tostring(text)
        pct.Text = string.format("%d%%", math.floor(clamped * 100))
        TweenService:Create(
            fill,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = UDim2.new(clamped, 0, 1, 0) }
        ):Play()
        RunService.Heartbeat:Wait()
    end

    function loader.close()
        if not gui.Parent then return end
        local fade = TweenService:Create(
            card,
            TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { BackgroundTransparency = 1 }
        )
        TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
        TweenService:Create(title, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
        TweenService:Create(status, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
        TweenService:Create(pct, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
        TweenService:Create(track, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(fill, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        fade:Play()
        task.wait(0.3)
        pcall(function() gui:Destroy() end)
    end

    return loader
end

-- // Main Execution //
local function runStep(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        warn(("Flood GUI: %s failed: %s"):format(label, tostring(err)))
    end
    return ok
end

local function main()
    local loader = createLoadingUI()

    local ok, err = pcall(function()
        loader.set(0.03, "Preparing Flood-GUI/fonts & preferences...")
        runStep("fonts folder", ensureFontsFolder)
        runStep("saved config", loadSavedConfig)

        loader.set(0.07, "Loading FE2Library...")
        runStep("FE2Library", loadFE2Library)

        runStep("map index", populateMapsReal, function(done, total, msg)
            local frac = 0.10 + (0.32 * (done / total))
            loader.set(frac, msg)
        end)

        loader.set(0.45, "Disabling anti-exploit & fetching passkey...")
        runStep("anti-exploit", disableAntiExploit)
        runStep("passkey", getSessionKey)

        initializeUI(loader.set)

        loader.set(0.84, "Preloading TAS player...")
        runStep("TAS preload", function()
            local tasSrc = safeHttpGet(CONFIG.TAS_PLAYER_URL)
            if tasSrc then
                local compiled = loadstring(tasSrc)
                if compiled then
                    State.CachedTASPlayer = compiled
                end
            end
        end)

        loader.set(0.94, "Connecting event handlers & loops...")
        setupEventHandlers()
        startBackgroundLoops()

        loader.set(1.0, "Loaded!")
        task.wait(0.15)
    end)

    loader.close()

    if not ok then
        error(err)
    end

    checkBuildVersion()
    State.IsLoaded = true
    if State.DebugMode then
        showAlert(CONFIG.SCRIPT_VERSION_NAME .. " loaded in Debug Mode!", CONFIG.ALERT_COLORS.DEBUG)
    end
end

-- // Key System //
local function normalizeKey(text)
    return (tostring(text or ""):gsub("%s+", ""))
end

local function isValidKey(text)
    local entered = normalizeKey(text)
    if entered == "" then return false end
    for _, key in ipairs(CONFIG.KEY_SYSTEM.KEYS) do
        if entered == normalizeKey(key) then
            return true
        end
    end
    return false
end

local function loadSavedKey()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
    local ok, saved = pcall(function()
        if isfile(CONFIG.KEY_SYSTEM.SAVE_FILE) then
            return readfile(CONFIG.KEY_SYSTEM.SAVE_FILE)
        end
    end)
    return ok and saved or nil
end

local function saveKey(text)
    if type(writefile) ~= "function" then return end
    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG.FILES_FOLDER) then
        pcall(makefolder, CONFIG.FILES_FOLDER)
    end
    pcall(writefile, CONFIG.KEY_SYSTEM.SAVE_FILE, normalizeKey(text))
end

local function promptForKey()
    local function make(class, props, parent)
        local inst = Instance.new(class)
        for prop, value in pairs(props) do
            inst[prop] = value
        end
        inst.Parent = parent
        return inst
    end

    local parentGui = PlayerGui
    pcall(function()
        if type(gethui) == "function" then
            parentGui = gethui()
        elseif CoreGui then
            parentGui = CoreGui
        end
    end)

    local accent = Color3.fromRGB(0, 212, 255)
    local gui = make("ScreenGui", {
        Name = "FloodGUI_KeySystem",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parentGui)
    State.KeyGui = gui

    local frame = make("Frame", {
        Size = UDim2.fromOffset(340, 190),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(18, 20, 26),
        BorderSizePixel = 0,
        Active = true,
        Draggable = true,
    }, gui)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
    make("UIStroke", { Color = accent, Thickness = 1.2, Transparency = 0.5 }, frame)

    make("TextLabel", {
        Text = CONFIG.SCRIPT_VERSION_NAME,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextColor3 = accent,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 12),
        Size = UDim2.new(1, -56, 0, 24),
    }, frame)

    make("TextLabel", {
        Text = "Enter your key to continue",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(160, 165, 178),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 38),
        Size = UDim2.new(1, -32, 0, 18),
    }, frame)

    local closeButton = make("TextButton", {
        Text = "X",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = Color3.fromRGB(200, 205, 215),
        BackgroundColor3 = Color3.fromRGB(34, 37, 46),
        BorderSizePixel = 0,
        Position = UDim2.new(1, -36, 0, 10),
        Size = UDim2.fromOffset(26, 26),
    }, frame)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, closeButton)

    local box = make("TextBox", {
        Text = "",
        PlaceholderText = "Enter key",
        PlaceholderColor3 = Color3.fromRGB(110, 115, 128),
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        BackgroundColor3 = Color3.fromRGB(28, 31, 40),
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 64),
        Size = UDim2.new(1, -32, 0, 36),
    }, frame)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, box)

    local status = make("TextLabel", {
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = CONFIG.ALERT_COLORS.ERROR,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 104),
        Size = UDim2.new(1, -32, 0, 18),
    }, frame)

    local linkText = CONFIG.KEY_SYSTEM.KEY_LINK
    local hasLink = type(linkText) == "string" and linkText ~= ""

    local submit = make("TextButton", {
        Text = "Submit",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = Color3.fromRGB(10, 12, 16),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 130),
        Size = hasLink and UDim2.new(0.5, -20, 0, 34) or UDim2.new(1, -32, 0, 34),
    }, frame)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, submit)

    local getKey
    if hasLink then
        getKey = make("TextButton", {
            Text = "Get Key",
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            TextColor3 = Color3.new(1, 1, 1),
            BackgroundColor3 = Color3.fromRGB(34, 37, 46),
            BorderSizePixel = 0,
            Position = UDim2.new(0.5, 4, 0, 130),
            Size = UDim2.new(0.5, -20, 0, 34),
        }, frame)
        make("UICorner", { CornerRadius = UDim.new(0, 6) }, getKey)
    end

    local result = nil

    local function submitKey()
        if result ~= nil then return end
        if isValidKey(box.Text) then
            saveKey(box.Text)
            status.TextColor3 = CONFIG.ALERT_COLORS.SUCCESS
            status.Text = "Key accepted"
            result = true
        else
            status.TextColor3 = CONFIG.ALERT_COLORS.ERROR
            status.Text = "Invalid key, try again"
        end
    end

    submit.Activated:Connect(submitKey)
    box.FocusLost:Connect(function(enterPressed)
        if enterPressed then submitKey() end
    end)
    closeButton.Activated:Connect(function()
        if result == nil then result = false end
    end)
    if getKey then
        getKey.Activated:Connect(function()
            if type(setclipboard) == "function" then
                pcall(setclipboard, linkText)
                status.TextColor3 = CONFIG.ALERT_COLORS.INFO
                status.Text = "Key link copied to clipboard"
            else
                status.TextColor3 = CONFIG.ALERT_COLORS.WARNING
                status.Text = linkText
            end
        end)
    end

    while result == nil and not Session.Cancelled and gui.Parent do
        task.wait(0.1)
    end
    if result then
        task.wait(0.4)
    end
    pcall(function() gui:Destroy() end)
    State.KeyGui = nil
    return result == true
end

local function passKeySystem()
    if not CONFIG.KEY_SYSTEM.ENABLED then return true end
    local saved = loadSavedKey()
    if saved and isValidKey(saved) then return true end
    return promptForKey()
end

local keyOk, keyPassed = pcall(passKeySystem)
if not keyOk then
    warn("Flood GUI: key system error:", keyPassed)
end
if not keyOk or not keyPassed then
    Session.Cleanup()
    return
end

local ok, err = pcall(main)
if not ok then
    warn("FATAL ERROR during Flood GUI initialization:", err)
    State.SuppressAlerts = false
    showAlert("Flood GUI failed to initialize: " .. tostring(err), CONFIG.ALERT_COLORS.ERROR)
    Session.Cleanup()
end

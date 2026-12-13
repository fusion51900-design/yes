











-- Deathware v2 : ESP + aimbot + silent aim + triggerbot + Rivals unlock-all cosmetics,
-- with a themed tabbed menu (Obsidian / Liquid Glass / Frosted / Neon), a lightweight
-- loading screen, a customizable animated background, and a Visuals tab
-- (lighting / atmosphere, custom skyboxes, 3D weather + audio, bullet tracers, gravity).
-- Menu key: RightShift. Unload key: End. Both rebindable in the Menu tab.
-- Ragebot is a UE-style void-spam controller rebuilt for Deathware:
-- hide/attack cycle, shoot attempts, gun/knife/melee mode, weapon preference.
-- Needs Rivals FighterController + Replication.Fighter.UseItem.
-- Anti Aim spoofs EncodeCameraRotation pitch/yaw and optional floor-hide.
-- Silent aim needs hookmetamethod / getnamecallmethod / checkcaller (executor only).
-- Aim "Mouse" method needs mousemoverel. Triggerbot needs mouse1click (or mouse1press/mouse1release).
-- Cosmetics tab needs Rivals + debug.getconstants/setconstant/getupvalue/setupvalue/getprotos/getproto/info
-- and getthreadidentity/setthreadidentity.

if getgenv and getgenv().ESP_UNLOAD then
    pcall(getgenv().ESP_UNLOAD)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer

-------------------------------------------------------------------- config
local DEFAULTS = {
    TeamCheck   = true,
    MaxDistance = 2000,
    ESP = {
        Enabled          = true,
        Tags             = true,
        RangeTargetsEnabled = true, -- ESP for shooting-range targets
        RangeDummiesEnabled = true, -- ESP for shooting-range bots/dummies
        ViewmodelChamsEnabled = false, -- local held weapon / first-person model
        ItemChamsEnabled = false, -- live grenades and tripmines in the world
        ChamsStyle = "Solid", -- Solid | Wireframe (outline-only)
        ChamsMode = "Legacy", -- Legacy (Highlight) | Glow (Highlight+DepthOccluded glow)
        GlowColor = { 255, 50, 50 },
        FillColor        = { 255, 50, 50 },
        OutlineColor     = { 255, 255, 255 },
        FillTransparency = 0.6,
        TextColor        = { 255, 255, 255 },
        TextSize         = 13,
        Tracers = {
            Enabled   = false,
            Color     = { 255, 255, 255 },
            Thickness = 1,
            Origin    = "Bottom", -- Bottom | Center | Top | Mouse
            To        = "Head",   -- Head | Feet
            Outline   = false,
            OutlineColor = { 0, 0, 0 },
            OutlineThickness = 1,
        },
        -- 2D box-anchored ESP (ported from KHook): independent of the billboard tag.
        Box = {
            Enabled   = false,
            Style     = "Full",    -- Full | Corner
            Fit       = "Dynamic", -- Dynamic (GetBoundingBox) | Static (fixed aspect)
            Color     = { 255, 255, 255 },
            Thickness = 1,
            Fill      = { Enabled = false, Color = { 255, 50, 50 }, Transparency = 0.8 },
        },
        HealthBar  = { Enabled = false, Reactive = true, Color = { 0, 255, 0 } },
        HealthText = { Enabled = false, Color = { 255, 255, 255 } },
        Skeleton   = { Enabled = false, Color = { 255, 255, 255 }, Thickness = 1 },
        HeadMarker = { Enabled = false, Shape = "Circle", Color = { 255, 255, 255 }, Filled = false },
        BoxName    = { Enabled = false, Color = { 255, 255, 255 } }, -- 2D name over the box
        DistanceText = { Enabled = false, Color = { 200, 200, 200 } },
        WeaponText   = { Enabled = false, Color = { 200, 200, 200 } },
        TextOpts = {
            UseDisplayName     = true,
            Case               = "Standard", -- Standard | UPPERCASE | lowercase
            Surround           = "None",     -- None | [] | () | <> | {}
            DistanceScaling    = false,
            DistanceScalingRef = 120,
        },
    },
    Aim = {
        Enabled    = true,
        Key        = "MouseButton2",
        Part       = "Head",
        Priority   = "Cursor", -- Cursor | Health | Distance
        Mode       = "Hold",   -- Hold | Toggle | Always
        Method     = "Camera", -- Camera (rotates the camera) | Mouse (mousemoverel, for games that own the camera)
        FOV        = 180,
        Smooth     = 0.35,     -- 1 = snap; lower = much slower (see smoothAlpha)
        Prediction = 0,        -- seconds of velocity lead
        WallCheck  = true,
        ShowFOV    = true,
        FOVColor   = { 255, 255, 255 },
        TrainingBots = true,    -- aimbot locks training bots
        TrainingTargets = true, -- aimbot locks training targets
        -- KHook aim curve: how the camera travels to the aim point.
        Curve      = "Linear", -- Lock (snap) | Linear | Spring | AI (humanized ease)
        Humanness  = 0,        -- 0-100: jitter + overshoot added to the path
        ReactionTime = 0,      -- seconds to wait after activation before tracking
        SwitchDelay  = 0,      -- seconds a target stays sticky before switching
        TargetLock = {
            Enabled = false,
            Mode    = "AutoLock", -- ToggleLock | AutoLock | ManualOnly
            Key     = "MouseButton3",
        },
        AimPoint = {
            Type             = "Center", -- Center | Surface (closest point on the hitbox)
            SurfaceReduction = 0,        -- % to shrink the hitbox before picking a surface point
            PreserveDepth    = false,    -- keep the part's own depth instead of pulling toward the camera
        },
        Hitboxes = {
            Selection = "ClosestToCrosshair", -- ClosestToCrosshair | Random (weighted)
            Allowed   = { Head = true, UpperTorso = true, LowerTorso = false,
                          LeftHand = false, RightHand = false,
                          LeftFoot = false, RightFoot = false },
            Weights   = { Head = 70, UpperTorso = 30, LowerTorso = 0,
                          LeftHand = 0, RightHand = 0, LeftFoot = 0, RightFoot = 0 },
        },
        FOVCircle = {
            Filled           = false,
            FillColor        = { 255, 255, 255 },
            FillTransparency = 0.85,
            Thickness        = 1.5,
            Animated         = false,
            AnimSpeed        = 90,   -- deg/s
            FollowTarget     = false,
            FollowSpeed      = 20,
            FollowDamper     = 1,
            SnapDistance     = 5,
        },
    },
    Silent = {
        Enabled    = false,
        Part       = "Head",
        Priority   = "Cursor",
        FOV        = 150,
        HitChance  = 100,
        Prediction = 0,
        RequireKey = false,
        WallCheck  = true,
        ShowFOV    = true,
        FOVColor   = { 255, 205, 60 },
        Mouse      = true,
        Raycast    = true,
        Rays       = false,
    },
    Trigger = {
        Enabled    = false,
        RequireKey = false, -- fire on crosshair contact by default; optional key gate remains in the menu
        Source     = "Camera", -- Camera | Mouse
        Part       = "Any",    -- Any | Head | UpperTorso | HumanoidRootPart
        Cooldown   = 80,       -- ms between shots
        Jitter     = 40,       -- ms of extra random delay added on top of cooldown
        ScopeCheck = false,    -- only fire while fully scoped in (off by default: it blocks every shot unscoped)
        ScopeMode  = "FOV",    -- FOV (camera FOV settled at/below ScopeFOV) | Key (scope key held)
        ScopeFOV   = 40,       -- max camera FOV that counts as scoped (use Calibrate)
        ScopeKey   = "MouseButton2",
        ScopeDelay = 200,      -- ms the scope key must be held before it counts (Key mode)
    },
    Ragebot = {
        Enabled = false,
        RequireKey = false,
        HitPart = "Head",
        HitChance = 100,
        FOVRadius = 180,
        MaxDistance = 0,
        WallCheck = false,
        TeamCheck = true,
        ShootDelay = 0.05,
        Prediction = true,
        AlwaysBackstab = false,
        ShootAttempts = 3,
        TargetPriority = "Cursor",
        AutoPriorityVoided = true,
        VoidSpam = false,
        VoidHide = 0.12,
        VoidAttack = 0.25,
        VoidOnReload = true,
        FakePos = false,
        FakePosStay = false,
        FakePosY = 8,
        FakePosHold = 0.1,
        PreferredWeaponEnabled = false,
        PreferredSlots = {},
        SwapWhenEmpty = true,
        RapidFire = true,
    },

    AntiAim = {
        Enabled = false,
        Pitch = "disabled", -- disabled | offset | random | look up | look down | custom
        Yaw = "disabled",   -- disabled | offset | backwards | random | custom
        CustomPitch = 0,
        CustomYaw = 0,
        FloorHide = false,
        FloorHideDepth = 5,
        FloorHideRequireKey = false,
    },
    -- Anti-cheat bypass is built in and always on. It is deliberately NOT
    -- user-configurable: there is no menu tab for it, nothing reads these from
    -- a saved config, and every field is forced back to these values at startup
    -- (see the ACBypass lockdown below the module). Editing them at runtime has
    -- no effect because the enforcer rewrites them.
    ACBypass = {
        Enabled = true,
        SilenceRemotes = true,     -- hook FireServer on AC-related remotes to drop detection packets
        PositionDesync = true,     -- maintain server-side position separately from client visual
        VelocitySpoof = true,      -- normalize velocity to match CFrame deltas (looks like legit physics)
        ConnectionScan = true,     -- scan and disable AC heartbeat/stepped monitoring connections
        ScanInterval = 5,          -- seconds between connection re-scans (AC can re-attach)
    },
    Cosmetics = {
        UnlockAll = false,
        Types = { Skin = true, Wrap = true, Charm = true, Finisher = true, Emote = true },
        -- rarities not listed here (or listed true) are included; extra names found in the
        -- game's library are added at startup
        Rarities = {
            Common = true, Uncommon = true, Rare = true, Epic = true,
            Legendary = true, Mythical = true, Unobtainable = true,
        },
    },
    Visuals = {
        Lighting    = false,
        ClockTime   = 14,
        Brightness  = 2,
        Ambient     = { 90, 95, 110 },
        OutdoorAmbient = { 130, 135, 150 },
        Exposure    = 0,
        FogStart    = 0,
        FogEnd      = 2000,
        FogColor    = { 120, 130, 150 },
        Bloom       = false,
        BloomIntensity = 1.2,
        ColorCorrection = false,
        Saturation  = 0,
        Contrast    = 0,
        Tint        = { 255, 255, 255 },
        Fullbright  = false,
        Sky         = "Off", -- Off | Stars | Dusk | Toxic | Storm | Custom
        -- custom skybox textures, in Bk, Dn, Ft, Lt, Rt, Up order
        SkyCustom   = { "", "", "", "", "", "" },
        Weather     = "Off", -- Off | Rain | Snow | Storm | Blizzard
        WeatherIntensity = 1,
        WeatherSound = true,
        WeatherVolume = 0.5,
        Lightning   = true,
        -- KHook lightning / thunder tuning
        LightningRadiusMin  = 20,   -- min horizontal distance a bolt spawns at
        LightningRadiusMax  = 220,
        LightningGroundDrop = 40,   -- studs below the camera the bolt reaches
        LightningRayLength  = 1000, -- height of the bolt
        LightningJitter     = 30,   -- lateral wander per bolt segment
        LightningInterval   = { 4, 12 }, -- seconds between bolts
        ThunderSpeed        = 340,  -- studs/sec; delays the clap by distance
        ThunderVolumeFloor  = 0.2,
        ThunderFalloff      = 600,  -- distance at which volume reaches the floor
        ThunderPitchMin     = 0.85,
        ThunderPitchMax     = 1.1,
        -- Atmosphere / post-processing (KHook "Camera & Screen")
        Atmosphere  = false,
        AtmoDensity = 0.35,
        AtmoOffset  = 0.25,
        AtmoHaze    = 1.8,
        AtmoGlare   = 0,
        AtmoColor   = { 199, 199, 199 },
        AtmoDecay   = { 106, 112, 125 },
        DepthOfField   = false,
        DofFocus       = 60,
        DofInFocusRadius = 25,
        DofNearIntensity = 0,
        DofFarIntensity  = 0.35,
        SunRays        = false,
        SunRaysIntensity = 0.25,
        SunRaysSpread    = 1,
        Blur           = false,
        BlurSize       = 8,
        -- Shadows / environment
        ShadowOverride = false,
        GlobalShadows  = true,
        ShadowSoftness = 0.2,
        EnvDiffuse     = 1,
        EnvSpecular    = 1,
        Latitude       = 41.7,
        Gravity     = false,
        GravityValue = 196.2,
        BulletTracers = {
            Enabled  = true,
            Color    = { 255, 228, 150 },
            Width    = 0.09,
            Lifetime = 0.2,
            Distance = 900,
        },
    },
    Flickbot = {
        Enabled = false,
        Cooldown = 250,       -- ms between flicks
        FlickDuration = 110,  -- ms of the flick itself
        HitPart = "Head",
        FOV = 180,
        TeamCheck = true,
    },
    Movement = {
        WalkSpeed  = { Enabled = false, Speed = 2 },
        JumpPower  = { Enabled = false, Speed = 2 },
        Flight     = { Enabled = false, Speed = 100 },
        Noclip     = { Enabled = false },
        AutoStrafe = { Enabled = false, Speed = 50 },
        LongJump   = { Enabled = false, Force = 60, UpwardVelocity = 20 },
    },
    -- Combat feedback (KHook port). Hits are detected from the game's own
    -- ClientViewModel.PlayHitmarkerSound call, which only fires for our hits.
    -- Eliminations are that signal correlated with an enemy dying shortly after.
    -- Sound defaults use a bundled client asset so they work with no catalog id.
    PlayerHit = {
        Enabled = false,
        Sound = {
            Enabled    = true,
            HeadId     = "rbxasset://sounds/electronicpingshort.wav",
            HeadVolume = 1.5, HeadPitch = 1.8,
            BodyId     = "rbxasset://sounds/electronicpingshort.wav",
            BodyVolume = 1.2, BodyPitch = 1.2,
            DisableGameSound = false, -- mute the game's own hitmarker sound
        },
        Chams = { Enabled = false, Color = { 255, 255, 255 }, Transparency = 0.4,
                  Duration = 0.35, Material = "Neon" },
        Flash = { Enabled = false, Color = { 255, 60, 60 }, Duration = 0.18 },
        Notification = { Enabled = false, Text = "hit %DNAME%" },
    },
    PlayerElimination = {
        Enabled = false,
        Sound = { Enabled = true, Id = "rbxasset://sounds/electronicpingshort.wav",
                  Volume = 2, Pitch = 0.75 },
        Chams = { Enabled = false, Color = { 255, 50, 50 }, Transparency = 0.3,
                  Duration = 0.8, Material = "ForceField" },
        Flash = { Enabled = false, Color = { 255, 255, 255 }, Duration = 0.3 },
        Notification = { Enabled = false, Text = "eliminated %DNAME%" },
        KillWindow = 0.6, -- seconds after a hitmarker that a death still counts as ours
    },
    -- Movement recorder (KHook): records a route and replays it. Recordings are
    -- grouped by map and persisted with writefile when the executor has file IO.
    MovementRecorder = {
        Enabled           = false,
        HideNotifications = false,
        SampleRate        = 60,   -- samples per second while recording
        LookAlignSpeed    = 360,  -- deg/s the camera turns to the route's start angle
        LookSmoothing     = 35,   -- 0-100
        AlignSnapDistance = 1.5,  -- studs from start that counts as aligned
        RecordKey         = "None",
        ReplayKey         = "None",
        Loop              = false,
    },
    -- Sound ESP (KHook "SoundVisualizer"): marks where sounds come from.
    SoundESP = {
        Enabled   = false,
        Source    = "Enemies", -- All | Enemies | Team | Self
        MinVolume = 0.05,
        Distance  = 300,
        FadeTime  = 0.8,
        Types     = { Footsteps = true, Other = true },
        Footsteps = { Mode = "Circle", UseLoudnessColor = false, Color = { 120, 220, 255 } },
        Other     = { Mode = "Circle", UseLoudnessColor = true,  Color = { 255, 180, 80 } },
    },
    Removables = {
        NoFlashbang    = false,
        NoBurnEffect   = false,
        NoAdsVignette  = false,
        NoScopeOverlay = false,
        NoScopeReticle = false,
        NoGunTracers   = false,
        NoMuzzleFlash  = false,
        NoHitmarker    = false,
    },
    ThirdPerson = {
        Enabled = false,
        X = 3,
        Y = 2,
        Z = 6,
    },
    CameraFov = {
        Enabled = false,
        Value = 90,
    },
    StretchedRes = {
        Enabled = false,
        X = 1920,
        Y = 1080,
    },
    CustomCrosshair = {
        Enabled = false,
        Length = 12,
        Thickness = 2,
        Gap = 6,
        Color = { 255, 255, 255 },
        OutlineEnabled = false,
        OutlineColor = { 0, 0, 0 },
        DotEnabled = false,
        DotSize = 3,
        Rotation = 0,
    },
    DeviceSpoof = {
        Enabled = false,
        SpoofType = "VR", -- VR | Console | Tablet | Phone
    },
    PlayerSpoofer = {
        LocalPlayer = {
            Name           = { Enabled = false, Value = "Nosniy" },
            DisplayName    = { Enabled = false, Value = "Nosniy" },
            Ping           = { Enabled = false, Value = "Low" },
            Winstreak      = { Enabled = false, Value = 999 },
            Level          = { Enabled = false, Value = 999 },
            Wins           = { Enabled = false, Value = 99999 },
            Elo            = { Enabled = false, Value = 3600 },
            LeaderboardRank = { Enabled = false, Value = 1 },
        },
    },
    ItemModifiers = {
        NoMotion         = false,
        NoCameraShake    = false,
        NoCameraSway     = false,
        NoShootAnimation = false,
        NoSprintAnimation = false,
        NoEquipAnimation = false,
        NoReloadAnimation = false,
        NoSpread         = false,
        FullAuto         = false,
        FastShoot        = false,
        FastProjectile   = false,
        InfiniteDoubleJumps = false,
        AlwaysBackstab   = false,
        Recoil           = { Enabled = false, Percentage = 75 },
        FireCooldown     = { Enabled = false, Percentage = 25 },
        AimSpeed         = { Enabled = false, Percentage = 300 },
        MeleeCooldown    = { Enabled = false, Percentage = 25 },
        DashCooldown     = { Enabled = false, Percentage = 25 },
        ExtendMeleeRange = { Enabled = false, Range = 10 },
        FireRate          = { Enabled = false, Percentage = 100 },
    },
    Chams = {
        Player = {
            Enabled = true,
            Mode = "Legacy", -- Legacy (Highlight) | Glow (Highlight+DepthOccluded glow)
            FillColor = { 255, 50, 50 },
            FillTransparency = 0.6,
            OutlineColor = { 255, 255, 255 },
            OutlineTransparency = 0,
            GlowEnabled = false,
            GlowColor = { 255, 50, 50 },
        },
        Viewmodel = {
            Arms = {
                Enabled = false,
                Mode = "Highlight", -- Highlight | Wireframe | Material
                FillColor = { 255, 255, 255 },
                FillTransparency = 0.5,
                OutlineColor = { 255, 255, 255 },
                OutlineTransparency = 0,
                WireColor = { 255, 255, 255 },
                WireWidth = 0.0025,
                Material = "ForceField",
                MaterialColor = { 255, 255, 255 },
                MaterialTransparency = 0,
            },
            Item = {
                Enabled = false,
                Mode = "Highlight",
                FillColor = { 255, 255, 255 },
                FillTransparency = 0.5,
                OutlineColor = { 255, 255, 255 },
                OutlineTransparency = 0,
                WireColor = { 255, 255, 255 },
                WireWidth = 0.0025,
                Material = "ForceField",
                MaterialColor = { 255, 255, 255 },
                MaterialTransparency = 0,
            },
        },
    },
    ViewModelOffset = {
        Enabled = false,
        X = 0, Y = 0, Z = 0,
        Pitch = 0, Yaw = 0, Roll = 0,
    },
    UI = {
        ToggleKey    = "RightShift",
        UnloadKey    = "End",
        Appearance   = "Obsidian", -- Obsidian | Liquid Glass | Frosted | Neon
        Blur         = true,       -- backdrop blur behind the menu (glass themes)
        Accent       = { 90, 140, 255 },
        BgColor      = { 11, 11, 16 },
        Transparency = 0.06,
        Scale        = 1,
        StartOpen    = true,
        SilentLoad   = false, -- skip the branded loading card and the "Deathware loaded" toast on inject
        FreeCursor   = true,
        Sounds       = true,
        SoundVolume  = 0.4,
        Background   = true,
        Bg = {
            Style        = "Particles", -- Particles | Orbs | Stars | Grid
            Density      = 1,
            Speed        = 1,
            Opacity      = 0.55,
            NodeScale    = 1,
            LinkDistance = 88,
            CursorRadius = 90,
            Repel        = true,
            ClickRipple  = true,
            ColorMode    = "Accent",    -- Accent | Custom | Rainbow
            Color        = { 90, 140, 255 },
        },
    },
}

local function deepcopy(t)
    local c = {}
    for k, v in pairs(t) do
        c[k] = type(v) == "table" and deepcopy(v) or v
    end
    return c
end

local function merge(dst, src)
    for k, v in pairs(dst) do
        local s = src[k]
        if type(v) == "table" and type(s) == "table" then
            merge(v, s)
        elseif s ~= nil and type(s) == type(v) then
            dst[k] = s
        end
    end
end

local CONFIG = deepcopy(DEFAULTS)
local CONFIG_FILE = "esp_config.json"
local hasFS = (writefile and readfile and isfile) and true or false
local canHook = (hookmetamethod and getnamecallmethod and checkcaller) and true or false
local hasClickSim = (mouse1click or (mouse1press and mouse1release)) and true or false
local hasMouseMove = mousemoverel and true or false

local function c3(t) return Color3.fromRGB(t[1], t[2], t[3]) end

-------------------------------------------------------------------- parents
local container
local function canParentTo(candidate)
    if not candidate then return false end
    return pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = candidate
        assert(probe.Parent == candidate, "UI parent rejected")
        probe:Destroy()
    end)
end

-- gethui can exist but throw or return a stale parent in some executors.
if type(gethui) == "function" then
    local ok, result = pcall(gethui)
    if ok and canParentTo(result) then container = result end
end
if not container then
    local core = game:GetService("CoreGui")
    if canParentTo(core) then
        container = core
    else
        container = lp:WaitForChild("PlayerGui")
    end
end

-- Early boot indicator: create this before the large UI/features are initialized.
-- If a later statement errors, the user gets the actual runtime error on-screen
-- instead of a silent failure with no loader or menu.
local bootGui, bootLabel, bootErrorConnection
pcall(function()
    bootGui = Instance.new("ScreenGui")
    bootGui.Name = "Deathware_BootDiagnostic"
    bootGui.ResetOnSpawn = false
    bootGui.IgnoreGuiInset = true
    bootGui.DisplayOrder = 10000
    bootGui.Parent = container

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.82)
    card.Size = UDim2.fromOffset(360, 48)
    card.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
    card.BackgroundTransparency = 0.08
    card.BorderSizePixel = 0
    card.Parent = bootGui
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    bootLabel = Instance.new("TextLabel")
    bootLabel.BackgroundTransparency = 1
    bootLabel.Position = UDim2.fromOffset(12, 4)
    bootLabel.Size = UDim2.new(1, -24, 1, -8)
    bootLabel.Font = Enum.Font.Gotham
    bootLabel.TextSize = 12
    bootLabel.TextWrapped = true
    bootLabel.TextColor3 = Color3.fromRGB(225, 235, 255)
    bootLabel.Text = "Deathware: initializing..."
    bootLabel.Parent = card
end)

pcall(function()
    bootErrorConnection = game:GetService("LogService").MessageOut:Connect(function(message, messageType)
        if messageType == Enum.MessageType.MessageError and bootLabel and bootLabel.Parent then
            bootLabel.Text = "Deathware startup error:\\n" .. tostring(message):sub(1, 420)
            bootLabel.TextColor3 = Color3.fromRGB(255, 150, 150)
        end
    end)
end)

-- Highlights + billboards live in a plain Folder. Anything that is a 2D GuiObject
-- (tracer lines, FOV rings) MUST live under a ScreenGui or it never renders, so
-- those go in overlayGui. IgnoreGuiInset keeps its coordinates identical to the
-- viewport coordinates that WorldToViewportPoint / GetMouseLocation return.
local folder = Instance.new("Folder")
folder.Name = "ESP"
folder.Parent = container

local overlayGui = Instance.new("ScreenGui")
overlayGui.Name = "ESP_Overlay"
overlayGui.IgnoreGuiInset = true
overlayGui.ResetOnSpawn = false
overlayGui.DisplayOrder = 10
overlayGui.Parent = container

local conns = {}
local entries = {}
local unload
local BoxESP
-- Forward-declared because the ESP render loop above uses it for the PerPart /
-- Glow chams modes, while the module itself is defined much further down.
local EnhancedChams
local scriptAlive = true -- cleared by unload so background loops exit
local holding = false
local menuOpen = false
local Visuals
local overWindow = function() return false end -- replaced once the window exists

-------------------------------------------------------------------- sound
-- Bundled with the client itself (not a catalog asset), so it doesn't depend
-- on catalog ownership/permission checks.
local sndClick = Instance.new("Sound")
sndClick.SoundId = "rbxasset://sounds/electronicpingshort.wav"
sndClick.Volume = CONFIG.UI.SoundVolume
sndClick.Parent = SoundService

local function playClick(pitch)
    if not CONFIG.UI.Sounds then return end
    pcall(function()
        sndClick.Volume = CONFIG.UI.SoundVolume
        sndClick.PlaybackSpeed = pitch or 1
        sndClick.TimePosition = 0
        sndClick:Play()
    end)
end

-------------------------------------------------------------------- ESP
-- Exact KHook Rivals team classification (RemoteFighterState.SetLocalFighter):
-- no EnvironmentID / a different EnvironmentID means not an enemy; in the same
-- environment, a missing target TeamID or a differing TeamID means enemy.
local function isEnemyRaw(p)
    if p == lp then return false end
    if not CONFIG.TeamCheck then return true end

    local environmentId = lp:GetAttribute("EnvironmentID")
    local targetEnvironmentId = p:GetAttribute("EnvironmentID")
    if environmentId == nil or environmentId ~= targetEnvironmentId then
        return false
    end

    local localTeamId = lp:GetAttribute("TeamID")
    local targetTeamId = p:GetAttribute("TeamID")
    return targetTeamId == nil or localTeamId ~= targetTeamId
end

-- isEnemy is called per enemy per frame from the ESP loop, the targeting passes,
-- the triggerbot and sound ESP, and each raw call costs four GetAttribute reads.
-- Teams only change between rounds, so a short TTL cache removes almost all of it.
local enemyCache = setmetatable({}, { __mode = "k" })
local function isEnemy(p)
    if p == lp then return false end
    local now = os.clock()
    local c = enemyCache[p]
    if c and now - c.t < 0.2 and c.tc == CONFIG.TeamCheck then
        return c.v
    end
    local v = isEnemyRaw(p)
    if c then
        c.v, c.t, c.tc = v, now, CONFIG.TeamCheck
    else
        enemyCache[p] = { v = v, t = now, tc = CONFIG.TeamCheck }
    end
    return v
end

local function clear(p)
    local e = entries[p]
    if e then
        if BoxESP then pcall(function() BoxESP.destroy(e) end) end
        e.hl:Destroy()
        e.tag:Destroy()
        e.tracer:Destroy()
        entries[p] = nil
    end
end

local function build(p)
    clear(p)
    local char = p.Character
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 5)
    local head = char:WaitForChild("Head", 5)
    if not (hum and head) or p.Character ~= char then return end
    clear(p) -- a second build for the same player may have finished while we waited

    local hl = Instance.new("Highlight")
    hl.Adornee = char
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false
    hl.Parent = folder

    local tag = Instance.new("BillboardGui")
    tag.Adornee = head
    tag.AlwaysOnTop = true
    tag.Size = UDim2.fromOffset(180, 34)
    tag.StudsOffset = Vector3.new(0, 2.6, 0)
    tag.Enabled = false
    tag.Parent = folder

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = CONFIG.ESP.TextSize
    label.TextColor3 = c3(CONFIG.ESP.TextColor)
    label.TextStrokeTransparency = 0.4
    label.Parent = tag

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BorderSizePixel = 0
    tracer.Visible = false
    tracer.Parent = overlayGui

    entries[p] = {
        hl = hl, tag = tag, label = label, hum = hum, head = head, tracer = tracer,
        sv = -1, vis = false, tagOn = false, trOn = false,
    }
end

local function track(p)
    if p == lp then return end
    conns[#conns + 1] = p.CharacterAdded:Connect(function()
        task.spawn(build, p)
    end)
    conns[#conns + 1] = p.CharacterRemoving:Connect(function()
        clear(p)
    end)
    if p.Character then task.spawn(build, p) end
end

for _, p in ipairs(Players:GetPlayers()) do track(p) end
conns[#conns + 1] = Players.PlayerAdded:Connect(track)
conns[#conns + 1] = Players.PlayerRemoving:Connect(clear)

-------------------------------------------------------------------- shooting range dummies
-- Rivals range targets live under workspace.ShootingRangeEntities as Models
-- (Dummy, DPS Dummy, etc.). Track them like players so ESP / aim / silent /
-- trigger / ragebot can lock them.
local npcEntries = {} -- [Model] = { hl, tag, label, hum, head, tracer, name, ... }

local function clearNpc(model)
    local e = npcEntries[model]
    if e then
        pcall(function() e.hl:Destroy() end)
        pcall(function() e.tag:Destroy() end)
        pcall(function() e.tracer:Destroy() end)
        npcEntries[model] = nil
    end
end

local function isRangeEntity(model)
    if not model or not model:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(model) then return false end
    local head = model:FindFirstChild("Head")
        or model:FindFirstChild("HitboxHead")
        or model:FindFirstChild("HumanoidRootPart")
    local hum = model:FindFirstChildOfClass("Humanoid")
    -- some range dummies may only have a Head / HRP without a live Humanoid
    if head and head:IsA("BasePart") then
        return true
    end
    if hum then return true end
    return false
end

local function buildNpc(model)
    clearNpc(model)
    if not isRangeEntity(model) then return end
    local head = model:FindFirstChild("Head")
        or model:FindFirstChild("HitboxHead")
        or model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChildWhichIsA("BasePart", true)
    if not head then return end
    local hum = model:FindFirstChildOfClass("Humanoid")

    local hl = Instance.new("Highlight")
    hl.Adornee = model
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false
    hl.Parent = folder

    local tag = Instance.new("BillboardGui")
    tag.Adornee = head
    tag.AlwaysOnTop = true
    tag.Size = UDim2.fromOffset(180, 34)
    tag.StudsOffset = Vector3.new(0, 2.6, 0)
    tag.Enabled = false
    tag.Parent = folder

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = CONFIG.ESP.TextSize
    label.TextColor3 = c3(CONFIG.ESP.TextColor)
    label.TextStrokeTransparency = 0.4
    label.Parent = tag

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BorderSizePixel = 0
    tracer.Visible = false
    tracer.Parent = overlayGui

    local lowerName = string.lower(model.Name)
    local entityType = string.find(lowerName, "dummy", 1, true) and "dummy" or "target"
    npcEntries[model] = {
        hl = hl, tag = tag, label = label, hum = hum, head = head, tracer = tracer,
        name = model.Name, model = model, entityType = entityType,
        sv = -1, vis = false, tagOn = false, trOn = false,
    }
end

local function scanRangeFolder(folderInst)
    if not folderInst then return end
    for _, child in ipairs(folderInst:GetChildren()) do
        if child:IsA("Model") then
            task.spawn(buildNpc, child)
        end
    end
end

local function hookRangeFolder(folderInst)
    if not folderInst then return end
    scanRangeFolder(folderInst)
    conns[#conns + 1] = folderInst.ChildAdded:Connect(function(child)
        if child:IsA("Model") then
            task.delay(0.15, function()
                if child.Parent then buildNpc(child) end
            end)
        end
    end)
    conns[#conns + 1] = folderInst.ChildRemoved:Connect(function(child)
        clearNpc(child)
    end)
end

-- folder may appear after inject
task.spawn(function()
    local existing = workspace:FindFirstChild("ShootingRangeEntities")
    if existing then
        hookRangeFolder(existing)
    end
    conns[#conns + 1] = workspace.ChildAdded:Connect(function(child)
        if child.Name == "ShootingRangeEntities" then
            hookRangeFolder(child)
        end
    end)
end)

-- Style values are only pushed to instances when the config actually changed,
-- and the tag text is rebuilt at most ~10x/second and only when it differs.
local style = { ver = 0 }
local function styleSync(E, T)
    local f, o, t, tr = E.FillColor, E.OutlineColor, E.TextColor, T.Color
    local a = ((((f[1] * 256 + f[2]) * 256 + f[3]) * 256 + o[1]) * 256 + o[2]) * 256 + o[3]
    local b = ((t[1] * 256 + t[2]) * 256 + t[3]) * 64 + E.TextSize
    local c = ((tr[1] * 256 + tr[2]) * 256 + tr[3]) * 16 + T.Thickness
    if a ~= style.a or b ~= style.b or c ~= style.c or E.FillTransparency ~= style.ft then
        style.a, style.b, style.c, style.ft = a, b, c, E.FillTransparency
        style.fill, style.outline, style.text, style.tracer = c3(f), c3(o), c3(t), c3(tr)
        style.ver = style.ver + 1
    end
end


-------------------------------------------------------------------- viewmodel + item chams
-- Viewmodel chams are restricted to first-person models parented directly to CurrentCamera.
-- Item chams only match the item's own model/tool name (never arbitrary child names),
-- which prevents player weapons containing similarly named parts from being highlighted.
-- CoreGui first (works in every executor that accepts chams at all); fall
-- back to `container` if the CoreGui write is refused. Parenting straight to
-- certain executors' gethui() containers errors because they only accept
-- ScreenGui children, so DO NOT swap this to `container` unconditionally.
local chamsFolder = Instance.new("Folder")
chamsFolder.Name = "Deathware_Chams"
local _cfOk = pcall(function() chamsFolder.Parent = game:GetService("CoreGui") end)
if not _cfOk then
    pcall(function() chamsFolder.Parent = container end)
end

local chamEntries = {} -- [Instance] = { highlight = Highlight, kind = "viewmodel" | "item" }

local function normalizedName(value)
    return string.lower(tostring(value or "")):gsub("[%s_%-]", "")
end

local function isExplosiveItemName(value)
    local name = normalizedName(value)
    return string.find(name, "grenade", 1, true) ~= nil
        or string.find(name, "tripmine", 1, true) ~= nil
        or string.find(name, "subspace", 1, true) ~= nil
end

-- cached set of player characters, refreshed on CharacterAdded/Removing
local playerCharCache = {}
local function rebuildCharCache()
    table.clear(playerCharCache)
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then playerCharCache[player.Character] = true end
    end
end
rebuildCharCache()
conns[#conns + 1] = Players.PlayerAdded:Connect(function(p)
    conns[#conns + 1] = p.CharacterAdded:Connect(rebuildCharCache)
    conns[#conns + 1] = p.CharacterRemoving:Connect(rebuildCharCache)
end)
for _, p in ipairs(Players:GetPlayers()) do
    conns[#conns + 1] = p.CharacterAdded:Connect(rebuildCharCache)
    conns[#conns + 1] = p.CharacterRemoving:Connect(rebuildCharCache)
end

local function belongsToPlayerCharacter(inst)
    for char in pairs(playerCharCache) do
        if inst == char or inst:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

local function getItemAdornee(inst)
    if not inst or not inst.Parent or belongsToPlayerCharacter(inst) then return nil end

    -- A model is eligible only by its own name, not by names of arbitrary descendants.
    if inst:IsA("Model") and isExplosiveItemName(inst.Name) then
        return inst
    end

    -- Dropped equipment is sometimes replicated as a Tool with a generic Handle.
    if inst:IsA("Tool") and isExplosiveItemName(inst.Name) then
        local model = inst:FindFirstChildWhichIsA("Model", true)
        if model then return model end
        local handle = inst:FindFirstChild("Handle", true)
        if handle and handle:IsA("BasePart") then return handle end
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end

    -- Some games put the named item model inside a wrapper model.
    local ancestor = inst:FindFirstAncestorOfClass("Model")
    while ancestor and ancestor ~= workspace do
        if isExplosiveItemName(ancestor.Name) then return ancestor end
        ancestor = ancestor.Parent and ancestor.Parent:FindFirstAncestorOfClass("Model")
    end
    return nil
end

local function applyChamStyle(entry)
    local hl = entry.highlight
    local cfg
    if entry.kind == "viewmodel" then
        cfg = CONFIG.Chams and CONFIG.Chams.Viewmodel and CONFIG.Chams.Viewmodel.Arms
    end

    -- This runs per entry per frame, and each pass wrote four properties and
    -- built two Color3s. Skip the whole thing unless the styling actually changed.
    local sig
    if cfg then
        local f, o = cfg.FillColor or { 0, 0, 0 }, cfg.OutlineColor or { 0, 0, 0 }
        sig = table.concat({ cfg.Mode or "", cfg.FillTransparency or 0,
            cfg.OutlineTransparency or 0, f[1], f[2], f[3], o[1], o[2], o[3] }, ":")
    else
        sig = "item:" .. tostring(CONFIG.ESP.ChamsStyle)
    end
    if entry.styleSig == sig then return end
    entry.styleSig = sig

    if cfg then
        local mode = cfg.Mode or "Highlight"
        if mode == "Wireframe" then
            hl.FillTransparency = 1
            hl.OutlineTransparency = cfg.OutlineTransparency or 0
            hl.OutlineColor = Color3.fromRGB(unpack(cfg.OutlineColor or {255,255,255}))
        else
            hl.FillTransparency = cfg.FillTransparency or 0.5
            hl.FillColor = Color3.fromRGB(unpack(cfg.FillColor or {255,255,255}))
            hl.OutlineTransparency = cfg.OutlineTransparency or 0
            hl.OutlineColor = Color3.fromRGB(unpack(cfg.OutlineColor or {255,255,255}))
        end
    else
        -- item / fallback
        local style = CONFIG.ESP.ChamsStyle or "Solid"
        if style == "Wireframe" then
            hl.FillTransparency = 1
            hl.OutlineTransparency = 0
        else
            hl.FillTransparency = 0.35
            hl.OutlineTransparency = 0
        end
    end
end

local function addCham(adornee, kind)
    if not adornee or chamEntries[adornee] then return end
    if not (adornee:IsA("Model") or adornee:IsA("BasePart")) then return end

    local hl = Instance.new("Highlight")
    hl.Name = kind == "viewmodel" and "ViewmodelCham" or "ItemCham"
    hl.Adornee = adornee
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillColor = Color3.fromRGB(255, 70, 70)
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.Enabled = false
    hl.Parent = chamsFolder

    local entry = { highlight = hl, kind = kind }
    chamEntries[adornee] = entry
    applyChamStyle(entry)
end

local function removeCham(inst)
    local entry = chamEntries[inst]
    if entry then
        pcall(function() entry.highlight:Destroy() end)
        chamEntries[inst] = nil
    end
end

local function addWorldItemFrom(inst)
    if not inst or not inst.Parent then return end
    local adornee = getItemAdornee(inst)
    if adornee and adornee:IsDescendantOf(workspace) then
        addCham(adornee, "item")
    end
end

local function scanWorldItems()
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("Model") or inst:IsA("Tool") then
            addWorldItemFrom(inst)
        end
    end
end

local function isLocalViewmodel(child)
    if not child or child.Parent ~= workspace.CurrentCamera then return false end
    if lp.Character and (child == lp.Character or child:IsDescendantOf(lp.Character)) then
        return false
    end
    -- Camera children are local-only. Require a model/part with renderable geometry.
    if child:IsA("Model") then
        return child:FindFirstChildWhichIsA("BasePart", true) ~= nil
    end
    return child:IsA("BasePart")
end

local currentCamera = workspace.CurrentCamera
local function scanViewmodel(camera)
    if not camera then return end
    for _, child in ipairs(camera:GetChildren()) do
        if isLocalViewmodel(child) then
            addCham(child, "viewmodel")
        end
    end
end

if currentCamera then scanViewmodel(currentCamera) end
scanWorldItems()

conns[#conns + 1] = workspace.DescendantAdded:Connect(function(inst)
    task.defer(function()
        if inst.Parent then
            addWorldItemFrom(inst)
            local camera = workspace.CurrentCamera
            if camera and inst.Parent == camera and isLocalViewmodel(inst) then
                addCham(inst, "viewmodel")
            end
        end
    end)
end)

conns[#conns + 1] = workspace.DescendantRemoving:Connect(function(inst)
    removeCham(inst)
end)

local vmScanAcc = 0
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
    local esp = CONFIG.ESP
    local vmCfg = CONFIG.Chams and CONFIG.Chams.Viewmodel and CONFIG.Chams.Viewmodel.Arms
    local wantVm = vmCfg and vmCfg.Enabled == true
    local wantItem = esp.ItemChamsEnabled == true

    -- Nothing to do when both are off. This used to walk the camera's children
    -- and run a recursive FindFirstChildWhichIsA on each one every single frame
    -- regardless of whether any cham was enabled.
    if not (wantVm or wantItem) then
        if next(chamEntries) ~= nil then
            for _, entry in pairs(chamEntries) do
                if entry.highlight.Enabled then entry.highlight.Enabled = false end
            end
        end
        return
    end

    local camera = workspace.CurrentCamera
    if camera ~= currentCamera then
        currentCamera = camera
        scanViewmodel(camera)
    elseif camera and wantVm then
        -- Viewmodels can be replaced while the camera itself stays the same, but
        -- rescanning a few times a second is plenty -- it does not need per-frame.
        vmScanAcc = vmScanAcc + dt
        if vmScanAcc >= 0.2 then
            vmScanAcc = 0
            for _, child in ipairs(camera:GetChildren()) do
                if not chamEntries[child] and isLocalViewmodel(child) then
                    addCham(child, "viewmodel")
                end
            end
        end
    end

    for inst, entry in pairs(chamEntries) do
        if not inst.Parent then
            removeCham(inst)
        else
            local enabled
            if entry.kind == "viewmodel" then
                enabled = wantVm
            else
                enabled = wantItem
            end
            if entry.highlight.Enabled ~= enabled then
                entry.highlight.Enabled = enabled
            end
            if enabled then applyChamStyle(entry) end
        end
    end
end)

-------------------------------------------------------------------- 2D box ESP (KHook port)
-- Per-entry 2D drawing: box (full/corner), fill, health bar + number, skeleton,
-- head marker, box-anchored name/distance/weapon text. Objects are created lazily
-- the first time an entry needs them and pooled thereafter. All geometry is plain
-- GuiObjects on overlayGui (no Drawing-API dependency), consistent with the tracer.
BoxESP = (function()
    local B = {}

    -- R15 bone chain for the skeleton. Each pair is a line segment.
    local SKELETON = {
        { "Head", "UpperTorso" },
        { "UpperTorso", "LowerTorso" },
        { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
        { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
        { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
        { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
    }

    -- NOTE: this module is defined above the menu's new() helper, so a call to
    -- new() here would resolve to a nil global at runtime. Build instances
    -- directly instead -- do not swap these back to new().
    local function mkFrame(zi)
        local f = Instance.new("Frame")
        f.BackgroundColor3 = Color3.new(1, 1, 1)
        f.BorderSizePixel = 0
        f.BackgroundTransparency = 1
        f.Visible = false
        f.ZIndex = zi or 2
        f.Parent = overlayGui
        return f
    end
    local function mkLine(zi)
        local f = mkFrame(zi)
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        return f
    end
    local function mkText(zi)
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Visible = false
        t.ZIndex = zi or 3
        t.Font = Enum.Font.GothamBold
        t.TextSize = 12
        t.TextStrokeTransparency = 0.4
        t.TextColor3 = Color3.new(1, 1, 1)
        t.Parent = overlayGui
        return t
    end

    -- A box is four edge frames (so the interior stays clear). Corner style only
    -- shows the ends of each edge; full style shows the whole edge.
    local function ensure(e)
        if e.box then return e.box end
        local b = {}
        b.edges = { mkFrame(2), mkFrame(2), mkFrame(2), mkFrame(2) } -- top,bottom,left,right (full)
        b.corners = {}
        for i = 1, 8 do b.corners[i] = mkFrame(2) end              -- corner segments
        b.fill = mkFrame(1)
        b.hbBack = mkFrame(1)
        b.hbFill = mkFrame(2)
        b.hpText = mkText(3)
        b.nameText = mkText(3); b.nameText.TextXAlignment = Enum.TextXAlignment.Center
        b.distText = mkText(3); b.distText.TextXAlignment = Enum.TextXAlignment.Center
        b.weapText = mkText(3); b.weapText.TextXAlignment = Enum.TextXAlignment.Center
        b.bones = {}
        for i = 1, #SKELETON do b.bones[i] = mkLine(2) end
        b.marker = {}
        for i = 1, 4 do b.marker[i] = mkFrame(3) end -- cross/diamond segments or circle quadrants
        e.box = b
        return b
    end

    -- Writing a GuiObject property is far costlier than reading one, and this
    -- runs for every tracked enemy every frame, so only write on an actual change.
    local function vis(o, on)
        if o.Visible ~= on then o.Visible = on end
    end

    local function hideAll(b)
        if not b then return end
        if not b.anyShown then return end -- nothing was drawn last frame
        for _, f in ipairs(b.edges) do vis(f, false) end
        for _, f in ipairs(b.corners) do vis(f, false) end
        vis(b.fill, false)
        vis(b.hbBack, false); vis(b.hbFill, false)
        vis(b.hpText, false); vis(b.nameText, false)
        vis(b.distText, false); vis(b.weapText, false)
        for _, f in ipairs(b.bones) do vis(f, false) end
        for _, f in ipairs(b.marker) do vis(f, false) end
        b.anyShown = false
    end
    B.hide = function(e) hideAll(e.box) end

    B.destroy = function(e)
        local b = e.box
        if not b then return end
        for _, f in ipairs(b.edges) do f:Destroy() end
        for _, f in ipairs(b.corners) do f:Destroy() end
        b.fill:Destroy(); b.hbBack:Destroy(); b.hbFill:Destroy()
        b.hpText:Destroy(); b.nameText:Destroy(); b.distText:Destroy(); b.weapText:Destroy()
        for _, f in ipairs(b.bones) do f:Destroy() end
        for _, f in ipairs(b.marker) do f:Destroy() end
        e.box = nil
    end

    local function lineBetween(frame, a, bpt, thick, col)
        local dx, dy = bpt.X - a.X, bpt.Y - a.Y
        local len = math.sqrt(dx * dx + dy * dy)
        frame.Position = UDim2.fromOffset((a.X + bpt.X) * 0.5, (a.Y + bpt.Y) * 0.5)
        frame.Size = UDim2.fromOffset(len, math.max(thick, 1))
        frame.Rotation = math.deg(math.atan2(dy, dx))
        frame.BackgroundColor3 = col
        frame.BackgroundTransparency = 0
        frame.Visible = true
    end

    local function edge(f, x, y, w, h, col, thick)
        f.Position = UDim2.fromOffset(x, y)
        f.Size = UDim2.fromOffset(w, h)
        f.BackgroundColor3 = col
        f.BackgroundTransparency = 0
        f.Rotation = 0
        f.Visible = true
    end

    local function reactiveHp(frac)
        -- green (full) -> red (empty)
        return Color3.fromRGB(math.floor((1 - frac) * 255 + 0.5), math.floor(frac * 255 + 0.5), 40)
    end

    -- data = { x, y, w, h (box rect), parts (name->screenVec or nil), dist, name, weapon, hpFrac }
    function B.update(e, data)
        local E = CONFIG.ESP
        local anyBox = E.Box.Enabled
        if not (anyBox or E.HealthBar.Enabled or E.HealthText.Enabled or E.Skeleton.Enabled
            or E.HeadMarker.Enabled or E.BoxName.Enabled or E.DistanceText.Enabled or E.WeaponText.Enabled) then
            B.hide(e)
            return
        end
        local b = ensure(e)
        hideAll(b)
        b.anyShown = true -- something below will be drawn; lets hideAll skip no-op frames

        local x, y, w, h = data.x, data.y, data.w, data.h
        local th = E.Box.Thickness

        -- box fill
        if E.Box.Enabled and E.Box.Fill.Enabled then
            b.fill.Position = UDim2.fromOffset(x, y)
            b.fill.Size = UDim2.fromOffset(w, h)
            b.fill.BackgroundColor3 = c3(E.Box.Fill.Color)
            b.fill.BackgroundTransparency = E.Box.Fill.Transparency
            b.fill.Rotation = 0
            b.fill.Visible = true
        end

        -- box geometry
        if E.Box.Enabled then
            local col = c3(E.Box.Color)
            if E.Box.Style == "Corner" then
                local cl = math.max(6, math.min(w, h) * 0.28) -- corner leg length
                local segs = {
                    { x, y, cl, th }, { x, y, th, cl },                          -- TL
                    { x + w - cl, y, cl, th }, { x + w - th, y, th, cl },        -- TR
                    { x, y + h - th, cl, th }, { x, y + h - cl, th, cl },        -- BL
                    { x + w - cl, y + h - th, cl, th }, { x + w - th, y + h - cl, th, cl }, -- BR
                }
                for i, s in ipairs(segs) do edge(b.corners[i], s[1], s[2], s[3], s[4], col) end
            else
                edge(b.edges[1], x, y, w, th, col)                 -- top
                edge(b.edges[2], x, y + h - th, w, th, col)        -- bottom
                edge(b.edges[3], x, y, th, h, col)                 -- left
                edge(b.edges[4], x + w - th, y, th, h, col)        -- right
            end
        end

        -- health bar (left of box, vertical, bottom-anchored fill)
        if E.HealthBar.Enabled then
            local frac = math.clamp(data.hpFrac or 1, 0, 1)
            local bw = 3
            local bx = x - bw - 3
            b.hbBack.Position = UDim2.fromOffset(bx, y)
            b.hbBack.Size = UDim2.fromOffset(bw, h)
            b.hbBack.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            b.hbBack.BackgroundTransparency = 0.25
            b.hbBack.Rotation = 0
            b.hbBack.Visible = true
            local fh = math.floor(h * frac + 0.5)
            b.hbFill.Position = UDim2.fromOffset(bx, y + (h - fh))
            b.hbFill.Size = UDim2.fromOffset(bw, fh)
            b.hbFill.BackgroundColor3 = E.HealthBar.Reactive and reactiveHp(frac) or c3(E.HealthBar.Color)
            b.hbFill.BackgroundTransparency = 0
            b.hbFill.Rotation = 0
            b.hbFill.Visible = true
        end

        -- health number (left of bar)
        if E.HealthText.Enabled then
            b.hpText.Text = tostring(math.floor((data.hpFrac or 1) * (data.maxHp or 100) + 0.5))
            b.hpText.TextColor3 = c3(E.HealthText.Color)
            b.hpText.TextSize = E.TextSize
            b.hpText.TextXAlignment = Enum.TextXAlignment.Right
            b.hpText.Position = UDim2.fromOffset(x - 40, y)
            b.hpText.Size = UDim2.fromOffset(32, 14)
            b.hpText.Visible = true
        end

        -- skeleton
        if E.Skeleton.Enabled and data.parts then
            local col = c3(E.Skeleton.Color)
            for i, pair in ipairs(SKELETON) do
                local a, bp = data.parts[pair[1]], data.parts[pair[2]]
                if a and bp then lineBetween(b.bones[i], a, bp, E.Skeleton.Thickness, col) end
            end
        end

        -- head marker
        if E.HeadMarker.Enabled and data.parts and data.parts.Head then
            local hp = data.parts.Head
            local col = c3(E.HeadMarker.Color)
            local r = math.max(4, w * 0.18)
            local shape = E.HeadMarker.Shape
            if shape ~= "Circle" then
                -- marker[1] is shared with the Circle branch; kill its ring styling
                local s = b.marker[1]:FindFirstChildOfClass("UIStroke")
                if s then s.Enabled = false end
            end
            if shape == "Cross" then
                edge(b.marker[1], hp.X - r, hp.Y - 1, r * 2, 2, col)
                edge(b.marker[2], hp.X - 1, hp.Y - r, 2, r * 2, col)
            elseif shape == "Diamond" then
                local m = b.marker
                local pts = { Vector2.new(hp.X, hp.Y - r), Vector2.new(hp.X + r, hp.Y),
                              Vector2.new(hp.X, hp.Y + r), Vector2.new(hp.X - r, hp.Y) }
                for i = 1, 4 do lineBetween(m[i], pts[i], pts[i % 4 + 1], 2, col) end
            else -- Circle (ring via a square with full corner radius proxy: use a thin round frame)
                local c = b.marker[1]
                c.Position = UDim2.fromOffset(hp.X - r, hp.Y - r)
                c.Size = UDim2.fromOffset(r * 2, r * 2)
                c.BackgroundColor3 = col
                c.BackgroundTransparency = E.HeadMarker.Filled and 0 or 1
                c.Rotation = 0
                c.Visible = true
                if not c:FindFirstChildOfClass("UICorner") then
                    Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
                end
                if not E.HeadMarker.Filled then
                    local s = c:FindFirstChildOfClass("UIStroke")
                    if not s then s = Instance.new("UIStroke", c) end
                    s.Thickness = 1.5; s.Color = col; s.Transparency = 0
                end
            end
        end

        -- text rows
        local function txt(lbl, enabled, str, colTbl, yOff)
            if not enabled then return end
            lbl.Text = str
            lbl.TextColor3 = c3(colTbl)
            lbl.TextSize = E.TextSize
            lbl.Position = UDim2.fromOffset(x - 60, yOff)
            lbl.Size = UDim2.fromOffset(w + 120, 14)
            lbl.Visible = true
        end
        txt(b.nameText, E.BoxName.Enabled, data.name or "", E.BoxName.Color, y - 16)
        local below = y + h + 2
        if E.DistanceText.Enabled then
            txt(b.distText, true, string.format("%dm", math.floor(data.dist or 0)), E.DistanceText.Color, below)
            below = below + 14
        end
        txt(b.weapText, E.WeaponText.Enabled and data.weapon ~= nil, data.weapon or "", E.WeaponText.Color, below)
    end

    return B
end)()

-- Text formatting for box-anchored ESP (display name, case, surround).
local SURROUND = { None = { "", "" }, ["[]"] = { "[", "]" }, ["()"] = { "(", ")" },
    ["<>"] = { "<", ">" }, ["{}"] = { "{", "}" } }
local function espName(player)
    local E = CONFIG.ESP
    local n = (E.TextOpts.UseDisplayName and player.DisplayName) or player.Name
    local case = E.TextOpts.Case
    if case == "UPPERCASE" then n = string.upper(n)
    elseif case == "lowercase" then n = string.lower(n) end
    local s = SURROUND[E.TextOpts.Surround] or SURROUND.None
    return s[1] .. n .. s[2]
end

-- Held weapon: Rivals keeps the equipped item name on the character or a Tool.
local function heldWeapon(char)
    local tool = char:FindFirstChildWhichIsA("Tool")
    if tool then return tool.Name end
    local eq = char:GetAttribute("EquippedItem") or char:GetAttribute("Weapon")
    if eq ~= nil then return tostring(eq) end
    return nil
end

-- Project the character bounding box to a 2D rect, and collect R15 part points
-- for the skeleton / head marker. Returns rect fields or nil if fully off-screen.
local BOX_PARTS = { "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local function computeBox(cam, char, static)
    local ok, cf, size = pcall(function() return char:GetBoundingBox() end)
    if not ok or not cf then return nil end
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local anyFront = false
    if static then
        -- fixed aspect anchored on the centre; width scales with on-screen height
        local c, on = cam:WorldToViewportPoint(cf.Position)
        if c.Z <= 0 then return nil end
        local top = cam:WorldToViewportPoint((cf * CFrame.new(0, size.Y * 0.5, 0)).Position)
        local bot = cam:WorldToViewportPoint((cf * CFrame.new(0, -size.Y * 0.5, 0)).Position)
        local h = math.abs(top.Y - bot.Y)
        local w = h * 0.62
        return { x = c.X - w * 0.5, y = c.Y - h * 0.5, w = w, h = h, onscreen = on }
    end
    local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
    for _, sx in ipairs({ -1, 1 }) do
        for _, sy in ipairs({ -1, 1 }) do
            for _, sz in ipairs({ -1, 1 }) do
                local wp = (cf * CFrame.new(sx * hx, sy * hy, sz * hz)).Position
                local sp = cam:WorldToViewportPoint(wp)
                if sp.Z > 0 then
                    anyFront = true
                    if sp.X < minX then minX = sp.X end
                    if sp.Y < minY then minY = sp.Y end
                    if sp.X > maxX then maxX = sp.X end
                    if sp.Y > maxY then maxY = sp.Y end
                end
            end
        end
    end
    if not anyFront then return nil end
    return { x = minX, y = minY, w = maxX - minX, h = maxY - minY, onscreen = true }
end

-- Part lookups are cached per character (a rig's parts don't change), and the
-- result table is reused, so the skeleton costs no allocations per frame.
local partRefCache = setmetatable({}, { __mode = "k" })
local partPosCache = setmetatable({}, { __mode = "k" })

local function collectParts(cam, char)
    local refs = partRefCache[char]
    if not refs then
        refs = {}
        for _, name in ipairs(BOX_PARTS) do
            local part = char:FindFirstChild(name)
            if part and part:IsA("BasePart") then refs[name] = part end
        end
        partRefCache[char] = refs
    end
    local t = partPosCache[char]
    if not t then t = {}; partPosCache[char] = t else table.clear(t) end
    for name, part in pairs(refs) do
        if part.Parent then
            local sp = cam:WorldToViewportPoint(part.Position)
            if sp.Z > 0 then t[name] = Vector2.new(sp.X, sp.Y) end
        else
            partRefCache[char] = nil -- rig changed; rebuild next frame
        end
    end
    return t
end

local textAcc = 0
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local E = CONFIG.ESP
    local T = E.Tracers
    styleSync(E, T)

    textAcc = textAcc + dt
    local doText = textAcc >= 0.1
    if doText then textAcc = 0 end

    local camPos = cam.CFrame.Position
    local maxD = CONFIG.MaxDistance

    local origin
    if T.Enabled then
        local vp = cam.ViewportSize
        if T.Origin == "Mouse" then
            origin = UserInputService:GetMouseLocation()
        elseif T.Origin == "Center" then
            origin = Vector2.new(vp.X / 2, vp.Y / 2)
        elseif T.Origin == "Top" then
            origin = Vector2.new(vp.X / 2, 0)
        else
            origin = Vector2.new(vp.X / 2, vp.Y)
        end
    end

    local chamsMode = CONFIG.Chams.Player.Mode
    local chamsCfg = CONFIG.Chams.Player

    for p, e in pairs(entries) do
        local visible, dist = false, 0
        if E.Enabled and e.hum.Parent and e.head.Parent and e.hum.Health > 0 then
            dist = (camPos - e.head.Position).Magnitude
            visible = dist <= maxD and isEnemy(p)
        end

        if e.vis ~= visible then
            e.vis = visible
            if chamsMode == "Legacy" then
                e.hl.Enabled = visible
            else
                e.hl.Enabled = false -- disable default highlight for per-part modes
            end
            -- per-part chams management
            if chamsMode == "PerPart" or chamsMode == "Glow" then
                if visible and p.Character then
                    EnhancedChams:applyPerPart(p.Character, chamsCfg)
                elseif p.Character then
                    EnhancedChams:removePerPart(p.Character)
                end
            end
        end
        local tagOn = visible and E.Tags
        if e.tagOn ~= tagOn then
            e.tagOn = tagOn
            e.tag.Enabled = tagOn
            e.lastHp = nil
        end

        if visible then
            if e.sv ~= style.ver then
                e.sv = style.ver
                e.hl.FillColor = style.fill
                e.hl.OutlineColor = style.outline
                e.hl.FillTransparency = style.ft
                e.label.TextColor3 = style.text
                e.label.TextSize = E.TextSize
                e.tracer.BackgroundColor3 = style.tracer
            end
            if tagOn and doText then
                local hp, d = math.floor(e.hum.Health), math.floor(dist)
                if e.lastHp ~= hp or e.lastDist ~= d then
                    e.lastHp, e.lastDist = hp, d
                    e.label.Text = string.format("%s\n%d hp  |  %d studs", p.DisplayName, hp, d)
                end
            end
        end

        -- 2D box ESP suite
        local boxData = nil
        if visible then
            local needBox = E.Box.Enabled or E.HealthBar.Enabled or E.HealthText.Enabled
                or E.Skeleton.Enabled or E.HeadMarker.Enabled or E.BoxName.Enabled
                or E.DistanceText.Enabled or E.WeaponText.Enabled
            if needBox and p.Character then
                local rect = computeBox(cam, p.Character, E.Box.Fit == "Static")
                if rect and rect.onscreen then
                    boxData = rect
                    rect.parts = (E.Skeleton.Enabled or E.HeadMarker.Enabled) and collectParts(cam, p.Character) or nil
                    rect.dist = dist
                    rect.name = espName(p)
                    rect.weapon = E.WeaponText.Enabled and heldWeapon(p.Character) or nil
                    rect.hpFrac = e.hum.Health / math.max(e.hum.MaxHealth, 1)
                    rect.maxHp = e.hum.MaxHealth
                    BoxESP.update(e, rect)
                else
                    BoxESP.hide(e)
                end
            else
                BoxESP.hide(e)
            end
        else
            BoxESP.hide(e)
        end

        local showTracer = false
        if visible and T.Enabled and origin then
            -- endpoint: head, or box-bottom centre for "Feet"
            local tx, ty, tz
            if T.To == "Feet" and boxData then
                tx, ty, tz = boxData.x + boxData.w * 0.5, boxData.y + boxData.h, 1
            else
                local sp = cam:WorldToViewportPoint(e.head.Position)
                tx, ty, tz = sp.X, sp.Y, sp.Z
            end
            if tz > 0 then
                showTracer = true
                local dx, dy = tx - origin.X, ty - origin.Y
                local len = math.sqrt(dx * dx + dy * dy)
                e.tracer.Position = UDim2.fromOffset(origin.X + dx * 0.5, origin.Y + dy * 0.5)
                e.tracer.Size = UDim2.fromOffset(len, math.max(T.Thickness, 1))
                e.tracer.Rotation = math.deg(math.atan2(dy, dx))
                if T.Outline then
                    local s = e.tracer:FindFirstChildOfClass("UIStroke")
                    if not s then s = Instance.new("UIStroke", e.tracer) end
                    s.Thickness = T.OutlineThickness
                    s.Color = c3(T.OutlineColor)
                    s.Transparency = 0
                    s.Enabled = true
                else
                    local s = e.tracer:FindFirstChildOfClass("UIStroke")
                    if s then s.Enabled = false end
                end
            end
        end
        if e.trOn ~= showTracer then
            e.trOn = showTracer
            e.tracer.Visible = showTracer
        end
    end

    -- shooting range dummy ESP
    for model, e in pairs(npcEntries) do
        local visible, dist = false, 0
        local entityEspEnabled = (e.entityType == "dummy" and E.RangeDummiesEnabled)
            or (e.entityType == "target" and E.RangeTargetsEnabled)
        if E.Enabled and entityEspEnabled and model.Parent and e.head and e.head.Parent then
            local alive = (not e.hum) or e.hum.Health > 0
            if alive then
                dist = (camPos - e.head.Position).Magnitude
                visible = dist <= maxD
            end
        end
        if e.vis ~= visible then
            e.vis = visible
            e.hl.Enabled = visible
        end
        local tagOn = visible and E.Tags
        if e.tagOn ~= tagOn then
            e.tagOn = tagOn
            e.tag.Enabled = tagOn
            e.lastHp = nil
        end
        if visible then
            if e.sv ~= style.ver then
                e.sv = style.ver
                e.hl.FillColor = style.fill
                e.hl.OutlineColor = style.outline
                e.hl.FillTransparency = style.ft
                e.label.TextColor3 = style.text
                e.label.TextSize = E.TextSize
                e.tracer.BackgroundColor3 = style.tracer
            end
            if tagOn and doText then
                local hp = e.hum and math.floor(e.hum.Health) or 0
                local d = math.floor(dist)
                if e.lastHp ~= hp or e.lastDist ~= d then
                    e.lastHp, e.lastDist = hp, d
                    e.label.Text = string.format("%s\n%d hp  |  %d studs", e.name or "Dummy", hp, d)
                end
            end
        end
        local showTracer = false
        if visible and T.Enabled and origin then
            local sp, onScreen = cam:WorldToViewportPoint(e.head.Position)
            if onScreen and sp.Z > 0 then
                showTracer = true
                local dx, dy = sp.X - origin.X, sp.Y - origin.Y
                e.tracer.Position = UDim2.fromOffset(origin.X + dx * 0.5, origin.Y + dy * 0.5)
                e.tracer.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), math.max(T.Thickness, 1))
                e.tracer.Rotation = math.deg(math.atan2(dy, dx))
            end
        end
        if e.trOn ~= showTracer then
            e.trOn = showTracer
            e.tracer.Visible = showTracer
        end
    end
end)

-------------------------------------------------------------------- targeting
local state = { target = nil, cfg = CONFIG.Silent, mouse = lp:GetMouse() }

-- Scope tracking for the triggerbot. "FOV" mode treats the camera as fully
-- scoped once its FieldOfView is at/below the configured threshold AND has
-- stopped moving for a few frames (so the zoom-in animation has finished).
-- "Key" mode treats the scope key held past the configured delay as scoped,
-- for games that zoom without touching camera FOV.
local scope = { last = nil, stable = 0, keyDown = false, keyAt = 0 }
local function isScoped()
    local Tr = CONFIG.Trigger
    if not Tr.ScopeCheck then return true end
    if Tr.ScopeMode == "Key" then
        return scope.keyDown and (tick() - scope.keyAt) * 1000 >= Tr.ScopeDelay
    end
    -- 2 settled frames is enough; the old 4-frame gate ate the first ~65ms of
    -- fire window after a scope-in animation finished, which on a bolt gun
    -- meant missing the very shot the user was holding down for.
    return scope.last ~= nil and scope.stable >= 2 and scope.last <= Tr.ScopeFOV
end

local function makeRing()
    local r = Instance.new("Frame")
    r.AnchorPoint = Vector2.new(0.5, 0.5)
    r.BackgroundTransparency = 1
    r.Parent = overlayGui
    Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
    local s = Instance.new("UIStroke", r)
    s.Thickness = 1.5
    s.Transparency = 0.4
    return r, s
end
local aimRing, aimStroke = makeRing()
local silentRing, silentStroke = makeRing()
-- Spinning highlight for the "Animated" targeting circle, and follow-target state.
local aimRingGrad = Instance.new("UIGradient")
aimRingGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
    ColorSequenceKeypoint.new(0.5, Color3.new(0.35, 0.35, 0.35)),
    ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
})
aimRingGrad.Parent = aimStroke
local aimRingPos = nil
local aimRingSpin = 0

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function playerOf(inst)
    local m = inst
    while m and m ~= workspace do
        local pl = Players:GetPlayerFromCharacter(m)
        if pl then return pl end
        m = m.Parent
    end
    return nil
end

-- Shooting-range dummies and targets are not Players, so playerOf() returns nil
-- for them. This resolves a hit part up to its tracked range entity instead,
-- which is what lets the triggerbot actually fire at them.
local function npcOf(inst)
    if not npcEntries then return nil, nil end
    local m = inst
    while m and m ~= workspace do
        local e = npcEntries[m]
        if e then return m, e end
        m = m.Parent
    end
    return nil, nil
end

-- Raycast that skips invisible / non-collidable junk (trigger volumes, glass fx,
-- decorations) so they can't block a line of sight. Player parts are never skipped.
local tmpIgnore = {}
local function castThrough(origin, dir, base, n)
    for i = 1, n do tmpIgnore[i] = base[i] end
    for i = n + 1, #tmpIgnore do tmpIgnore[i] = nil end
    local count = n
    local hit
    for _ = 1, 5 do
        rayParams.FilterDescendantsInstances = tmpIgnore
        hit = workspace:Raycast(origin, dir, rayParams)
        if not hit then return nil end
        local inst = hit.Instance
        if (inst.Transparency >= 0.95 or not inst.CanCollide) and playerOf(inst) == nil then
            count = count + 1
            tmpIgnore[count] = inst
        else
            return hit
        end
    end
    return hit
end

-- ignore list used for wall checks: my character + every tracked character
local ignoreAll, ignoreN = {}, 0
local function rebuildIgnore()
    local n = 0
    local mine = lp.Character
    if mine then n = n + 1; ignoreAll[n] = mine end
    for p in pairs(entries) do
        local c = p.Character
        if c then n = n + 1; ignoreAll[n] = c end
    end
    for model in pairs(npcEntries) do
        if model and model.Parent then
            n = n + 1; ignoreAll[n] = model
        end
    end
    for i = n + 1, ignoreN do ignoreAll[i] = nil end
    ignoreN = n
end

local function visibleTo(camPos, part)
    return castThrough(camPos, part.Position - camPos, ignoreAll, ignoreN) == nil
end

-- priority: "Cursor" (closest to crosshair), "Health" (lowest hp), "Distance" (nearest in 3D)
-- Candidates are scored first and wall-checked best-first, so a frame costs ~1 raycast
-- instead of one per player in the FOV.
local cp, cs = {}, {}
local function getTarget(fov, partName, wallCheck, priority)
    local cam = workspace.CurrentCamera
    local myPos = cam.CFrame.Position
    local mouse = UserInputService:GetMouseLocation()
    local maxD = CONFIG.MaxDistance
    local n = 0
    for p, e in pairs(entries) do
        local char = p.Character
        local part = char and (char:FindFirstChild(partName) or char:FindFirstChild("HumanoidRootPart"))
        if part and isEnemy(p) and e.hum.Health > 0 then
            local sp, onScreen = cam:WorldToViewportPoint(part.Position)
            if onScreen and sp.Z > 0 then
                local worldDist = (myPos - part.Position).Magnitude
                if worldDist <= maxD then
                    local dx, dy = sp.X - mouse.X, sp.Y - mouse.Y
                    local cursorDist = math.sqrt(dx * dx + dy * dy)
                    if cursorDist <= fov then
                        n = n + 1
                        cp[n] = part
                        cs[n] = priority == "Health" and e.hum.Health
                            or priority == "Distance" and worldDist
                            or cursorDist
                    end
                end
            end
        end
    end
    -- shooting range dummies / targets (filtered by training toggles)
    for model, e in pairs(npcEntries) do
        local aimAllowed = (e.entityType == "dummy" and CONFIG.Aim.TrainingBots)
            or (e.entityType == "target" and CONFIG.Aim.TrainingTargets)
        if aimAllowed and model.Parent and e.head and e.head.Parent then
            local alive = (not e.hum) or e.hum.Health > 0
            if alive then
                local part = model:FindFirstChild(partName)
                    or model:FindFirstChild("HitboxHead")
                    or e.head
                    or model:FindFirstChild("HumanoidRootPart")
                if part and part:IsA("BasePart") then
                    local sp, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen and sp.Z > 0 then
                        local worldDist = (myPos - part.Position).Magnitude
                        if worldDist <= maxD then
                            local dx, dy = sp.X - mouse.X, sp.Y - mouse.Y
                            local cursorDist = math.sqrt(dx * dx + dy * dy)
                            if cursorDist <= fov then
                                n = n + 1
                                cp[n] = part
                                local hp = e.hum and e.hum.Health or 100
                                cs[n] = priority == "Health" and hp
                                    or priority == "Distance" and worldDist
                                    or cursorDist
                            end
                        end
                    end
                end
            end
        end
    end
    -- clear stale entries from previous calls
    for i = n + 1, #cp do cp[i] = nil end
    for i = n + 1, #cs do cs[i] = nil end
    for _ = 1, 6 do
        local bi, bs = nil, math.huge
        for i = 1, n do
            if cs[i] < bs then bi, bs = i, cs[i] end
        end
        if not bi then return nil end
        if not wallCheck or visibleTo(myPos, cp[bi]) then return cp[bi] end
        cs[bi] = math.huge
    end
    return nil
end

local function matches(input, name)
    if input.UserInputType == Enum.UserInputType.Keyboard then
        return input.KeyCode.Name == name
    end
    return input.UserInputType.Name == name
end

-- Smoothing is squared, then made frame-rate independent, so low values crawl:
-- 1.00 snaps, 0.50 is quick, 0.25 is gentle, 0.10 is very slow, 0.05 barely drifts.
local function smoothAlpha(s, dt)
    local a = s * s
    return 1 - (1 - a) ^ (dt * 60)
end

-- predicted aim point: current position plus velocity * lead time (seconds)
local function targetPos(part, lead)
    if lead and lead > 0 then
        local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
        if ok and typeof(vel) == "Vector3" then
            return part.Position + vel * lead
        end
    end
    return part.Position
end

-------------------------------------------------------------------- aimbot core (KHook port)
-- Multi-hitbox targeting, aim-point modes, aim curves, reaction/switch delays
-- and target lock. Silent aim keeps using getTarget() above; this path is the
-- aimbot's own so the two can be tuned independently.
local HITBOX_ORDER = { "Head", "UpperTorso", "LowerTorso",
    "LeftHand", "RightHand", "LeftFoot", "RightFoot" }

-- Resolve a logical hitbox name to a real part, with R6 / range-dummy fallbacks.
local function resolveHitbox(char, name)
    local part = char:FindFirstChild(name)
    if part and part:IsA("BasePart") then return part end
    if name == "Head" then
        part = char:FindFirstChild("HitboxHead")
    elseif name == "UpperTorso" then
        part = char:FindFirstChild("Torso") or char:FindFirstChild("HitboxBody")
    elseif name == "LowerTorso" then
        part = char:FindFirstChild("HumanoidRootPart")
    end
    if part and part:IsA("BasePart") then return part end
    return nil
end

-- Closest point on the (optionally shrunk) hitbox box to the camera.
local function surfacePoint(part, camPos, reductionPct, preserveDepth)
    local shrink = 1 - math.clamp(reductionPct or 0, 0, 100) / 200
    local size = part.Size * shrink
    local cf = part.CFrame
    local lp_ = cf:PointToObjectSpace(camPos)
    local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
    local x = math.clamp(lp_.X, -hx, hx)
    local y = math.clamp(lp_.Y, -hy, hy)
    local z = preserveDepth and 0 or math.clamp(lp_.Z, -hz, hz)
    return cf:PointToWorldSpace(Vector3.new(x, y, z))
end

-- Aim curves. angleFrac is the normalized remaining angular error (0 = on target).
local function aimAlpha(A, dt, angleFrac)
    local curve = A.Curve
    -- one shared speed for every curve (KHook drives Linear/Spring/AI off a
    -- single Mode.Speed), so the existing Smoothing slider stays meaningful.
    local sp = math.clamp(A.Smooth or 0.35, 0.01, 1)
    if curve == "Lock" then return 1 end
    if curve == "Spring" then
        -- decelerates into the target: fast while far, soft on arrival
        local a = 1 - math.exp(-sp * 18 * dt)
        return a * (0.35 + 0.65 * math.min(angleFrac * 3, 1))
    end
    if curve == "AI" then
        -- smoothstep: eases out of rest, quick mid-travel, settles gently
        local t = math.clamp(angleFrac, 0, 1)
        local ease = t * t * (3 - 2 * t)
        return (1 - math.exp(-sp * 16 * dt)) * (0.25 + 0.75 * ease)
    end
    return smoothAlpha(sp, dt) -- Linear
end

-- Humanness adds a small wander to the aim point so the path isn't perfectly rigid.
local function humanize(aimAt, camPos, humanness)
    local h = math.clamp(humanness or 0, 0, 100)
    if h <= 0 then return aimAt end
    local amp = (h / 100) * 0.12 * math.max((aimAt - camPos).Magnitude, 1) * 0.02
    return aimAt + Vector3.new(
        (math.random() - 0.5) * amp,
        (math.random() - 0.5) * amp,
        (math.random() - 0.5) * amp)
end

local aimCand = {}
local aimOwners = {}

-- Returns part, owner (character/model) or nil. Honours allowed hitboxes,
-- hitbox selection mode and the configured priority.
local function getAimTarget(A, forceOwner)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local camPos = cam.CFrame.Position
    local mouse = UserInputService:GetMouseLocation()
    local maxD = CONFIG.MaxDistance
    local H = A.Hitboxes
    local fov = A.FOV
    local n = 0
    table.clear(aimOwners)

    local function consider(owner, part, hp, hbName)
        if not part then return end
        local sp, onScreen = cam:WorldToViewportPoint(part.Position)
        if not (onScreen and sp.Z > 0) then return end
        local worldDist = (camPos - part.Position).Magnitude
        if worldDist > maxD then return end
        local dx, dy = sp.X - mouse.X, sp.Y - mouse.Y
        local cursorDist = math.sqrt(dx * dx + dy * dy)
        if cursorDist > fov then return end
        if A.WallCheck and not visibleTo(camPos, part) then return end
        n = n + 1
        local c = aimCand[n]
        if not c then c = {}; aimCand[n] = c end
        c.owner, c.part, c.cursor, c.dist, c.hp, c.hb = owner, part, cursorDist, worldDist, hp, hbName
        local best = aimOwners[owner]
        local score = (A.Priority == "Health" and hp)
            or (A.Priority == "Distance" and worldDist)
            or cursorDist
        if not best or score < best then aimOwners[owner] = score end
    end

    -- any hitbox enabled? fall back to the single Part setting if none are.
    local anyAllowed = false
    for _, name in ipairs(HITBOX_ORDER) do
        if H.Allowed[name] then anyAllowed = true break end
    end

    for p, e in pairs(entries) do
        local char = p.Character
        if char and isEnemy(p) and e.hum.Health > 0 then
            if forceOwner == nil or forceOwner == char then
                if anyAllowed then
                    for _, name in ipairs(HITBOX_ORDER) do
                        if H.Allowed[name] then
                            consider(char, resolveHitbox(char, name), e.hum.Health, name)
                        end
                    end
                else
                    consider(char, resolveHitbox(char, A.Part)
                        or char:FindFirstChild("HumanoidRootPart"), e.hum.Health, A.Part)
                end
            end
        end
    end

    for model, e in pairs(npcEntries) do
        local allowed = (e.entityType == "dummy" and A.TrainingBots)
            or (e.entityType == "target" and A.TrainingTargets)
        if allowed and model.Parent and e.head and e.head.Parent then
            local alive = (not e.hum) or e.hum.Health > 0
            if alive and (forceOwner == nil or forceOwner == model) then
                local hp = e.hum and e.hum.Health or 100
                if anyAllowed then
                    for _, name in ipairs(HITBOX_ORDER) do
                        if H.Allowed[name] then
                            consider(model, resolveHitbox(model, name) or e.head, hp, name)
                        end
                    end
                else
                    consider(model, resolveHitbox(model, A.Part) or e.head, hp, A.Part)
                end
            end
        end
    end

    for i = n + 1, #aimCand do aimCand[i] = nil end
    if n == 0 then return nil end

    -- stage 1: best owner by priority
    local bestOwner, bestScore = nil, math.huge
    for owner, score in pairs(aimOwners) do
        if score < bestScore then bestOwner, bestScore = owner, score end
    end
    if not bestOwner then return nil end

    -- stage 2: pick the hitbox on that owner
    if H.Selection == "Random" then
        local total, pick = 0, nil
        for i = 1, n do
            local c = aimCand[i]
            if c.owner == bestOwner then total = total + math.max(H.Weights[c.hb] or 0, 0) end
        end
        if total > 0 then
            local r = math.random() * total
            local acc = 0
            for i = 1, n do
                local c = aimCand[i]
                if c.owner == bestOwner then
                    acc = acc + math.max(H.Weights[c.hb] or 0, 0)
                    if r <= acc then pick = c break end
                end
            end
        end
        if pick then return pick.part, bestOwner end
    end
    -- ClosestToCrosshair (also the fallback when every weight is zero)
    local bestPart, bestCursor = nil, math.huge
    for i = 1, n do
        local c = aimCand[i]
        if c.owner == bestOwner and c.cursor < bestCursor then
            bestPart, bestCursor = c.part, c.cursor
        end
    end
    if bestPart then return bestPart, bestOwner end
    return nil
end

-- Aimbot activation / lock state, driven from the render step.
local aimState = {
    activeSince = 0, owner = nil, switchAt = 0,
    lockedOwner = nil, lockRequested = false,
}

local function ownerAlive(owner)
    if not owner or not owner.Parent then return false end
    local hum = owner:FindFirstChildWhichIsA("Humanoid")
    if hum and hum.Health <= 0 then return false end
    return true
end

local function getTriggerPart(character, partName)
    if not character then return nil end
    if partName == "Any" then return nil end
    local part = character:FindFirstChild(partName)
    if not part and partName == "UpperTorso" then
        part = character:FindFirstChild("Torso")
    end
    if not part and partName == "HumanoidRootPart" then
        part = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
    end
    return part and part:IsA("BasePart") and part or nil
end

local function rayNearPart(origin, direction, part)
    if not part or not part.Parent then return false end
    local unit = direction.Unit
    local offset = part.Position - origin
    local along = offset:Dot(unit)
    if along <= 0 then return false end
    local closest = origin + unit * along
    local radius = math.max(0.6, part.Size.Magnitude * 0.35)
    return (part.Position - closest).Magnitude <= radius
end

-- fires a real click via the executor's virtual input API, so it works
-- through whatever fire mechanism the game already uses on mouse1.
-- Always called from its own thread: the press/release variant yields.
local lastFire = 0
local function doFire()
    if mouse1click then
        pcall(mouse1click)
    elseif mouse1press and mouse1release then
        -- Release even if press or the yield errored. The previous shape
        -- wrapped both calls in one pcall, so a throw on press left the
        -- virtual button stuck down and locked the player's real mouse until
        -- they alt-tabbed. Pair press with a release in its own pcall.
        local ok = pcall(mouse1press)
        pcall(task.wait)
        pcall(mouse1release)
        if not ok then
            -- try one more release in case the first didn't take effect
            pcall(mouse1release)
        end
    end
    -- local-only bullet visual, drawn from the crosshair when the triggerbot fires
    if Visuals and Visuals.triggerTracer then pcall(Visuals.triggerTracer) end
end

local shared = getgenv and getgenv().__ESP_SHARED2

-- Silent aim hooks are installed lazily the first time silent aim is switched on, so
-- nobody pays the per-__index overhead unless they use the feature.
local function installHooks()
    if not canHook then return end
    if not shared then
        shared = {}
        -- getgenv isn't universally present; use it only when available so this
        -- never hard-errors on a stripped executor.
        if getgenv then pcall(function() getgenv().__ESP_SHARED2 = shared end) end
    end
    shared.state = state
    if shared.hooked then return end
    shared.hooked = true
    local wrap = newcclosure or function(f) return f end

    local function roll(st)
        local c = st.cfg.HitChance
        return c >= 100 or math.random(100) <= c
    end

    local oldIndex
    oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
        -- Ordered cheapest-first: the pointer compare against the mouse rejects
        -- effectively every read in the game, and roll() (which calls math.random)
        -- is only reached once the key is known to be one we rewrite.
        local st = shared.state
        if st and st.target and self == st.mouse and st.cfg.Mouse
            and (key == "Hit" or key == "Target" or key == "UnitRay")
            and not checkcaller() and roll(st) then
            if key == "Hit" then
                return CFrame.new(targetPos(st.target, st.cfg.Prediction))
            elseif key == "Target" then
                return st.target
            elseif key == "UnitRay" then
                local origin = workspace.CurrentCamera.CFrame.Position
                local p = targetPos(st.target, st.cfg.Prediction)
                return Ray.new(origin, (p - origin).Unit)
            end
        end
        return oldIndex(self, key)
    end))

    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
        local st = shared.state
        if st and st.target and not checkcaller() then
            local method = getnamecallmethod()
            local cfg = st.cfg
            if self == workspace and cfg.Raycast then
                if method == "Raycast" then
                    local args = table.pack(...)
                    local origin, dir = args[1], args[2]
                    if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and roll(st) then
                        local p = targetPos(st.target, st.cfg.Prediction)
                        args[2] = (p - origin).Unit * dir.Magnitude
                        return oldNamecall(self, table.unpack(args, 1, args.n))
                    end
                elseif method == "FindPartOnRay"
                    or method == "FindPartOnRayWithIgnoreList"
                    or method == "FindPartOnRayWithWhitelist" then
                    local args = table.pack(...)
                    local ray = args[1]
                    if typeof(ray) == "Ray" and roll(st) then
                        local p = targetPos(st.target, st.cfg.Prediction)
                        args[1] = Ray.new(ray.Origin, (p - ray.Origin).Unit * ray.Direction.Magnitude)
                        return oldNamecall(self, table.unpack(args, 1, args.n))
                    end
                end
            elseif cfg.Rays and (method == "ViewportPointToRay" or method == "ScreenPointToRay")
                and self == workspace.CurrentCamera then
                local ray = oldNamecall(self, ...)
                if typeof(ray) == "Ray" and roll(st) then
                    local p = targetPos(st.target, st.cfg.Prediction)
                    return Ray.new(ray.Origin, (p - ray.Origin).Unit)
                end
                return ray
            end
        end
        return oldNamecall(self, ...)
    end))

    -- restoring both metamethods on unload keeps a re-executed script from stacking
    -- wrappers on top of the previous run's hooks
    shared.restore = function()
        if oldIndex then pcall(hookmetamethod, game, "__index", oldIndex) end
        if oldNamecall then pcall(hookmetamethod, game, "__namecall", oldNamecall) end
        shared.hooked = false
    end
end

-- Bound at the very end of the render step so the game's own camera script has
-- already run this frame; binding earlier lets it overwrite our CFrame (the aimbot
-- then only "works" in short bursts).
local aimAccX, aimAccY = 0, 0
local trigBase = {}
RunService:BindToRenderStep("ESP_Aim", Enum.RenderPriority.Last.Value, function(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end

    local fovNow = cam.FieldOfView
    -- tolerance so small FOV wobble (sprint/walk bob) doesn't reset the "settled" counter
    if scope.last and math.abs(fovNow - scope.last) < 0.25 then
        -- clamp so this can't grow unbounded over long sessions
        if scope.stable < 1000 then scope.stable = scope.stable + 1 end
    else
        scope.stable = 0
    end
    scope.last = fovNow

    local A, S = CONFIG.Aim, CONFIG.Silent
    local m = UserInputService:GetMouseLocation()
    local pos = UDim2.fromOffset(m.X, m.Y)

    local FC = A.FOVCircle
    local aimRingOn = A.Enabled and A.ShowFOV
    aimRing.Visible = aimRingOn
    if aimRingOn then
        -- Follow Target eases the circle onto the current target; otherwise it
        -- rides the cursor. SnapDistance closes the last few pixels instantly.
        if FC.FollowTarget and aimState and aimState.lastScreen then
            local cur = aimRingPos or Vector2.new(m.X, m.Y)
            local tgt = aimState.lastScreen
            if (tgt - cur).Magnitude <= (FC.SnapDistance or 0) then
                cur = tgt
            else
                local k = (FC.FollowSpeed or 20) / math.max(FC.FollowDamper or 1, 0.01)
                cur = cur + (tgt - cur) * math.clamp(1 - math.exp(-k * dt * 0.2), 0, 1)
            end
            aimRingPos = cur
            aimRing.Position = UDim2.fromOffset(cur.X, cur.Y)
        else
            aimRingPos = Vector2.new(m.X, m.Y)
            aimRing.Position = pos
        end
        aimRing.Size = UDim2.fromOffset(A.FOV * 2, A.FOV * 2)
        aimStroke.Color = c3(A.FOVColor)
        aimStroke.Thickness = FC.Thickness or 1.5
        aimRing.BackgroundColor3 = c3(FC.FillColor)
        aimRing.BackgroundTransparency = FC.Filled and (FC.FillTransparency or 0.85) or 1
        if FC.Animated then
            aimRingSpin = (aimRingSpin + (FC.AnimSpeed or 90) * dt) % 360
            aimRingGrad.Enabled = true
            aimRingGrad.Rotation = aimRingSpin
        else
            aimRingGrad.Enabled = false
        end
    end

    local silentRingOn = canHook and S.Enabled and S.ShowFOV
    silentRing.Visible = silentRingOn
    if silentRingOn then
        silentRing.Position = pos
        silentRing.Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2)
        silentStroke.Color = c3(S.FOVColor)
    end

    local Tr = CONFIG.Trigger
    local silentActive = canHook and S.Enabled and (not S.RequireKey or holding)
    -- "Always" ignores the key entirely; Hold/Toggle use the key state.
    local aimActive = A.Enabled and not menuOpen and (A.Mode == "Always" or holding)
    local trigActive = Tr.Enabled and hasClickSim and (not Tr.RequireKey or holding)
        and not menuOpen and isScoped()

    if canHook and S.Enabled and not (shared and shared.hooked) then
        installHooks()
    end

    if silentActive or aimActive then rebuildIgnore() end

    state.target = silentActive and getTarget(S.FOV, S.Part, S.WallCheck, S.Priority) or nil

    if aimActive then
        local now = tick()
        if aimState.activeSince == 0 then aimState.activeSince = now end

        -- target lock resolution
        local TL = A.TargetLock
        if TL.Enabled then
            if not ownerAlive(aimState.lockedOwner) then aimState.lockedOwner = nil end
            if aimState.lockRequested then
                aimState.lockRequested = false
                if TL.Mode == "ToggleLock" and aimState.lockedOwner then
                    aimState.lockedOwner = nil -- tap again to release
                else
                    local _, owner = getAimTarget(A)
                    aimState.lockedOwner = owner
                end
            elseif TL.Mode == "AutoLock" and not aimState.lockedOwner then
                local _, owner = getAimTarget(A)
                aimState.lockedOwner = owner
            end
        else
            aimState.lockedOwner = nil
        end

        -- reaction delay gate
        local ready = (now - aimState.activeSince) >= (A.ReactionTime or 0)
        local target, owner
        if ready then
            local lockOwner = TL.Enabled and aimState.lockedOwner or nil
            if lockOwner then
                target, owner = getAimTarget(A, lockOwner)
                if not target then aimState.lockedOwner = nil end
            elseif TL.Enabled and TL.Mode == "ManualOnly" then
                target, owner = nil, nil -- only ever fires on an explicit lock
            else
                -- switch delay keeps the current target sticky
                if aimState.owner and ownerAlive(aimState.owner) and now < aimState.switchAt then
                    target, owner = getAimTarget(A, aimState.owner)
                end
                if not target then
                    target, owner = getAimTarget(A)
                    if owner and owner ~= aimState.owner then
                        aimState.switchAt = now + (A.SwitchDelay or 0)
                    end
                end
            end
            aimState.owner = owner
        end

        if target then
            local camPos = cam.CFrame.Position
            local aimAt
            if A.AimPoint.Type == "Surface" then
                aimAt = surfacePoint(target, camPos,
                    A.AimPoint.SurfaceReduction, A.AimPoint.PreserveDepth)
                if A.Prediction and A.Prediction > 0 then
                    aimAt = aimAt + (targetPos(target, A.Prediction) - target.Position)
                end
            else
                aimAt = targetPos(target, A.Prediction)
            end
            aimAt = humanize(aimAt, camPos, A.Humanness)

            -- remember where the target sits on screen so the targeting circle
            -- can follow it next frame
            local tsp, tOn = cam:WorldToViewportPoint(target.Position)
            aimState.lastScreen = (tOn and tsp.Z > 0) and Vector2.new(tsp.X, tsp.Y) or nil

            -- normalized angular error drives the Spring / AI curves
            local look = cam.CFrame.LookVector
            local want = (aimAt - camPos)
            local angleFrac = 1
            if want.Magnitude > 0.001 then
                local dot = math.clamp(look:Dot(want.Unit), -1, 1)
                angleFrac = math.clamp(math.acos(dot) / 0.6, 0, 1)
            end
            local alpha = aimAlpha(A, dt, angleFrac)
            if A.Method == "Mouse" and hasMouseMove then
                local sp, onScreen = cam:WorldToViewportPoint(aimAt)
                if onScreen and sp.Z > 0 then
                    local ref = m
                    if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                        local vp = cam.ViewportSize
                        ref = Vector2.new(vp.X / 2, vp.Y / 2)
                    end
                    aimAccX = aimAccX + (sp.X - ref.X) * alpha
                    aimAccY = aimAccY + (sp.Y - ref.Y) * alpha
                    local ix = aimAccX >= 0 and math.floor(aimAccX) or math.ceil(aimAccX)
                    local iy = aimAccY >= 0 and math.floor(aimAccY) or math.ceil(aimAccY)
                    aimAccX, aimAccY = aimAccX - ix, aimAccY - iy
                    if ix ~= 0 or iy ~= 0 then pcall(mousemoverel, ix, iy) end
                end
            else
                local goal = CFrame.lookAt(cam.CFrame.Position, aimAt)
                cam.CFrame = cam.CFrame:Lerp(goal, alpha)
            end
        end
    else
        aimAccX, aimAccY = 0, 0
        -- reaction delay re-arms on release; ToggleLock keeps its lock between bursts
        aimState.activeSince = 0
        aimState.owner = nil
        aimState.switchAt = 0
        aimState.lastScreen = nil
        if not (A.TargetLock.Enabled and A.TargetLock.Mode == "ToggleLock") then
            aimState.lockedOwner = nil
        end
    end

    if trigActive and not overWindow() then
        local origin, direction
        if Tr.Source == "Mouse" then
            local ray = cam:ViewportPointToRay(m.X, m.Y)
            origin, direction = ray.Origin, ray.Direction * CONFIG.MaxDistance
        else
            origin = cam.CFrame.Position
            direction = cam.CFrame.LookVector * CONFIG.MaxDistance
        end

        -- Ignore list: own character + every teammate's character. The old
        -- behaviour ignored only our own character, so a teammate standing
        -- between us and an enemy blocked the raycast, the hit resolved to
        -- the teammate (not an enemy), and the trigger silently never fired.
        -- Also pre-skip any tracked character whose humanoid is already dead
        -- so corpses can't gate a shot either.
        local baseN = 0
        if lp.Character then baseN = 1; trigBase[1] = lp.Character end
        for p, pe in pairs(entries) do
            local c = p.Character
            if c and ((not isEnemy(p)) or (pe.hum and pe.hum.Health <= 0)) then
                baseN = baseN + 1
                trigBase[baseN] = c
            end
        end
        for i = baseN + 1, #trigBase do trigBase[i] = nil end

        local hit = castThrough(origin, direction, trigBase, baseN)
        if hit and hit.Instance then
            local plr = playerOf(hit.Instance)
            local e = plr and entries[plr]
            local character = plr and plr.Character
            local shootable = false

            -- hit-matches-selected-part: the configured part is a valid hit if
            -- the ray struck that part (or anything parented under it, e.g. a
            -- hair / helmet accessory on the Head), OR if the ray passes
            -- within a part-sized radius of the configured part's centre.
            -- The old code only had the second test, so hats and accessories
            -- counted as misses even when the crosshair was dead on the head.
            local function partMatch(instance, root, partName)
                if partName == "Any" then return true end
                if not root then return false end
                local target = getTriggerPart(root, partName)
                if not target then return false end
                if instance == target or instance:IsDescendantOf(target) then return true end
                return rayNearPart(origin, direction, target)
            end

            if e then
                local validPart = partMatch(hit.Instance, character, Tr.Part)
                shootable = e.hum and e.hum.Health > 0 and isEnemy(plr) and validPart
            else
                -- range dummy / target: no Player owner, so match the tracked model
                local model, ne = npcOf(hit.Instance)
                if model and ne then
                    local allowed = (ne.entityType == "dummy" and CONFIG.Aim.TrainingBots)
                        or (ne.entityType == "target" and CONFIG.Aim.TrainingTargets)
                    local alive = (not ne.hum) or ne.hum.Health > 0
                    local validPart = Tr.Part == "Any"
                        or partMatch(hit.Instance, model, Tr.Part)
                        or (ne.head and rayNearPart(origin, direction, ne.head))
                    shootable = allowed and alive and validPart
                end
            end

            if shootable then
                local now = tick()
                local delaySeconds = (math.max(0, Tr.Cooldown) + math.random() * math.max(0, Tr.Jitter)) / 1000
                if now - lastFire >= delaySeconds then
                    lastFire = now
                    task.spawn(doFire)
                end
            end
        end
    end
end)

-------------------------------------------------------------------- theme / palette
-- Colours are mutable locals rather than constants: every widget registers a refresher
-- that re-reads them, so switching appearance restyles the live menu instead of
-- rebuilding it. THEME_BASE holds the defaults; THEMES only overrides what changes.
local THEME_BASE = {
    Bg        = { 10, 10, 15 }, BgExtra = 0,
    Row       = { 26, 27, 37 }, RowT    = 0.22,
    RowH      = { 38, 41, 58 }, RowHT   = 0.06,
    Off       = { 50, 52, 70 },
    Text      = { 238, 240, 248 }, Dim  = { 140, 143, 162 },
    Edge      = { 56, 59, 82 },
    Radius    = 16, RowRadius = 10,
    Tint      = { 255, 255, 255 }, TintT = 0.96,
    Band      = false, RimT = 0.5, Blur = false,
}

local THEMES = {
    Obsidian = {},
    ["Liquid Glass"] = {
        Bg = { 18, 24, 40 }, BgExtra = 0.5,
        Row = { 255, 255, 255 }, RowT = 0.88,
        RowH = { 255, 255, 255 }, RowHT = 0.78,
        Off = { 96, 106, 132 },
        Text = { 248, 250, 255 }, Dim = { 198, 208, 232 },
        Edge = { 255, 255, 255 },
        Radius = 18, RowRadius = 12,
        TintT = 0.72, Band = true, RimT = 0.62, Blur = true,
    },
    Frosted = {
        Bg = { 233, 238, 247 }, BgExtra = 0.3,
        Row = { 255, 255, 255 }, RowT = 0.32,
        RowH = { 255, 255, 255 }, RowHT = 0.12,
        Off = { 172, 181, 200 },
        Text = { 28, 33, 48 }, Dim = { 100, 109, 132 },
        Edge = { 150, 162, 188 },
        Radius = 18, RowRadius = 12,
        TintT = 0.94, RimT = 0.34,
    },
    Neon = {
        Bg = { 6, 8, 14 }, BgExtra = 0.06,
        Row = { 16, 19, 30 }, RowT = 0.08,
        RowH = { 28, 34, 56 }, RowHT = 0,
        Off = { 40, 46, 70 },
        Text = { 235, 242, 255 }, Dim = { 118, 132, 166 },
        Edge = { 78, 122, 206 },
        Radius = 12, RowRadius = 8,
        TintT = 0.94, RimT = 0.3,
    },
}

local THEME = {}
local PANEL, ROW, ROWH, OFF, TEXT, DIM, EDGE
local GLASS, GLASS_H = 0.4, 0.1
local TINT = Color3.new(1, 1, 1)
local GOOD = Color3.fromRGB(96, 210, 130)
local BAD = Color3.fromRGB(238, 96, 96)
local refreshers = {}

local function accent() return c3(CONFIG.UI.Accent) end

local function applyTokens()
    local t = {}
    for k, v in pairs(THEME_BASE) do t[k] = v end
    local custom = THEMES[CONFIG.UI.Appearance]
    if custom then
        for k, v in pairs(custom) do t[k] = v end
    end
    THEME = t
    PANEL = c3(t.Bg)
    ROW = c3(t.Row)
    ROWH = c3(t.RowH)
    OFF = c3(t.Off)
    TEXT = c3(t.Text)
    DIM = c3(t.Dim)
    EDGE = c3(t.Edge)
    TINT = c3(t.Tint)
    GLASS = t.RowT
    GLASS_H = t.RowHT
end
applyTokens()

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(parent, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end
local function tween(o, props, t, style)
    return TweenService:Create(o, TweenInfo.new(t or 0.12, style or Enum.EasingStyle.Quad), props)
end

-------------------------------------------------------------------- loading screen
-- Cosmetic only: heavy work runs async, so nothing here waits on anything. onDone is
-- guaranteed to fire exactly once, even if the loader is destroyed mid-fade.
local loadGui
local function playLoader(onDone)
    local LOAD_SECONDS = 3
    local finished = false
    local function finish()
        if finished then return end
        finished = true
        if loadGui then loadGui:Destroy() loadGui = nil end
        if bootErrorConnection then pcall(function() bootErrorConnection:Disconnect() end); bootErrorConnection = nil end
        if bootGui then pcall(function() bootGui:Destroy() end); bootGui = nil end
        if onDone then task.spawn(onDone) end
    end

    loadGui = new("ScreenGui", {
        Name = "ESP_Loader", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000,
    }, container)

    local card = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(300, 134), BackgroundColor3 = PANEL, BorderSizePixel = 0,
        BackgroundTransparency = 1,
    }, loadGui)
    corner(card, 18)
    local stroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 1 }, card)

    local mark = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20),
        Size = UDim2.fromOffset(30, 30), BackgroundColor3 = accent(), BorderSizePixel = 0,
        BackgroundTransparency = 1,
    }, card)
    corner(mark, 10)
    local markGlyph = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "D",
        Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1,
    }, mark)

    local title = new("TextLabel", {
        Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
        Text = "DEATHWARE", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TEXT, TextTransparency = 1,
    }, card)
    local step = new("TextLabel", {
        Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
        Text = "starting", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM, TextTransparency = 1,
    }, card)
    local trackBar = new("Frame", {
        Position = UDim2.fromOffset(24, 106), Size = UDim2.new(1, -48, 0, 4),
        BackgroundColor3 = OFF, BorderSizePixel = 0, BackgroundTransparency = 1,
    }, card)
    corner(trackBar, 2)
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent(), BorderSizePixel = 0,
        BackgroundTransparency = 1,
    }, trackBar)
    corner(fill, 2)

    tween(card, { BackgroundTransparency = 0.08 }, 0.16):Play()
    tween(stroke, { Transparency = 0.45 }, 0.16):Play()
    tween(mark, { BackgroundTransparency = 0 }, 0.16):Play()
    tween(markGlyph, { TextTransparency = 0.05 }, 0.16):Play()
    tween(title, { TextTransparency = 0 }, 0.16):Play()
    tween(step, { TextTransparency = 0 }, 0.16):Play()
    tween(trackBar, { BackgroundTransparency = 0 }, 0.16):Play()
    tween(fill, { BackgroundTransparency = 0 }, 0.16):Play()
    tween(fill, { Size = UDim2.fromScale(1, 1) }, LOAD_SECONDS, Enum.EasingStyle.Quad):Play()

    task.spawn(function()
        local steps = { "starting", "building menu", "loading cosmetics", "preparing overlay", "ready" }
        for _, text in ipairs(steps) do
            if finished then return end
            if not card.Parent then return finish() end
            step.Text = text
            task.wait(LOAD_SECONDS / #steps)
        end
        if finished then return end
        if not card.Parent then return finish() end
        tween(step, { TextTransparency = 1 }, 0.12):Play()
        tween(title, { TextTransparency = 1 }, 0.12):Play()
        tween(markGlyph, { TextTransparency = 1 }, 0.12):Play()
        tween(mark, { BackgroundTransparency = 1 }, 0.12):Play()
        tween(trackBar, { BackgroundTransparency = 1 }, 0.12):Play()
        tween(fill, { BackgroundTransparency = 1 }, 0.12):Play()
        tween(stroke, { Transparency = 1 }, 0.12):Play()
        local fo = tween(card, { BackgroundTransparency = 1 }, 0.12)
        fo.Completed:Connect(finish)
        fo:Play()
    end)
end

-------------------------------------------------------------------- toast notifications
local toastGui = new("ScreenGui", {
    Name = "ESP_Toast", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1500,
}, container)
local toastList = new("Frame", {
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.fromOffset(286, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
}, toastGui)
new("UIListLayout", {
    HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom,
    SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
}, toastList)

local function notify(text, kind)
    if not (toastList and toastList.Parent) then return end
    -- keep the stack short so a busy moment can't fill the screen
    local cards = {}
    for _, c in ipairs(toastList:GetChildren()) do
        if c:IsA("Frame") then cards[#cards + 1] = c end
    end
    if #cards >= 5 then cards[1]:Destroy() end

    local col = kind == "good" and GOOD or kind == "bad" and BAD or accent()
    local card = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = PANEL, BackgroundTransparency = 1, BorderSizePixel = 0,
    }, toastList)
    corner(card, 11)
    local strokeInst = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 1 }, card)
    local stripe = new("Frame", {
        Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(7, 8),
        BackgroundColor3 = col, BorderSizePixel = 0, BackgroundTransparency = 1,
    }, card)
    corner(stripe, 2)
    local label = new("TextLabel", {
        Position = UDim2.fromOffset(20, 9), Size = UDim2.new(1, -32, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TEXT, TextTransparency = 1,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, card)
    new("UIPadding", { PaddingBottom = UDim.new(0, 9) }, card)

    tween(card, { BackgroundTransparency = 0.05 }, 0.16):Play()
    tween(strokeInst, { Transparency = 0.35 }, 0.16):Play()
    tween(stripe, { BackgroundTransparency = 0 }, 0.16):Play()
    tween(label, { TextTransparency = 0 }, 0.16):Play()

    task.delay(2.6, function()
        if not card.Parent then return end
        tween(card, { BackgroundTransparency = 1 }, 0.25):Play()
        tween(strokeInst, { Transparency = 1 }, 0.25):Play()
        tween(stripe, { BackgroundTransparency = 1 }, 0.25):Play()
        local fo = tween(label, { TextTransparency = 1 }, 0.25)
        fo.Completed:Connect(function() card:Destroy() end)
        fo:Play()
    end)
end

-------------------------------------------------------------------- cosmetics (Rivals unlock-all)
-- Ported from the khook unlocker. Everything is client-side:
--   * PlayerDataController.CurrentData.Data is wrapped in a proxy so CosmeticInventory and
--     EquippedEmotes read back the full catalog / your local emote picks
--   * the Equipment UI's server-bound FireServer calls are neutralised while active, and
--     slot / wrap-invert / emote-wheel clicks are captured into a local per-weapon selection
--   * GetWeaponData is rerouted so your local selection shows on the weapon
--   * ClientItem construction is hooked and live viewmodels are rebuilt, so the selection
--     shows on the weapon you hold in a match (needs debug.getupvalues / debug.getstack)
--   * emotes play locally, finishers play locally when you are the killer
-- Module loading is asynchronous (Cos.init, kicked off after the menu is built) so it
-- can never stall startup; the menu fills in the rarity list when it finishes.
local Cos = {
    ready = false, applied = false, err = nil, loading = true,
    sel = {},         -- [itemName] = { Skin = name, Wrap = { Name, Inverted }, Charm = name, Finisher = name }
    emoteSlots = {},  -- [slotKey] = emoteName
    rarities = {},
    inverted = false,
    onDone = nil,     -- set by the menu; called once loading finishes (ok or not)
}

do
    local getId = getthreadidentity or getidentity
    local setId = setthreadidentity or setidentity
    local cref = cloneref or function(x) return x end
    local RS = cref(game:GetService("ReplicatedStorage"))
    local CollectionService = game:GetService("CollectionService")
    local NONE = "NONE_COSMETIC"
    local ITEM_LIST = { "Skin", "Wrap", "Charm", "Finisher" }
    local ITEM_TYPES = { Skin = true, Wrap = true, Charm = true, Finisher = true }
    local RARITY_ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Unobtainable = 7 }
    local G = {}
    local Cat = { inv = {}, typeByName = {}, ver = 0 }

    local function chain(o, path)
        for _, k in ipairs(path) do
            if type(o) ~= "table" then return nil end
            o = rawget(o, k)
        end
        return o
    end

    local function cnotify(t, kind)
        pcall(notify, t, kind)
    end

    ---------------------------------------------------------------- loading game modules
    local function cosLoad()
        if not (debug and debug.getconstants and debug.setconstant and debug.getupvalue and debug.setupvalue
            and debug.getprotos and debug.getproto and debug.info) then
            return false, "executor lacks the debug library functions"
        end
        if not (getId and setId) then return false, "executor lacks thread identity functions" end
        local modules = RS:WaitForChild("Modules", 3)
        if not modules then return false, "not Rivals (no Modules folder)" end
        if not modules:FindFirstChild("CosmeticLibrary") then return false, "not Rivals (no CosmeticLibrary)" end

        local function wait(root, path)
            local o = root
            for _, n in ipairs(path) do
                o = o:WaitForChild(n, 10)
                if not o then return nil end
                o = cref(o)
            end
            return o
        end
        local function req(inst)
            if not inst then return nil end
            for _ = 1, 4 do
                local ok, r = pcall(require, inst)
                if ok then return r end
                task.wait(1)
            end
            return nil
        end

        local PS = lp:WaitForChild("PlayerScripts", 10)
        if not PS then return false, "PlayerScripts missing" end
        local ctl = PS:WaitForChild("Controllers", 10)
        local pmods = PS:WaitForChild("Modules", 10)
        if not (ctl and pmods) then return false, "client modules missing" end

        local want = {
            { "Lib",          modules, { "CosmeticLibrary" } },
            { "Items",        modules, { "ItemLibrary" } },
            { "PDU",          modules, { "PlayerDataUtility" } },
            { "PDC",          ctl,     { "PlayerDataController" } },
            { "Fighter",      ctl,     { "FighterController" } },
            { "Mech",         ctl,     { "MechanicsController" } },
            { "Equipment",    pmods,   { "UserInterface", "Equipment" } },
            { "Slot",         pmods,   { "CosmeticSlot" } },
            { "EquipEmote",   pmods,   { "Pages", "EquipEmote" } },
            { "PickEmote",    pmods,   { "Pages", "PickEmote" } },
            { "ClientEntity", pmods,   { "ClientReplicatedClasses", "ClientEntity" } },
            { "Lobby",        pmods,   { "UserInterface", "Lobby" } },
        }
        for _, w in ipairs(want) do
            local v = req(wait(w[2], w[3]))
            if v == nil then return false, "could not load " .. table.concat(w[3], ".") end
            G[w[1]] = v
        end
        -- in-match viewmodel modules; if any is missing only the viewmodel part fails
        G.ClientItem = req(wait(pmods, { "ClientReplicatedClasses", "ClientFighter", "ClientItem" }))
        G.ViewModel = req(wait(pmods, { "ClientReplicatedClasses", "ClientFighter", "ClientItem", "ClientViewModel" }))
        G.Enum = req(wait(modules, { "EnumLibrary" }))
        G.Emotes = wait(modules, { "Emotes" })
        G.Finishers = wait(modules, { "Finishers" })
        if not (G.Emotes and G.Finishers) then return false, "Emotes / Finishers folders missing" end
        if type(rawget(G.Lib, "Cosmetics")) ~= "table" then return false, "CosmeticLibrary.Cosmetics missing" end
        return true
    end

    ---------------------------------------------------------------- player data proxy (field spoofing)
    local Hook = { spoof = {}, restore = nil, conn = nil }

    local function hookRevert()
        local r = Hook.restore
        if r == nil then return end
        Hook.restore = nil
        rawset(r.Current, "Data", r.Inner)
    end

    local function hookLoad(cur, data)
        local r = Hook.restore
        if r ~= nil then
            if r.Current == cur then return end
            hookRevert()
        end
        rawset(cur, "Data", setmetatable({}, {
            __index = function(_, key)
                local s = Hook.spoof[key]
                if type(s) == "function" then return s() end
                if s ~= nil then return s end
                return rawget(data, key)
            end,
            __newindex = function(_, key, val)
                rawset(data, key, val)
            end,
        }))
        Hook.restore = { Current = cur, Inner = data }
    end

    local function hookLoadFrom(cur)
        local data = rawget(cur, "Data")
        if data == nil then return end
        hookLoad(cur, data)
    end

    local function hookInit()
        if Hook.conn ~= nil then return true end
        local added = rawget(G.PDC, "PlayerDataAdded")
        if added == nil then return false, "PlayerDataAdded signal unavailable" end
        Hook.conn = added:Connect(function()
            local cur = rawget(G.PDC, "CurrentData")
            if cur ~= nil then hookLoadFrom(cur) end
        end)
        local cur = rawget(G.PDC, "CurrentData")
        if cur ~= nil then hookLoadFrom(cur) end
        return true
    end

    local function hookOriginal(field)
        if Hook.restore ~= nil then return rawget(Hook.restore.Inner, field) end
        return chain(G.PDC, { "CurrentData", "Data", field })
    end

    local function hookFire(field)
        local cur = Hook.restore and Hook.restore.Current or rawget(G.PDC, "CurrentData")
        if cur == nil then return end
        local ev = chain(cur, { "_value_changed_events", field })
        if ev == nil then return end
        local mt = getmetatable(ev)
        local idx = type(mt) == "table" and rawget(mt, "__index")
        if type(idx) ~= "table" then return end
        local fire = rawget(idx, "Fire")
        if fire then coroutine.wrap(fire)(ev) end
    end

    local function hookStop()
        Hook.spoof = {}
        if Hook.conn ~= nil then
            Hook.conn:Disconnect()
            Hook.conn = nil
        end
        hookRevert()
    end

    ---------------------------------------------------------------- catalog
    local allItems
    local function rarityOn(r)
        return CONFIG.Cosmetics.Rarities[r] ~= false
    end

    local function catBuild()
        if not allItems then
            allItems = {}
            local items = rawget(G.Items, "Items")
            if type(items) == "table" then
                for k in next, items do allItems[k] = true end
            end
        end
        local inv, tb = {}, {}
        local cos = rawget(G.Lib, "Cosmetics")
        for name, c in next, cos do
            if type(c) == "table" then
                local t = rawget(c, "Type")
                if CONFIG.Cosmetics.Types[t] and rarityOn(rawget(c, "Rarity")) then
                    tb[name] = t
                    if t == "Wrap" or t == "Charm" or t == "Finisher" then
                        inv[name] = allItems
                    else
                        inv[name] = true
                    end
                end
            end
        end
        Cat.inv, Cat.typeByName = inv, tb
        Cat.ver = Cat.ver + 1
    end

    local merged, mergedOrig, mergedVer
    local function mergedInventory()
        local orig = hookOriginal("CosmeticInventory")
        if merged and mergedOrig == orig and mergedVer == Cat.ver then return merged end
        local out = {}
        if type(orig) == "table" then
            for k, v in next, orig do out[k] = v end
        end
        for k, v in next, Cat.inv do out[k] = v end
        merged, mergedOrig, mergedVer = out, orig, Cat.ver
        return out
    end

    local function emoteResolved()
        local out = {}
        for slot, name in next, Cos.emoteSlots do
            if Cat.typeByName[name] == "Emote" then out[slot] = { Name = name } end
        end
        return out
    end

    local function equippedEmotes()
        local orig = hookOriginal("EquippedEmotes")
        local t = type(orig) == "table" and table.clone(orig) or {}
        for k, v in next, emoteResolved() do t[k] = v end
        return t
    end

    ---------------------------------------------------------------- UI refresh
    local function methodCaller(obj, name)
        local mt = getmetatable(obj)
        local idx = type(mt) == "table" and rawget(mt, "__index")
        local f = type(idx) == "table" and rawget(idx, name)
        if type(f) ~= "function" then return nil end
        return function() coroutine.wrap(f)(obj) end
    end

    local function refreshScene(full)
        task.spawn(function()
            local prev = getId()
            setId(2)
            local fns = {}
            local cust = chain(G.Equipment, { "Interface", "Customize", "Cosmetics" })
            if cust then fns[#fns + 1] = methodCaller(cust, "OnStateChanged") end
            if full then
                if cust then fns[#fns + 1] = methodCaller(cust, "_BulkUpdateEquipped") end
                local buttons = rawget(G.Lobby, "Buttons")
                if buttons then fns[#fns + 1] = methodCaller(buttons, "_UpdateButtonInformation") end
                local fm = rawget(G.Equipment, "FloatingModel")
                if fm then fns[#fns + 1] = methodCaller(fm, "_GenerateViewModel") end
            end
            for _, f in ipairs(fns) do pcall(f) end
            setId(prev)
        end)
    end

    local syncViews -- assigned in the viewmodel part below

    local function selChanged()
        hookFire("WeaponInventory")
        hookFire("WeaponData")
        refreshScene(true)
        if syncViews then syncViews() end
        if Cos.refreshIcons then Cos.refreshIcons() end
    end

    local function setEmote(key, value)
        if Cos.emoteSlots[key] == value then return end
        Cos.emoteSlots[key] = value
        hookFire("EquippedEmotes")
    end

    ---------------------------------------------------------------- fighter lookups
    local function fighterFor(player)
        local map = rawget(G.Fighter, "_player_to_fighter")
        if type(map) ~= "table" then return nil end
        for _, f in next, map do
            if type(f) == "table" and rawget(f, "Player") == player then return f end
        end
        return nil
    end

    local function equippedItemName(player)
        local f = fighterFor(player)
        if not f then return nil end
        local it = rawget(f, "EquippedItem")
        if type(it) ~= "table" then return nil end
        return rawget(it, "Name")
    end

    ---------------------------------------------------------------- part: data spoof
    local function validChoice(item, ty, name)
        if name == nil then return false end
        if name == NONE then return true end
        if Cat.typeByName[name] ~= ty then return false end
        if ty == "Skin" then
            local c = rawget(rawget(G.Lib, "Cosmetics"), name)
            return type(c) == "table" and rawget(c, "ItemName") == item
        end
        return true
    end

    local P = {}

    P.data = {
        apply = function()
            local ok, err = hookInit()
            if not ok then return false, err end
            Hook.spoof.CosmeticInventory = mergedInventory
            Hook.spoof.EquippedEmotes = equippedEmotes
            hookFire("CosmeticInventory")
            hookFire("EquippedEmotes")
            refreshScene(false)
            return true
        end,
        revert = function()
            Hook.spoof.CosmeticInventory = nil
            Hook.spoof.EquippedEmotes = nil
            hookFire("CosmeticInventory")
            hookFire("EquippedEmotes")
            refreshScene(false)
        end,
    }

    ---------------------------------------------------------------- part: block equip remotes
    local blockerRestore
    P.blocker = {
        apply = function()
            if blockerRestore then return true end
            local opts = chain(G.Equipment, { "Interface", "Customize", "Options" })
            if type(opts) ~= "table" then return false, "Customize.Options not found" end
            local mt = getmetatable(opts)
            local idx = type(mt) == "table" and rawget(mt, "__index")
            local init = type(idx) == "table" and rawget(idx, "_Init")
            if type(init) ~= "function" then return false, "Options._Init not found" end
            local restore = {}
            for k in next, debug.getprotos(init) do
                local actives = debug.getproto(init, k, true)
                local p = actives and actives[1]
                if p ~= nil then
                    for k2, c in next, debug.getconstants(p) do
                        if c == "FireServer" then
                            restore[#restore + 1] = { Func = p, Idx = k2 }
                            debug.setconstant(p, k2, "GetChildren")
                            break
                        end
                    end
                end
            end
            if #restore == 0 then return false, "no FireServer constants found in Options._Init" end
            blockerRestore = restore
            return true
        end,
        revert = function()
            local r = blockerRestore
            if not r then return end
            blockerRestore = nil
            for _, x in ipairs(r) do
                debug.setconstant(x.Func, x.Idx, "FireServer")
            end
        end,
    }

    ---------------------------------------------------------------- selection capture (UI -> local store)
    local function pushChoice()
        local es = rawget(G.Equipment, "EquipmentState")
        if type(es) ~= "table" then return end
        local item, ty = rawget(es, "SelectedWeapon"), rawget(es, "CustomizingType")
        if item == nil or ty == nil or not ITEM_TYPES[ty] then return end
        local selected = rawget(es, "SelectedCosmetic") or NONE
        local sel = Cos.sel[item]
        if not sel then
            sel = {}
            Cos.sel[item] = sel
        end
        if ty == "Wrap" then
            sel.Wrap = { Name = selected, Inverted = Cos.inverted == true }
        else
            sel[ty] = selected
        end
        selChanged()
    end

    local function pushDeferred()
        task.defer(pushChoice)
    end

    local invertedRestore
    P.inverted = {
        apply = function()
            if invertedRestore then return true end
            local es = rawget(G.Equipment, "EquipmentState")
            if type(es) ~= "table" then return false, "EquipmentState not found" end
            local origMt = getmetatable(es)
            local origIdx = type(origMt) == "table" and rawget(origMt, "__index")
            if type(origIdx) ~= "table" then return false, "EquipmentState metatable not found" end
            local function wrapInverted(item)
                local sel = Cos.sel[item]
                local w = sel and sel.Wrap
                if w == nil then return nil end
                return w.Inverted == true
            end
            local item0 = rawget(es, "SelectedWeapon")
            if item0 ~= nil then Cos.inverted = wrapInverted(item0) == true end
            rawset(es, "CosmeticInverted", nil)
            setmetatable(es, {
                __index = function(_, k)
                    if k == "CosmeticInverted" then
                        local item = rawget(es, "SelectedWeapon")
                        if item ~= nil then
                            local v = wrapInverted(item)
                            Cos.inverted = v == true
                            return v
                        end
                    end
                    return rawget(origIdx, k)
                end,
                __newindex = function(self, k, v)
                    if k ~= "CosmeticInverted" or v == nil then
                        rawset(self, k, v)
                        return
                    end
                    Cos.inverted = v == true
                    pushDeferred()
                end,
            })
            invertedRestore = { es = es, mt = origMt }
            return true
        end,
        revert = function()
            local r = invertedRestore
            if not r then return end
            invertedRestore = nil
            setmetatable(r.es, r.mt)
        end,
    }

    local slotRestore, slotConns = nil, {}
    P.slots = {
        apply = function()
            if slotRestore then return true end
            local new_ = rawget(G.Slot, "new")
            if type(new_) ~= "function" then return false, "CosmeticSlot.new not found" end
            local proto = debug.getupvalue(new_, 1)
            if proto == nil then return false, "CosmeticSlot prototype upvalue not found" end
            debug.setupvalue(new_, 1, {
                __index = function(self, key)
                    if key ~= "Frame" then return rawget(proto, key) end
                    local src, fn = debug.info(2, "sf")
                    local isCos = src ~= nil and fn ~= nil and src:match("Cosmetics$") ~= nil
                    if isCos then isCos = type(debug.getupvalues(fn)[9]) == "boolean" end
                    if isCos then debug.setupvalue(fn, 9, false) end
                    return rawget(self, "Frame\0rahh")
                end,
                __newindex = function(self, key, val)
                    if key ~= "Frame" then
                        rawset(self, key, val)
                        return
                    end
                    local src = debug.info(3, "s")
                    if src ~= nil and src:match("Cosmetics$") ~= nil and not rawget(self, "IsLocked") then
                        local btn = val:FindFirstChild("Button")
                        if btn ~= nil then
                            slotConns[#slotConns + 1] = btn.MouseButton1Click:Connect(pushDeferred)
                        end
                    end
                    rawset(self, "Frame\0rahh", val)
                end,
            })
            slotRestore = { Func = new_, Proto = proto }
            return true
        end,
        revert = function()
            local r = slotRestore
            if not r then return end
            slotRestore = nil
            debug.setupvalue(r.Func, 1, r.Proto)
            for _, c in ipairs(slotConns) do c:Disconnect() end
            slotConns = {}
        end,
    }

    local wheelRestore
    P.wheel = {
        apply = function()
            if wheelRestore then return true end
            local mt = getmetatable(G.EquipEmote)
            if type(mt) ~= "table" then return false, "EquipEmote metatable not found" end
            local idx = rawget(mt, "__index")
            if type(idx) ~= "table" then return false, "EquipEmote.__index not found" end
            local pick = rawget(idx, "PickEmoteKey")
            if type(pick) ~= "function" then return false, "PickEmoteKey not found" end
            local ctrl = debug.getupvalue(pick, 2)
            if ctrl == nil then return false, "EmoteController upvalue not found" end
            debug.setupvalue(pick, 2, { EquipEmote = function(_, key, value) setEmote(key, value) end })
            wheelRestore = { Func = pick, Ctrl = ctrl }
            return true
        end,
        revert = function()
            local r = wheelRestore
            if not r then return end
            wheelRestore = nil
            debug.setupvalue(r.Func, 2, r.Ctrl)
        end,
    }

    ---------------------------------------------------------------- part: weapon data (shows local selection)
    local weaponRestore
    local function weaponPatch(name, orig, sel)
        local data = table.clone(orig)
        local changed = false
        for _, ty in ipairs(ITEM_LIST) do
            local entry, cname
            if ty == "Wrap" then
                entry = sel.Wrap
                cname = entry and entry.Name
            else
                cname = sel[ty]
            end
            if cname ~= nil and validChoice(name, ty, cname) then
                if cname == NONE then
                    data[ty] = nil
                elseif ty == "Wrap" then
                    data[ty] = { Name = cname, Inverted = entry.Inverted or nil }
                else
                    data[ty] = { Name = cname }
                end
                changed = true
            end
        end
        return data, changed
    end

    -- WeaponInventory as the UI sees it: entries with a local selection carry that Skin / Wrap /
    -- Charm, so icons read straight from player data match the weapon too
    local skinned = setmetatable({}, { __mode = "k" }) -- [real entry] = { Copy, Seen }
    local COSMETIC_FIELD = { Skin = true, Wrap = true, Charm = true, Finisher = true }

    local function skinnedEntry(orig, name, sel)
        local data, changed = weaponPatch(name, orig, sel)
        if not changed then
            skinned[orig] = nil
            return orig
        end
        local c = skinned[orig]
        if not c then
            c = { Copy = data, Seen = table.clone(orig) }
            skinned[orig] = c
            return data
        end
        -- keep the same table, and carry level / XP style writes across in both directions
        local copy, seen = c.Copy, c.Seen
        local keys = {}
        for k in next, orig do keys[k] = true end
        for k in next, copy do keys[k] = true end
        for k in next, keys do
            if not COSMETIC_FIELD[k] then
                if copy[k] ~= seen[k] and orig[k] == seen[k] then
                    rawset(orig, k, copy[k])
                else
                    copy[k] = orig[k]
                end
                seen[k] = orig[k]
            end
        end
        for k in next, COSMETIC_FIELD do copy[k] = data[k] end
        return copy
    end

    local function skinnedInventory()
        local inv = hookOriginal("WeaponInventory")
        if type(inv) ~= "table" then return inv end
        local out
        for i, e in next, inv do
            local name = type(e) == "table" and rawget(e, "Name")
            local sel = name and Cos.sel[name]
            if sel then
                local v = skinnedEntry(e, name, sel)
                if v ~= e then
                    out = out or table.clone(inv)
                    out[i] = v
                end
            end
        end
        return out or inv
    end

    P.weapon = {
        apply = function()
            if weaponRestore then return true end
            local mt = getmetatable(G.PDC)
            local idx = type(mt) == "table" and rawget(mt, "__index")
            local fn = type(idx) == "table" and rawget(idx, "GetWeaponData")
            if type(fn) ~= "function" then return false, "GetWeaponData unavailable" end
            local ci
            for k, c in next, debug.getconstants(fn) do
                if c == "GetWeaponData" then ci = k break end
            end
            if ci == nil then return false, "GetWeaponData constant not found" end
            debug.setconstant(fn, ci, "GetWeaponData\0ohaio")
            rawset(G.PDU, "GetWeaponData\0ohaio", function(_, ctx, name)
                local inv = hookOriginal("WeaponInventory")
                if type(inv) ~= "table" then return nil end
                local orig
                for _, e in next, inv do
                    if type(e) == "table" and rawget(e, "Name") == name then orig = e break end
                end
                if orig == nil then return nil end
                local player = type(ctx) == "table" and (rawget(ctx, "Player") or rawget(ctx, "_player_object")) or nil
                if not (typeof(player) == "Instance" and player:IsA("Player")) then player = lp end
                local sel = player == lp and Cos.sel[name] or nil
                if sel == nil then return orig end
                local data, changed = weaponPatch(name, orig, sel)
                if not changed then return orig end
                data.Level = rawget(orig, "Level")
                data.Prestige = rawget(orig, "Prestige")
                data.XP = rawget(orig, "XP")
                return data
            end)
            weaponRestore = { Func = fn, Idx = ci }
            Hook.spoof.WeaponInventory = skinnedInventory
            return true
        end,
        revert = function()
            local r = weaponRestore
            if not r then return end
            weaponRestore = nil
            debug.setconstant(r.Func, r.Idx, "GetWeaponData")
            rawset(G.PDU, "GetWeaponData\0ohaio", nil)
            Hook.spoof.WeaponInventory = nil
            hookFire("WeaponInventory")
            hookFire("WeaponData")
        end,
    }

    ---------------------------------------------------------------- part: local emote playback
    local function safe(f, ...)
        local ok, r = pcall(f, ...)
        if ok then return r end
        return nil
    end

    local function playResolvedEmote(entity, resolved)
        safe(entity.CancelEmote, entity)
        if not safe(entity.IsAlive, entity) then return end
        local m = G.Emotes:FindFirstChild(resolved.Name)
        if m == nil then return end
        local prev = getId()
        setId(2)
        local okm, mod = pcall(require, m)
        if okm then
            local humanoid = entity.Humanoid
            local obj = mod.new(humanoid)
            obj:SetSerial(resolved)
            entity._current_emote = obj
            entity.EmoteStatusChanged:Fire()
            task.spawn(pcall, obj.PlayServer, obj)
            task.spawn(pcall, obj.PlayClient, obj)
        end
        setId(prev)
    end

    local emoteUseRestore
    P.emoteUse = {
        apply = function()
            if emoteUseRestore then return true end
            local mt = getmetatable(G.PickEmote)
            local idx = type(mt) == "table" and rawget(mt, "__index")
            if type(idx) ~= "table" then return false, "PickEmote.__index not found" end
            local pickByKey = rawget(idx, "_PickByKey")
            if type(pickByKey) ~= "function" then return false, "PickEmote._PickByKey not found" end
            local mmt = getmetatable(G.Mech)
            local midx = type(mmt) == "table" and rawget(mmt, "__index")
            if type(midx) ~= "table" then return false, "MechanicsController.__index not found" end
            local simulate = rawget(midx, "SimulateInputBegan")
            if type(simulate) ~= "function" then return false, "MechanicsController.SimulateInputBegan not found" end
            local ctrl = debug.getupvalue(pickByKey, 1)
            if ctrl == nil then return false, "EmoteController upvalue not found" end
            local obj = setmetatable({
                UseEmote = function(_, slot)
                    local resolved = emoteResolved()[slot]
                    if resolved == nil then
                        return coroutine.wrap(ctrl.UseEmote)(ctrl, slot)
                    end
                    local f = fighterFor(lp)
                    local entity = f and rawget(f, "Entity")
                    if entity == nil then return nil end
                    playResolvedEmote(entity, resolved)
                    return nil
                end,
            }, { __index = ctrl })
            debug.setupvalue(pickByKey, 1, obj)
            debug.setupvalue(simulate, 8, obj)
            emoteUseRestore = { Pick = pickByKey, Sim = simulate, Ctrl = ctrl }
            return true
        end,
        revert = function()
            local r = emoteUseRestore
            if not r then return end
            emoteUseRestore = nil
            debug.setupvalue(r.Pick, 1, r.Ctrl)
            debug.setupvalue(r.Sim, 8, r.Ctrl)
        end,
    }

    ---------------------------------------------------------------- part: local finisher playback (you as killer)
    local CLONE_DESTROY = {
        LocalScript = true, Script = true, ModuleScript = true, BillboardGui = true, SurfaceGui = true,
        Beam = true, Trail = true, Fire = true, Sparkles = true, ForceField = true, Smoke = true,
        Light = true, IKControl = true,
    }

    local function makeClone(model)
        local arch = model.Archivable
        model.Archivable = true
        local c = model:Clone()
        model.Archivable = arch
        if c == nil then return nil end
        for _, d in ipairs(c:GetDescendants()) do
            if CLONE_DESTROY[d.ClassName] then
                d:Destroy()
            elseif d:IsA("BasePart") then
                d.Anchored = false
                if d.Transparency < 1 then d.Transparency = 0 end
            elseif d:IsA("ParticleEmitter") then
                d:Clear()
                d:Destroy()
            end
        end
        for _, tag in ipairs(CollectionService:GetTags(c)) do
            CollectionService:RemoveTag(c, tag)
        end
        return c
    end

    local function hideModel(model)
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") then
                d.Transparency = 1
            elseif d:IsA("Decal") then
                d:Destroy()
            elseif d:IsA("BillboardGui") then
                d.Enabled = false
            end
        end
    end

    local function playFinisherClone(clone, model, mod, a4, killer, serial, entity)
        local hum = clone:FindFirstChildOfClass("Humanoid")
        local hrp = clone:FindFirstChild("HumanoidRootPart")
        if hum == nil or hrp == nil then
            clone:Destroy()
            return
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        hum.Health = 0
        local parts = {}
        for _, d in ipairs(clone:GetChildren()) do
            if d:IsA("BasePart") then
                d.CollisionGroup = "Players"
                parts[#parts + 1] = d
            end
        end
        for i, p0 in ipairs(parts) do
            for j = i + 1, #parts do
                local ncc = Instance.new("NoCollisionConstraint")
                ncc.Part0 = p0
                ncc.Part1 = parts[j]
                ncc.Parent = p0
            end
        end
        clone:PivotTo(model:GetPivot())
        clone.Parent = model.Parent
        local prev = getId()
        setId(2)
        local cur = rawget(entity, "_current_finisher")
        if cur ~= nil then coroutine.wrap(cur.Destroy)(cur) end
        local fin = coroutine.wrap(rawget(mod, "new"))(hum, a4, killer)
        rawset(entity, "_current_finisher", fin)
        fin:SetSerial(serial)
        model.Destroying:Once(function()
            if clone.Parent ~= nil then clone:Destroy() end
        end)
        task.spawn(pcall, fin.PlayServer, fin)
        task.spawn(pcall, fin.PlayClient, fin)
        setId(prev)
    end

    local finisherRestore
    P.finisher = {
        apply = function()
            if finisherRestore then return true end
            local CE = G.ClientEntity
            local rfs = rawget(CE, "ReplicateFromServer")
            if type(rfs) ~= "function" then return false, "ReplicateFromServer not found" end
            local ci
            for k, c in next, debug.getconstants(rfs) do
                if c == "_PlayFinisher" then ci = k break end
            end
            if ci == nil then return false, "_PlayFinisher constant not found" end
            local orig = rawget(CE, "_PlayFinisher")
            if type(orig) ~= "function" then return false, "_PlayFinisher not found" end
            debug.setconstant(rfs, ci, "_PlayFinisher\0hello")
            rawset(CE, "_PlayFinisher\0hello", function(self, a3, a4, killer, serial)
                local function fallback()
                    return coroutine.wrap(orig)(self, a3, a4, killer, serial)
                end
                if killer ~= lp then return fallback() end
                local item = equippedItemName(killer)
                local sel = item and Cos.sel[item]
                local fin = sel and sel.Finisher
                if fin == nil or fin == NONE or Cat.typeByName[fin] ~= "Finisher" then return fallback() end
                local fm = G.Finishers:FindFirstChild(fin)
                if fm == nil then return fallback() end
                local model = rawget(self, "Model")
                if model == nil then return fallback() end
                local clone = makeClone(model)
                if clone == nil then return fallback() end
                local prev = getId()
                setId(2)
                local okm, mod = pcall(require, fm)
                setId(prev)
                if not okm then
                    clone:Destroy()
                    return fallback()
                end
                hideModel(model)
                playFinisherClone(clone, model, mod, a4, killer, serial, self)
                return nil
            end)
            finisherRestore = { Func = rfs, Idx = ci }
            return true
        end,
        revert = function()
            local r = finisherRestore
            if not r then return end
            finisherRestore = nil
            debug.setconstant(r.Func, r.Idx, "_PlayFinisher")
            rawset(G.ClientEntity, "_PlayFinisher\0hello", nil)
        end,
    }

    ---------------------------------------------------------------- part: in-match viewmodel
    -- A match builds each held weapon from replicated item data, not from GetWeaponData:
    --   1) new items are patched while ClientItem.new is constructing them
    --   2) items that already exist are rebuilt through ClientItem._CreateViewModel
    -- In viewmodel data the skin is stored in "Name" (the weapon name when there is no skin).
    local viewRestore
    local viewOriginal = setmetatable({}, { __mode = "k" }) -- [item] = unpatched data, plain keys
    local viewApplied = setmetatable({}, { __mode = "k" })  -- [item] = signature currently shown
    local syncBusy, syncAgain = false, false

    local function enumLookup(map, key)
        local t = type(G.Enum) == "table" and rawget(G.Enum, map)
        return type(t) == "table" and rawget(t, key) or nil
    end

    local function encodeKey(k)
        local e = enumLookup("_to_enum", k)
        if e == nil then return k end
        return e
    end

    local function decodeKeys(t)
        local out = {}
        for k, v in next, t do
            local d = enumLookup("_from_enum", k)
            if d == nil then d = k end
            out[d] = v
        end
        return out
    end

    local function encodeKeys(t)
        local out = {}
        for k, v in next, t do
            if type(k) == "string" then k = encodeKey(k) end
            out[k] = v
        end
        return out
    end

    -- the part of a selection that is visible on a viewmodel; nil = nothing to change
    local function viewChoice(name)
        local sel = Cos.applied and Cos.sel[name]
        if not sel then return nil end
        local c, sig = {}, {}
        if validChoice(name, "Skin", sel.Skin) then
            c.Skin = sel.Skin
            sig[#sig + 1] = "S=" .. sel.Skin
        end
        local w = sel.Wrap
        if w and validChoice(name, "Wrap", w.Name) then
            c.Wrap = w
            sig[#sig + 1] = "W=" .. w.Name .. (w.Inverted and "!" or "")
        end
        if validChoice(name, "Charm", sel.Charm) then
            c.Charm = sel.Charm
            sig[#sig + 1] = "C=" .. sel.Charm
        end
        if #sig == 0 then return nil end
        return c, table.concat(sig, ";")
    end

    -- writes a choice over viewmodel data; key() maps field names to the table's key format
    local function viewWrite(data, name, c, key)
        if c.Skin then
            data[key("Name")] = c.Skin == NONE and name or c.Skin
        end
        if c.Wrap then
            if c.Wrap.Name == NONE then
                data[key("Wrap")] = nil
            else
                data[key("Wrap")] = { Name = c.Wrap.Name, Inverted = c.Wrap.Inverted or nil }
            end
        end
        if c.Charm then
            if c.Charm == NONE then
                data[key("Charm")] = nil
            else
                data[key("Charm")] = { Name = c.Charm }
            end
        end
    end

    local function asIdentity(f, ...)
        local prev = getId()
        setId(2)
        local r = table.pack(pcall(coroutine.wrap(f), ...))
        setId(prev)
        if not r[1] then error(r[2], 0) end
        return table.unpack(r, 2, r.n)
    end

    local function rebuildItem(fighter, item, data)
        local CI, VM = G.ClientItem, G.ViewModel
        local old = rawget(item, "ViewModel")
        local create = rawget(CI, "_CreateViewModel")
        local arms
        local mt = getmetatable(fighter)
        local idx = type(mt) == "table" and rawget(mt, "__index")
        local getArms = type(idx) == "table" and rawget(idx, "GetArmsData")
        if getArms then arms = table.pack(pcall(coroutine.wrap(getArms), fighter)) end

        asIdentity(rawget(VM, "Destroy"), old)
        local payload = encodeKeys({ Data = encodeKeys(data) })
        local vm = asIdentity(create, item, payload)
        if vm == nil then error("_CreateViewModel returned nothing", 0) end
        rawset(item, "ViewModel", vm)

        local setArms = rawget(VM, "SetArmsData")
        if setArms and arms and arms[1] then
            pcall(asIdentity, setArms, vm, table.unpack(arms, 2, arms.n))
        end
        if rawget(fighter, "EquippedItem") ~= item then return end

        pcall(asIdentity, rawget(VM, "Equip"), vm, true)
        local spring = rawget(vm, "_equip_spring")
        if type(spring) == "table" then
            rawset(spring, "_position0", 0)
            rawset(spring, "_velocity0", 0)
        end
        local entity = rawget(fighter, "Entity")
        local emt = type(entity) == "table" and getmetatable(entity)
        local eidx = type(emt) == "table" and rawget(emt, "__index")
        local setIK = type(eidx) == "table" and rawget(eidx, "SetIKControlTargetItem")
        if setIK then
            pcall(asIdentity, setIK, entity, nil)
            pcall(asIdentity, setIK, entity, item)
        end
    end

    local function syncItem(fighter, item)
        local name = rawget(item, "Name")
        local vm = rawget(item, "ViewModel")
        if type(name) ~= "string" or type(vm) ~= "table" then return end
        local choice, sig = viewChoice(name)
        if viewApplied[item] == sig then return end

        local base = viewOriginal[item]
        if base == nil then
            local data = rawget(vm, "Data")
            if type(data) ~= "table" then return end
            base = decodeKeys(data)
            viewOriginal[item] = base
        end
        local data = table.clone(base)
        if choice then
            viewWrite(data, name, choice, function(k) return k end)
        end
        viewApplied[item] = sig
        local ok, err = pcall(rebuildItem, fighter, item, data)
        if not ok then
            warn("[cosmetics] viewmodel rebuild failed for " .. name .. ": " .. tostring(err))
        end
    end

    syncViews = function()
        if syncBusy then
            syncAgain = true
            return
        end
        syncBusy = true
        task.spawn(function()
            repeat
                syncAgain = false
                local fighter = fighterFor(lp)
                local items = fighter and rawget(fighter, "Items")
                if type(items) == "table" then
                    local list = {}
                    for _, it in next, items do
                        if type(it) == "table" then list[#list + 1] = it end
                    end
                    for _, it in ipairs(list) do
                        local ok, err = pcall(syncItem, fighter, it)
                        if not ok then warn("[cosmetics] viewmodel sync: " .. tostring(err)) end
                    end
                end
            until not syncAgain
            syncBusy = false
        end)
    end

    -- runs inside ClientItem.new, after .Info is set and before the viewmodel is created
    local function patchNewItem(item, slot)
        local fighter = rawget(item, "ClientFighter")
        local name = rawget(item, "Name")
        if type(fighter) ~= "table" or rawget(fighter, "Player") ~= lp or type(name) ~= "string" then return end
        -- safety net: rebuild after construction if the data could not be patched in place
        task.delay(0.25, function()
            if Cos.applied and syncViews then syncViews() end
        end)
        local choice, sig = viewChoice(name)
        if not choice or type(slot) ~= "table" then return end
        local holder = rawget(slot, 1)
        if type(holder) ~= "table" then holder = slot end
        local vm = rawget(holder, "ViewModel")
        if type(vm) ~= "table" then return end
        local data = rawget(vm, encodeKey("Data"))
        if type(data) ~= "table" then return end
        viewOriginal[item] = decodeKeys(data)
        viewWrite(data, name, choice, encodeKey)
        viewApplied[item] = sig
    end

    P.viewmodel = {
        apply = function()
            if viewRestore then return true end
            if not (debug.getupvalues and debug.getstack) then
                return false, "debug.getupvalues / debug.getstack unavailable"
            end
            if type(G.ClientItem) ~= "table" or type(G.ViewModel) ~= "table" or type(G.Enum) ~= "table" then
                return false, "ClientItem / ClientViewModel / EnumLibrary not loaded"
            end
            for _, fname in ipairs({ "Destroy", "Equip" }) do
                if type(rawget(G.ViewModel, fname)) ~= "function" then
                    return false, "ClientViewModel." .. fname .. " not found"
                end
            end
            if type(rawget(G.ClientItem, "_CreateViewModel")) ~= "function" then
                return false, "ClientItem._CreateViewModel not found"
            end
            local new_ = rawget(G.ClientItem, "new")
            if type(new_) ~= "function" then return false, "ClientItem.new not found" end

            local holder, key
            for _, up in next, debug.getupvalues(new_) do
                if type(up) == "table" then
                    for k, v in next, up do
                        if type(v) == "table" and rawget(v, "CreateSpectatorSound") ~= nil then
                            holder, key = up, k
                            break
                        end
                    end
                end
                if holder then break end
            end
            if not holder then return false, "ClientItem prototype upvalue not found" end

            local proto = holder[key]
            holder[key] = {
                __index = function(_, k) return proto[k] end,
                __newindex = function(self, k, v)
                    rawset(self, k, v)
                    if k ~= "Info" then return end
                    setmetatable(self, proto)
                    local slot = debug.getstack(2, 1)
                    local ok, err = pcall(patchNewItem, self, slot)
                    if not ok then warn("[cosmetics] new item patch: " .. tostring(err)) end
                end,
            }
            viewRestore = { Holder = holder, Key = key, Proto = proto }
            return true
        end,
        revert = function()
            local r = viewRestore
            if not r then return end
            viewRestore = nil
            r.Holder[r.Key] = r.Proto
            syncViews() -- Cos.applied is false here, so every changed item goes back to its original
        end,
    }

    ---------------------------------------------------------------- part: weapon icons (hotbar / HUD)
    -- Wraps the game's image lookup and also swaps images already on screen, so a HUD slot
    -- built from the real weapon data shows the selected skin.
    P.icons = (function()
        local FIELDS = { "Image", "ImageHighResolution", "ImageCentered" }
        local SKIP = { "customize", "cosmetic", "killfeed", "kill feed" } -- places that must show real icons
        local map = {}                                   -- [real image] = selected skin image
        local tracked = setmetatable({}, { __mode = "k" }) -- [gui image] = { Original, Spoof }
        local links = setmetatable({}, { __mode = "k" })   -- [gui image] = connection
        local rootConn, hooked

        local function infoFor(name)
            local out = {}
            for _, src in ipairs({ chain(G.Items, { "ViewModels", name }), chain(G.Lib, { "Cosmetics", name }),
                chain(G.Items, { "Items", name }) }) do
                if type(src) == "table" then out[#out + 1] = src end
            end
            return out
        end

        local function imageOf(name, field)
            local infos = infoFor(name)
            for _, f in ipairs({ field, "Image" }) do
                for _, i in ipairs(infos) do
                    local v = rawget(i, f)
                    if v ~= nil and v ~= "" then return v end
                end
            end
            return nil
        end

        local function selectedSkin(weapon)
            local sel = Cos.applied and Cos.sel[weapon]
            local skin = sel and sel.Skin
            if skin == nil or not validChoice(weapon, "Skin", skin) then return nil end
            if skin == NONE then return weapon end
            return skin
        end

        local function buildMap()
            map = {}
            if not Cos.applied then return end
            local inv = hookOriginal("WeaponInventory")
            for weapon in next, Cos.sel do
                local skin = selectedSkin(weapon)
                if skin then
                    local sources = { weapon }
                    if type(inv) == "table" then
                        for _, e in next, inv do
                            if type(e) == "table" and rawget(e, "Name") == weapon then
                                local real = chain(e, { "Skin", "Name" })
                                if real then sources[#sources + 1] = real end
                            end
                        end
                    end
                    for _, source in ipairs(sources) do
                        if source ~= skin then
                            for _, info in ipairs(infoFor(source)) do
                                for _, f in ipairs(FIELDS) do
                                    local from, to = rawget(info, f), imageOf(skin, f)
                                    if from ~= nil and from ~= "" and to and from ~= to then
                                        map[tostring(from)] = tostring(to)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        local function skipped(gui)
            local o = gui
            while o and o:IsA("GuiBase2d") do
                local n = o.Name:lower()
                if n:sub(1, 4) == "esp_" then return true end
                for _, word in ipairs(SKIP) do
                    if n:find(word, 1, true) then return true end
                end
                o = o.Parent
            end
            return false
        end

        local function paint(img)
            local current = img.Image
            local t = tracked[img]
            if t and current == t.Spoof then return end
            local to = map[current]
            if to and not skipped(img) then
                tracked[img] = { Original = current, Spoof = to }
                img.Image = to
            else
                tracked[img] = nil
            end
        end

        local function watch(o)
            if not (o:IsA("ImageLabel") or o:IsA("ImageButton")) or links[o] then return end
            links[o] = o:GetPropertyChangedSignal("Image"):Connect(function() pcall(paint, o) end)
            pcall(paint, o)
        end

        local function restoreAll()
            local list = {}
            for img, t in next, tracked do list[img] = t end
            table.clear(tracked)
            for img, t in next, list do
                pcall(function()
                    if img.Image == t.Spoof then img.Image = t.Original end
                end)
            end
        end

        local function refresh()
            if not rootConn then return end
            map = {}
            restoreAll()
            buildMap()
            for img in next, links do pcall(paint, img) end
        end

        return {
            apply = function()
                if rootConn then return true end
                local gui = lp:FindFirstChildOfClass("PlayerGui")
                if not gui then return false, "PlayerGui not found" end
                local orig = rawget(G.Items, "GetViewModelImageFromWeaponData")
                if type(orig) == "function" then
                    rawset(G.Items, "GetViewModelImageFromWeaponData", function(self, data, ...)
                        local weapon = type(data) == "table" and data.Name
                        local skin = weapon and selectedSkin(weapon)
                        if skin then
                            local to = imageOf(skin, (...) and "ImageHighResolution" or "Image")
                            if to then return to end
                        end
                        return orig(self, data, ...)
                    end)
                    hooked = orig
                end
                Cos.refreshIcons = refresh
                rootConn = gui.DescendantAdded:Connect(watch)
                buildMap()
                for _, d in ipairs(gui:GetDescendants()) do watch(d) end
                return true
            end,
            revert = function()
                Cos.refreshIcons = nil
                if hooked then
                    rawset(G.Items, "GetViewModelImageFromWeaponData", hooked)
                    hooked = nil
                end
                if rootConn then
                    rootConn:Disconnect()
                    rootConn = nil
                end
                for _, c in next, links do c:Disconnect() end
                table.clear(links)
                map = {}
                restoreAll()
            end,
        }
    end)()

    ---------------------------------------------------------------- public api
    local ORDER = { "data", "blocker", "inverted", "slots", "wheel", "weapon", "viewmodel", "icons", "emoteUse", "finisher" }

    function Cos.apply()
        if Cos.applied or not Cos.ready then return end
        Cos.applied = true
        catBuild()
        local fails = {}
        for _, name in ipairs(ORDER) do
            local ok, a, b = pcall(P[name].apply)
            if not ok then
                fails[#fails + 1] = name .. ": " .. tostring(a)
            elseif a == false then
                fails[#fails + 1] = name .. ": " .. tostring(b)
            end
        end
        selChanged()
        if #fails > 0 then
            cnotify("Cosmetics partial: " .. table.concat(fails, "; "), "bad")
            warn("[cosmetics] " .. table.concat(fails, "\n[cosmetics] "))
        else
            cnotify("Cosmetics unlocked", "good")
        end
    end

    function Cos.revert()
        if not Cos.applied then
            hookStop()
            return
        end
        Cos.applied = false
        for i = #ORDER, 1, -1 do
            pcall(P[ORDER[i]].revert)
        end
        hookStop()
        pcall(refreshScene, true)
    end

    function Cos.sync()
        if not Cos.ready then return end
        if CONFIG.Cosmetics.UnlockAll then
            Cos.apply()
        else
            Cos.revert()
        end
    end

    function Cos.rebuild()
        if not Cos.ready then return end
        catBuild()
        if Cos.applied then
            hookFire("CosmeticInventory")
            hookFire("EquippedEmotes")
            hookFire("WeaponInventory")
            hookFire("WeaponData")
            refreshScene(true)
        end
    end

    function Cos.clearSel()
        Cos.sel = {}
        Cos.emoteSlots = {}
        if Cos.applied then
            hookFire("EquippedEmotes")
            selChanged()
        end
    end

    ---------------------------------------------------------------- skin changer api (used by the menu)
    function Cos.weapons()
        local out = {}
        local items = chain(G.Items, { "Items" })
        if type(items) == "table" then
            for k in next, items do
                if type(k) == "string" then out[#out + 1] = k end
            end
        end
        table.sort(out)
        return out
    end

    function Cos.heldWeapon()
        return equippedItemName(lp)
    end

    -- weapon = nil lists cosmetics for "all weapons" (skins are per weapon, so none then)
    function Cos.options(weapon, ty)
        local out = {}
        if not Cos.ready then return out end
        if next(Cat.typeByName) == nil then catBuild() end
        local cos = rawget(G.Lib, "Cosmetics")
        for name, t in next, Cat.typeByName do
            local c = rawget(cos, name)
            if t == ty and c and (ty ~= "Skin" or rawget(c, "ItemName") == weapon) then
                out[#out + 1] = { Name = name, Image = rawget(c, "Image"), Rarity = rawget(c, "Rarity") }
            end
        end
        table.sort(out, function(a, b) return a.Name < b.Name end)
        return out
    end

    function Cos.choice(weapon, ty)
        local sel = weapon and Cos.sel[weapon]
        local v = sel and sel[ty]
        if ty == "Wrap" and v then return v.Name, v.Inverted == true end
        return v, false
    end

    -- value: cosmetic name, NONE_COSMETIC, or nil (back to what you really have)
    function Cos.choose(weapon, ty, value, inverted)
        for _, item in ipairs(weapon and { weapon } or Cos.weapons()) do
            local sel = Cos.sel[item] or {}
            if ty == "Wrap" then
                sel.Wrap = value and { Name = value, Inverted = inverted == true } or nil
            else
                sel[ty] = value
            end
            Cos.sel[item] = next(sel) and sel or nil
        end
        if Cos.applied then selChanged() end
    end

    ---------------------------------------------------------------- config import / export
    function Cos.export()
        local emotes = {}
        for key, name in next, Cos.emoteSlots do
            -- stored as a list so number keys survive JSON
            emotes[#emotes + 1] = { Key = key, Name = name }
        end
        return { Selections = Cos.sel, Emotes = emotes }
    end

    function Cos.import(data)
        data = type(data) == "table" and data or {}
        local sel, emotes = {}, {}
        for item, saved in pairs(type(data.Selections) == "table" and data.Selections or {}) do
            if type(item) == "string" and type(saved) == "table" then
                local out = {}
                for _, ty in ipairs({ "Skin", "Charm", "Finisher" }) do
                    if type(saved[ty]) == "string" then out[ty] = saved[ty] end
                end
                local w = saved.Wrap
                if type(w) == "table" and type(w.Name) == "string" then
                    out.Wrap = { Name = w.Name, Inverted = w.Inverted == true }
                end
                if next(out) then sel[item] = out end
            end
        end
        for _, e in ipairs(type(data.Emotes) == "table" and data.Emotes or {}) do
            if type(e) == "table" and e.Key ~= nil and type(e.Name) == "string" then
                emotes[e.Key] = e.Name
            end
        end
        Cos.sel, Cos.emoteSlots = sel, emotes
        if Cos.applied then
            hookFire("EquippedEmotes")
            selChanged()
        end
    end

    ---------------------------------------------------------------- startup (async, called after the menu is built)
    function Cos.init()
        local okLoad, errLoad = pcall(cosLoad)
        if okLoad and errLoad == true then
            Cos.ready = true
            local seen = {}
            for _, c in next, rawget(G.Lib, "Cosmetics") do
                if type(c) == "table" then
                    local r = rawget(c, "Rarity")
                    if type(r) == "string" and not seen[r] then
                        seen[r] = true
                        Cos.rarities[#Cos.rarities + 1] = r
                        if CONFIG.Cosmetics.Rarities[r] == nil then
                            CONFIG.Cosmetics.Rarities[r] = true
                        end
                        DEFAULTS.Cosmetics.Rarities[r] = true
                    end
                end
            end
            table.sort(Cos.rarities, function(a, b)
                local oa, ob = RARITY_ORDER[a] or 99, RARITY_ORDER[b] or 99
                if oa ~= ob then return oa < ob end
                return a < b
            end)
        else
            Cos.err = okLoad and errLoad or tostring(errLoad)
        end
        Cos.loading = false
        if Cos.onDone then pcall(Cos.onDone) end
    end
end

-------------------------------------------------------------------- anti-cheat bypass (movement desync)
-- Zero-overhead movement AC bypass. All hot paths avoid pcall, function calls,
-- table iteration, and string ops. Heavy work (connection scanning) is deferred
-- off the render thread.
local ACBypass = (function()
    local AB = {
        active       = false,
        serverCF     = nil,
        desyncActive = false,
        _acConns     = {},
        _hookDone    = false,
        _scanFrame   = 0,
        _hrpNI       = nil,     -- cached __newindex for HRP metatable
        _hrpNIReady  = false,
    }

    -- upvalue locals -- accessed every frame, zero table lookups
    local V0            = Vector3.zero
    local _lp           = game:GetService("Players").LocalPlayer
    local _rs           = game:GetService("RunService")
    local _ws           = workspace
    local _tick         = tick
    local _sfind        = string.find
    local _slower       = string.lower
    local _typeof       = typeof
    local _rawget       = rawget
    local _tinsert      = table.insert
    local _mathRandom   = math.random
    local _sethidden    = sethiddenproperty  -- nil if executor lacks it
    local _getconns     = getconnections     -- nil if executor lacks it
    local _getinfo      = debug.getinfo
    local _getupvalues  = debug.getupvalues
    local _hookMM       = hookmetamethod
    local _getNCM       = getnamecallmethod
    local _checkCaller  = checkcaller
    local _newCC        = newcclosure or function(f) return f end
    local _getRawMT     = getrawmetatable
    local _taskDefer    = task and task.defer or nil

    -- velocity spoof state -- raw upvalues, no table lookup
    local _prevPos   = nil
    local _prevTime  = 0

    -- frame counter for scan throttle (integer compare, not float)
    local _frameCount   = 0
    local _scanInterval = 300  -- frames (~5s at 60fps), recalc on start

    ---------------------------------------------------------------------------
    -- Remote classification -- cached per instance, single combined pattern
    ---------------------------------------------------------------------------
    -- one gmatch-friendly pattern that covers all AC keywords
    local _acPattern = "movement|position|teleport|velocity|speed|detect|flag|report|violation|check|anticheat|anti_cheat|ac_|validate|verify|sync"
    -- split into plain-find set for Lua (no alternation in string.find plain mode)
    local _acWords = {}
    for w in string.gmatch(_acPattern, "[^|]+") do _acWords[#_acWords + 1] = w end

    local _acParentWords = { "anticheat", "anti_cheat", "validation", "detection", "security" }

    -- instance -> true/false cache so we never re-check the same remote twice
    local _remoteCache = setmetatable({}, { __mode = "k" })

    local function classifyRemote(inst)
        local cached = _remoteCache[inst]
        if cached ~= nil then return cached end
        local hit = false
        local n = _slower(inst.Name)
        for i = 1, #_acWords do
            if _sfind(n, _acWords[i], 1, true) then hit = true break end
        end
        if not hit then
            local p = inst.Parent
            while p and p ~= game do
                local pn = _slower(p.Name)
                for i = 1, #_acParentWords do
                    if _sfind(pn, _acParentWords[i], 1, true) then hit = true break end
                end
                if hit then break end
                p = p.Parent
            end
        end
        _remoteCache[inst] = hit
        return hit
    end

    ---------------------------------------------------------------------------
    -- Layer 1: Remote silencer -- single-branch fast path in __namecall
    ---------------------------------------------------------------------------
    local function installHook()
        if AB._hookDone then return true end
        if not (_hookMM and _getNCM and _checkCaller) then return false end

        local prev
        prev = _hookMM(game, "__namecall", _newCC(function(self, ...)
            -- fast exit: bypass inactive or caller is us
            if AB.active and not _checkCaller() then
                local m = _getNCM()
                -- branch only on the two methods we care about
                if m == "FireServer" or m == "InvokeServer" then
                    if _typeof(self) == "Instance" then
                        local cn = self.ClassName
                        if cn == "RemoteEvent" or cn == "RemoteFunction" then
                            if classifyRemote(self) then
                                -- Drop the packet entirely. Both method shapes
                                -- return nil to the caller (FireServer returns
                                -- nothing; InvokeServer gets nil in place of
                                -- the remote response).
                                return nil
                            end
                        end
                    end
                end
            end
            return prev(self, ...)
        end))

        AB._hookDone = true
        return true
    end

    ---------------------------------------------------------------------------
    -- Layer 2 + 3: Desync + velocity -- inlined into writeCFrame, no function calls
    ---------------------------------------------------------------------------

    -- cache the HRP's __newindex once per character spawn
    local function cacheNI(hrp)
        if AB._hrpNIReady then return end
        if _getRawMT then
            local mt = _getRawMT(hrp)
            AB._hrpNI = mt and _rawget(mt, "__newindex") or nil
        end
        AB._hrpNIReady = true
    end

    -- character change -> invalidate cache
    _lp.CharacterAdded:Connect(function()
        AB._hrpNIReady = false
        AB._hrpNI = nil
    end)

    ---------------------------------------------------------------------------
    -- Layer 4: Connection scanner -- deferred off render thread
    ---------------------------------------------------------------------------
    local function scanConnections()
        if not _getconns then return end
        local signals = { _rs.Heartbeat, _rs.Stepped }
        for si = 1, 2 do
            local ok, conns = pcall(_getconns, signals[si])
            if ok and conns then
                for ci = 1, #conns do
                    local conn = conns[ci]
                    local disable = false
                    -- check function source/name
                    if _getinfo and conn.Function then
                        local ok2, info = pcall(_getinfo, conn.Function)
                        if ok2 and info then
                            local combined = _slower((info.source or "") .. " " .. (info.name or ""))
                            for wi = 1, #_acWords do
                                if _sfind(combined, _acWords[wi], 1, true) then
                                    disable = true
                                    break
                                end
                            end
                        end
                    end
                    -- check upvalues for AC remote references
                    if not disable and _getupvalues and conn.Function then
                        local ok3, ups = pcall(_getupvalues, conn.Function)
                        if ok3 and ups then
                            for _, v in pairs(ups) do
                                if _typeof(v) == "Instance" then
                                    local cn = v.ClassName
                                    if (cn == "RemoteEvent" or cn == "RemoteFunction")
                                        and classifyRemote(v) then
                                        disable = true
                                        break
                                    end
                                end
                            end
                        end
                    end
                    if disable then
                        pcall(conn.Disable, conn)
                        _tinsert(AB._acConns, conn)
                    end
                end
            end
        end
    end

    -- fire the scan off the main thread so it never costs a frame
    local function deferScan()
        if _taskDefer then
            _taskDefer(scanConnections)
        else
            coroutine.wrap(scanConnections)()
        end
    end

    ---------------------------------------------------------------------------
    -- writeCFrame -- the single hot function all movement cheats call
    -- everything inlined, zero pcall in the common path, one property write
    ---------------------------------------------------------------------------
    function AB:writeCFrame(hrp, cf)
        if not hrp then return end

        -- fast path: bypass not active
        if not self.active then
            hrp.CFrame = cf
            hrp.AssemblyLinearVelocity = V0
            hrp.AssemblyAngularVelocity = V0
            return
        end

        local c = CONFIG.ACBypass

        -- desync: save legit position once per desync window
        if c.PositionDesync and not self.desyncActive then
            self.serverCF = hrp.CFrame
            self.desyncActive = true
        end

        -- velocity spoof: inline math, no function call
        if c.VelocitySpoof then
            local t = _tick()
            local dt = t - _prevTime
            if dt < 0.001 then dt = 0.016 end
            local pos = cf.Position
            if _prevPos then
                local dx = pos.X - _prevPos.X
                local dy = pos.Y - _prevPos.Y
                local dz = pos.Z - _prevPos.Z
                local speed2 = dx * dx + dy * dy + dz * dz
                -- 85^2 = 7225
                if speed2 > 7225 then
                    local inv = 85 / (speed2 ^ 0.5)
                    hrp.AssemblyLinearVelocity = Vector3.new(dx * inv, dy * inv, dz * inv)
                elseif speed2 > 1 then
                    local idt = 1 / dt
                    hrp.AssemblyLinearVelocity = Vector3.new(dx * idt, dy * idt, dz * idt)
                end
            end
            _prevPos = pos
            _prevTime = t
        end

        -- single CFrame write -- the fastest reliable path
        -- prefer cached __newindex (skips property-change signal dispatch)
        cacheNI(hrp)
        local ni = self._hrpNI
        if ni then
            ni(hrp, "CFrame", cf)
            ni(hrp, "AssemblyAngularVelocity", V0)
        else
            hrp.CFrame = cf
            hrp.AssemblyAngularVelocity = V0
        end
    end

    ---------------------------------------------------------------------------
    -- Desync end -- called when movement cheat returns to legit position
    ---------------------------------------------------------------------------
    function AB:endDesync()
        if not self.desyncActive then return end
        self.desyncActive = false
        if CONFIG.ACBypass.PositionDesync and self.serverCF and _sethidden then
            local hrp = _lp.Character and _lp.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                pcall(_sethidden, hrp, "CFrame_Original", self.serverCF)
                pcall(_sethidden, hrp, "Position", self.serverCF.Position)
            end
        end
    end

    ---------------------------------------------------------------------------
    -- Lifecycle
    ---------------------------------------------------------------------------
    local _hbConn = nil

    function AB:start()
        if self.active then return true end
        if not CONFIG.ACBypass.Enabled then return false end

        -- remote hook (one-time, fast)
        if CONFIG.ACBypass.SilenceRemotes then installHook() end

        -- compute scan interval in frames from seconds
        _scanInterval = math.max(60, math.floor((CONFIG.ACBypass.ScanInterval or 5) * 60))
        _frameCount = _scanInterval -- trigger first scan immediately

        -- initial scan (deferred)
        if CONFIG.ACBypass.ConnectionScan then deferScan() end

        -- lightweight heartbeat: integer compare + serverCF snapshot
        if not _hbConn then
            _hbConn = _rs.Heartbeat:Connect(function()
                if not AB.active then return end
                -- periodic re-scan via frame counter (zero-cost integer compare)
                if CONFIG.ACBypass.ConnectionScan then
                    _frameCount = _frameCount + 1
                    if _frameCount >= _scanInterval then
                        _frameCount = 0
                        deferScan()
                    end
                end
                -- update server position when not desyncing
                if not AB.desyncActive then
                    local char = _lp.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp then AB.serverCF = hrp.CFrame end
                end
            end)
        end

        self.active = true
        return true
    end

    function AB:stop()
        self.active = false
        self.desyncActive = false
        self.serverCF = nil
        _prevPos = nil
        _prevTime = 0
        _frameCount = 0

        for i = 1, #self._acConns do
            pcall(self._acConns[i].Enable, self._acConns[i])
        end
        self._acConns = {}

        if _hbConn then
            _hbConn:Disconnect()
            _hbConn = nil
        end
    end

    return AB
end)()

-------------------------------------------------------------------- AC bypass lockdown
-- The bypass is a built-in, not a feature. These are the fixed values; the table
-- is sealed behind a proxy so nothing -- a preset, a loaded config file, a stray
-- assignment, or anything running in the same environment -- can turn it off or
-- retune it. Reads pass through, writes are swallowed.
local AC_LOCKED = {
    Enabled = true,
    SilenceRemotes = true,
    PositionDesync = true,
    VelocitySpoof = true,
    ConnectionScan = true,
    ScanInterval = 5,
}
do
    local backing = {}
    for k, v in pairs(AC_LOCKED) do backing[k] = v end
    CONFIG.ACBypass = setmetatable({}, {
        __index = function(_, k) return backing[k] end,
        __newindex = function() end,              -- writes are ignored, silently
        __len = function() return 0 end,
        __pairs = function() return next, backing, nil end,
        __metatable = "locked",                   -- blocks getmetatable tampering
    })
end

-- Keep it running for the whole session: start immediately, and re-arm if
-- anything ever manages to stop it (character reset, error in a connection, etc).
task.spawn(function()
    local warned = false
    while scriptAlive do
        if not ACBypass.active then
            local ok = pcall(function() return ACBypass:start() end)
            if not ok or not ACBypass.active then
                if not warned then
                    warned = true
                    warn("[Deathware] AC bypass could not start (executor lacks hookmetamethod/getconnections)")
                end
            else
                warned = false
            end
        end
        task.wait(2)
    end
end)

-------------------------------------------------------------------- ragebot (resolver core, rewritten)
-- Autoshoot built on the same real remote (ReplicatedStorage.Remotes.Replication.Fighter.UseItem,
-- StartShooting) and the same FighterController/EquippedItem wiring as before. What changed:
--   * Resolver: voided/airborne enemies get a velocity-extrapolated backtrack position instead of a
--     frozen last-seen point, so they stay a valid target for longer and the aim doesn't go stale.
--   * AutoPriorityVoided: currently-voided enemies (other void-spammers) are preferred targets, since
--     a legit player can't touch them back -- this is the actual "beat HVH" lever.
--   * Target priority modes (Cursor / Health / Distance) + sticky-target hysteresis so the bot doesn't
--     flicker between near-equal targets every frame.
--   * VoidOnReload actually does something now: it was read by PRESETS.hvh but never implemented --
--     the hide phase now extends automatically while the equipped item looks like it's reloading/empty.
--   * ShootAttempts is config-driven (was hardcoded to 3 total shots); burst shots after the first carry
--     a sub-stud position jitter so the server doesn't see identical repeated payloads.
--   * Shot interval gets a small randomized jitter on top of ShootDelay/RapidFire so the fire cadence
--     isn't perfectly even (a dead-flat interval is one of the easier serverside/anti-cheat tells).
local Ragebot = (function()
    local RB = { ready = false, err = nil, conn = nil, running = false }
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local LocalPlayer = Players.LocalPlayer
    local now = os.clock

    local function R()
        return CONFIG.Ragebot
    end

    -- Mirror Deathware CONFIG.Ragebot into runtime config each tick
    local function liveCfg()
        local r = R()
        return {
            Enabled = r.Enabled == true,
            HitPart = r.HitPart or "Head",
            HitChance = tonumber(r.HitChance) or 100,
            FOVRadius = tonumber(r.FOVRadius) or 180,
            MaxDistance = tonumber(r.MaxDistance) or 0,
            WallCheck = r.WallCheck == true,
            TeamCheck = r.TeamCheck ~= false,
            ShootDelay = tonumber(r.ShootDelay) or 0.05,
            Prediction = r.Prediction ~= false,
            AlwaysBackstab = r.AlwaysBackstab == true,
            RequireKey = r.RequireKey == true,
            ShootAttempts = math.clamp(math.floor(tonumber(r.ShootAttempts) or 3), 1, 6),
            TargetPriority = r.TargetPriority or "Cursor", -- Cursor | Health | Distance
            AutoPriorityVoided = r.AutoPriorityVoided ~= false,
            VoidSpam = {
                Enabled = r.VoidSpam == true,
                HideDuration = tonumber(r.VoidHide) or 0.5,
                AttackDuration = tonumber(r.VoidAttack) or 0.5,
                OnReload = r.VoidOnReload == true,
            },
            FakePos = {
                GodEnabled = r.FakePos == true,
                StayFake = r.FakePosStay == true,
                Y = tonumber(r.FakePosY) or 8,
                Hold = tonumber(r.FakePosHold) or 0.1,
            },
            PreferredWeapon = {
                Enabled = r.PreferredWeaponEnabled == true,
                Priority = type(r.PreferredSlots) == "table" and r.PreferredSlots or {},
                AutoSwitchWhenEmpty = r.SwapWhenEmpty ~= false,
            },
            RapidFire = r.RapidFire == true,
        }
    end

    local State = {
        target2D = nil,
        _shootingNow = false,
        _lastAutoShotServer = 0,
        _lastRapidShotTime = 0,
        _autoshootWillHit = nil,
    }

    local charCache = setmetatable({}, { __mode = "k" })

    local function getCharData(char)
        if not char or not char.Parent then return nil end
        local data = charCache[char]
        if data and data.root and data.root.Parent and data.humanoid and data.humanoid.Parent then
            return data
        end
        local root = char:FindFirstChild("HumanoidRootPart")
            or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Torso")
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        data = { root = root, humanoid = humanoid, parts = {} }
        charCache[char] = data
        return data
    end

    local function getPart(char, name)
        local data = getCharData(char)
        if not data then return nil end
        local cached = data.parts[name]
        if cached and cached.Parent then return cached end
        local part = char:FindFirstChild(name, true)
        if part and part:IsA("BasePart") then
            data.parts[name] = part
            return part
        end
        return nil
    end

    local function isAlive(char)
        local data = getCharData(char)
        return data ~= nil and data.humanoid ~= nil and data.humanoid.Health > 0
    end

    local function getLocalHRP()
        local char = LocalPlayer.Character
        if not char then return nil end
        local data = getCharData(char)
        return data and data.root or nil
    end

    local FC, EnumLibrary, UseItem, Utility, ReplicatedClass
    local START_SHOOTING

    local function getLocalFighter()
        return FC and FC.LocalFighter or nil
    end

    local function itemGet(item, key)
        if type(item) ~= "table" then return nil end
        local ok, v = pcall(function()
            if type(item.Get) == "function" then return item:Get(key) end
        end)
        if ok and v ~= nil then return v end
        return rawget(item, key)
    end

    local function itemName(item)
        local n = itemGet(item, "Name")
        if type(n) == "string" then return n end
        if type(item) == "table" and type(item.Name) == "string" then return item.Name end
        return nil
    end

    local function itemInfo(item)
        local info = itemGet(item, "Info")
        if type(info) == "table" then return info end
        return nil
    end

    local weaponCache = { item = nil, result = nil }
    local function classifyWeapon(item)
        if not item then return "UNKNOWN" end
        if weaponCache.item == item and weaponCache.result then return weaponCache.result end
        local info = itemInfo(item)
        local result = "UNKNOWN"
        if type(info) == "table" then
            if info.AttackReach ~= nil then result = "MELEE"
            elseif info.MaxAmmo ~= nil then result = "GUN" end
        end
        weaponCache.item, weaponCache.result = item, result
        return result
    end

    local function isMelee(item)
        if not item then return false end
        if itemGet(item, "IsMelee") == true then return true end
        return classifyWeapon(item) == "MELEE"
    end

    -- Best-effort reload/empty detection. Field names vary by game build, so every lookup is
    -- optional and this only ever *extends* a hide window -- it never blocks a shot that would
    -- otherwise have gone out.
    local function isReloadingOrEmpty(item)
        if not item then return false end
        local flag = itemGet(item, "IsReloading")
        if flag == nil then flag = itemGet(item, "Reloading") end
        if type(flag) == "boolean" then return flag end
        local info = itemInfo(item)
        local ammo = itemGet(item, "Ammo") or itemGet(item, "CurrentAmmo") or itemGet(item, "AmmoCount")
            or (type(info) == "table" and (info.Ammo or info.CurrentAmmo))
        if type(ammo) == "number" and ammo <= 0 then return true end
        return false
    end

    -- Rivals team state lives in the TeamID / EnvironmentID attributes, NOT in
    -- the Player.Team Instance (which the game never sets). The old check
    -- compared `.Team` on both sides, which was nil for everyone, so the
    -- function always returned false, every teammate passed IsValidTarget, the
    -- ragebot kept aiming at friendlies, and the server quietly dropped every
    -- one of those shots as friendly fire -- exactly the "doesn't auto hit"
    -- symptom. Match the real ESP team check: different environment = not a
    -- teammate (and not a valid enemy either), same environment + same TeamID
    -- = teammate.
    local function isTeammate(player)
        if not player or player == LocalPlayer then return false end
        if R().TeamCheck == false then return false end
        local myEnv = LocalPlayer:GetAttribute("EnvironmentID")
        local otherEnv = player:GetAttribute("EnvironmentID")
        if myEnv == nil or myEnv ~= otherEnv then
            -- different environment: treat as teammate so we don't shoot
            return true
        end
        local myTeam = LocalPlayer:GetAttribute("TeamID")
        local otherTeam = player:GetAttribute("TeamID")
        return otherTeam ~= nil and myTeam == otherTeam
    end

    local function targetCharacter(target)
        if not target then return nil end
        if typeof(target) == "Instance" and target:IsA("Player") then return target.Character end
        if typeof(target) == "Instance" and target:IsA("Model") then return target end
        if type(target) == "table" and target.Character then return target.Character end
        return nil
    end

    local function resolveHitPart(char, partName)
        local part
        if partName == "Torso" then
            part = getPart(char, "UpperTorso") or getPart(char, "Torso") or getPart(char, "HitboxTorso")
        elseif partName == "Pelvis" then
            part = getPart(char, "LowerTorso")
        elseif partName == "Head" then
            part = getPart(char, "HitboxHead") or getPart(char, "Head")
        else
            part = getPart(char, partName)
        end
        return part or getPart(char, "HitboxHead") or getPart(char, "Head") or getPart(char, "HumanoidRootPart")
    end

    local function encodeCF(cf)
        if Utility and type(Utility.EncodeCFrame) == "function" then
            local ok, encoded = pcall(function() return Utility:EncodeCFrame(cf) end)
            if ok and encoded ~= nil then return encoded end
            ok, encoded = pcall(function() return Utility.EncodeCFrame(cf) end)
            if ok and encoded ~= nil then return encoded end
        end
        if ReplicatedClass and type(ReplicatedClass.EncodeCFrame) == "function" then
            local ok, encoded = pcall(function() return ReplicatedClass:EncodeCFrame(cf) end)
            if ok and encoded ~= nil then return encoded end
            ok, encoded = pcall(function() return ReplicatedClass.EncodeCFrame(cf) end)
            if ok and encoded ~= nil then return encoded end
        end
        return cf
    end

    local function toEnum(name)
        if not EnumLibrary then return nil end
        local ok, v = pcall(function() return EnumLibrary:ToEnum(name) end)
        if ok then return v end
        return nil
    end

    local function buildPayload(shootCF, position, targetPart, objectSpaceCF)
        local entry = {}
        entry[utf8.char(0)] = encodeCF(shootCF)
        entry[utf8.char(1)] = encodeCF(CFrame.new(position) * shootCF.Rotation)
        entry[utf8.char(2)] = targetPart
        entry[utf8.char(3)] = encodeCF(objectSpaceCF)
        local payload = {}
        payload[utf8.char(1)] = entry
        return payload
    end

    local function fireUseItem(objectId, enumName, payload)
        local enum = (enumName == "StartShooting" and START_SHOOTING) or toEnum(enumName)
        if not UseItem or enum == nil then return false end
        local ok = pcall(function()
            UseItem:FireServer(objectId, enum, payload, nil)
        end)
        return ok
    end

    local function fovRadiusPixels(camera, degrees)
        degrees = math.clamp(degrees or 180, 0, 180)
        local viewport = camera.ViewportSize
        local focal = (viewport.Y / 2) / math.tan(math.rad(camera.FieldOfView) / 2)
        return focal * math.tan(math.rad(degrees) / 2)
    end

    local function isVisible(char, part, wallCheck)
        if not wallCheck then return true end
        local camera = Workspace.CurrentCamera
        if not camera then return false end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local filter = { LocalPlayer.Character }
        if char then filter[#filter + 1] = char end
        params.FilterDescendantsInstances = filter
        params.IgnoreWater = true
        local origin = camera.CFrame.Position
        local hit = Workspace:Raycast(origin, part.Position - origin, params)
        return hit == nil
    end

    local Target = { target = nil, lastTargetPlayer = nil }

    function Target:IsValidTarget(char, player)
        if not char or not char.Parent then return false end
        if player == LocalPlayer or char == LocalPlayer.Character then return false end
        local data = getCharData(char)
        if not data or not data.humanoid or not data.root then return false end
        if data.humanoid.Health <= 0 then return false end
        if isTeammate(player) then return false end
        local cfg = liveCfg()
        local maxDistance = cfg.MaxDistance or 0
        if maxDistance > 0 then
            local localRoot = getLocalHRP()
            if localRoot and (data.root.Position - localRoot.Position).Magnitude > maxDistance then
                return false
            end
        end
        local myEnv = LocalPlayer:GetAttribute("EnvironmentID")
        if myEnv and player and player:GetAttribute("EnvironmentID") ~= myEnv then
            return false
        end
        return true
    end

    -- Resolver: last-grounded sample + root velocity, so a voided enemy's aim point is
    -- extrapolated forward instead of frozen at the instant they left the floor.
    local backtrack = setmetatable({}, { __mode = "k" })
    local MAX_BACKTRACK_AGE = 1.5
    local MAX_BACKTRACK_LEAD = 0.5 -- seconds of extrapolation, clamped so it can't run away

    local function noteGround(player, char, pos)
        if pos.Y >= 3500 or pos.Magnitude >= 5e5 then return end
        local data = getCharData(char)
        local vel = data and data.root and data.root.AssemblyLinearVelocity or Vector3.zero
        backtrack[player] = { pos = pos, vel = vel, at = now() }
    end

    -- Returns aimPos, isBacktracked
    local function resolveAimPosition(player, char, part)
        if not part then return nil, false end
        local pos = part.Position
        if pos.Y < 3500 and pos.Magnitude < 5e5 then
            noteGround(player, char, pos)
            return pos, false
        end
        local b = backtrack[player]
        if not b then return nil, false end
        local age = now() - b.at
        if age >= MAX_BACKTRACK_AGE then return nil, false end
        local lead = math.min(age, MAX_BACKTRACK_LEAD)
        return b.pos + b.vel * lead, true
    end

    function Target:GetClosestTarget()
        local camera = Workspace.CurrentCamera
        if not camera then return nil end
        local cfg = liveCfg()
        local viewport = camera.ViewportSize
        local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
        local radius = fovRadiusPixels(camera, cfg.FOVRadius)
        local fullCone = (cfg.FOVRadius or 0) >= 179
        local origin = camera.CFrame.Position
        local best, bestScore = nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local char = player.Character
                if char and self:IsValidTarget(char, player) then
                    local part = resolveHitPart(char, cfg.HitPart)
                    if part then
                        local aimPos, backtracked = resolveAimPosition(player, char, part)
                        if aimPos then
                            local screen, onScreen = camera:WorldToViewportPoint(aimPos)
                            local baseScore
                            if cfg.TargetPriority == "Health" then
                                local data = getCharData(char)
                                baseScore = data and data.humanoid and data.humanoid.Health or math.huge
                            elseif cfg.TargetPriority == "Distance" then
                                baseScore = (aimPos - origin).Magnitude
                            elseif onScreen then
                                baseScore = (center - Vector2.new(screen.X, screen.Y)).Magnitude
                            elseif fullCone or (backtracked and cfg.AutoPriorityVoided) then
                                baseScore = (aimPos - origin).Magnitude + 5000
                            end
                            if baseScore then
                                local inFOV = fullCone
                                    or (onScreen and baseScore <= radius)
                                    or (backtracked and cfg.AutoPriorityVoided)
                                if inFOV then
                                    -- WallCheck must still apply inside the
                                    -- full cone: the old code let fullCone
                                    -- bypass line-of-sight entirely, so with
                                    -- WallCheck on the ragebot still tried
                                    -- shooting through walls and the server
                                    -- dropped the shots. Backtracked (voided)
                                    -- targets stay exempt -- that is the
                                    -- whole point of voided priority.
                                    local visible = backtracked
                                        or isVisible(char, part, cfg.WallCheck)
                                    if visible then
                                        local score = baseScore
                                        if backtracked and cfg.AutoPriorityVoided then
                                            score = score - 1e6 -- always prefer a voided enemy: they can't shoot back
                                        end
                                        if player == self.target then
                                            score = score - 2000 -- sticky hysteresis, avoid target flicker
                                        end
                                        if score < bestScore then
                                            best = player
                                            bestScore = score
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        self.target = best
        self.lastTargetPlayer = best
        return best
    end

    local function leadPosition(targetPart, originPosition, prediction)
        if not prediction then return targetPart.Position end
        local char = targetPart.Parent
        local data = char and getCharData(char)
        if not data or not data.root then return targetPart.Position end
        local velocity = data.root.AssemblyLinearVelocity
        if not velocity then return targetPart.Position end
        local speed = velocity.Magnitude
        if speed <= 5 then return targetPart.Position end
        local distance = (targetPart.Position - originPosition).Magnitude
        local flight = distance > 50 and 0.23 or (distance > 30 and 0.20 or 0.16)
        if speed > 30 then flight = flight + 0.08
        elseif speed > 20 then flight = flight + 0.04 end
        return targetPart.Position + velocity * flight
    end

    -- FakePos
    local FakePos = { active = false, startedAt = 0, _origCF = nil }
    function FakePos:Start()
        if self.active then return end
        local hrp = getLocalHRP()
        if not hrp then return end
        local cfg = liveCfg().FakePos
        self._origCF = hrp.CFrame
        self.active = true
        self.startedAt = now()
        local depth = math.min(tonumber(cfg.Y) or 8, 18)
        local fakeCF = CFrame.new(hrp.Position - Vector3.new(0, depth, 0))
        if ACBypass.active then
            ACBypass:writeCFrame(hrp, fakeCF)
        else
            hrp.CFrame = fakeCF
        end
    end
    function FakePos:Stop()
        if not self.active then return end
        local hrp = getLocalHRP()
        if hrp and self._origCF then
            if ACBypass.active then
                ACBypass:writeCFrame(hrp, self._origCF)
                ACBypass:endDesync()
            else
                hrp.CFrame = self._origCF
            end
        end
        self.active = false
        self._origCF = nil
    end
    function FakePos:Tick()
        if not self.active then return end
        local hold = liveCfg().FakePos.Hold or 0.1
        if now() - self.startedAt >= hold then self:Stop() end
    end

    -- VoidSpam: phase machine + real CFrame hide. VoidOnReload extends the hide window whenever
    -- the equipped item looks like it's reloading/dry, instead of walking out exposed on a timer.
    local VoidSpam = {
        phase = nil,
        lastswitch = 0,
        attackStartedAt = 0,
        attackStarted = false,
        voidPos = nil,
        groundCF = nil,
        origDestroyHeight = nil,
    }

    local function randomVoidPos()
        local hi = 1e6
        return Vector3.new(
            (math.random() - 0.5) * 2 * hi,
            8000 + math.random() * hi,
            (math.random() - 0.5) * 2 * hi
        )
    end

    local function writeCF(hrp, cf)
        if not hrp then return end
        if ACBypass.active then
            ACBypass:writeCFrame(hrp, cf)
            return
        end
        pcall(function()
            hrp.CFrame = cf
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        pcall(function()
            for _ = 1, 4 do
                hrp.CFrame = cf
            end
        end)
    end

    function VoidSpam:enterVoid()
        local hrp = getLocalHRP()
        if not hrp then return end
        if not self.groundCF then
            self.groundCF = hrp.CFrame
        end
        if not self.voidPos then
            self.voidPos = randomVoidPos()
        end
        if self.origDestroyHeight == nil then
            self.origDestroyHeight = Workspace.FallenPartsDestroyHeight
            pcall(function() Workspace.FallenPartsDestroyHeight = 0 / 0 end)
        end
        writeCF(hrp, CFrame.new(self.voidPos))
    end

    function VoidSpam:exitVoid()
        local hrp = getLocalHRP()
        if hrp and self.groundCF then
            writeCF(hrp, self.groundCF)
            if ACBypass.active then
                ACBypass:endDesync()
            end
        end
        self.voidPos = nil
    end

    function VoidSpam:Reset()
        if self.phase == "hiding" or self.voidPos then
            self:exitVoid()
        end
        if self.origDestroyHeight ~= nil then
            pcall(function() Workspace.FallenPartsDestroyHeight = self.origDestroyHeight end)
            self.origDestroyHeight = nil
        end
        if ACBypass.active then
            ACBypass:endDesync()
        end
        self.phase = nil
        self.lastswitch = 0
        self.attackStarted = false
        self.voidPos = nil
        self.groundCF = nil
    end

    function VoidSpam:Tick()
        local cfg = liveCfg()
        if not (cfg.Enabled and cfg.VoidSpam.Enabled) then
            if self.phase ~= nil then self:Reset() end
            return
        end
        local t = now()
        local canAttack = not FakePos.active
        if self.phase == nil then
            self.phase = "hiding"
            self.lastswitch = t
            self.groundCF = nil
            self.voidPos = nil
            self:enterVoid()
            return
        end
        local elapsed = t - self.lastswitch
        local reloadHold = false
        if cfg.VoidSpam.OnReload then
            local fighter = getLocalFighter()
            reloadHold = isReloadingOrEmpty(fighter and fighter.EquippedItem)
        end
        if self.phase == "hiding" then
            self:enterVoid()
            local hideDur = math.max(0.05, cfg.VoidSpam.HideDuration or 0.5)
            if elapsed >= hideDur and canAttack and not reloadHold then
                self.phase = "attacking"
                self.lastswitch = t
                self.attackStartedAt = t
                self.attackStarted = true
                self:exitVoid()
                local hrp = getLocalHRP()
                if hrp then self.groundCF = hrp.CFrame end
            end
        elseif self.phase == "attacking" then
            local atkDur = math.max(0.05, cfg.VoidSpam.AttackDuration or 0.5)
            if elapsed >= atkDur or reloadHold then
                self.phase = "hiding"
                self.lastswitch = t
                self.attackStarted = false
                self.groundCF = nil
                self.voidPos = nil
                self:enterVoid()
            end
        end
    end

    local function itemSlot(item)
        local s = itemGet(item, "Slot") or itemGet(item, "Index") or itemGet(item, "ItemSlot")
        return tonumber(s)
    end

    local PreferredWeapon = { _last = 0 }
    function PreferredWeapon:Tick()
        local cfg = liveCfg().PreferredWeapon
        if not cfg.Enabled then return end
        local t = now()
        if t - self._last < 0.2 then return end
        local priority = cfg.Priority
        if type(priority) ~= "table" or #priority == 0 then return end
        local fighter = getLocalFighter()
        if not fighter then return end
        local chosen = priority[1]
        if not chosen then return end
        local currentSlot = itemSlot(fighter.EquippedItem)
        if currentSlot == chosen then return end
        self._last = t
        pcall(function()
            if fighter.EquipItem then fighter:EquipItem(chosen)
            elseif fighter.Equip then fighter:Equip(chosen)
            elseif fighter.SwitchToSlot then fighter:SwitchToSlot(chosen) end
        end)
    end

    local lastStep = 0

    local function shotInterval(cfg)
        local base = cfg.RapidFire and 0.05 or (cfg.ShootDelay or 0.05)
        return base + math.random() * 0.02 -- de-flatten the cadence
    end

    local function step()
        local t = now()
        if t - lastStep < 0.01 then return end
        lastStep = t
        State._shootingNow = false

        local cfg = liveCfg()
        if not cfg.Enabled then
            State.target2D = nil
            return
        end
        if cfg.RequireKey and not holding then
            State.target2D = nil
            return
        end
        if menuOpen then return end
        if cfg.VoidSpam.Enabled and VoidSpam.phase == "hiding" then return end
        if t - State._lastAutoShotServer < shotInterval(cfg) then return end

        -- Lazy install retry. The old code only tried once, at setEnabled(true).
        -- If the user turned the ragebot on in the lobby (no FighterController
        -- yet) or during a round transition, the install failed and the
        -- ragebot stayed silent forever until the user manually toggled it off
        -- and back on in a match. tryInstall uses WaitForChild with an 8s
        -- timeout, so it MUST NOT run on the render thread -- spawn it, let
        -- the next render tick pick up `ready` once it flips.
        if not RB.ready then
            if not RB._installInflight and t >= (RB._nextInstall or 0) then
                RB._nextInstall = t + 2
                RB._installInflight = true
                task.spawn(function()
                    pcall(RB.tryInstall)
                    RB._installInflight = false
                end)
            end
            return
        end

        local fighter = getLocalFighter()
        if not fighter then State.target2D = nil return end
        local target = Target.target or Target:GetClosestTarget()
        if not target then State.target2D = nil return end
        local char = targetCharacter(target)
        if not char or not isAlive(char) then
            Target.target = nil
            State.target2D = nil
            return
        end
        local hrp = getLocalHRP()
        if not hrp then State.target2D = nil return end
        local item = fighter.EquippedItem
        if not item then State.target2D = nil return end
        local objectId = itemGet(item, "ObjectID")
        if not objectId then State.target2D = nil return end

        local head = getPart(char, "HitboxHead") or getPart(char, "Head")
        if not head then State.target2D = nil return end
        local camera = Workspace.CurrentCamera
        if not camera then State.target2D = nil return end
        local screen, onScreen = camera:WorldToViewportPoint(head.Position)
        State.target2D = onScreen and Vector2.new(screen.X, screen.Y) or nil

        local roll = math.random(1, 100)
        local willHit = roll <= math.clamp(cfg.HitChance or 100, 0, 100)
        State._autoshootWillHit = willHit
        local part
        if willHit then
            part = resolveHitPart(char, cfg.HitPart)
        else
            local missPosition = head.Position + Vector3.new(
                (math.random() - 0.5) * 200,
                (math.random() - 0.5) * 200,
                (math.random() - 0.5) * 200
            )
            part = { Position = missPosition, CFrame = CFrame.new(missPosition), Name = "MISS" }
        end
        if not part then State._autoshootWillHit = nil return end

        local playerTarget = (typeof(target) == "Instance" and target:IsA("Player")) and target or nil
        local position
        if typeof(part) == "Instance" then
            local aimPos = resolveAimPosition(playerTarget, char, part)
            position = aimPos or part.Position
        else
            position = part.Position
        end
        if isMelee(item) and typeof(part) == "Instance" then
            position = leadPosition(part, hrp.Position, cfg.Prediction)
        end

        if cfg.FakePos.GodEnabled and not cfg.FakePos.StayFake then
            FakePos:Start()
        end

        -- Shoot from ~eye height on OUR character pointing at the target. The
        -- old code originated the shot CFrame 1.8 studs directly above the
        -- target pointing straight down, which the server validates against
        -- our real HRP and rejects as out-of-position -- another reason hits
        -- weren't registering. Use the local HRP's Y + 1.5 (eye line) so the
        -- shot vector reads as plausible server-side.
        local shootPosition = hrp.Position + Vector3.new(0, 1.5, 0)
        local shootCF = CFrame.lookAt(shootPosition, position)
        local objectSpace
        if typeof(part) == "Instance" and part:IsA("BasePart") then
            if (part.Position - position).Magnitude > 50 then
                -- Fallback for runaway prediction: hit the part at its origin.
                objectSpace = CFrame.new()
            else
                objectSpace = part.CFrame:ToObjectSpace(CFrame.new(position))
            end
        elseif type(part) == "table" and typeof(part.CFrame) == "CFrame" then
            objectSpace = part.CFrame:ToObjectSpace(CFrame.new(position))
        else
            objectSpace = CFrame.new()
        end
        local hitRef = part
        if typeof(part) ~= "Instance" then
            hitRef = head
        end

        local attempts = math.max(1, cfg.ShootAttempts)
        local fired = false
        for i = 1, attempts do
            local firePos = position
            if i > 1 then
                -- decorrelate repeat payloads without moving the aim point meaningfully
                firePos = position + Vector3.new(
                    (math.random() - 0.5) * 0.6,
                    (math.random() - 0.5) * 0.6,
                    (math.random() - 0.5) * 0.6
                )
            end
            local fireShootCF = (i == 1) and shootCF or CFrame.lookAt(shootPosition, firePos)
            local payload = buildPayload(fireShootCF, firePos, hitRef, objectSpace)
            local ok = fireUseItem(objectId, "StartShooting", payload)
            fired = fired or ok
        end
        if fired then
            State._lastAutoShotServer = t
            State._shootingNow = true
            VoidSpam.attackStarted = true
        end
        State._autoshootWillHit = nil
    end

    local function tickAll()
        VoidSpam:Tick()
        FakePos:Tick()
        PreferredWeapon:Tick()
        step()
    end

    function RB.tryInstall()
        if RB.ready then return true end
        local ok, err = pcall(function()
            EnumLibrary = require(ReplicatedStorage.Modules.EnumLibrary)
            UseItem = ReplicatedStorage.Remotes.Replication.Fighter:WaitForChild("UseItem", 8)
            FC = require(LocalPlayer.PlayerScripts.Controllers:WaitForChild("FighterController", 8))
            pcall(function() Utility = require(ReplicatedStorage.Modules.Utility) end)
            pcall(function() ReplicatedClass = require(ReplicatedStorage.Modules.ReplicatedClass) end)
            START_SHOOTING = toEnum("StartShooting")
        end)
        if not ok or not UseItem or not FC or START_SHOOTING == nil then
            RB.err = err or "FighterController / UseItem unavailable"
            RB.ready = false
            return false
        end
        RB.ready = true
        RB.err = nil
        return true
    end

    function RB.setEnabled(on)
        if on then
            -- Kick off an initial install, but don't fail the enable if it
            -- doesn't take: the step loop will keep retrying in the background
            -- so the ragebot comes online as soon as the match modules exist.
            task.spawn(function() pcall(RB.tryInstall) end)
            if not RB.conn then
                RB.conn = RunService.RenderStepped:Connect(function()
                    pcall(tickAll)
                end)
            end
            RB.running = true
        else
            RB.running = false
            Target.target = nil
            State.target2D = nil
            State._shootingNow = false
            FakePos:Stop()
            VoidSpam:Reset()
            if RB.conn then
                pcall(function() RB.conn:Disconnect() end)
                RB.conn = nil
            end
        end
        return true
    end

    function RB.stop()
        CONFIG.Ragebot.Enabled = false
        RB.setEnabled(false)
    end

    function RB.clearPriority()
        -- target priority is a scoring mode now (CONFIG.Ragebot.TargetPriority), not a list
    end

    function RB.addPriority() end

    return RB
end)()

-------------------------------------------------------------------- anti aim (UE-style)
-- Spoofs camera pitch/yaw via Utility.EncodeCameraRotation (what the server
-- sees) and optional underground floor-hide on the local HRP. Skips floor-hide
-- while ragebot is actively driving CFrame.
local AntiAim = (function()
    local AA = { ready = false, err = nil, conn = nil, utility = nil, origEncode = nil }
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Workspace = workspace
    local V0 = Vector3.zero
    local _ni_cache, _ni_checked = nil, false

    local function C() return CONFIG.AntiAim end

    local function getHRPNewIndex(hrp)
        if not _ni_checked then
            local mt = getrawmetatable and getrawmetatable(hrp)
            _ni_cache = mt and rawget(mt, "__newindex")
            _ni_checked = true
        end
        return _ni_cache
    end

    local function fastSetCF(hrp, cf)
        if ACBypass.active then
            ACBypass:writeCFrame(hrp, cf)
            return
        end
        local ni = getHRPNewIndex(hrp)
        if ni then
            pcall(ni, hrp, "AssemblyLinearVelocity", V0)
            pcall(ni, hrp, "AssemblyAngularVelocity", V0)
            pcall(ni, hrp, "CFrame", cf)
            pcall(ni, hrp, "AssemblyLinearVelocity", V0)
            pcall(ni, hrp, "AssemblyAngularVelocity", V0)
        else
            pcall(function()
                hrp.AssemblyLinearVelocity = V0
                hrp.AssemblyAngularVelocity = V0
                hrp.CFrame = cf
            end)
        end
        if sethiddenproperty then
            pcall(sethiddenproperty, hrp, "CFrame", cf)
            pcall(sethiddenproperty, hrp, "AssemblyLinearVelocity", V0)
            pcall(sethiddenproperty, hrp, "AssemblyAngularVelocity", V0)
        end
    end

    local function pitchDeg(baseDeg)
        local mode = C().Pitch or "disabled"
        local custom = C().CustomPitch or 0
        if mode == "disabled" then return baseDeg end
        if mode == "offset" then return baseDeg + custom end
        if mode == "random" then return math.random(-89, 89) end
        if mode == "look up" then return -89 end
        if mode == "look down" then return 89 end
        if mode == "custom" then return custom end
        return baseDeg
    end

    local function yawDeg(baseDeg)
        local mode = C().Yaw or "disabled"
        local custom = C().CustomYaw or 0
        if mode == "disabled" then return baseDeg end
        if mode == "offset" then return baseDeg + custom end
        if mode == "backwards" then return baseDeg + 180 end
        if mode == "random" then return math.random(-180, 180) end
        if mode == "custom" then return custom end
        return baseDeg
    end

    local function installEncodeHook()
        if AA.origEncode then return true end
        local ok, util = pcall(function()
            return require(ReplicatedStorage.Modules.Utility)
        end)
        if not ok or type(util) ~= "table" then
            AA.err = "Utility module unavailable"
            return false
        end
        local orig = util.EncodeCameraRotation
        if type(orig) ~= "function" then
            AA.err = "EncodeCameraRotation missing"
            return false
        end
        AA.utility = util
        AA.origEncode = orig
        util.EncodeCameraRotation = function(self, vector, ...)
            if not C().Enabled then
                return orig(self, vector, ...)
            end
            -- Ragebot often zeros camera encode; leave that path alone if active
            if CONFIG.Ragebot and CONFIG.Ragebot.Enabled and (not CONFIG.Ragebot.RequireKey or holding) then
                return orig(self, Vector2.new(0, 0), ...)
            end
            local px, py
            if typeof(vector) == "Vector2" then
                px = math.deg(vector.X)
                py = math.deg(vector.Y)
            elseif typeof(vector) == "Vector3" then
                px = math.deg(vector.X)
                py = math.deg(vector.Y)
            else
                return orig(self, vector, ...)
            end
            local np = pitchDeg(px)
            local ny = yawDeg(py)
            local out = Vector2.new(math.rad(np), math.rad(ny))
            return orig(self, out, ...)
        end
        AA.ready = true
        AA.err = nil
        return true
    end

    local function floorHideActive()
        if not C().FloorHide then return false end
        if C().FloorHideRequireKey and not holding then return false end
        -- ragebot owns HRP while on
        if CONFIG.Ragebot and CONFIG.Ragebot.Enabled and (not CONFIG.Ragebot.RequireKey or holding) then
            return false
        end
        return true
    end

    local function step()
        if not floorHideActive() then return end
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local depth = C().FloorHideDepth or 5
        local pos = hrp.Position - Vector3.new(0, depth, 0)
        local look = hrp.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
        -- pitch down into the floor (UE uses ~90 deg)
        local cf = CFrame.new(pos) * CFrame.Angles(math.rad(90), math.atan2(-flat.X, -flat.Z), 0)
        fastSetCF(hrp, cf)
    end

    function AA.setEnabled(on)
        if on then
            if not installEncodeHook() then
                return false, AA.err
            end
        end
        if on or C().FloorHide then
            if not AA.conn then
                AA.conn = RunService.Heartbeat:Connect(function()
                    pcall(step)
                end)
            end
        elseif AA.conn and not C().FloorHide and not C().Enabled then
            pcall(function() AA.conn:Disconnect() end)
            AA.conn = nil
        end
        return true
    end

    function AA.setFloorHide(on)
        C().FloorHide = on
        if on then
            if not AA.conn then
                AA.conn = RunService.Heartbeat:Connect(function()
                    pcall(step)
                end)
            end
        elseif not C().Enabled and AA.conn then
            pcall(function() AA.conn:Disconnect() end)
            AA.conn = nil
        end
    end

    function AA.stop()
        CONFIG.AntiAim.Enabled = false
        CONFIG.AntiAim.FloorHide = false
        if AA.conn then
            pcall(function() AA.conn:Disconnect() end)
            AA.conn = nil
        end
        if AA.utility and AA.origEncode then
            pcall(function() AA.utility.EncodeCameraRotation = AA.origEncode end)
        end
        AA.origEncode = nil
        AA.ready = false
    end

    return AA
end)()

-------------------------------------------------------------------- movement module
local Movement = (function()
    local M = { conns = {} }
    local bodyVel, bodyGyro, noclipConn, flightConn
    local origWS, origJP

    local function getHRP()
        local char = lp.Character
        return char and char:FindFirstChild("HumanoidRootPart")
    end
    local function getHum()
        local char = lp.Character
        return char and char:FindFirstChildOfClass("Humanoid")
    end

    function M:updateWalkSpeed()
        local hum = getHum()
        if not hum then return end
        local cfg = CONFIG.Movement.WalkSpeed
        if cfg.Enabled then
            if not origWS then origWS = hum.WalkSpeed end
            hum.WalkSpeed = 16 * cfg.Speed
        elseif origWS then
            hum.WalkSpeed = origWS
            origWS = nil
        end
    end

    function M:updateJumpPower()
        local hum = getHum()
        if not hum then return end
        local cfg = CONFIG.Movement.JumpPower
        if cfg.Enabled then
            if not origJP then origJP = hum.JumpPower end
            hum.JumpPower = 50 * cfg.Speed
        elseif origJP then
            hum.JumpPower = origJP
            origJP = nil
        end
    end

    function M:updateFlight()
        local cfg = CONFIG.Movement.Flight
        if cfg.Enabled then
            if flightConn then return end
            flightConn = RunService.Heartbeat:Connect(function()
                local hrp = getHRP()
                local hum = getHum()
                if not hrp or not hum then return end
                hum:ChangeState(Enum.HumanoidStateType.Physics)
                local cam = workspace.CurrentCamera
                local dir = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
                if dir.Magnitude > 0 then dir = dir.Unit end
                hrp.Velocity = dir * cfg.Speed
            end)
            conns[#conns + 1] = flightConn
        else
            if flightConn then
                flightConn:Disconnect()
                flightConn = nil
                local hum = getHum()
                if hum then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
            end
        end
    end

    -- Noclip: event-driven. A per-Stepped walk of every character descendant was
    -- wasting most of a frame while adding nothing (CanCollide, once cleared,
    -- stays cleared until something else sets it). Now: clear on enable and on
    -- any new part that joins the character.
    local noclipDescAdded, noclipCharAdded
    local function applyNoclipAll()
        local char = lp.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
    function M:updateNoclip()
        local cfg = CONFIG.Movement.Noclip
        if cfg.Enabled then
            if noclipConn then return end
            applyNoclipAll()
            noclipDescAdded = lp.Character and lp.Character.DescendantAdded:Connect(function(d)
                if d:IsA("BasePart") then d.CanCollide = false end
            end)
            noclipCharAdded = lp.CharacterAdded:Connect(function(char)
                applyNoclipAll()
                if noclipDescAdded then noclipDescAdded:Disconnect() end
                noclipDescAdded = char.DescendantAdded:Connect(function(d)
                    if d:IsA("BasePart") then d.CanCollide = false end
                end)
            end)
            -- Light safety poll (0.5 Hz) in case a server-side replicated reset
            -- re-enables collisions silently.
            noclipConn = RunService.Heartbeat:Connect(function()
                M._noclipAcc = (M._noclipAcc or 0) + 1
                if M._noclipAcc < 30 then return end
                M._noclipAcc = 0
                applyNoclipAll()
            end)
            conns[#conns + 1] = noclipConn
        else
            if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
            if noclipDescAdded then noclipDescAdded:Disconnect(); noclipDescAdded = nil end
            if noclipCharAdded then noclipCharAdded:Disconnect(); noclipCharAdded = nil end
        end
    end

    function M:updateAutoStrafe()
        local cfg = CONFIG.Movement.AutoStrafe
        -- auto-strafe just adjusts velocity perpendicular to look direction while airborne
        -- handled in the main heartbeat if enabled
    end

    function M:updateLongJump()
        -- long jump applies an impulse forward+up on jump
        -- handled via jump detection
    end

    function M:stop()
        if origWS then
            local hum = getHum()
            if hum then hum.WalkSpeed = origWS end
            origWS = nil
        end
        if origJP then
            local hum = getHum()
            if hum then hum.JumpPower = origJP end
            origJP = nil
        end
        if flightConn then flightConn:Disconnect(); flightConn = nil end
        if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    end

    return M
end)()

-------------------------------------------------------------------- removables module
-- Was running four separate recursive GetDescendants() walks on PlayerGui per
-- Heartbeat frame -- the single biggest avoidable cost in the heartbeat path.
-- Now: one walk per throttled tick (~5 Hz), only when at least one toggle is on,
-- and all four targets matched in the same pass.
local Removables = (function()
    local R = { _accum = 0 }

    local function anyOn(cfg)
        return cfg.NoAdsVignette or cfg.NoScopeOverlay
            or cfg.NoScopeReticle or cfg.NoHitmarker
    end

    function R:update(dt)
        local cfg = CONFIG.Removables
        if not anyOn(cfg) then
            self._accum = 0
            return
        end
        self._accum = self._accum + (dt or 0)
        if self._accum < 0.2 then return end
        self._accum = 0

        local gui = lp:FindFirstChildOfClass("PlayerGui")
        if not gui then return end
        for _, desc in ipairs(gui:GetDescendants()) do
            if desc:IsA("ImageLabel") then
                local n = desc.Name
                if (cfg.NoAdsVignette and (n == "Vignette" or n == "AdsVignette"))
                    or (cfg.NoScopeOverlay and n == "ScopeOverlay")
                    or (cfg.NoScopeReticle and n == "ScopeReticle")
                    or (cfg.NoHitmarker and n == "Hitmarker") then
                    desc.Visible = false
                end
            end
        end
    end

    return R
end)()

-------------------------------------------------------------------- third person module
local ThirdPersonCam = (function()
    local TP = { active = false, conn = nil }
    local origOffset

    function TP:update()
        local cfg = CONFIG.ThirdPerson
        if cfg.Enabled and not TP.active then
            TP.active = true
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                origOffset = hum.CameraOffset
                hum.CameraOffset = Vector3.new(cfg.X, cfg.Y, cfg.Z)
            end
        elseif not cfg.Enabled and TP.active then
            TP.active = false
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum and origOffset then
                hum.CameraOffset = origOffset
            end
            origOffset = nil
        elseif cfg.Enabled and TP.active then
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.CameraOffset = Vector3.new(cfg.X, cfg.Y, cfg.Z)
            end
        end
    end

    function TP:stop()
        if TP.active then
            TP.active = false
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum and origOffset then
                hum.CameraOffset = origOffset
            end
            origOffset = nil
        end
    end

    return TP
end)()

-------------------------------------------------------------------- camera FOV module
local CameraFovMod = (function()
    local CF = { conn = nil }

    function CF:update()
        local cfg = CONFIG.CameraFov
        if cfg.Enabled then
            if not CF.conn then
                CF.conn = RunService.RenderStepped:Connect(function()
                    local cam = workspace.CurrentCamera
                    if cam then cam.FieldOfView = CONFIG.CameraFov.Value end
                end)
                conns[#conns + 1] = CF.conn
            end
        else
            if CF.conn then
                CF.conn:Disconnect()
                CF.conn = nil
            end
        end
    end

    function CF:stop()
        if CF.conn then CF.conn:Disconnect(); CF.conn = nil end
    end

    return CF
end)()

-------------------------------------------------------------------- stretched resolution module
local StretchedRes = (function()
    local SR = { origSize = nil }

    function SR:update()
        local cfg = CONFIG.StretchedRes
        local cam = workspace.CurrentCamera
        if not cam then return end
        if cfg.Enabled then
            if not SR.origSize then
                SR.origSize = cam.ViewportSize
            end
            pcall(function()
                cam.ViewportSize = Vector2.new(cfg.X, cfg.Y)
            end)
        elseif SR.origSize then
            pcall(function()
                cam.ViewportSize = SR.origSize
            end)
            SR.origSize = nil
        end
    end

    function SR:stop()
        if SR.origSize then
            pcall(function()
                workspace.CurrentCamera.ViewportSize = SR.origSize
            end)
            SR.origSize = nil
        end
    end

    return SR
end)()

-------------------------------------------------------------------- custom crosshair module
local CustomCrosshair = (function()
    local CC = { gui = nil, lines = {}, dot = nil }

    local function createLine(parent, vertical)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.BorderSizePixel = 0
        f.Parent = parent
        return f
    end

    function CC:build()
        if CC.gui then CC.gui:Destroy() end
        CC.gui = Instance.new("ScreenGui")
        CC.gui.Name = "DW_Crosshair"
        CC.gui.ResetOnSpawn = false
        CC.gui.IgnoreGuiInset = true
        CC.gui.DisplayOrder = 999
        CC.gui.Parent = container

        local root = Instance.new("Frame")
        root.AnchorPoint = Vector2.new(0.5, 0.5)
        root.Position = UDim2.fromScale(0.5, 0.5)
        root.Size = UDim2.fromOffset(1, 1)
        root.BackgroundTransparency = 1
        root.Parent = CC.gui

        CC.lines = {}
        -- top, bottom, left, right
        for i = 1, 4 do
            local outline = createLine(root)
            local fill = createLine(root)
            CC.lines[i] = { outline = outline, fill = fill }
        end

        CC.dot = Instance.new("Frame")
        CC.dot.AnchorPoint = Vector2.new(0.5, 0.5)
        CC.dot.Position = UDim2.fromScale(0, 0)
        CC.dot.BorderSizePixel = 0
        CC.dot.Parent = root
        local dotCorner = Instance.new("UICorner")
        dotCorner.CornerRadius = UDim.new(1, 0)
        dotCorner.Parent = CC.dot

        CC.root = root
    end

    function CC:update()
        local cfg = CONFIG.CustomCrosshair
        if not CC.gui then CC:build() end
        CC.gui.Enabled = cfg.Enabled

        if not cfg.Enabled then return end

        local len = cfg.Length
        local thick = cfg.Thickness
        local gap = cfg.Gap
        local col = c3(cfg.Color)
        local outCol = c3(cfg.OutlineColor)
        local outOn = cfg.OutlineEnabled
        local rot = cfg.Rotation

        CC.root.Rotation = rot

        -- positions: top, bottom, left, right
        local positions = {
            { 0, -(gap + len / 2), thick, len, false },   -- top
            { 0, (gap + len / 2), thick, len, false },    -- bottom
            { -(gap + len / 2), 0, len, thick, true },    -- left
            { (gap + len / 2), 0, len, thick, true },     -- right
        }

        for i, pos in ipairs(positions) do
            local line = CC.lines[i]
            line.fill.Position = UDim2.fromOffset(pos[1], pos[2])
            line.fill.Size = UDim2.fromOffset(pos[3], pos[4])
            line.fill.BackgroundColor3 = col
            line.fill.BackgroundTransparency = 0

            if outOn then
                line.outline.Position = UDim2.fromOffset(pos[1], pos[2])
                line.outline.Size = UDim2.fromOffset(pos[3] + 2, pos[4] + 2)
                line.outline.BackgroundColor3 = outCol
                line.outline.BackgroundTransparency = 0
                line.outline.ZIndex = line.fill.ZIndex - 1
            else
                line.outline.BackgroundTransparency = 1
            end
        end

        -- dot
        CC.dot.Visible = cfg.DotEnabled
        if cfg.DotEnabled then
            CC.dot.Size = UDim2.fromOffset(cfg.DotSize, cfg.DotSize)
            CC.dot.BackgroundColor3 = col
        end
    end

    function CC:stop()
        if CC.gui then CC.gui:Destroy(); CC.gui = nil end
    end

    return CC
end)()

-------------------------------------------------------------------- device spoof module
local DeviceSpoofMod = (function()
    local DS = { active = false }
    local spoofMap = {
        VR = Enum.Platform.None, -- some executors use this for VR spoof
        Console = Enum.Platform.XBoxOne,
        Tablet = Enum.Platform.IOS,
        Phone = Enum.Platform.Android,
    }

    function DS:update()
        local cfg = CONFIG.DeviceSpoof
        if cfg.Enabled and not DS.active then
            DS.active = true
            -- device spoof via GuiService or sethiddenproperty where available
            pcall(function()
                if sethiddenproperty then
                    sethiddenproperty(UserInputService, "TouchEnabled", cfg.SpoofType == "Phone" or cfg.SpoofType == "Tablet")
                    sethiddenproperty(UserInputService, "GamepadEnabled", cfg.SpoofType == "Console")
                    sethiddenproperty(UserInputService, "VREnabled", cfg.SpoofType == "VR")
                end
            end)
        elseif not cfg.Enabled and DS.active then
            DS.active = false
            pcall(function()
                if sethiddenproperty then
                    sethiddenproperty(UserInputService, "TouchEnabled", false)
                    sethiddenproperty(UserInputService, "GamepadEnabled", false)
                    sethiddenproperty(UserInputService, "VREnabled", false)
                end
            end)
        end
    end

    function DS:stop()
        if DS.active then
            DS.active = false
            pcall(function()
                if sethiddenproperty then
                    sethiddenproperty(UserInputService, "TouchEnabled", false)
                    sethiddenproperty(UserInputService, "GamepadEnabled", false)
                    sethiddenproperty(UserInputService, "VREnabled", false)
                end
            end)
        end
    end

    return DS
end)()

-------------------------------------------------------------------- player spoofer module
local PlayerSpoofer = (function()
    local PS = { hooks = {} }

    function PS:update()
        -- Player spoofer works via attribute overrides on the local player.
        -- Rivals reads stats from player attributes and leaderstats.
        local cfg = CONFIG.PlayerSpoofer.LocalPlayer
        local attrs = {
            { key = "Winstreak", field = cfg.Winstreak },
            { key = "Level",     field = cfg.Level },
            { key = "Wins",      field = cfg.Wins },
            { key = "Elo",       field = cfg.Elo },
            { key = "LeaderboardRank", field = cfg.LeaderboardRank },
        }

        for _, a in ipairs(attrs) do
            if a.field.Enabled then
                pcall(function() lp:SetAttribute(a.key, a.field.Value) end)
            end
        end

        -- Name/DisplayName spoofing via __index hook (if available)
        if canHook and (cfg.Name.Enabled or cfg.DisplayName.Enabled) then
            if not PS._nameHookInstalled then
                PS._nameHookInstalled = true
                local origIndex
                origIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                    if not checkcaller() and self == lp then
                        local c = CONFIG.PlayerSpoofer.LocalPlayer
                        if key == "Name" and c.Name.Enabled then
                            return c.Name.Value
                        end
                        if key == "DisplayName" and c.DisplayName.Enabled then
                            return c.DisplayName.Value
                        end
                    end
                    return origIndex(self, key)
                end))
                PS._origNameIndex = origIndex
            end
        end
    end

    function PS:stop()
        -- Restore the __index metamethod rather than just dropping our flag.
        -- The old code left the hook installed forever (a no-op pass-through
        -- once the flags were off, but still a per-__index call for every
        -- Instance read in the game).
        if PS._nameHookInstalled and PS._origNameIndex and hookmetamethod then
            pcall(hookmetamethod, game, "__index", PS._origNameIndex)
        end
        PS._nameHookInstalled = false
        PS._origNameIndex = nil
    end

    return PS
end)()

-------------------------------------------------------------------- flickbot module
local Flickbot = (function()
    local FB = { active = false, lastFlick = 0 }

    function FB:tryFlick(dt)
        local cfg = CONFIG.Flickbot
        if not cfg.Enabled then return end

        local now = tick()
        if (now - FB.lastFlick) * 1000 < cfg.Cooldown then return end

        local cam = workspace.CurrentCamera
        if not cam then return end

        -- find target using existing getTarget (it returns the part itself)
        local target = getTarget(cfg.FOV, cfg.HitPart, false, "Cursor")
        if not target then return end

        -- store original camera CFrame
        local origCF = cam.CFrame

        -- flick to target
        local targetCF = CFrame.new(cam.CFrame.Position, target.Position)
        cam.CFrame = targetCF

        -- fire
        doFire()

        -- restore after flick duration
        FB.lastFlick = now
        task.delay(cfg.FlickDuration / 1000, function()
            if workspace.CurrentCamera then
                workspace.CurrentCamera.CFrame = origCF
            end
        end)
    end

    return FB
end)()

-------------------------------------------------------------------- item modifiers
local ItemModifiers = (function()
    -- Rivals keeps every weapon stat in a plain Lua table at item.Info, so the
    -- only way to change them is to write into that table directly. The previous
    -- implementation hooked game.__index, which (a) never fired for plain-table
    -- reads, so nothing actually applied, and (b) ran on every property read of
    -- every Instance in the game, which is what tanked the frame rate. There is
    -- deliberately NO metamethod hook on __index here -- do not add one back.
    local IM = {
        infoCache = {},   -- [info table] = { [key] = original value }
        reloadCache = {}, -- [library item] = original ReloadLength
        animHook = false,
        camPatched = false,
        camRestore = nil,
        conn = nil,
        FC = nil,
    }

    local function cfg() return CONFIG.ItemModifiers end

    ------------------------------------------------------------------ lookups
    local function fighterController()
        if IM.FC then return IM.FC end
        pcall(function()
            local ctl = lp:FindFirstChild("PlayerScripts")
            ctl = ctl and ctl:FindFirstChild("Controllers")
            local mod = ctl and ctl:FindFirstChild("FighterController")
            if mod then IM.FC = require(mod) end
        end)
        return IM.FC
    end

    local function isLocalItem(item)
        if type(item) ~= "table" then return false end
        local f = rawget(item, "ClientFighter")
        if type(f) ~= "table" then return false end
        if rawget(f, "IsLocalPlayer") == true then return true end
        return rawget(f, "Player") == lp
    end

    -- Every item the local fighter currently holds.
    local function localItems()
        local out = {}
        local FC = fighterController()
        local fighter = FC and rawget(FC, "LocalFighter") or nil
        if type(fighter) ~= "table" then return out end

        local ok, items = pcall(function()
            if type(fighter.GetItems) == "function" then return fighter:GetItems() end
        end)
        if ok and type(items) == "table" then
            for _, it in pairs(items) do
                if type(it) == "table" then out[#out + 1] = it end
            end
        end
        if #out == 0 then
            local t = rawget(fighter, "Items")
            if type(t) == "table" then
                for _, it in pairs(t) do
                    if type(it) == "table" then out[#out + 1] = it end
                end
            end
        end
        if #out == 0 then
            local eq = rawget(fighter, "EquippedItem")
            if type(eq) == "table" then out[1] = eq end
        end
        return out
    end

    ------------------------------------------------------------------ info cache
    -- Remember a field's original value the first time we touch it, so every
    -- change is reversible even after the config has been edited repeatedly.
    local function remember(info, key)
        if type(info) ~= "table" or info[key] == nil then return nil end
        local c = IM.infoCache[info]
        if not c then c = {}; IM.infoCache[info] = c end
        if c[key] == nil then c[key] = info[key] end
        return c[key]
    end

    local function restoreInfo(info)
        local c = IM.infoCache[info]
        if not c then return end
        for k, v in pairs(c) do pcall(function() info[k] = v end) end
    end

    local function restoreAllInfo()
        for info in pairs(IM.infoCache) do
            if type(info) == "table" then restoreInfo(info) end
        end
        table.clear(IM.infoCache)
    end

    -- Cooldown-style fields, all durations: smaller = faster.
    local COOLDOWN_KEYS = {
        ShootCooldown = "FireCooldown", QuickShotCooldown = "FireCooldown",
        BurstCooldown = "FireCooldown", SpinCooldown = "FireCooldown",
        AttackCooldown = "MeleeCooldown", HeavyAttackCooldown = "MeleeCooldown",
        DashCooldown = "DashCooldown",
    }

    local function pct(v) return math.clamp(v or 100, 1, 1000) / 100 end

    ------------------------------------------------------------------ apply
    local function applyToItem(item)
        local info = rawget(item, "Info")
        if type(info) ~= "table" then return end
        local c = cfg()

        -- recoil
        local recoil = remember(info, "ShootRecoil")
        if recoil ~= nil then
            info.ShootRecoil = c.Recoil.Enabled
                and (type(recoil) == "number" and recoil * (c.Recoil.Percentage / 100) or recoil)
                or recoil
        end

        -- spread
        local spread = remember(info, "ShootSpread")
        if spread ~= nil then
            info.ShootSpread = c.NoSpread and 0 or spread
        end

        -- projectile speed
        local pspeed = remember(info, "ProjectileSpeed")
        if pspeed ~= nil then
            info.ProjectileSpeed = c.FastProjectile
                and (type(pspeed) == "number" and math.max(pspeed * 4, 2000) or pspeed)
                or pspeed
        end

        -- cooldowns (FastShoot zeroes the firing ones outright)
        for key, which in pairs(COOLDOWN_KEYS) do
            local orig = remember(info, key)
            if orig ~= nil and type(orig) == "number" then
                local isFire = (which == "FireCooldown")
                if c.FastShoot and isFire then
                    info[key] = 0
                else
                    local sub = c[which]
                    if sub and sub.Enabled then
                        info[key] = orig * pct(sub.Percentage)
                    elseif isFire and c.FireRate.Enabled then
                        info[key] = orig * pct(c.FireRate.Percentage)
                    else
                        info[key] = orig
                    end
                end
            end
        end

        -- aim speed (scales Rivals' own AimSpeed field)
        local aim = remember(info, "AimSpeed")
        if aim ~= nil and type(aim) == "number" then
            info.AimSpeed = c.AimSpeed.Enabled and (aim * pct(c.AimSpeed.Percentage)) or aim
        end

        -- full auto / fast shoot: zero the input-spam gates
        local spam = remember(info, "InputSpammingEnabled")
        if spam ~= nil then
            if (c.FullAuto or c.FastShoot) and type(spam) == "table" then
                local clone = table.clone(spam)
                if clone.StartShooting ~= nil then clone.StartShooting = 0 end
                if clone.StartReloading ~= nil then clone.StartReloading = 0 end
                info.InputSpammingEnabled = clone
            else
                info.InputSpammingEnabled = spam
            end
        end

        -- infinite double jumps uses the game's own field
        local mdj = remember(info, "MaxDoubleJumps")
        if mdj ~= nil then
            info.MaxDoubleJumps = c.InfiniteDoubleJumps and 9999 or mdj
        end

        -- melee range
        for _, key in ipairs({ "Range", "AttackRange", "HitRange" }) do
            local orig = remember(info, key)
            if orig ~= nil and type(orig) == "number" then
                info[key] = c.ExtendMeleeRange.Enabled and c.ExtendMeleeRange.Range or orig
            end
        end

        -- always backstab
        local bs = remember(info, "BackstabMultiplier")
        if bs ~= nil and type(bs) == "number" then
            info.BackstabMultiplier = c.AlwaysBackstab and math.max(bs, 1) or bs
        end

        -- weapon motion / sway: only touches fields the item actually has, so if
        -- Rivals names these differently the toggle is simply a no-op.
        for _, key in ipairs({ "SwayAmount", "SwayMagnitude", "MotionAmount",
                               "ViewmodelSway", "WeaponSway", "BobAmount" }) do
            local orig = remember(info, key)
            if orig ~= nil and type(orig) == "number" then
                info[key] = c.NoMotion and 0 or orig
            end
        end
    end

    function IM:applyAll()
        for _, item in ipairs(localItems()) do
            if isLocalItem(item) then applyToItem(item) end
        end
    end

    ------------------------------------------------------------------ fast projectile (library-level)
    local function applyReloadLength()
        local c = cfg()
        pcall(function()
            local lib = require(game:GetService("ReplicatedStorage").Modules.ItemLibrary)
            local items = rawget(lib, "Items")
            if type(items) ~= "table" then return end
            for _, item in pairs(items) do
                if type(item) == "table" then
                    local name = rawget(item, "Name")
                    if (name == "Bow" or name == "Daggers" or name == "Slingshot")
                        and rawget(item, "ReloadLength") ~= nil then
                        if IM.reloadCache[item] == nil then
                            IM.reloadCache[item] = item.ReloadLength
                        end
                        item.ReloadLength = c.FastProjectile
                            and (name == "Daggers" and 0.09 or 0)
                            or IM.reloadCache[item]
                    end
                end
            end
        end)
    end

    ------------------------------------------------------------------ camera shake / sway
    -- Patches the CameraController prototype's own methods. One-time and
    -- targeted, unlike a global metamethod hook.
    local function patchCamera()
        if IM.camPatched then return end
        local ok = pcall(function()
            local ctl = lp:FindFirstChild("PlayerScripts")
            ctl = ctl and ctl:FindFirstChild("Controllers")
            local mod = ctl and ctl:FindFirstChild("CameraController")
            if not mod then return end
            local CC = require(mod)
            if type(CC) ~= "table" then return end
            local saved = {}
            for _, name in ipairs({ "Shake", "ShakeOnce", "GetCameraSway" }) do
                local fn = rawget(CC, name)
                if type(fn) == "function" then
                    saved[name] = fn
                    CC[name] = function(selfArg, ...)
                        local c = cfg()
                        if name == "GetCameraSway" then
                            if c.NoCameraSway then return Vector3.zero end
                        elseif c.NoCameraShake then
                            return
                        end
                        return fn(selfArg, ...)
                    end
                end
            end
            if next(saved) then
                IM.camRestore = function()
                    for n, f in pairs(saved) do pcall(function() CC[n] = f end) end
                end
                IM.camPatched = true
            end
        end)
        return ok
    end

    ------------------------------------------------------------------ animation disabler
    -- A __namecall hook is unavoidable for AnimationTrack:Play, but it checks the
    -- method name first so non-Play calls cost one string compare and nothing else.
    local function installAnimHook()
        if IM.animHook or not canHook then return end
        IM.animHook = true
        local wrap = newcclosure or function(f) return f end
        local old
        old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            if getnamecallmethod() == "Play" and not checkcaller() then
                local c = cfg()
                if c.NoShootAnimation or c.NoSprintAnimation
                    or c.NoEquipAnimation or c.NoReloadAnimation then
                    local ok, isTrack = pcall(function()
                        return typeof(self) == "Instance" and self:IsA("AnimationTrack")
                    end)
                    if ok and isTrack then
                        local name = ""
                        pcall(function()
                            local a = self.Animation
                            name = string.lower(tostring((a and a.AnimationId) or self.Name or ""))
                        end)
                        if c.NoShootAnimation and (name:find("shoot", 1, true) or name:find("fire", 1, true) or name:find("attack", 1, true)) then return end
                        if c.NoSprintAnimation and (name:find("sprint", 1, true) or name:find("run", 1, true)) then return end
                        if c.NoEquipAnimation and (name:find("equip", 1, true) or name:find("draw", 1, true)) then return end
                        if c.NoReloadAnimation and name:find("reload", 1, true) then return end
                    end
                end
            end
            return old(self, ...)
        end))
    end

    ------------------------------------------------------------------ public
    local function anyInfoModOn()
        local c = cfg()
        return c.NoSpread or c.FullAuto or c.FastShoot or c.FastProjectile
            or c.AlwaysBackstab or c.InfiniteDoubleJumps
            or c.Recoil.Enabled or c.FireCooldown.Enabled or c.AimSpeed.Enabled
            or c.MeleeCooldown.Enabled or c.DashCooldown.Enabled
            or c.FireRate.Enabled or c.ExtendMeleeRange.Enabled
    end

    function IM:update()
        local c = cfg()

        if c.NoShootAnimation or c.NoSprintAnimation or c.NoEquipAnimation or c.NoReloadAnimation then
            installAnimHook()
        end
        if c.NoCameraShake or c.NoCameraSway then patchCamera() end

        applyReloadLength()
        self:applyAll()

        -- Re-apply on a slow timer: items are rebuilt on equip/respawn, and this
        -- walks only the few items the local fighter holds.
        local needTick = anyInfoModOn()
        if needTick and not self.conn then
            local acc = 0
            self.conn = RunService.Heartbeat:Connect(function(dt)
                acc = acc + dt
                if acc < 0.25 then return end
                acc = 0
                if anyInfoModOn() then self:applyAll() end
            end)
            conns[#conns + 1] = self.conn
        elseif not needTick and self.conn then
            self.conn:Disconnect()
            self.conn = nil
            restoreAllInfo()
        end
    end

    function IM:destroy()
        if self.conn then self.conn:Disconnect(); self.conn = nil end
        restoreAllInfo()
        for item, len in pairs(self.reloadCache) do
            if type(item) == "table" then pcall(function() item.ReloadLength = len end) end
        end
        table.clear(self.reloadCache)
        if self.camRestore then pcall(self.camRestore); self.camRestore = nil end
        self.camPatched = false
    end

    return IM
end)()

-------------------------------------------------------------------- enhanced player chams (Legacy per-part + Glow)
EnhancedChams = (function()
    local EC = {}
    local perPartEntries = {} -- [character] = { parts = { [part] = { inner, outline, glow } }, conns = {} }
    local BODY_PARTS = {
        Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
        LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
        RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
        LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
        RightUpperArm = true, RightLowerArm = true, RightHand = true,
        LeftLeg = true, RightLeg = true, LeftArm = true, RightArm = true,
    }

    local function emissive(col)
        return Color3.new(
            math.min(col.R * 5, 1),
            math.min(col.G * 5, 1),
            math.min(col.B * 5, 1)
        )
    end

    local function addPartChams(character, part, cfg)
        local entry = perPartEntries[character]
        if not entry then return end
        if entry.parts[part] then return end
        if not BODY_PARTS[part.Name] then return end
        if part.Transparency >= 1 then return end
        if part:FindFirstAncestorOfClass("Accessory") then return end

        local fillCol = c3(cfg.FillColor)
        local outCol = c3(cfg.OutlineColor)
        local isHead = part.Name == "Head"

        -- inner adornment
        local inner
        if isHead then
            inner = Instance.new("CylinderHandleAdornment")
            inner.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
            inner.Radius = 0.54
            inner.Height = 1.12
        else
            inner = Instance.new("BoxHandleAdornment")
            inner.Size = part.Size + Vector3.one * 0.02
        end
        inner.AlwaysOnTop = true
        inner.Color3 = fillCol
        inner.Transparency = cfg.FillTransparency
        inner.ZIndex = 2
        inner.Adornee = part
        inner.Visible = true
        inner.Parent = folder

        -- outline adornment
        local outline
        if isHead then
            outline = Instance.new("CylinderHandleAdornment")
            outline.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
            outline.Radius = 0.62
            outline.Height = 1.3
        else
            outline = Instance.new("BoxHandleAdornment")
            outline.Size = part.Size + Vector3.one * 0.12
        end
        outline.AlwaysOnTop = false
        outline.Color3 = outCol
        outline.Transparency = cfg.OutlineTransparency
        outline.ZIndex = -1
        outline.Adornee = part
        outline.Visible = true
        outline.Parent = folder

        -- glow adornment
        local glow = Instance.new("BoxHandleAdornment")
        glow.AlwaysOnTop = true
        glow.ZIndex = 0
        glow.Adornee = part
        glow.Size = part.Size + Vector3.one * 0.3
        glow.Color3 = cfg.GlowEnabled and emissive(c3(cfg.GlowColor)) or fillCol
        glow.Transparency = 0.85
        glow.Visible = cfg.GlowEnabled
        glow.Parent = folder

        entry.parts[part] = { inner = inner, outline = outline, glow = glow }
    end

    local function removePartChams(character, part)
        local entry = perPartEntries[character]
        if not entry then return end
        local p = entry.parts[part]
        if not p then return end
        pcall(function() p.inner:Destroy() end)
        pcall(function() p.outline:Destroy() end)
        pcall(function() p.glow:Destroy() end)
        entry.parts[part] = nil
    end

    function EC:applyPerPart(character, cfg)
        if perPartEntries[character] then return end
        local entry = { parts = {}, conns = {} }
        perPartEntries[character] = entry

        for _, desc in ipairs(character:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                addPartChams(character, desc, cfg)
            end
        end

        entry.conns[1] = character.DescendantAdded:Connect(function(d)
            if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
                task.defer(function() addPartChams(character, d, cfg) end)
            end
        end)
        entry.conns[2] = character.DescendantRemoving:Connect(function(d)
            removePartChams(character, d)
        end)
    end

    function EC:removePerPart(character)
        local entry = perPartEntries[character]
        if not entry then return end
        for _, conn in pairs(entry.conns) do pcall(function() conn:Disconnect() end) end
        for part in pairs(entry.parts) do removePartChams(character, part) end
        perPartEntries[character] = nil
    end

    function EC:updateColors(character, cfg)
        local entry = perPartEntries[character]
        if not entry then return end
        local fillCol = c3(cfg.FillColor)
        local outCol = c3(cfg.OutlineColor)
        local glowCol = cfg.GlowEnabled and emissive(c3(cfg.GlowColor)) or fillCol
        for _, p in pairs(entry.parts) do
            p.inner.Color3 = fillCol
            p.inner.Transparency = cfg.FillTransparency
            p.outline.Color3 = outCol
            p.outline.Transparency = cfg.OutlineTransparency
            p.glow.Color3 = glowCol
            p.glow.Visible = cfg.GlowEnabled
        end
    end

    function EC:clearAll()
        for char in pairs(perPartEntries) do
            EC:removePerPart(char)
        end
    end

    return EC
end)()

-------------------------------------------------------------------- viewmodel offset
local ViewModelOffsetMod = (function()
    local VMO = { conn = nil }

    function VMO:update()
        local cfg = CONFIG.ViewModelOffset
        if cfg.Enabled then
            if self.conn then return end
            -- Cache viewmodel lookups (a recursive FindFirstChildWhichIsA +
            -- a GetChildren per RenderStepped is wasteful: viewmodels only
            -- change on weapon swap). Refresh the cache a few times a second
            -- and when the camera itself changes.
            local cachedCam, cachedVms = nil, {}
            local scanAcc, scanInterval = 1, 0.25
            self.conn = RunService.RenderStepped:Connect(function(dt)
                local cam = workspace.CurrentCamera
                if not cam then return end
                scanAcc = scanAcc + dt
                if cam ~= cachedCam or scanAcc >= scanInterval then
                    scanAcc = 0
                    cachedCam = cam
                    table.clear(cachedVms)
                    for _, child in ipairs(cam:GetChildren()) do
                        if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
                            cachedVms[#cachedVms + 1] = child
                        end
                    end
                end
                local c = CONFIG.ViewModelOffset
                local offset = CFrame.new(c.X, c.Y, c.Z)
                    * CFrame.Angles(math.rad(c.Pitch), math.rad(c.Yaw), math.rad(c.Roll))
                for i = #cachedVms, 1, -1 do
                    local child = cachedVms[i]
                    if not child.Parent then
                        table.remove(cachedVms, i)
                    else
                        pcall(function()
                            local primary = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart")
                            if primary then child:PivotTo(primary.CFrame * offset) end
                        end)
                    end
                end
            end)
            conns[#conns + 1] = self.conn
        else
            if self.conn then
                self.conn:Disconnect()
                self.conn = nil
            end
        end
    end

    function VMO:destroy()
        if self.conn then self.conn:Disconnect(); self.conn = nil end
    end

    return VMO
end)()

-------------------------------------------------------------------- combat feedback (KHook port)
-- Hit detection hooks the game's own ClientViewModel.PlayHitmarkerSound, which
-- is the same function KHook replaces to mute the stock hitmarker. It only runs
-- for hits the local player lands, so it needs no damage-ownership guessing.
-- Eliminations are inferred by correlating that signal with an enemy dying
-- inside KillWindow seconds -- Rivals' real elimination event is delivered
-- through a replicated-effect binding that can't be reached without KHook's
-- whole framework, so this is a correlation, not that event.
local HitFeedback = (function()
    local HF = {
        vm = nil, origHitmarker = nil, installed = false,
        lastHitAt = 0, lastVictim = nil, flash = nil, conns = {}, chams = {},
    }

    local MATERIALS = { "Neon", "ForceField", "Glass", "SmoothPlastic", "Marble", "Ice" }
    HF.MATERIALS = MATERIALS

    ---------------------------------------------------------------- sound
    local function playSound(id, volume, pitch)
        if not id or id == "" then return end
        local s = Instance.new("Sound")
        s.SoundId = id
        s.Volume = math.clamp(volume or 1, 0, 10)
        s.PlaybackSpeed = math.clamp(pitch or 1, 0.1, 3)
        s.Parent = SoundService
        s:Play()
        task.delay(5, function() pcall(function() s:Destroy() end) end)
        s.Ended:Connect(function() pcall(function() s:Destroy() end) end)
    end

    ---------------------------------------------------------------- screen flash
    local function ensureFlash()
        if HF.flash and HF.flash.Parent then return HF.flash end
        HF.flash = new("Frame", {
            Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
            BorderSizePixel = 0, ZIndex = 50, Visible = false, Active = false,
        }, overlayGui)
        return HF.flash
    end

    local function doFlash(colTbl, duration)
        local f = ensureFlash()
        f.BackgroundColor3 = c3(colTbl)
        f.BackgroundTransparency = 0.55
        f.Visible = true
        local tw = tween(f, { BackgroundTransparency = 1 }, math.max(duration or 0.2, 0.05))
        tw:Play()
        tw.Completed:Connect(function() f.Visible = false end)
    end

    ---------------------------------------------------------------- chams flash
    -- Highlight carries the colour; the material override is applied to the
    -- character's own parts and restored when the flash expires.
    local function doChams(character, cfg)
        if not character or not character.Parent then return end
        if HF.chams[character] then return end -- already flashing

        local entry = { restore = {}, hl = nil }
        local ok = pcall(function()
            local hl = Instance.new("Highlight")
            hl.Adornee = character
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = c3(cfg.Color)
            hl.FillTransparency = cfg.Transparency or 0.4
            hl.OutlineColor = c3(cfg.Color)
            hl.OutlineTransparency = 0
            hl.Parent = folder
            entry.hl = hl
        end)
        if not ok then return end

        local mat = Enum.Material[cfg.Material or "Neon"]
        if mat then
            for _, d in ipairs(character:GetDescendants()) do
                if d:IsA("BasePart") then
                    entry.restore[d] = d.Material
                    pcall(function() d.Material = mat end)
                end
            end
        end

        HF.chams[character] = entry
        task.delay(math.max(cfg.Duration or 0.35, 0.05), function()
            local e = HF.chams[character]
            if not e then return end
            HF.chams[character] = nil
            if e.hl then pcall(function() e.hl:Destroy() end) end
            for part, oldMat in pairs(e.restore) do
                if part.Parent then pcall(function() part.Material = oldMat end) end
            end
        end)
    end

    ---------------------------------------------------------------- notification
    -- %NAME% / %DNAME% placeholders, matching KHook's kill/hit notification text.
    local function formatText(template, player)
        local name = player and player.Name or "enemy"
        local dname = player and player.DisplayName or name
        local out = tostring(template or "")
        out = out:gsub("%%NAME%%", name):gsub("%%DNAME%%", dname)
        return out
    end

    ---------------------------------------------------------------- hit resolution
    -- Who did we just hit? Use the aimbot's current target owner if there is one,
    -- otherwise the enemy nearest the crosshair.
    local function guessVictim()
        if aimState and aimState.owner then
            local p = Players:GetPlayerFromCharacter(aimState.owner)
            if p then return p, aimState.owner end
            return nil, aimState.owner
        end
        local cam = workspace.CurrentCamera
        if not cam then return nil, nil end
        local mouse = UserInputService:GetMouseLocation()
        local best, bestChar, bestD = nil, nil, math.huge
        for p, e in pairs(entries) do
            local char = p.Character
            if char and e.head and e.head.Parent and e.hum.Health > 0 then
                local sp, on = cam:WorldToViewportPoint(e.head.Position)
                if on and sp.Z > 0 then
                    local dx, dy = sp.X - mouse.X, sp.Y - mouse.Y
                    local d = dx * dx + dy * dy
                    if d < bestD then best, bestChar, bestD = p, char, d end
                end
            end
        end
        return best, bestChar
    end

    -- Headshot when the aimbot is on a Head part, or when the game passes
    -- something head-ish through the hitmarker call.
    local function wasHeadshot(args)
        for _, a in ipairs(args) do
            if type(a) == "string" and a:lower():find("head", 1, true) then return true end
            if typeof(a) == "Instance" and a.Name == "Head" then return true end
        end
        if CONFIG.Aim.Hitboxes.Allowed.Head and aimState and aimState.owner then
            return true
        end
        return false
    end

    function HF:onHit(args)
        local H = CONFIG.PlayerHit
        if not H.Enabled then return end
        local victim, victimChar = guessVictim()
        self.lastHitAt = tick()
        self.lastVictim = victimChar

        local head = wasHeadshot(args or {})
        if H.Sound.Enabled then
            if head then
                playSound(H.Sound.HeadId, H.Sound.HeadVolume, H.Sound.HeadPitch)
            else
                playSound(H.Sound.BodyId, H.Sound.BodyVolume, H.Sound.BodyPitch)
            end
        end
        if H.Flash.Enabled then doFlash(H.Flash.Color, H.Flash.Duration) end
        if H.Chams.Enabled and victimChar then doChams(victimChar, H.Chams) end
        if H.Notification.Enabled then
            notify(formatText(H.Notification.Text, victim), "good")
        end
    end

    function HF:onKill(player, character)
        local K = CONFIG.PlayerElimination
        if not K.Enabled then return end
        if K.Sound.Enabled then playSound(K.Sound.Id, K.Sound.Volume, K.Sound.Pitch) end
        if K.Flash.Enabled then doFlash(K.Flash.Color, K.Flash.Duration) end
        if K.Chams.Enabled and character then doChams(character, K.Chams) end
        if K.Notification.Enabled then
            notify(formatText(K.Notification.Text, player), "good")
        end
    end

    ---------------------------------------------------------------- install
    local function resolveViewModel()
        local okPS, PS = pcall(function() return lp:FindFirstChild("PlayerScripts") end)
        if not okPS or not PS then return nil end
        local mods = PS:FindFirstChild("Modules")
        if not mods then return nil end
        local node = mods
        for _, step in ipairs({ "ClientReplicatedClasses", "ClientFighter", "ClientItem", "ClientViewModel" }) do
            node = node and node:FindFirstChild(step)
            if not node then return nil end
        end
        local ok, mod = pcall(require, node)
        return ok and mod or nil
    end

    function HF:install()
        if self.installed then return true end
        local vm = resolveViewModel()
        if type(vm) ~= "table" then return false end
        local orig = rawget(vm, "PlayHitmarkerSound")
        if type(orig) ~= "function" then return false end

        self.vm, self.origHitmarker = vm, orig
        local function replacement(selfArg, ...)
            local args = { ... }
            task.spawn(function() pcall(function() HF:onHit(args) end) end)
            -- the stock hitmarker sound is suppressed only when asked to be
            if CONFIG.PlayerHit.Enabled and CONFIG.PlayerHit.Sound.DisableGameSound then
                return
            end
            return orig(selfArg, ...)
        end
        local ok = pcall(function() vm.PlayHitmarkerSound = replacement end)
        if not ok then return false end
        self.installed = true
        return true
    end

    -- Death watcher: an enemy dying within KillWindow of our hitmarker is ours.
    function HF:watch(player, hum)
        if not hum then return end
        local conn
        conn = hum.Died:Connect(function()
            local K = CONFIG.PlayerElimination
            if not K.Enabled then return end
            if (tick() - HF.lastHitAt) <= (K.KillWindow or 0.6) then
                HF:onKill(player, player and player.Character or HF.lastVictim)
            end
        end)
        self.conns[#self.conns + 1] = conn
        conns[#conns + 1] = conn
    end

    function HF:destroy()
        if self.installed and self.vm and self.origHitmarker then
            pcall(function() self.vm.PlayHitmarkerSound = self.origHitmarker end)
        end
        self.installed = false
        for _, cn in ipairs(self.conns) do pcall(function() cn:Disconnect() end) end
        self.conns = {}
        for character, e in pairs(self.chams) do
            if e.hl then pcall(function() e.hl:Destroy() end) end
            for part, oldMat in pairs(e.restore) do
                if part.Parent then pcall(function() part.Material = oldMat end) end
            end
        end
        self.chams = {}
        if self.flash then pcall(function() self.flash:Destroy() end); self.flash = nil end
    end

    return HF
end)()

-- Install the hitmarker hook once the in-match modules exist, and keep trying
-- across map / match changes (the module isn't present in the lobby).
task.spawn(function()
    while scriptAlive do
        if (CONFIG.PlayerHit.Enabled or CONFIG.PlayerElimination.Enabled)
            and not HitFeedback.installed then
            pcall(function() HitFeedback:install() end)
        end
        task.wait(3)
    end
end)

-------------------------------------------------------------------- movement recorder (KHook port)
-- Records the local character's route (position + orientation + camera look)
-- and replays it. Recordings are grouped by map and written to disk when the
-- executor exposes file IO; without it they live for the session only.
-- Replay CFrame writes go through the AC bypass like every other movement
-- feature, so the server sees a desynced path rather than raw teleports.
local MoveRec = (function()
    local MR = {
        recording = false, replaying = false,
        buffer = {}, startedAt = 0, accum = 0,
        library = nil, file = "deathware_recordings.json",
        recConn = nil, replayTask = nil,
    }

    local function mapKey()
        -- prefer a readable map name, fall back to the place id
        local name
        pcall(function()
            local m = workspace:FindFirstChild("Map") or workspace:FindFirstChild("CurrentMap")
            if m then name = m.Name end
            if not name then
                local a = workspace:GetAttribute("MapName") or workspace:GetAttribute("Map")
                if a then name = tostring(a) end
            end
        end)
        return name and name ~= "" and name or ("Place_" .. tostring(game.PlaceId))
    end
    MR.mapKey = mapKey

    local function loadLibrary()
        if MR.library then return MR.library end
        MR.library = {}
        if hasFS then
            pcall(function()
                if isfile(MR.file) then
                    local decoded = HttpService:JSONDecode(readfile(MR.file))
                    if type(decoded) == "table" then MR.library = decoded end
                end
            end)
        end
        return MR.library
    end

    local function saveLibrary()
        if not hasFS then return false, "no file IO" end
        local ok, err = pcall(function()
            writefile(MR.file, HttpService:JSONEncode(MR.library or {}))
        end)
        return ok, err
    end

    local function say(text, kind)
        if CONFIG.MovementRecorder.HideNotifications then return end
        notify(text, kind)
    end

    ---------------------------------------------------------------- recording
    function MR:startRecord()
        if self.recording then return end
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then say("No character to record", "bad") return end

        self.recording = true
        self.buffer = {}
        self.startedAt = tick()
        self.accum = 0

        local cam = workspace.CurrentCamera
        self.buffer.startLook = cam and { cam.CFrame.LookVector.X, cam.CFrame.LookVector.Y, cam.CFrame.LookVector.Z } or nil

        self.recConn = RunService.Heartbeat:Connect(function(dt)
            local C = CONFIG.MovementRecorder
            local interval = 1 / math.clamp(C.SampleRate or 60, 5, 120)
            self.accum = self.accum + dt
            if self.accum < interval then return end
            self.accum = 0
            local ch = lp.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local cf = root.CFrame
            local look = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or Vector3.zAxis
            local hum = ch:FindFirstChildWhichIsA("Humanoid")
            self.buffer[#self.buffer + 1] = {
                t = tick() - self.startedAt,
                p = { cf.Position.X, cf.Position.Y, cf.Position.Z },
                -- orientation as a look vector keeps the payload small and JSON-safe
                o = { cf.LookVector.X, cf.LookVector.Y, cf.LookVector.Z },
                c = { look.X, look.Y, look.Z },
                s = hum and hum.MoveDirection.Magnitude or 0,
            }
        end)
        conns[#conns + 1] = self.recConn
        say("Recording route", "good")
    end

    function MR:stopRecord()
        if not self.recording then return end
        self.recording = false
        if self.recConn then self.recConn:Disconnect(); self.recConn = nil end
        say(string.format("Recorded %d samples", #self.buffer), "good")
    end

    function MR:toggleRecord()
        if self.recording then self:stopRecord() else self:startRecord() end
    end

    ---------------------------------------------------------------- saving
    function MR:saveRecording(name)
        if type(name) ~= "string" or name == "" then say("Name the recording first", "bad") return end
        if #self.buffer == 0 then say("Nothing recorded yet", "bad") return end
        local lib = loadLibrary()
        local key = mapKey()
        lib[key] = lib[key] or {}
        -- strip the metadata field into the stored record
        local frames = {}
        for i, f in ipairs(self.buffer) do frames[i] = f end
        lib[key][name] = { frames = frames, startLook = self.buffer.startLook, saved = os.time() }
        local ok, err = saveLibrary()
        if ok then
            say(string.format("Saved '%s' (%s)", name, key), "good")
        else
            say("Saved in memory only: " .. tostring(err or "no file IO"), "bad")
        end
    end

    function MR:deleteRecording(name)
        local lib = loadLibrary()
        local key = mapKey()
        if lib[key] and lib[key][name] then
            lib[key][name] = nil
            saveLibrary()
            say("Deleted " .. name)
        end
    end

    function MR:getRecordingMaps()
        local lib = loadLibrary()
        local out = {}
        for k in pairs(lib) do out[#out + 1] = k end
        table.sort(out)
        return out
    end

    function MR:getRecordingNames(key)
        local lib = loadLibrary()
        local out = {}
        if lib[key] then
            for n in pairs(lib[key]) do out[#out + 1] = n end
        end
        table.sort(out)
        return out
    end

    ---------------------------------------------------------------- replay
    local function writeCF(hrp, cf)
        if ACBypass and ACBypass.active then
            ACBypass:writeCFrame(hrp, cf)
        else
            hrp.CFrame = cf
        end
    end

    -- Turn the camera onto the route's opening angle before moving.
    local function alignLook(targetLook)
        local C = CONFIG.MovementRecorder
        local cam = workspace.CurrentCamera
        if not cam or not targetLook then return end
        local want = Vector3.new(targetLook[1], targetLook[2], targetLook[3])
        if want.Magnitude < 0.001 then return end
        local speed = math.rad(math.clamp(C.LookAlignSpeed or 360, 45, 720))
        local smooth = 1 - math.clamp((C.LookSmoothing or 35) / 100, 0, 0.95)
        local deadline = tick() + 2
        while tick() < deadline and MR.replaying do
            local cur = cam.CFrame.LookVector
            local dot = math.clamp(cur:Dot(want.Unit), -1, 1)
            local angle = math.acos(dot)
            if angle < math.rad(2) then break end
            local dt = RunService.RenderStepped:Wait()
            local step = math.min(angle, speed * dt * smooth + speed * dt * 0.15)
            local axis = cur:Cross(want.Unit)
            if axis.Magnitude < 1e-4 then break end
            local rotated = CFrame.fromAxisAngle(axis.Unit, step) * cur
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + rotated)
        end
    end

    function MR:replayRecording(name, key)
        if self.replaying then say("Already replaying", "bad") return end
        local lib = loadLibrary()
        key = key or mapKey()
        local rec = lib[key] and lib[key][name]
        if not rec or type(rec.frames) ~= "table" or #rec.frames == 0 then
            say("Recording not found", "bad")
            return
        end

        self.replaying = true
        self.replayTask = task.spawn(function()
            local frames = rec.frames
            local C = CONFIG.MovementRecorder

            repeat
                local char = lp.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then say("No character", "bad") break end

                -- walk to the start, then align the camera
                local first = frames[1]
                local startPos = Vector3.new(first.p[1], first.p[2], first.p[3])
                if (hrp.Position - startPos).Magnitude > (C.AlignSnapDistance or 1.5) then
                    local look = Vector3.new(first.o[1], first.o[2], first.o[3])
                    writeCF(hrp, CFrame.lookAt(startPos, startPos + (look.Magnitude > 0.001 and look or Vector3.zAxis)))
                    task.wait(0.05)
                end
                alignLook(rec.startLook or first.c)

                local t0 = tick()
                for i = 1, #frames do
                    if not self.replaying then break end
                    local f = frames[i]
                    -- hold the recorded cadence
                    local wait = f.t - (tick() - t0)
                    if wait > 0 then task.wait(wait) end
                    local ch = lp.Character
                    local root = ch and ch:FindFirstChild("HumanoidRootPart")
                    if not root then break end
                    local pos = Vector3.new(f.p[1], f.p[2], f.p[3])
                    local look = Vector3.new(f.o[1], f.o[2], f.o[3])
                    if look.Magnitude < 0.001 then look = Vector3.zAxis end
                    writeCF(root, CFrame.lookAt(pos, pos + look))
                end
            until not (CONFIG.MovementRecorder.Loop and self.replaying)

            if ACBypass and ACBypass.active then pcall(function() ACBypass:endDesync() end) end
            self.replaying = false
            say("Replay finished")
        end)
    end

    function MR:stopReplay()
        if not self.replaying then return end
        self.replaying = false
        if ACBypass and ACBypass.active then pcall(function() ACBypass:endDesync() end) end
        say("Replay stopped")
    end

    function MR:toggleReplay(name, key)
        if self.replaying then self:stopReplay() else self:replayRecording(name, key) end
    end

    function MR:destroy()
        self.recording = false
        self.replaying = false
        if self.recConn then self.recConn:Disconnect(); self.recConn = nil end
    end

    return MR
end)()

-------------------------------------------------------------------- sound ESP (KHook port)
-- Marks where sounds originate. Every playing Sound in the world is caught via
-- its Played event; the owning character (if any) decides team filtering, and
-- the marker is a pooled 2D ring that expands and fades at the sound's position.
local SoundESP = (function()
    local SE = { markers = {}, free = {}, conns = {}, soundConns = {}, installed = false }

    local FOOTSTEP_WORDS = { "footstep", "step", "walk", "run", "sprint", "land", "jump" }

    -- A Sound's name never changes, so classify once and remember it instead of
    -- lowercasing and running the word list on every single play.
    local footCache = setmetatable({}, { __mode = "k" })
    local function isFootstep(sound)
        local cached = footCache[sound]
        if cached ~= nil then return cached end
        local n = string.lower(sound.Name or "")
        local hit = false
        for _, w in ipairs(FOOTSTEP_WORDS) do
            if string.find(n, w, 1, true) then hit = true break end
        end
        if not hit and sound.Parent then
            local pn = string.lower(sound.Parent.Name or "")
            for _, w in ipairs(FOOTSTEP_WORDS) do
                if string.find(pn, w, 1, true) then hit = true break end
            end
        end
        footCache[sound] = hit
        return hit
    end

    -- Which character does this sound belong to, if any?
    local function ownerOf(sound)
        local node = sound.Parent
        for _ = 1, 6 do
            if not node then return nil end
            local p = Players:GetPlayerFromCharacter(node)
            if p then return p end
            node = node.Parent
        end
        return nil
    end

    local function allowedSource(player)
        local src = CONFIG.SoundESP.Source
        if src == "All" then return true end
        if player == lp then return src == "Self" end
        if not player then return src == "All" end
        if src == "Self" then return false end
        local enemy = isEnemy(player)
        if src == "Enemies" then return enemy end
        if src == "Team" then return not enemy end
        return false
    end

    local function acquire()
        local m = table.remove(SE.free)
        if m then return m end
        local f = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
            BorderSizePixel = 0, Visible = false, ZIndex = 6,
            Size = UDim2.fromOffset(10, 10),
        }, overlayGui)
        Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
        local s = Instance.new("UIStroke", f)
        s.Thickness = 2
        return { frame = f, stroke = s }
    end

    local function release(m)
        m.frame.Visible = false
        SE.free[#SE.free + 1] = m
    end

    -- A ping lives for FadeTime, expanding (Circle) or holding still (Origin).
    local function ping(worldPos, colour, mode, loudness)
        local m = acquire()
        m.frame.Visible = true
        m.stroke.Color = colour
        m.stroke.Transparency = 0
        SE.markers[#SE.markers + 1] = {
            obj = m, pos = worldPos, born = tick(), mode = mode,
            base = 12 + math.clamp(loudness or 0, 0, 1) * 26,
        }
    end

    function SE:install()
        if self.installed then return end
        self.installed = true

        local function hookSound(sound)
            if not sound:IsA("Sound") then return end
            local conn = sound.Played:Connect(function()
                local C = CONFIG.SoundESP
                if not C.Enabled then return end
                local vol = sound.Volume or 0
                if vol < C.MinVolume then return end

                local foot = isFootstep(sound)
                local kind = foot and "Footsteps" or "Other"
                if not C.Types[kind] then return end

                local player = ownerOf(sound)
                if not allowedSource(player) then return end

                -- position: the emitting part, else the owner's root
                local pos
                local parent = sound.Parent
                if parent and parent:IsA("BasePart") then
                    pos = parent.Position
                elseif parent and parent:IsA("Attachment") then
                    pos = parent.WorldPosition
                elseif player and player.Character then
                    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                    pos = hrp and hrp.Position
                end
                if not pos then return end

                local cam = workspace.CurrentCamera
                if not cam then return end
                if (cam.CFrame.Position - pos).Magnitude > C.Distance then return end

                local sub = C[kind]
                local colour
                if sub.UseLoudnessColor then
                    -- quiet = green, loud = red
                    local t = math.clamp(vol, 0, 1)
                    colour = Color3.fromRGB(math.floor(t * 255), math.floor((1 - t) * 255), 60)
                else
                    colour = c3(sub.Color)
                end
                ping(pos, colour, sub.Mode, vol)
            end)
            -- Kept in a per-sound map (not appended to a list) and dropped when the
            -- sound goes away: games spawn sounds constantly, and the old code
            -- pushed every one into two arrays that then grew without bound.
            self.soundConns[sound] = conn
            local gone
            gone = sound.Destroying:Connect(function()
                local c = self.soundConns[sound]
                if c then pcall(function() c:Disconnect() end) end
                self.soundConns[sound] = nil
                if gone then pcall(function() gone:Disconnect() end) end
            end)
        end

        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("Sound") then hookSound(d) end
        end
        local added = workspace.DescendantAdded:Connect(function(d)
            if d:IsA("Sound") then hookSound(d) end
        end)
        self.conns[#self.conns + 1] = added
        conns[#conns + 1] = added
    end

    -- Per-frame: project each live ping and fade it out.
    function SE:step()
        local C = CONFIG.SoundESP
        local cam = workspace.CurrentCamera
        local n = #self.markers
        if n == 0 then return end
        for i = n, 1, -1 do
            local mk = self.markers[i]
            local age = tick() - mk.born
            local life = math.max(C.FadeTime, 0.05)
            if age >= life or not cam or not C.Enabled then
                release(mk.obj)
                table.remove(self.markers, i)
            else
                local t = age / life
                local sp, on = cam:WorldToViewportPoint(mk.pos)
                if on and sp.Z > 0 then
                    local size = mk.mode == "Circle" and (mk.base * (1 + t * 2.2)) or mk.base
                    mk.obj.frame.Visible = true
                    mk.obj.frame.Position = UDim2.fromOffset(sp.X, sp.Y)
                    mk.obj.frame.Size = UDim2.fromOffset(size, size)
                    mk.obj.stroke.Transparency = t
                else
                    mk.obj.frame.Visible = false
                end
            end
        end
    end

    function SE:destroy()
        for _, cn in ipairs(self.conns) do pcall(function() cn:Disconnect() end) end
        self.conns = {}
        for _, cn in pairs(self.soundConns) do pcall(function() cn:Disconnect() end) end
        table.clear(self.soundConns)
        for _, mk in ipairs(self.markers) do pcall(function() mk.obj.frame:Destroy() end) end
        self.markers = {}
        for _, m in ipairs(self.free) do pcall(function() m.frame:Destroy() end) end
        self.free = {}
        self.installed = false
    end

    return SE
end)()

conns[#conns + 1] = RunService.RenderStepped:Connect(function()
    if CONFIG.SoundESP.Enabled then
        if not SoundESP.installed then SoundESP:install() end
        SoundESP:step()
    elseif #SoundESP.markers > 0 then
        SoundESP:step() -- drain remaining pings
    end
end)

-- Watch every tracked enemy's humanoid for deaths (elimination correlation).
do
    local function hook(p)
        if p == lp then return end
        local function onChar(char)
            local hum = char:FindFirstChildWhichIsA("Humanoid")
                or char:WaitForChild("Humanoid", 5)
            if hum then HitFeedback:watch(p, hum) end
        end
        conns[#conns + 1] = p.CharacterAdded:Connect(onChar)
        if p.Character then task.spawn(onChar, p.Character) end
    end
    for _, p in ipairs(Players:GetPlayers()) do hook(p) end
    conns[#conns + 1] = Players.PlayerAdded:Connect(hook)
end

-------------------------------------------------------------------- movement heartbeat
conns[#conns + 1] = RunService.Heartbeat:Connect(function(dt)
    -- WalkSpeed / JumpPower
    if CONFIG.Movement.WalkSpeed.Enabled then Movement:updateWalkSpeed() end
    if CONFIG.Movement.JumpPower.Enabled then Movement:updateJumpPower() end

    -- Auto-strafe (airborne velocity perpendicular to look)
    if CONFIG.Movement.AutoStrafe.Enabled then
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum:GetState() == Enum.HumanoidStateType.Freefall then
            local cam = workspace.CurrentCamera
            if cam then
                local right = cam.CFrame.RightVector
                local dir = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - right end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + right end
                if dir.Magnitude > 0 then
                    local vel = hrp.Velocity
                    hrp.Velocity = Vector3.new(
                        dir.Unit.X * CONFIG.Movement.AutoStrafe.Speed,
                        vel.Y,
                        dir.Unit.Z * CONFIG.Movement.AutoStrafe.Speed
                    )
                end
            end
        end
    end

    -- LongJump (one impulse per jump; hum.Jump stays true multiple frames so
    -- we edge-detect: fire only on the rising edge, re-arm when it clears)
    if CONFIG.Movement.LongJump.Enabled then
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hum and hrp then
            if hum.Jump and not Movement._ljArmed then
                Movement._ljArmed = true
                local cam = workspace.CurrentCamera
                if cam then
                    local cfg = CONFIG.Movement.LongJump
                    hrp.Velocity = hrp.Velocity
                        + cam.CFrame.LookVector * cfg.Force
                        + Vector3.new(0, cfg.UpwardVelocity, 0)
                end
            elseif not hum.Jump and Movement._ljArmed then
                Movement._ljArmed = false
            end
        else
            Movement._ljArmed = false
        end
    end

    -- Third person
    ThirdPersonCam:update()

    -- Flickbot
    Flickbot:tryFlick(dt)

    -- Removables (throttled internally)
    Removables:update(dt)
end)

-------------------------------------------------------------------- menu shell
local function Deathware_BuildMenu()
local gui = new("ScreenGui", {
    Name = "ESP_UI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
}, container)

-- Custom reticle cursor shown only while the menu is open.
local originalMouseIconEnabled = UserInputService.MouseIconEnabled
local cursorGui = new("ScreenGui", {
    Name = "Deathware_MenuCursor", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 2001, Enabled = false,
}, container)
local cursorRoot = new("Frame", {
    Name = "CursorRoot", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(28, 28),
    BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
    Selectable = false,
}, cursorGui)
local cursorRing = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(11, 11), BackgroundTransparency = 1,
    BorderSizePixel = 0, Active = false,
}, cursorRoot)
corner(cursorRing, 99)
new("UIStroke", { Color = Color3.fromRGB(120, 190, 255), Thickness = 1.5, Transparency = 0 }, cursorRing)
local cursorDot = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BorderSizePixel = 0, Active = false,
}, cursorRoot)
corner(cursorDot, 99)
local cursorArms = {}
for i = 1, 4 do
    local arm = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(120, 190, 255),
        BorderSizePixel = 0, Active = false,
        Size = (i <= 2) and UDim2.fromOffset(1.5, 6) or UDim2.fromOffset(6, 1.5),
        Position = (i == 1 and UDim2.fromOffset(14, 4))
            or (i == 2 and UDim2.fromOffset(14, 24))
            or (i == 3 and UDim2.fromOffset(4, 14))
            or UDim2.fromOffset(24, 14),
    }, cursorRoot)
    cursorArms[i] = arm
end

-- CanvasGroup renders its whole subtree as one flattened image, so a single
-- GroupTransparency tween fades the panel, text, rows and all at once.
local MIN_W, MIN_H = 460, 340
local MAX_W, MAX_H = 980, 780

local win = new("CanvasGroup", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(620, 460), BackgroundColor3 = PANEL,
    BackgroundTransparency = CONFIG.UI.Transparency, BorderSizePixel = 0,
    Active = true, Visible = false, ClipsDescendants = true, GroupTransparency = 1,
}, gui)
local winCorner = corner(win, THEME.Radius or 16)
local winStroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 0.5 }, win)
local rimGrad = new("UIGradient", {
    Rotation = 115,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.45, EDGE),
        ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
    }),
}, winStroke)
local uiScale = new("UIScale", { Scale = 0.9 }, win)

overWindow = function()
    if not win.Visible then return false end
    local m = UserInputService:GetMouseLocation()
    local p, s = win.AbsolutePosition, win.AbsoluteSize
    return m.X >= p.X and m.Y >= p.Y and m.X <= p.X + s.X and m.Y <= p.Y + s.Y
end

-- animated background layer: ZIndex 0 keeps it under every control.
local bg = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
    ZIndex = 0, ClipsDescendants = true, Visible = CONFIG.UI.Background,
}, win)
local bgCorner = corner(bg, THEME.Radius or 16)

-- glass layers live in their own clipping frame. CanvasGroup clipping is unreliable
-- for oversized children, and without this the highlight band leaks past the window.
local glassLayer = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
    ClipsDescendants = true, ZIndex = 0,
}, win)
local glassCorner = corner(glassLayer, THEME.Radius or 16)

local sheen = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = TINT, BorderSizePixel = 0, ZIndex = 0,
}, glassLayer)
local sheenCorner = corner(sheen, THEME.Radius or 16)
local sheenGrad = new("UIGradient", {
    Rotation = 120,
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.38, 0.96),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, sheen)

local band = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(190, 900), Rotation = 18, BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0, ZIndex = 0, Visible = false,
}, glassLayer)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.58),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, band)

-- header ----------------------------------------------------------------
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, ZIndex = 2 }, win)
local logo = new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0),
    Size = UDim2.fromOffset(28, 28), BackgroundColor3 = accent(), BorderSizePixel = 0, ZIndex = 2,
}, header)
local logoCorner = corner(logo, 9)
local logoGrad = new("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new(accent(), Color3.fromRGB(255, 255, 255)),
}, logo)
new("TextLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "D",
    Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 0.08,
}, logo)

local title = new("TextLabel", {
    Position = UDim2.fromOffset(54, 11), Size = UDim2.new(0, 220, 0, 16), BackgroundTransparency = 1,
    Text = "DEATHWARE", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local tag = new("TextLabel", {
    Position = UDim2.fromOffset(54, 28), Size = UDim2.new(0, 220, 0, 12), BackgroundTransparency = 1,
    Text = "v2  -  universal", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local unloadBtn = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -48, 0.5, 0),
    Size = UDim2.fromOffset(64, 26), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
    BorderSizePixel = 0, Text = "Unload", Font = Enum.Font.GothamMedium, TextSize = 11,
    TextColor3 = DIM, AutoButtonColor = false,
}, header)
corner(unloadBtn, 8)
local closeBtn = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(26, 26), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
    BorderSizePixel = 0, Text = "", AutoButtonColor = false,
}, header)
corner(closeBtn, 8)
local closeBars = {}
for i = 1, 2 do
    local bar = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(11, 1.5), Rotation = i == 1 and 45 or -45,
        BackgroundColor3 = DIM, BorderSizePixel = 0, ZIndex = 3,
    }, closeBtn)
    corner(bar, 1)
    closeBars[i] = bar
end
local headerLine = new("Frame", {
    Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = EDGE, BorderSizePixel = 0, ZIndex = 2,
}, win)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(0.5, 1),
        NumberSequenceKeypoint.new(1, 0.2),
    }),
}, headerLine)

-- body ------------------------------------------------------------------
local sidebar = new("ScrollingFrame", {
    Position = UDim2.fromOffset(14, 64), Size = UDim2.new(0, 128, 1, -110),
    BackgroundTransparency = 1, ZIndex = 2, BorderSizePixel = 0,
    ScrollBarThickness = 2, ScrollBarImageColor3 = DIM,
    ScrollBarImageTransparency = 0.5,
    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, win)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)
local content = new("Frame", {
    Position = UDim2.fromOffset(156, 64), Size = UDim2.new(1, -172, 1, -110),
    BackgroundTransparency = 1, ZIndex = 2,
}, win)
local status = new("TextLabel", {
    Position = UDim2.new(0, 16, 1, -30), Size = UDim2.new(0.5, -20, 0, 18), BackgroundTransparency = 1,
    Text = "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, win)
local hint = new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 1, -30),
    Size = UDim2.new(0.5, -20, 0, 18), BackgroundTransparency = 1,
    Text = "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
}, win)

local modal = new("TextButton", {
    Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = false, ZIndex = 3,
}, win)

-- floating reopen button, shown while the menu is closed
local reopen = new("TextButton", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(16, 300),
    Size = UDim2.fromOffset(44, 44), BackgroundColor3 = PANEL, BorderSizePixel = 0,
    Text = "", AutoButtonColor = false, Visible = false, ZIndex = 2,
}, gui)
corner(reopen, 14)
local reopenStroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 0.4 }, reopen)
local reopenGlyph = new("TextLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "D",
    Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = TEXT,
}, reopen)

-- resize grip: a small diagonal dot pattern in the bottom-right corner
local resizeHandle = new("Frame", {
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2),
    Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Active = true, ZIndex = 6,
}, win)
for i = 1, 3 do
    local gdot = new("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3 - (i - 1) * 5, 1, -3),
        Size = UDim2.fromOffset(2, 2), BackgroundColor3 = DIM, BorderSizePixel = 0, ZIndex = 6,
    }, resizeHandle)
    corner(gdot, 1)
end

local order = 0
local active          -- current drag callback (slider / window drag / resize)
local listening
local current
local tabs, tabOrder = {}, {}

local function nextOrder() order = order + 1; return order end

-------------------------------------------------------------------- animated background
-- One pooled node renderer drives every style. A style only changes how many nodes
-- exist, how they move and how they link, so switching at runtime never rebuilds GUI.
local bgRebuild
do
    local STYLES = {
        Particles = { Count = 18, Size = { 2, 4 }, Speed = 26, Link = 88, LinkAlpha = 0.45, CursorLink = true, Alpha = 0.62 },
        Orbs      = { Count = 9, Size = { 20, 52 }, Speed = 9, Link = 0, LinkAlpha = 0, Ring = true, Alpha = 0.16 },
        Stars     = { Count = 74, Size = { 1, 2 }, Speed = 8, Link = 0, LinkAlpha = 0, Twinkle = true, Alpha = 0.75 },
        Grid      = { Count = 0, Size = { 2, 2 }, Speed = 0, Link = 46, LinkAlpha = 0.35, Grid = 42, Alpha = 0.5 },
    }
    local MAX_NODES, MAX_LINES = 220, 260
    local nodes, lines = {}, {}
    local styleName, nodeCount, gcols, grows = "Particles", 0, 0, 0
    local burst, acc, clock = nil, 0, 0
    local lastW, lastH = -1, -1

    local function view()
        local sc = math.max(uiScale.Scale, 0.01)
        return math.max(win.AbsoluteSize.X / sc, 1), math.max(win.AbsoluteSize.Y / sc, 1), sc
    end

    local function nodeAt(i)
        local n = nodes[i]
        if n then return n end
        local f = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 3),
            BackgroundColor3 = accent(), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 0,
        }, bg)
        corner(f, 999)
        n = {
            f = f,
            stroke = new("UIStroke", { Color = accent(), Thickness = 1, Transparency = 1 }, f),
            x = 0, y = 0, vx = 0, vy = 0, bx = 0, by = 0, ax = 0, ay = 0,
            r = 3, hue = 0, phase = math.random() * math.pi * 2,
        }
        nodes[i] = n
        return n
    end

    local function lineAt(i)
        local l = lines[i]
        if l then return l end
        l = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(0, 1),
            BackgroundColor3 = accent(), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
        }, bg)
        lines[i] = l
        return l
    end

    bgRebuild = function()
        local C = CONFIG.UI.Bg
        local def = STYLES[C.Style] or STYLES.Particles
        styleName = C.Style
        local w, h = view()
        lastW, lastH = w, h
        local count, cols, rows = 0, 0, 0
        if def.Grid then
            local spacing = def.Grid
            local guard = 0
            while guard < 24 do
                cols = math.max(2, math.floor(w / spacing) + 1)
                rows = math.max(2, math.floor(h / spacing) + 1)
                if cols * rows <= MAX_NODES - 16 then break end
                spacing = spacing * 1.18
                guard = guard + 1
            end
            count = cols * rows
            gcols, grows = cols, rows
            for i = 1, count do
                local n = nodeAt(i)
                local c = (i - 1) % cols
                local r = math.floor((i - 1) / cols)
                n.ax = c * spacing + spacing * 0.5
                n.ay = r * spacing + spacing * 0.5
                n.x = n.ax + (math.random() - 0.5) * spacing * 0.25
                n.y = n.ay + (math.random() - 0.5) * spacing * 0.25
                n.vx, n.vy, n.bx, n.by = 0, 0, 0, 0
                n.r = def.Size[1]
            end
        else
            gcols, grows = 0, 0
            count = math.clamp(math.floor((def.Count or 10) * (C.Density or 1) + 0.5), 1, MAX_NODES)
            -- linked styles are O(n^2); keep their node count sane
            if def.Link then count = math.min(count, 90) end
            for i = 1, count do
                local n = nodeAt(i)
                n.r = def.Size[1] + math.random() * (def.Size[2] - def.Size[1])
                n.x = math.random() * w
                n.y = math.random() * h
                local ang = math.random() * math.pi * 2
                local spd = (def.Speed or 10) * (0.35 + math.random() * 1.3)
                n.vx, n.vy = math.cos(ang) * spd, math.sin(ang) * spd
                n.bx, n.by = n.vx, n.vy
            end
        end
        nodeCount = count
        for i = 1, count do
            local n = nodes[i]
            n.hue = (i / math.max(count, 1)) % 1
            n.phase = math.random() * math.pi * 2
            n.f.Visible = true
            n.f.Size = UDim2.fromOffset(n.r, n.r)
            n.stroke.Transparency = def.Ring and 0.5 or 1
        end
        for i = count + 1, #nodes do
            if nodes[i].f.Visible then nodes[i].f.Visible = false end
        end
        for i = 1, #lines do
            if lines[i].Visible then lines[i].Visible = false end
        end
    end

    local function tintOf(n, mode, base)
        if mode == "Rainbow" then
            return Color3.fromHSV((n.hue + clock * 0.035) % 1, 0.72, 1)
        end
        return base
    end

    local function ripple(x, y)
        local mode = CONFIG.UI.Bg.ColorMode
        local col = accent()
        if mode == "Custom" then col = c3(CONFIG.UI.Bg.Color)
        elseif mode == "Rainbow" then col = Color3.fromHSV((clock * 0.08) % 1, 0.7, 1) end
        local ring = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
        }, bg)
        corner(ring, 999)
        local s = new("UIStroke", { Color = col, Thickness = 1.5, Transparency = 0.2 }, ring)
        local grow = tween(ring, { Size = UDim2.fromOffset(150, 150) }, 0.6, Enum.EasingStyle.Quad)
        tween(s, { Transparency = 1 }, 0.6):Play()
        grow.Completed:Connect(function() ring:Destroy() end)
        grow:Play()
    end

    local function step(dt)
        dt = math.min(dt, 0.05)
        clock = clock + dt
        local C = CONFIG.UI.Bg
        local def = STYLES[styleName] or STYLES.Particles
        local w, h, sc = view()
        local tol = def.Grid and 6 or 40
        if math.abs(w - lastW) > tol or math.abs(h - lastH) > tol then
            bgRebuild()
            def = STYLES[styleName] or STYLES.Particles
            w, h, sc = view()
        end

        local m = UserInputService:GetMouseLocation()
        local mx, my = (m.X - win.AbsolutePosition.X) / sc, (m.Y - win.AbsolutePosition.Y) / sc
        local inside = mx >= 0 and my >= 0 and mx <= w and my <= h
        local radius = math.max(C.CursorRadius or 0, 0)
        local speed = C.Speed or 1
        local opacity = math.clamp(C.Opacity or 0.5, 0, 1)
        local nscale = C.NodeScale or 1
        local mode = C.ColorMode or "Accent"
        local base = accent()
        if mode == "Custom" then base = c3(C.Color) end
        local linkD = math.max(C.LinkDistance or 0, 0)
        local cursorR2 = radius * radius
        local push = burst
        burst = nil

        for i = 1, nodeCount do
            local n = nodes[i]
            if def.Grid then
                n.vx = (n.vx + (n.ax - n.x) * 32 * dt) * (1 - math.min(1, dt * 7))
                n.vy = (n.vy + (n.ay - n.y) * 32 * dt) * (1 - math.min(1, dt * 7))
            end
            local d2 = math.huge
            if inside and cursorR2 > 0 then
                local dx, dy = n.x - mx, n.y - my
                d2 = dx * dx + dy * dy
                if C.Repel and d2 > 4 and d2 < cursorR2 then
                    local d = math.sqrt(d2)
                    local k = (1 - d / radius) * 300 * dt
                    n.vx = n.vx + dx / d * k
                    n.vy = n.vy + dy / d * k
                end
            end
            if push then
                local dx, dy = n.x - push.x, n.y - push.y
                local bd2 = dx * dx + dy * dy
                if bd2 > 4 and bd2 < 40000 then
                    local d = math.sqrt(bd2)
                    local k = (1 - d / 200) * 210
                    n.vx = n.vx + dx / d * k
                    n.vy = n.vy + dy / d * k
                end
            end
            if not def.Grid then
                local k = math.min(1, dt * 1.2)
                n.vx = n.vx + (n.bx * speed - n.vx) * k
                n.vy = n.vy + (n.by * speed - n.vy) * k
            end
            n.x = n.x + n.vx * dt
            n.y = n.y + n.vy * dt
            if def.Grid then
                n.x = math.clamp(n.x, 0, w)
                n.y = math.clamp(n.y, 0, h)
            else
                if n.x < 0 then n.x = 0; n.vx = math.abs(n.vx); n.bx = math.abs(n.bx)
                elseif n.x > w then n.x = w; n.vx = -math.abs(n.vx); n.bx = -math.abs(n.bx) end
                if n.y < 0 then n.y = 0; n.vy = math.abs(n.vy); n.by = math.abs(n.by)
                elseif n.y > h then n.y = h; n.vy = -math.abs(n.vy); n.by = -math.abs(n.by) end
            end

            local col = tintOf(n, mode, base)
            local t = 1 - opacity * (def.Alpha or 0.5)
            if def.Twinkle then
                t = math.clamp(t + 0.4 * math.sin(n.phase + clock * 2.2), 0, 1)
            end
            if d2 < cursorR2 then
                t = math.clamp(t - 0.25 * (1 - math.sqrt(d2) / radius), 0, 1)
            end
            local sz = math.max(1, n.r * nscale)
            n.f.Position = UDim2.fromOffset(n.x, n.y)
            n.f.Size = UDim2.fromOffset(sz, sz)
            n.f.BackgroundColor3 = col
            n.f.BackgroundTransparency = t
            if def.Ring then
                n.stroke.Color = col
                n.stroke.Transparency = math.clamp(t + 0.25, 0, 1)
            end
        end

        local li = 0
        local function addLink(x1, y1, x2, y2, a, col)
            if li >= MAX_LINES then return end
            li = li + 1
            local l = lineAt(li)
            local dx, dy = x2 - x1, y2 - y1
            l.Position = UDim2.fromOffset(x1, y1)
            l.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1)
            l.Rotation = math.deg(math.atan2(dy, dx))
            l.BackgroundColor3 = col
            l.BackgroundTransparency = math.clamp(1 - a * opacity, 0, 1)
            l.Visible = true
        end

        local linkD2 = linkD * linkD
        local invLinkD = linkD > 0 and (1 / linkD) or 0

        if def.CursorLink and inside and linkD > 4 then
            for i = 1, nodeCount do
                local n = nodes[i]
                local dx, dy = n.x - mx, n.y - my
                local d2 = dx * dx + dy * dy
                if d2 < linkD2 then
                    addLink(mx, my, n.x, n.y, (1 - math.sqrt(d2) * invLinkD) * 0.85, tintOf(n, mode, base))
                end
            end
        end

        if def.Link and linkD > 4 then
            local la = def.LinkAlpha or 0.3
            if def.Grid then
                for i = 1, nodeCount do
                    local n = nodes[i]
                    local c = (i - 1) % gcols
                    local r = math.floor((i - 1) / gcols)
                    if c + 1 < gcols then
                        local o = nodes[i + 1]
                        local dx, dy = o.x - n.x, o.y - n.y
                        local d2 = dx * dx + dy * dy
                        if d2 < linkD2 then
                            addLink(n.x, n.y, o.x, o.y, (1 - math.sqrt(d2) * invLinkD) * la, tintOf(n, mode, base))
                        end
                    end
                    if r + 1 < grows then
                        local o = nodes[i + gcols]
                        local dx, dy = o.x - n.x, o.y - n.y
                        local d2 = dx * dx + dy * dy
                        if d2 < linkD2 then
                            addLink(n.x, n.y, o.x, o.y, (1 - math.sqrt(d2) * invLinkD) * la, tintOf(n, mode, base))
                        end
                    end
                end
            else
                for i = 1, nodeCount - 1 do
                    local a = nodes[i]
                    for j = i + 1, nodeCount do
                        local b = nodes[j]
                        local dx, dy = a.x - b.x, a.y - b.y
                        local d2 = dx * dx + dy * dy
                        if d2 < linkD2 then
                            addLink(a.x, a.y, b.x, b.y, (1 - math.sqrt(d2) * invLinkD) * la, tintOf(b, mode, base))
                        end
                    end
                end
            end
        end

        for i = li + 1, #lines do
            if lines[i].Visible then lines[i].Visible = false end
        end
    end

    local chromeClock = 0
    conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
        chromeClock = chromeClock + dt
        if win.Visible and band.Visible then
            local a = (math.sin(chromeClock * 0.4) + 1) * 0.5
            band.Position = UDim2.fromScale(-0.3 + a * 1.6, 0.5)
            band.Rotation = 14 + math.sin(chromeClock * 0.23) * 7
        end
        if not (win.Visible and CONFIG.UI.Background and bg.Visible) then acc = 0 return end
        acc = acc + dt
        if acc < 1 / 30 then return end
        local d = math.min(acc, 0.1)
        acc = 0
        step(d)
    end)

    conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if not (win.Visible and CONFIG.UI.Background and CONFIG.UI.Bg.ClickRipple) then return end
        local w, h, sc = view()
        local m = UserInputService:GetMouseLocation()
        local x, y = (m.X - win.AbsolutePosition.X) / sc, (m.Y - win.AbsolutePosition.Y) / sc
        if x < 0 or y < 0 or x > w or y > h then return end
        burst = { x = x, y = y }
        ripple(x, y)
    end)
end

------------------------------------------------------------------ menu state
local blur
local function syncBlur()
    local want = win.Visible and CONFIG.UI.Blur and THEME.Blur == true
    if want and not blur then
        local made
        pcall(function()
            made = Instance.new("BlurEffect")
            made.Size = 0
            made.Parent = Lighting
        end)
        if made then
            blur = made
            pcall(function()
                TweenService:Create(made, TweenInfo.new(0.3), { Size = 14 }):Play()
            end)
        end
    elseif not want and blur then
        local old = blur
        blur = nil
        pcall(function()
            local tw = TweenService:Create(old, TweenInfo.new(0.25), { Size = 0 })
            tw.Completed:Connect(function() old:Destroy() end)
            tw:Play()
        end)
    end
end

local function applyChrome()
    if not THEME.Bg then return end
    if not menuOpen then uiScale.Scale = CONFIG.UI.Scale end
    win.BackgroundColor3 = c3(THEME.Bg)
    win.BackgroundTransparency = math.clamp(CONFIG.UI.Transparency + (THEME.BgExtra or 0), 0, 0.92)
    winCorner.CornerRadius = UDim.new(0, THEME.Radius or 16)
    bgCorner.CornerRadius = UDim.new(0, THEME.Radius or 16)
    sheenCorner.CornerRadius = UDim.new(0, THEME.Radius or 16)
    glassCorner.CornerRadius = UDim.new(0, THEME.Radius or 16)
    winStroke.Color = c3(THEME.Edge)
    winStroke.Transparency = THEME.RimT or 0.5
    rimGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.45, c3(THEME.Edge)),
        ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
    })
    sheen.BackgroundColor3 = c3(THEME.Tint)
    sheenGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.38, math.clamp(THEME.TintT or 1, 0, 1)),
        NumberSequenceKeypoint.new(1, 1),
    })
    band.Visible = THEME.Band == true
    bg.Visible = CONFIG.UI.Background
    modal.Modal = win.Visible and CONFIG.UI.FreeCursor
    hint.Text = string.format("%s  menu   -   %s  unload", CONFIG.UI.ToggleKey, CONFIG.UI.UnloadKey)
    syncBlur()
end

local function refreshAll()
    applyTokens()
    applyChrome()
    for _, f in ipairs(refreshers) do pcall(f) end
end

local function setStatus(t)
    status.Text = t
    task.delay(3, function() if status.Text == t then status.Text = "" end end)
end

conns[#conns + 1] = RunService.RenderStepped:Connect(function()
    if cursorGui.Enabled then
        local mousePosition = UserInputService:GetMouseLocation()
        cursorRoot.Position = UDim2.fromOffset(mousePosition.X, mousePosition.Y)
    end
end)

local function setMenu(v, silent)
    if v == menuOpen then return end
    menuOpen = v
    if v then
        win.Visible = true
        reopen.Visible = false
        UserInputService.MouseIconEnabled = false
        cursorGui.Enabled = true
        modal.Modal = CONFIG.UI.FreeCursor
        applyChrome()
        tween(win, { GroupTransparency = 0 }, 0.18):Play()
        tween(uiScale, { Scale = CONFIG.UI.Scale }, 0.22, Enum.EasingStyle.Back):Play()
        bgRebuild()
        syncBlur()
    else
        cursorGui.Enabled = false
        UserInputService.MouseIconEnabled = originalMouseIconEnabled
        modal.Modal = false
        active = nil
        syncBlur()
        local fo = tween(win, { GroupTransparency = 1 }, 0.16)
        tween(uiScale, { Scale = CONFIG.UI.Scale * 0.94 }, 0.16):Play()
        fo.Completed:Connect(function()
            if not menuOpen then
                win.Visible = false
                reopen.Visible = true
                syncBlur()
            end
        end)
        fo:Play()
    end
    if not silent then playClick(v and 1.05 or 0.9) end
end

-- Dedicated menu hotkey listener, independent of the aim/trigger input handler.
conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode.Name == CONFIG.UI.ToggleKey then
        setMenu(not menuOpen, false)
    elseif input.KeyCode.Name == CONFIG.UI.UnloadKey then
        task.delay(0.1, function()
            if unload then pcall(unload) end
        end)
    end
end)

closeBtn.MouseButton1Click:Connect(function() setMenu(false) end)
closeBtn.MouseEnter:Connect(function()
    tween(closeBtn, { BackgroundColor3 = ROWH, BackgroundTransparency = GLASS_H }, 0.1):Play()
    for _, b in ipairs(closeBars) do b.BackgroundColor3 = TEXT end
end)
closeBtn.MouseLeave:Connect(function()
    tween(closeBtn, { BackgroundColor3 = ROW, BackgroundTransparency = GLASS }, 0.1):Play()
    for _, b in ipairs(closeBars) do b.BackgroundColor3 = DIM end
end)
reopen.MouseButton1Click:Connect(function() setMenu(true) end)
reopen.MouseEnter:Connect(function()
    tween(reopen, { BackgroundColor3 = ROWH }, 0.1):Play()
    reopenStroke.Transparency = 0.05
end)
reopen.MouseLeave:Connect(function()
    tween(reopen, { BackgroundColor3 = PANEL }, 0.1):Play()
    reopenStroke.Transparency = 0.4
end)

unloadBtn.MouseButton1Click:Connect(function()
    playClick(0.8)
    notify("Unloading...", "bad")
    task.delay(0.2, function() unload() end)
end)
unloadBtn.MouseEnter:Connect(function()
    tween(unloadBtn, { BackgroundColor3 = Color3.fromRGB(120, 42, 46), BackgroundTransparency = 0.35 }, 0.1):Play()
    unloadBtn.TextColor3 = Color3.fromRGB(255, 178, 178)
end)
unloadBtn.MouseLeave:Connect(function()
    tween(unloadBtn, { BackgroundColor3 = ROW, BackgroundTransparency = GLASS }, 0.1):Play()
    unloadBtn.TextColor3 = DIM
end)

refreshers[#refreshers + 1] = function()
    unloadBtn.BackgroundColor3 = ROW
    unloadBtn.BackgroundTransparency = GLASS
    unloadBtn.TextColor3 = DIM
    closeBtn.BackgroundColor3 = ROW
    closeBtn.BackgroundTransparency = GLASS
    for _, b in ipairs(closeBars) do b.BackgroundColor3 = DIM end
    reopen.BackgroundColor3 = PANEL
    reopenStroke.Color = EDGE
    reopenGlyph.TextColor3 = TEXT
    logo.BackgroundColor3 = accent()
    logoGrad.Color = ColorSequence.new(accent(), Color3.new(1, 1, 1))
    title.TextColor3 = TEXT
    tag.TextColor3 = DIM
    status.TextColor3 = DIM
    hint.TextColor3 = DIM
    headerLine.BackgroundColor3 = EDGE
    for _, d in ipairs(resizeHandle:GetChildren()) do
        if d:IsA("Frame") then d.BackgroundColor3 = DIM end
    end
end

-- tabs
local PV = {}
local function selectTab(name, silent)
    for n, t in pairs(tabs) do
        local on = n == name
        t.active = on
        t.page.Visible = on
        t.bar.Visible = on
        t.btn.TextColor3 = on and TEXT or DIM
        tween(t.btn, {
            BackgroundColor3 = accent(),
            BackgroundTransparency = on and 0.84 or 1,
        }, 0.12):Play()
    end
    if PV.Dock then PV.Dock.Visible = name == "ESP" end
    if not silent then playClick(1) end
end

local function addTab(name)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -4, 0, 32), BackgroundColor3 = accent(), BackgroundTransparency = 1,
        BorderSizePixel = 0, AutoButtonColor = false, Text = "   " .. name,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = #tabOrder + 1,
    }, sidebar)
    corner(btn, THEME.RowRadius or 10)
    local bar = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 3, 0.55, 0), BorderSizePixel = 0, Visible = false,
        BackgroundColor3 = accent(),
    }, btn)
    corner(bar, 2)
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
    }, content)
    new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, page)
    tabs[name] = { btn = btn, bar = bar, page = page, active = false }
    tabOrder[#tabOrder + 1] = name
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    btn.MouseEnter:Connect(function()
        if not tabs[name].active then
            tween(btn, { BackgroundColor3 = accent(), BackgroundTransparency = 0.92 }, 0.12):Play()
        end
    end)
    btn.MouseLeave:Connect(function()
        if not tabs[name].active then
            tween(btn, { BackgroundColor3 = accent(), BackgroundTransparency = 1 }, 0.12):Play()
        end
    end)
    refreshers[#refreshers + 1] = function()
        bar.BackgroundColor3 = accent()
        page.ScrollBarImageColor3 = accent()
        btn.BackgroundColor3 = accent()
        if tabs[name].active then
            btn.BackgroundTransparency = 0.84
            btn.TextColor3 = TEXT
        else
            btn.BackgroundTransparency = 1
            btn.TextColor3 = DIM
        end
    end
    current = page
end

-- controls
local function section(text)
    local wrap = new("Frame", {
        Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(),
    }, current)
    local tick = new("Frame", {
        Position = UDim2.new(0, 0, 0, 7), Size = UDim2.fromOffset(3, 12),
        BorderSizePixel = 0, BackgroundColor3 = accent(),
    }, wrap)
    corner(tick, 2)
    local label = new("TextLabel", {
        Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -10, 0, 18), BackgroundTransparency = 1,
        Text = text:upper(), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, wrap)
    local line = new("Frame", {
        Position = UDim2.new(0, 0, 0, 21), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = EDGE, BorderSizePixel = 0, BackgroundTransparency = 0.55,
    }, wrap)
    refreshers[#refreshers + 1] = function()
        tick.BackgroundColor3 = accent()
        label.TextColor3 = DIM
        line.BackgroundColor3 = EDGE
    end
end

local function note(text)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Text = text, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = nextOrder(),
    }, current)
    refreshers[#refreshers + 1] = function() l.TextColor3 = DIM end
    return l
end

local function rowButton(text)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
        BorderSizePixel = 0, AutoButtonColor = false, Text = "   " .. text,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
    }, current)
    corner(b, THEME.RowRadius or 10)
    b.MouseEnter:Connect(function()
        tween(b, { BackgroundColor3 = ROWH, BackgroundTransparency = GLASS_H }, 0.12):Play()
    end)
    b.MouseLeave:Connect(function()
        tween(b, { BackgroundColor3 = ROW, BackgroundTransparency = GLASS }, 0.12):Play()
    end)
    refreshers[#refreshers + 1] = function()
        b.BackgroundColor3 = ROW
        b.BackgroundTransparency = GLASS
        b.TextColor3 = TEXT
    end
    return b
end

local function toggle(text, get, set)
    local row = rowButton(text)
    local pill = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(38, 20), BorderSizePixel = 0, BackgroundColor3 = OFF,
    }, row)
    corner(pill, 10)
    local pillStroke = new("UIStroke", { Color = OFF, Thickness = 1, Transparency = 0.55 }, pill)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, pill)
    corner(knob, 8)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.8 }, knob)
    local function refresh(animate)
        local on = get()
        local col = on and accent() or OFF
        local pos = UDim2.new(0, on and 21 or 2, 0.5, 0)
        pillStroke.Color = col
        pillStroke.Transparency = on and 0.35 or 0.55
        if animate then
            tween(pill, { BackgroundColor3 = col }, 0.12):Play()
            tween(knob, { Position = pos }, 0.14, Enum.EasingStyle.Back):Play()
        else
            pill.BackgroundColor3 = col
            knob.Position = pos
        end
    end
    row.MouseButton1Click:Connect(function()
        set(not get())
        refresh(true)
        playClick(get() and 1.1 or 0.85)
    end)
    refreshers[#refreshers + 1] = function() refresh(false) end
end

local function slider(text, min, max, step, get, set, fmt)
    fmt = fmt or function(v) return string.format("%g", v) end
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
        BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, current)
    corner(row, THEME.RowRadius or 10)
    local label = new("TextLabel", {
        Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.6, 0, 0, 16), BackgroundTransparency = 1,
        Text = text, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local value = new("TextLabel", {
        Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.5, -12, 0, 16), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local track = new("Frame", {
        Position = UDim2.new(0, 12, 0, 33), Size = UDim2.new(1, -24, 0, 4),
        BackgroundColor3 = OFF, BorderSizePixel = 0,
    }, row)
    corner(track, 2)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, BackgroundColor3 = accent() }, track)
    corner(fill, 2)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2,
    }, track)
    corner(knob, 7)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.8 }, knob)

    local function refresh()
        local v = get()
        local a = math.clamp((v - min) / math.max(max - min, 1e-6), 0, 1)
        value.Text = fmt(v)
        value.TextColor3 = accent()
        fill.Size = UDim2.fromScale(a, 1)
        fill.BackgroundColor3 = accent()
        track.BackgroundColor3 = OFF
        label.TextColor3 = TEXT
        knob.Position = UDim2.new(a, 0, 0.5, 0)
    end
    local lastStep
    local function fromX(x)
        local width = math.max(track.AbsoluteSize.X, 1)
        local a = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        local v = min + (max - min) * a
        v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        if v ~= lastStep then
            lastStep = v
            set(tonumber(string.format("%.4f", v)))
            refresh()
        end
    end
    row.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            lastStep = nil -- value may have been changed elsewhere (reset / load)
            active = function(p) fromX(p.X) end
            fromX(input.Position.X)
        end
    end)
    refreshers[#refreshers + 1] = refresh
    return row, track, fill, refresh
end

local function dropdown(text, options, get, set)
    local row = rowButton(text)
    local lbl = new("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(100, 18), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = accent(),
        TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(get()),
    }, row)

    local listHolder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Visible = false, LayoutOrder = nextOrder(),
    }, current)
    new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, listHolder)

    for i, opt in ipairs(options) do
        local btn = new("TextButton", {
            Size = UDim2.new(1, -16, 0, 26), BackgroundColor3 = ROW,
            BackgroundTransparency = GLASS, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "      " .. tostring(opt), Font = Enum.Font.GothamMedium, TextSize = 11,
            TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i,
        }, listHolder)
        corner(btn, 6)
        btn.MouseButton1Click:Connect(function()
            sndClick:Play()
            set(opt)
            lbl.Text = tostring(opt)
            listHolder.Visible = false
        end)
    end

    row.MouseButton1Click:Connect(function()
        sndClick:Play()
        listHolder.Visible = not listHolder.Visible
    end)

    refreshers[#refreshers + 1] = function()
        lbl.Text = tostring(get())
        lbl.TextColor3 = accent()
    end
end

local rainbow = ColorSequence.new({
    ColorSequenceKeypoint.new(0,     Color3.fromHSV(0,     1, 1)),
    ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
    ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
    ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
    ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
    ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
    ColorSequenceKeypoint.new(1,     Color3.fromHSV(1,     1, 1)),
})

local function color(text, tbl, onChange)
    local header2 = rowButton(text)
    local swatch = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(40, 18), BorderSizePixel = 0,
    }, header2)
    corner(swatch, 9)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.65 }, swatch)

    -- the picker lives in its own holder so collapsing it actually reclaims the space
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.None,
        BackgroundTransparency = 1, LayoutOrder = nextOrder(), Visible = false,
    }, current)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)

    local hsv = { c3(tbl):ToHSV() }
    local last = { tbl[1], tbl[2], tbl[3] }
    local satGrad, valGrad
    local rowRefresh = {}

    local function sync()
        if tbl[1] ~= last[1] or tbl[2] ~= last[2] or tbl[3] ~= last[3] then
            hsv = { c3(tbl):ToHSV() }
            last = { tbl[1], tbl[2], tbl[3] }
        end
        swatch.BackgroundColor3 = c3(tbl)
        if satGrad then
            satGrad.Color = ColorSequence.new(Color3.fromHSV(hsv[1], 0, hsv[3]), Color3.fromHSV(hsv[1], 1, hsv[3]))
            valGrad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(hsv[1], hsv[2], 1))
        end
        for _, f in ipairs(rowRefresh) do pcall(f) end
    end
    refreshers[#refreshers + 1] = sync

    local function apply()
        local c = Color3.fromHSV(hsv[1], hsv[2], hsv[3])
        tbl[1] = math.floor(c.R * 255 + 0.5)
        tbl[2] = math.floor(c.G * 255 + 0.5)
        tbl[3] = math.floor(c.B * 255 + 0.5)
        last = { tbl[1], tbl[2], tbl[3] }
        if onChange then pcall(onChange) end
    end

    local names = { "Hue", "Saturation", "Brightness" }
    local tracks = {}
    local saved = current
    current = holder
    for i = 1, 3 do
        local r, trk, fl, rf = slider(names[i], 0, 1, 0.005,
            function() return hsv[i] end,
            function(v)
                hsv[i] = v
                apply()
                sync()
            end,
            function(v) return string.format("%d", math.floor(v * 100 + 0.5)) end)
        fl.Visible = false
        trk.BackgroundColor3 = Color3.new(1, 1, 1)
        rowRefresh[i] = rf
        tracks[i] = trk
    end
    current = saved
    new("UIGradient", { Color = rainbow }, tracks[1])
    satGrad = new("UIGradient", {}, tracks[2])
    valGrad = new("UIGradient", {}, tracks[3])
    sync()

    header2.MouseButton1Click:Connect(function()
        local open = not holder.Visible
        holder.Visible = open
        holder.AutomaticSize = open and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
        if open then
            holder.Size = UDim2.new(1, 0, 0, 0)
            sync()
        else
            holder.Size = UDim2.new(1, 0, 0, 0)
        end
        playClick(1)
    end)
end

local function cycle(text, options, get, set)
    local b = rowButton(text)
    local function refresh() b.Text = "   " .. text .. ":  " .. tostring(get()) end
    b.MouseButton1Click:Connect(function()
        local idx = table.find(options, get()) or 0
        set(options[idx % #options + 1])
        refresh()
        playClick(1.1)
    end)
    refreshers[#refreshers + 1] = refresh
end

local function bind(text, get, set)
    local b = rowButton(text)
    local function refresh() b.Text = "   " .. text .. ":  " .. tostring(get()) end
    b.MouseButton1Click:Connect(function()
        listening = { set = set, refresh = function() refresh() applyChrome() end }
        b.Text = "   " .. text .. ":  press a key..."
        playClick(1)
    end)
    refreshers[#refreshers + 1] = refresh
end

local function button(text, fn)
    local b = rowButton(text)
    b.TextXAlignment = Enum.TextXAlignment.Center
    b.Text = text
    b.MouseButton1Click:Connect(function()
        playClick(1)
        fn()
    end)
end

-- Editable text row (notification templates, sound asset ids, recording names).
local function textbox(label, get, set, placeholder)
    local row = rowButton(label)
    local box = new("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(150, 22), BackgroundColor3 = OFF,
        BackgroundTransparency = 0.25, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        PlaceholderText = placeholder or "", Text = tostring(get() or ""),
    }, row)
    corner(box, 6)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, box)
    box.FocusLost:Connect(function()
        set(box.Text)
        playClick(1)
    end)
    refreshers[#refreshers + 1] = function()
        if not box:IsFocused() then box.Text = tostring(get() or "") end
        box.BackgroundColor3 = OFF
        box.TextColor3 = TEXT
    end
    return box
end

-------------------------------------------------------------------- visuals (atmosphere / sky / weather / tracers)
-- Everything here is client-side and fully reversible: the originals are captured once,
-- then restored when the feature is switched off, a config replaces it, or the script unloads.
-- A failure in any one of these APIs must never take the whole menu down with it.
local vsOk, vsMod = pcall(function()
Visuals = (function()
    local V = {}
    local function cfg() return CONFIG.Visuals end

    local origin = {
        clock = Lighting.ClockTime,
        brightness = Lighting.Brightness,
        ambient = Lighting.Ambient,
        outdoor = Lighting.OutdoorAmbient,
        exposure = Lighting.ExposureCompensation,
        fogStart = Lighting.FogStart,
        fogEnd = Lighting.FogEnd,
        fogColor = Lighting.FogColor,
        gravity = workspace.Gravity,
        globalShadows = Lighting.GlobalShadows,
        shadowSoftness = Lighting.ShadowSoftness,
        envDiffuse = Lighting.EnvironmentDiffuseScale,
        envSpecular = Lighting.EnvironmentSpecularScale,
        latitude = Lighting.GeographicLatitude,
    }

    local skyOrig = Lighting:FindFirstChildOfClass("Sky")
    local skyProps
    if skyOrig then
        skyProps = {
            Bk = skyOrig.SkyboxBk, Dn = skyOrig.SkyboxDn, Ft = skyOrig.SkyboxFt,
            Lf = skyOrig.SkyboxLf, Rt = skyOrig.SkyboxRt, Up = skyOrig.SkyboxUp,
            stars = skyOrig.StarCount, bodies = skyOrig.CelestialBodiesShown,
            sun = skyOrig.SunAngularSize, moon = skyOrig.MoonAngularSize,
            sunTex = skyOrig.SunTextureId, moonTex = skyOrig.MoonTextureId,
        }
    end
    local atmosOrig = Lighting:FindFirstChildOfClass("Atmosphere")
    local atmosProps
    if atmosOrig then
        atmosProps = {
            density = atmosOrig.Density, offset = atmosOrig.Offset, color = atmosOrig.Color,
            decay = atmosOrig.Decay, glare = atmosOrig.Glare, haze = atmosOrig.Haze,
        }
    end

    local ownedSky, ownedAtmos
    local cc, bloom, flash
    local tracerParts = setmetatable({}, { __mode = "k" })

    ------------------------------------------------------------------ sky
    local function ensureSky()
        local sky = skyOrig
        if sky == nil or sky.Parent == nil then sky = Lighting:FindFirstChildOfClass("Sky") end
        if sky == nil then
            sky = Instance.new("Sky")
            sky.Name = "DeathwareSky"
            sky.Parent = Lighting
            ownedSky = sky
        end
        return sky
    end

    local function ensureAtmos()
        local a = atmosOrig
        if a == nil or a.Parent == nil then a = Lighting:FindFirstChildOfClass("Atmosphere") end
        if a == nil then
            a = Instance.new("Atmosphere")
            a.Name = "DeathwareAtmos"
            a.Parent = Lighting
            ownedAtmos = a
        end
        return a
    end

    local function restoreSky()
        if ownedSky then
            if ownedSky.Parent then ownedSky:Destroy() end
            ownedSky = nil
        elseif skyOrig and skyOrig.Parent and skyProps then
            skyOrig.SkyboxBk = skyProps.Bk
            skyOrig.SkyboxDn = skyProps.Dn
            skyOrig.SkyboxFt = skyProps.Ft
            skyOrig.SkyboxLf = skyProps.Lf
            skyOrig.SkyboxRt = skyProps.Rt
            skyOrig.SkyboxUp = skyProps.Up
            skyOrig.StarCount = skyProps.stars
            skyOrig.CelestialBodiesShown = skyProps.bodies
            skyOrig.SunAngularSize = skyProps.sun
            skyOrig.MoonAngularSize = skyProps.moon
            skyOrig.SunTextureId = skyProps.sunTex
            skyOrig.MoonTextureId = skyProps.moonTex
        end
    end

    local function restoreAtmos()
        if ownedAtmos then
            if ownedAtmos.Parent then ownedAtmos:Destroy() end
            ownedAtmos = nil
        elseif atmosOrig and atmosOrig.Parent and atmosProps then
            atmosOrig.Density = atmosProps.density
            atmosOrig.Offset = atmosProps.offset
            atmosOrig.Color = atmosProps.color
            atmosOrig.Decay = atmosProps.decay
            atmosOrig.Glare = atmosProps.glare
            atmosOrig.Haze = atmosProps.haze
        end
    end

    local SKY_PRESETS = {
        Stars = { stars = 5000, bodies = true, time = 0.5,
            atmos = { Density = 0.3, Offset = 0.1, Color = { 20, 30, 70 }, Decay = { 0, 0, 0 }, Glare = 0, Haze = 0.6 } },
        Dusk = { stars = 400, bodies = true, time = 17.6,
            atmos = { Density = 0.5, Offset = 0.25, Color = { 255, 155, 95 }, Decay = { 120, 60, 80 }, Glare = 1.2, Haze = 3 } },
        Toxic = { stars = 0, bodies = false, time = 12,
            atmos = { Density = 0.62, Offset = 0.1, Color = { 70, 190, 110 }, Decay = { 25, 70, 45 }, Glare = 0.4, Haze = 5 } },
        Storm = { stars = 0, bodies = false, time = 13,
            atmos = { Density = 0.8, Offset = 0.15, Color = { 90, 100, 120 }, Decay = { 40, 45, 60 }, Glare = 0.2, Haze = 7 } },
    }

    local function setAtmos(t)
        local a = ensureAtmos()
        a.Density = t.Density
        a.Offset = t.Offset
        a.Color = c3(t.Color)
        a.Decay = c3(t.Decay)
        a.Glare = t.Glare
        a.Haze = t.Haze
    end

    local function applySky()
        local t = cfg()
        local mode = t.Sky
        if mode == "Off" then
            restoreSky()
            restoreAtmos()
            if not t.Lighting then Lighting.ClockTime = origin.clock end
            return
        end
        local sky = ensureSky()
        if mode == "Custom" then
            local ids = t.SkyCustom
            sky.SkyboxBk = ids[1] or ""
            sky.SkyboxDn = ids[2] or ""
            sky.SkyboxFt = ids[3] or ""
            sky.SkyboxLf = ids[4] or ""
            sky.SkyboxRt = ids[5] or ""
            sky.SkyboxUp = ids[6] or ""
            sky.StarCount = 0
            sky.CelestialBodiesShown = false
            restoreAtmos()
            return
        end
        local presets = SKY_PRESETS[mode]
        if not presets then return end
        sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = "", "", ""
        sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = "", "", ""
        sky.StarCount = presets.stars
        sky.CelestialBodiesShown = presets.bodies
        setAtmos(presets.atmos)
        if not t.Lighting and presets.time then Lighting.ClockTime = presets.time end
    end

    ------------------------------------------------------------------ lighting
    local function ensureCC()
        if not cc then
            cc = Instance.new("ColorCorrectionEffect")
            cc.Name = "DeathwareCC"
            cc.Brightness = 0
            cc.Parent = Lighting
        end
        return cc
    end

    local function ensureBloom()
        if not bloom then
            bloom = Instance.new("BloomEffect")
            bloom.Name = "DeathwareBloom"
            bloom.Size = 24
            bloom.Threshold = 1.5
            bloom.Parent = Lighting
        end
        return bloom
    end

    ------------------------------------------------------------------ atmosphere / post FX (KHook port)
    -- Each effect is created on demand and left disabled when its toggle is off,
    -- so turning a feature off never leaves a visual change behind. The game's
    -- own Atmosphere (if any) is kept and restored rather than destroyed.
    local atmo, gameAtmo, gameAtmoProps, dof, rays, blurFx
    local function ensureAtmo()
        if atmo and atmo.Parent then return atmo end
        gameAtmo = Lighting:FindFirstChildOfClass("Atmosphere")
        if gameAtmo and gameAtmo.Name ~= "DeathwareAtmo" then
            gameAtmoProps = {
                Density = gameAtmo.Density, Offset = gameAtmo.Offset,
                Haze = gameAtmo.Haze, Glare = gameAtmo.Glare,
                Color = gameAtmo.Color, Decay = gameAtmo.Decay,
            }
            atmo = gameAtmo
        else
            atmo = Instance.new("Atmosphere")
            atmo.Name = "DeathwareAtmo"
            atmo.Parent = Lighting
        end
        return atmo
    end
    local function ensureDof()
        if not dof then
            dof = Instance.new("DepthOfFieldEffect")
            dof.Name = "DeathwareDOF"
            dof.Enabled = false
            dof.Parent = Lighting
        end
        return dof
    end
    local function ensureRays()
        if not rays then
            rays = Instance.new("SunRaysEffect")
            rays.Name = "DeathwareRays"
            rays.Enabled = false
            rays.Parent = Lighting
        end
        return rays
    end
    local function ensureBlur()
        if not blurFx then
            blurFx = Instance.new("BlurEffect")
            blurFx.Name = "DeathwareBlur"
            blurFx.Enabled = false
            blurFx.Size = 0
            blurFx.Parent = Lighting
        end
        return blurFx
    end

    local function applyPostFX()
        local t = cfg()

        -- atmosphere
        if t.Atmosphere then
            local a = ensureAtmo()
            a.Density = t.AtmoDensity
            a.Offset  = t.AtmoOffset
            a.Haze    = t.AtmoHaze
            a.Glare   = t.AtmoGlare
            a.Color   = c3(t.AtmoColor)
            a.Decay   = c3(t.AtmoDecay)
        elseif atmo then
            if atmo.Name == "DeathwareAtmo" then
                pcall(function() atmo:Destroy() end)
                atmo = nil
            elseif gameAtmoProps then
                for k, v in pairs(gameAtmoProps) do pcall(function() atmo[k] = v end) end
            end
        end

        local d = ensureDof()
        d.Enabled = t.DepthOfField
        if t.DepthOfField then
            d.FocusDistance = t.DofFocus
            d.InFocusRadius = t.DofInFocusRadius
            d.NearIntensity = t.DofNearIntensity
            d.FarIntensity  = t.DofFarIntensity
        end

        local r = ensureRays()
        r.Enabled = t.SunRays
        if t.SunRays then
            r.Intensity = t.SunRaysIntensity
            r.Spread    = t.SunRaysSpread
        end

        local b = ensureBlur()
        b.Enabled = t.Blur
        b.Size = t.Blur and t.BlurSize or 0

        -- shadows / environment / latitude
        if t.ShadowOverride then
            Lighting.GlobalShadows = t.GlobalShadows
            Lighting.ShadowSoftness = t.ShadowSoftness
            Lighting.EnvironmentDiffuseScale = t.EnvDiffuse
            Lighting.EnvironmentSpecularScale = t.EnvSpecular
            Lighting.GeographicLatitude = t.Latitude
        else
            Lighting.GlobalShadows = origin.globalShadows
            Lighting.ShadowSoftness = origin.shadowSoftness
            Lighting.EnvironmentDiffuseScale = origin.envDiffuse
            Lighting.EnvironmentSpecularScale = origin.envSpecular
            Lighting.GeographicLatitude = origin.latitude
        end
    end

    local function restorePostFX()
        if atmo then
            if atmo.Name == "DeathwareAtmo" then
                pcall(function() atmo:Destroy() end)
            elseif gameAtmoProps then
                for k, v in pairs(gameAtmoProps) do pcall(function() atmo[k] = v end) end
            end
            atmo = nil
        end
        for _, fx in ipairs({ dof, rays, blurFx }) do
            if fx then pcall(function() fx:Destroy() end) end
        end
        dof, rays, blurFx = nil, nil, nil
        Lighting.GlobalShadows = origin.globalShadows
        Lighting.ShadowSoftness = origin.shadowSoftness
        Lighting.EnvironmentDiffuseScale = origin.envDiffuse
        Lighting.EnvironmentSpecularScale = origin.envSpecular
        Lighting.GeographicLatitude = origin.latitude
    end

    local function restoreLighting()
        Lighting.ClockTime = origin.clock
        Lighting.Brightness = origin.brightness
        Lighting.Ambient = origin.ambient
        Lighting.OutdoorAmbient = origin.outdoor
        Lighting.ExposureCompensation = origin.exposure
        Lighting.FogStart = origin.fogStart
        Lighting.FogEnd = origin.fogEnd
        Lighting.FogColor = origin.fogColor
        if cc then cc.Enabled = false end
        if bloom then bloom.Enabled = false end
    end

    local function applyLighting()
        local t = cfg()
        if not (t.Lighting or t.Fullbright) then
            restoreLighting()
            -- an active sky preset owns the clock while lighting is off
            local presets = SKY_PRESETS[t.Sky]
            if presets and presets.time then Lighting.ClockTime = presets.time end
            return
        end
        if t.Lighting then
            Lighting.ClockTime = t.ClockTime
            Lighting.Brightness = t.Brightness
            Lighting.Ambient = c3(t.Ambient)
            Lighting.OutdoorAmbient = c3(t.OutdoorAmbient)
            Lighting.ExposureCompensation = t.Exposure
            Lighting.FogStart = t.FogStart
            Lighting.FogEnd = math.max(t.FogEnd, t.FogStart + 1)
            Lighting.FogColor = c3(t.FogColor)
            local c = ensureCC()
            c.Enabled = t.ColorCorrection
            c.Saturation = t.Saturation
            c.Contrast = t.Contrast
            c.TintColor = c3(t.Tint)
            local b = ensureBloom()
            b.Enabled = t.Bloom
            b.Intensity = t.BloomIntensity
        else
            restoreLighting()
        end
        if t.Fullbright then
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            Lighting.Brightness = math.max(t.Brightness, 3)
            Lighting.FogStart = 0
            Lighting.FogEnd = 100000
            if cc then cc.Enabled = false end
        end
    end

    ------------------------------------------------------------------ gravity
    local function applyGravity()
        workspace.Gravity = cfg().Gravity and cfg().GravityValue or origin.gravity
    end

    ------------------------------------------------------------------ weather
    local weather = { part = nil, mode = "Off", emitters = {}, sounds = {}, nextBolt = 0 }

    local WEATHER = {
        Rain = {
            rate = 300, speed = 120, size = { 0.06, 0.1 }, life = { 0.55, 0.8 },
            accel = Vector3.new(0, -60, 0), squash = 2.4, color = { 190, 215, 255 },
            rain = 0.28, wind = 0.1, texture = "",
        },
        Snow = {
            rate = 170, speed = 12, size = { 0.12, 0.2 }, life = { 3, 5 },
            accel = Vector3.new(0, -4, 0), squash = 0, color = { 255, 255, 255 },
            rain = 0, wind = 0.18, texture = "rbxasset://textures/particles/sparkles_main.dds", spin = 60,
        },
        Storm = {
            rate = 480, speed = 160, size = { 0.05, 0.09 }, life = { 0.5, 0.7 },
            accel = Vector3.new(-25, -70, 0), squash = 2.8, color = { 175, 195, 230 },
            rain = 0.42, wind = 0.28, texture = "",
        },
        -- KHook's Blizzard: dense driven snow, two overlapping layers of rate
        Blizzard = {
            rate = 700, speed = 24, size = { 0.3, 0.2 }, life = { 3, 5 },
            accel = Vector3.new(-18, -6, 0), squash = 0, color = { 255, 255, 255 },
            rain = 0, wind = 0.8,
            texture = "rbxasset://textures/particles/sparkles_main.dds", spin = 40,
        },
    }

    local function ensureWeatherPart()
        local p = weather.part
        if p and p.Parent then return p end
        p = Instance.new("Part")
        p.Name = "DeathwareWeather"
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Transparency = 1
        p.Size = Vector3.new(80, 30, 80)
        p.Parent = workspace
        local cam = workspace.CurrentCamera
        if cam then p.CFrame = cam.CFrame * CFrame.new(0, 16, -20) end
        weather.part = p
        return p
    end

    local function ensureFlash()
        if not flash then
            flash = Instance.new("ColorCorrectionEffect")
            flash.Name = "DeathwareFlash"
            flash.Brightness = 0
            flash.Parent = Lighting
        end
        return flash
    end

    local function clearWeather()
        for _, e in ipairs(weather.emitters) do
            if e and e.Parent then e:Destroy() end
        end
        weather.emitters = {}
        for _, item in ipairs(weather.sounds) do
            if item.snd and item.snd.Parent then item.snd:Destroy() end
        end
        weather.sounds = {}
        if flash then flash.Brightness = 0 end
        weather.nextBolt = 0
    end

    -- Thunder arrives late by distance / ThunderSpeed and quiets off with
    -- ThunderFalloff down to ThunderVolumeFloor, as KHook does it.
    local function thunder(distance)
        local part = weather.part
        if not part or not part.Parent then return end
        local t = cfg()
        local speed = math.max(t.ThunderSpeed or 340, 1)
        local delay = math.clamp((distance or 0) / speed, 0, 8)
        local falloff = math.max(t.ThunderFalloff or 600, 1)
        local near = 1 - math.clamp((distance or 0) / falloff, 0, 1)
        local floor = math.clamp(t.ThunderVolumeFloor or 0.2, 0, 1)
        local vol = (floor + (1 - floor) * near) * (t.WeatherVolume or 0.5)
        local pmin = t.ThunderPitchMin or 0.85
        local pmax = math.max(t.ThunderPitchMax or 1.1, pmin)
        task.delay(delay + math.random() * 0.15, function()
            if not part.Parent then return end
            local s = Instance.new("Sound")
            s.SoundId = "rbxasset://sounds/bass.wav"
            s.Volume = vol
            -- bass.wav is already low; scale the configured pitch band onto it
            s.PlaybackSpeed = 0.3 * (pmin + math.random() * (pmax - pmin))
            s.Parent = part
            s:Play()
            s.Ended:Connect(function() if s.Parent then s:Destroy() end end)
            task.delay(10, function() if s.Parent then s:Destroy() end end)
        end)
    end

    -- A bolt is a jittered vertical chain of thin neon parts, dropped at a random
    -- bearing between LightningRadiusMin/Max from the camera.
    local function drawBolt(origin, t)
        local segs = 10
        local length = math.max(t.LightningRayLength or 1000, 50)
        local jitter = t.LightningJitter or 30
        local drop = t.LightningGroundDrop or 40
        local model = Instance.new("Model")
        model.Name = "DeathwareBolt"
        model.Parent = workspace

        local prev = origin + Vector3.new(0, length, 0)
        local target = origin - Vector3.new(0, drop, 0)
        for i = 1, segs do
            local alpha = i / segs
            local point = prev:Lerp(target, 1 / (segs - i + 1))
            if i < segs then
                point = point + Vector3.new(
                    (math.random() - 0.5) * jitter,
                    0,
                    (math.random() - 0.5) * jitter)
            end
            local delta = point - prev
            local mag = delta.Magnitude
            if mag > 0.01 then
                local p = Instance.new("Part")
                p.Anchored = true
                p.CanCollide = false
                p.CanQuery = false
                p.CanTouch = false
                p.CastShadow = false
                p.Material = Enum.Material.Neon
                p.Color = Color3.fromRGB(235, 242, 255)
                p.Size = Vector3.new(0.6 * (1.2 - alpha * 0.6), 0.6 * (1.2 - alpha * 0.6), mag)
                p.CFrame = CFrame.lookAt(prev + delta * 0.5, point)
                p.Parent = model
            end
            prev = point
        end

        task.delay(0.12, function() pcall(function() model:Destroy() end) end)
        return (origin - (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or origin)).Magnitude
    end

    local function bolt()
        local t = cfg()
        local ef = ensureFlash()
        ef.Brightness = 0
        TweenService:Create(ef, TweenInfo.new(0.06), { Brightness = 1 }):Play()
        task.delay(0.09, function()
            if flash then
                TweenService:Create(flash, TweenInfo.new(0.35), { Brightness = 0 }):Play()
            end
        end)

        local distance = 0
        local cam = workspace.CurrentCamera
        if cam then
            local rmin = math.max(t.LightningRadiusMin or 20, 1)
            local rmax = math.max(t.LightningRadiusMax or 220, rmin + 1)
            local radius = rmin + math.random() * (rmax - rmin)
            local bearing = math.random() * math.pi * 2
            local origin = cam.CFrame.Position
                + Vector3.new(math.cos(bearing) * radius, 0, math.sin(bearing) * radius)
            local ok, d = pcall(drawBolt, origin, t)
            distance = ok and d or radius
        end
        if t.WeatherSound then thunder(distance) end
    end

    local function updateWeather()
        clearWeather()
        local t = cfg()
        local mode = t.Weather
        weather.mode = mode
        local def = WEATHER[mode]
        if not def then return end
        local part = ensureWeatherPart()
        local q = math.clamp(t.WeatherIntensity or 1, 0.2, 3)
        local p = Instance.new("ParticleEmitter")
        p.Texture = def.texture or ""
        p.Color = ColorSequence.new(c3(def.color))
        p.Size = NumberSequence.new(def.size[1], def.size[2])
        p.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.7, 0.45),
            NumberSequenceKeypoint.new(1, 0.9),
        })
        p.Lifetime = NumberRange.new(def.life[1], def.life[2])
        p.Rate = math.max(1, math.floor(def.rate * q))
        p.Speed = NumberRange.new(def.speed * 0.85, def.speed * 1.15)
        p.SpreadAngle = Vector2.new(35, 35)
        p.EmissionDirection = Enum.NormalId.Bottom
        p.Acceleration = def.accel
        p.LightEmission = 0.25
        p.LightInfluence = 0
        p.RotSpeed = NumberRange.new(-(def.spin or 20), def.spin or 20)
        -- newer emitter shape properties; tolerate clients that lack them
        pcall(function()
            p.Squash = NumberSequence.new(def.squash or 0)
            p.Shape = Enum.ParticleEmitterShape.Box
            p.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
            p.ShapeInOut = Enum.ParticleEmitterShapeInOut.InOut
        end)
        p.Parent = part
        weather.emitters[1] = p

        if t.WeatherSound then
            local volume = t.WeatherVolume or 0.5
            local function loop(id, base, speed)
                local s = Instance.new("Sound")
                s.SoundId = id
                s.Looped = true
                s.Volume = base * volume
                s.PlaybackSpeed = speed
                s.Parent = part
                s:Play()
                weather.sounds[#weather.sounds + 1] = { snd = s, base = base }
            end
            if def.rain > 0 then loop("rbxasset://sounds/action_swim.mp3", def.rain, 2.2) end
            if def.wind > 0 then loop("rbxasset://sounds/bass.wav", def.wind, 0.5) end
        end
        weather.nextBolt = os.clock() + 2 + math.random() * 4
    end

    local function setWeatherVolume()
        local volume = cfg().WeatherVolume or 0.5
        for _, item in ipairs(weather.sounds) do
            if item.snd.Parent then item.snd.Volume = item.base * volume end
        end
    end

    ------------------------------------------------------------------ bullet tracers
    local function tracerParams()
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        local mine = lp.Character
        rp.FilterDescendantsInstances = mine and { mine } or {}
        rp.IgnoreWater = true
        return rp
    end

    local function spawnTracer(useMouse)
        local t = cfg()
        local bt = t.BulletTracers
        if not bt.Enabled then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local ray
        if useMouse then
            local m = UserInputService:GetMouseLocation()
            ray = cam:ViewportPointToRay(m.X, m.Y)
        else
            local vp = cam.ViewportSize
            ray = cam:ViewportPointToRay(vp.X * 0.5, vp.Y * 0.5)
        end
        local dir = ray.Direction.Unit
        local muzzle = ray.Origin + cam.CFrame.RightVector * 0.5 - cam.CFrame.UpVector * 0.4 + dir * 1.5
        local dist = bt.Distance or 900
        local hit = workspace:Raycast(muzzle, dir * dist, tracerParams())
        local finish = hit and hit.Position or muzzle + dir * dist
        local len = (finish - muzzle).Magnitude
        if len < 1 then return end
        local part = Instance.new("Part")
        part.Name = "DeathwareTracer"
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false
        part.Transparency = 1
        part.Size = Vector3.new(0.2, 0.2, 0.2)
        part.CFrame = CFrame.lookAt(muzzle + (finish - muzzle) * 0.5, finish)
        part.Parent = workspace
        local a0 = Instance.new("Attachment")
        a0.Position = Vector3.new(0, 0, len * 0.5)
        a0.Parent = part
        local a1 = Instance.new("Attachment")
        a1.Position = Vector3.new(0, 0, -len * 0.5)
        a1.Parent = part
        local beam = Instance.new("Beam")
        beam.Attachment0 = a0
        beam.Attachment1 = a1
        beam.Width0 = bt.Width or 0.09
        beam.Width1 = (bt.Width or 0.09) * 1.6
        beam.Color = ColorSequence.new(c3(bt.Color))
        beam.Transparency = NumberSequence.new(0.1)
        beam.LightEmission = 1
        beam.LightInfluence = 0
        beam.FaceCamera = true
        beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        beam.TextureSpeed = 6
        beam.TextureLength = 1.5
        beam.Parent = part
        tracerParts[part] = true
        local life = math.max(bt.Lifetime or 0.2, 0.05)
        local tw = TweenService:Create(beam, TweenInfo.new(life, Enum.EasingStyle.Quad), {
            Transparency = NumberSequence.new(1),
            Width0 = 0,
            Width1 = 0,
        })
        tw.Completed:Connect(function()
            tracerParts[part] = nil
            if part.Parent then part:Destroy() end
        end)
        tw:Play()
    end

    conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if menuOpen or overWindow() then return end
        if not cfg().BulletTracers.Enabled then return end
        spawnTracer(true)
    end)

    conns[#conns + 1] = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not cam or not weather.part or not weather.part.Parent or weather.mode == "Off" then return end
        weather.part.CFrame = cam.CFrame * CFrame.new(0, 16, -20)
        if (weather.mode == "Storm" or weather.mode == "Blizzard") and cfg().Lightning
            and weather.nextBolt > 0 and os.clock() >= weather.nextBolt then
            local iv = cfg().LightningInterval or { 4, 12 }
            local lo = math.max(iv[1] or 4, 0.5)
            local hi = math.max(iv[2] or 12, lo)
            weather.nextBolt = os.clock() + lo + math.random() * (hi - lo)
            bolt()
        end
    end)

    ------------------------------------------------------------------ public
    function V.sky() applySky() end
    function V.light() applyLighting() end
    function V.gravity() applyGravity() end
    function V.weather() updateWeather() end
    function V.volume() setWeatherVolume() end
    function V.triggerTracer() spawnTracer(false) end
    function V.postfx() applyPostFX() end

    function V.updateAll()
        applySky()
        applyLighting()
        applyGravity()
        updateWeather()
        applyPostFX()
    end

    function V.revert()
        clearWeather()
        weather.mode = "Off"
        if weather.part then
            weather.part:Destroy()
            weather.part = nil
        end
        if flash then flash:Destroy() flash = nil end
        restoreLighting()
        if cc then cc:Destroy() cc = nil end
        if bloom then bloom:Destroy() bloom = nil end
        restorePostFX()
        restoreSky()
        restoreAtmos()
        workspace.Gravity = origin.gravity
        for part in pairs(tracerParts) do
            pcall(function() part:Destroy() end)
        end
        table.clear(tracerParts)
    end

    return V
end)()
return Visuals
end)

if not vsOk then
    warn("[visuals] module failed to start: " .. tostring(vsMod))
    Visuals = {
        sky = function() end, light = function() end, gravity = function() end,
        weather = function() end, volume = function() end, triggerTracer = function() end,
        updateAll = function() end, revert = function() end,
    }
end

-------------------------------------------------------------------- config system
-- Named configs: all settings, window layout and cosmetic picks. Built inside a function
-- so it only costs one top-level local.
local Configs = (function()
    local function pageNow() return current end -- the menu page being built
    local DIR = "Deathware"
    local INDEX = "deathware_index.json"
    local LEGACY = "esp_config.json"
    local useDir = false
    if hasFS and makefolder and isfolder then
        useDir = pcall(function()
            if not isfolder(DIR) then makefolder(DIR) end
        end)
    end

    local index = { Names = {}, Autoload = nil }
    local selected = "default"
    local redraw = function() end

    local function clean(name)
        name = tostring(name or ""):gsub("[^%w _%-]", "")
        name = name:match("^%s*(.-)%s*$")
        return name:sub(1, 32)
    end

    local function path(name)
        if useDir then return DIR .. "/" .. name .. ".json" end
        return "deathware_" .. name .. ".json"
    end

    local function readJson(file)
        local ok, data = pcall(function()
            if not isfile(file) then return nil end
            return HttpService:JSONDecode(readfile(file))
        end)
        if ok and type(data) == "table" then return data end
        return nil
    end

    local function writeJson(file, data)
        local ok, err = pcall(function() writefile(file, HttpService:JSONEncode(data)) end)
        if not ok then warn("[config] write failed: " .. tostring(err)) end
        return ok
    end

    local function saveIndex()
        return writeJson(INDEX, index)
    end

    local function list()
        local seen, out = {}, {}
        local function add(name)
            if type(name) == "string" and name ~= "" and name == clean(name) and not seen[name]
                and hasFS and isfile(path(name)) and readJson(path(name)) then
                seen[name] = true
                out[#out + 1] = name
            end
        end
        for _, n in ipairs(index.Names) do add(n) end
        if useDir and listfiles then
            local ok, files = pcall(listfiles, DIR)
            if ok then
                for _, f in ipairs(files) do add(f:match("([^/\\]+)%.json$")) end
            end
        end
        table.sort(out)
        return out
    end

    local function snapshot()
        local p, sz = win.Position, win.Size
        return {
            Version = 1,
            Settings = CONFIG,
            Window = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset, sz.X.Offset, sz.Y.Offset },
            Cosmetics = Cos.export(),
        }
    end

    local function apply(data)
        -- old single-file configs are just the settings table
        local settings = type(data.Settings) == "table" and data.Settings or data
        merge(CONFIG, DEFAULTS) -- anything the file lacks goes back to default
        merge(CONFIG, settings)
        local rar = type(settings.Cosmetics) == "table" and settings.Cosmetics.Rarities
        if type(rar) == "table" then
            -- includes rarities the game library has not reported yet
            for k, v in pairs(rar) do
                if type(k) == "string" and type(v) == "boolean" then CONFIG.Cosmetics.Rarities[k] = v end
            end
        end
        holding = false
        local w = data.Window
        if type(w) == "table" and #w == 6 then
            local valid = true
            for i = 1, 6 do valid = valid and type(w[i]) == "number" end
            if valid then
                win.Position = UDim2.new(w[1], w[2], w[3], w[4])
                win.Size = UDim2.fromOffset(math.clamp(w[5], MIN_W, MAX_W), math.clamp(w[6], MIN_H, MAX_H))
            end
        end
        refreshAll()
        uiScale.Scale = CONFIG.UI.Scale
        bgRebuild()
        Cos.rebuild()
        Cos.import(data.Cosmetics)
        if Cos.menuRefresh then Cos.menuRefresh() end
        if Visuals then Visuals.updateAll() end
    end

    local api = {}

    function api.save(name)
        if not hasFS then return notify("No file access here", "bad") end
        name = clean(name)
        if name == "" then return notify("Enter a config name", "bad") end
        if not writeJson(path(name), snapshot()) then return notify("Save failed", "bad") end
        if not table.find(index.Names, name) then table.insert(index.Names, name) end
        selected = name
        saveIndex()
        redraw()
        notify("Saved " .. name, "good")
    end

    function api.load(name, silent)
        if not hasFS then
            if not silent then notify("No file access here", "bad") end
            return
        end
        name = clean(name)
        local data = name ~= "" and readJson(path(name))
        if not data then
            if not silent then notify("Config not found or unreadable: " .. name, "bad") end
            return
        end
        local ok, err = pcall(apply, data)
        if not ok then
            warn("[config] load failed: " .. tostring(err))
            if not silent then notify("Load failed", "bad") end
            return
        end
        selected = name
        redraw()
        if not silent then notify("Loaded " .. name, "good") end
    end

    function api.delete(name)
        if not hasFS then return notify("No file access here", "bad") end
        name = clean(name)
        if name == "" or not isfile(path(name)) then return notify("Config not found", "bad") end
        -- without delfile the file is blanked, which hides it from the list
        local ok = pcall(function()
            if delfile then delfile(path(name)) else writefile(path(name), "") end
        end)
        if not ok then return notify("Delete failed", "bad") end
        local i = table.find(index.Names, name)
        if i then table.remove(index.Names, i) end
        if index.Autoload == name then index.Autoload = nil end
        saveIndex()
        redraw()
        notify("Deleted " .. name)
    end

    function api.setAutoload(name)
        if not hasFS then return notify("No file access here", "bad") end
        if name then
            name = clean(name)
            if name == "" or not readJson(path(name)) then return notify("Save that config first", "bad") end
        end
        index.Autoload = name
        saveIndex()
        redraw()
        notify(name and ("Autoload: " .. name) or "Autoload off", "good")
    end

    local PRESETS = {
        hvh = {
            Ragebot = {
                Enabled = false, -- you still flip Enabled in-game
                RequireKey = false,
                VoidSpam = false,
                VoidOnReload = true,
                VoidHide = 0.05,
                VoidAttack = 0.25,
                ShootAttempts = 4,
                Mode = "gun",
                PreferredWeapon = "primary",
                SwapWhenEmpty = true,
                AutoPriorityVoided = true,
                Translocate = true,
                TranslocateMode = "above",
                TranslocateRadius = 4,
                TranslocateHeight = 2.5,
                TranslocateSlots = 6,
                Multipoint = true,
                TPHeadOffset = 3.5,
                TPWrites = 16,
                StickyLock = true,
                StickyFrames = 8,
                HoverMaintain = true,
                PredictionStrength = 1.25,
                MaxPing = 0.4,
                TeamCheck = true,
                CheckKatanaDeflect = true,
                CheckRiotShield = true,
                HarionFastShoot = true,
                ModAttackSpeed = true,
                ModAttackSpeedBoost = 85,
                FireEveryFrame = true,
                DualBind = true,
                IgnoreMenuBlock = true,
                HVH = true,
                Resolver = true,
                TargetVoided = true,
                IgnoreProtection = true,
                MultiSlotBurst = true,
                MultiSlotCount = 4,
                ResolverMaxAge = 1.25,
                PreferLowHP = true,
                VisualFire = true,
                ClientGunCall = true,
                MagicBullets = true,
            },
            Aim = {
                Enabled = true,
                Method = "Camera",
                FOV = 180,
                Smooth = 0.12,
                ShowFOV = false,
                WallCheck = false,
                Prediction = 0.05,
            },
            Silent = {
                Enabled = true,
                RequireKey = false,
                FOV = 220,
                WallCheck = false,
                HitChance = 100,
            },
            Trigger = {
                Enabled = true,
                RequireKey = false,
                Cooldown = 0,
                Jitter = 0,
                ScopeCheck = false,
            },
            ESP = {
                Enabled = true,
            },
            AntiAim = {
                Enabled = false,
                FloorHide = false,
            },
            -- ACBypass is intentionally absent: it is always on and locked, so no
            -- preset is allowed to touch it.
            TeamCheck = true,
        },
        legit = {
            Ragebot = {
                Enabled = false,
                RequireKey = true,
                VoidSpam = false,
                VoidOnReload = false,
                HVH = false,
                Resolver = false,
                MultiSlotBurst = false,
                Translocate = false,
                ShootAttempts = 1,
                FireEveryFrame = false,
            },
            Aim = {
                Enabled = true,
                Method = "Mouse",
                FOV = 90,
                Smooth = 0.35,
                ShowFOV = true,
                WallCheck = true,
            },
            Silent = {
                Enabled = false,
            },
            Trigger = {
                Enabled = false,
            },
            AntiAim = {
                Enabled = false,
                FloorHide = false,
            },
        },
    }

    function api.applyPreset(name, alsoSave)
        local preset = PRESETS[name]
        if not preset then return notify("Unknown preset: " .. tostring(name), "bad") end
        local ok, err = pcall(function()
            merge(CONFIG, preset)
            holding = false
            refreshAll()
            if Visuals then Visuals.updateAll() end
            if Cos.menuRefresh then Cos.menuRefresh() end
            bgRebuild()
        end)
        if not ok then
            warn("[config] preset failed: " .. tostring(err))
            return notify("Preset failed", "bad")
        end
        if alsoSave and hasFS then
            selected = name
            api.save(name)
            if not table.find(index.Names, name) then table.insert(index.Names, name) end
            saveIndex()
            redraw()
        else
            notify("Applied preset: " .. name, "good")
        end
    end

    function api.seedPresets()
        if not hasFS then return end
        for name, preset in pairs(PRESETS) do
            local file = path(name)
            if not isfile(file) then
                -- write a frozen snapshot of current CONFIG + preset overlay
                local snap = snapshot()
                snap.Settings = deepcopy(DEFAULTS)
                merge(snap.Settings, preset)
                writeJson(file, snap)
                if not table.find(index.Names, name) then
                    table.insert(index.Names, name)
                end
            end
        end
        saveIndex()
    end

    function api.startup()
        if not hasFS then return end
        local saved = readJson(INDEX)
        if saved then
            index.Names = type(saved.Names) == "table" and saved.Names or {}
            index.Autoload = type(saved.Autoload) == "string" and saved.Autoload or nil
        elseif readJson(LEGACY) then
            -- first run: carry the old config over as "default"
            if writeJson(path("default"), { Settings = readJson(LEGACY) }) then
                index.Names, index.Autoload = { "default" }, "default"
                saveIndex()
            end
        end
        api.seedPresets()
        if index.Autoload then api.load(index.Autoload, true) end
        redraw()
    end

    function api.buildUI()
        section("Configs")
        if not hasFS then
            note("This executor has no writefile / readfile / isfile, so configs can't be saved.")
        end
        local box = new("TextBox", {
            Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
            BorderSizePixel = 0, Text = selected, PlaceholderText = "Config name...", ClearTextOnFocus = false,
            Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = TEXT, PlaceholderColor3 = DIM,
            LayoutOrder = nextOrder(),
        }, pageNow())
        corner(box)
        local boxStroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 0.5 }, box)
        box.Focused:Connect(function()
            boxStroke.Color = accent()
            boxStroke.Transparency = 0
        end)
        box.FocusLost:Connect(function()
            boxStroke.Color = EDGE
            boxStroke.Transparency = 0.5
        end)
        refreshers[#refreshers + 1] = function()
            box.BackgroundColor3 = ROW
            box.BackgroundTransparency = GLASS
            box.TextColor3 = TEXT
            box.PlaceholderColor3 = DIM
            boxStroke.Color = EDGE
        end
        section("Presets")
        note("Built-in configs. HVH = aggressive ragebot resolver/multi-slot. Legit = soft aim only. Apply in memory, or Apply + save to write the file.")
        button("Apply HVH preset", function() api.applyPreset("hvh", false) end)
        button("Apply + save HVH", function() api.applyPreset("hvh", true) end)
        button("Apply Legit preset", function() api.applyPreset("legit", false) end)
        button("Apply + save Legit", function() api.applyPreset("legit", true) end)
        button("Set HVH as autoload", function()
            api.applyPreset("hvh", true)
            api.setAutoload("hvh")
        end)
        section("Configs")
        button("Save / overwrite", function() api.save(box.Text) end)
        button("Load", function() api.load(box.Text) end)
        local armed
        button("Delete (click twice)", function()
            local name = clean(box.Text)
            if armed == name then
                armed = nil
                return api.delete(name)
            end
            armed = name
            notify("Click delete again to remove " .. name, "bad")
            task.delay(3, function() if armed == name then armed = nil end end)
        end)
        button("Set as autoload", function() api.setAutoload(box.Text) end)
        button("Turn autoload off", function() api.setAutoload(nil) end)
        button("Refresh list", function() redraw() end)
        local info = note("")
        local holder = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = nextOrder(),
        }, pageNow())
        new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)

        redraw = function()
            box.Text = selected
            for _, c in ipairs(holder:GetChildren()) do
                if c:IsA("GuiObject") then c:Destroy() end
            end
            local names = list()
            info.Text = string.format("%d saved. Autoload: %s", #names, index.Autoload or "off")
            for i, name in ipairs(names) do
                local b = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = name == selected and accent() or ROW,
                    BackgroundTransparency = name == selected and 0.35 or GLASS, BorderSizePixel = 0,
                    AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TEXT,
                    Text = name .. (name == index.Autoload and "  (autoload)" or ""), LayoutOrder = i,
                }, holder)
                corner(b)
                b.MouseButton1Click:Connect(function()
                    playClick(1)
                    selected = name
                    redraw()
                end)
            end
        end
        api.redraw = function() redraw() end
        redraw()
    end

    return api
end)()

-- tabs and controls
local refreshEspPreview
PV.Destroyed = false
PV.Parts = {}
PV.BaseColors = {}
PV.FitSize = Vector2.zero

addTab("ESP")
PV.Page = tabs.ESP.page
-- Controls occupy the left side; the preview is a fixed right-hand rail.
PV.Page.Size = UDim2.new(0.60, 0, 1, 0)
PV.Dock = new("Frame", {
    Name = "ESP_R15_Preview",
    Position = UDim2.new(0.625, 0, 0, 0),
    Size = UDim2.new(0.375, -2, 1, 0),
    BackgroundColor3 = PANEL,
    BackgroundTransparency = math.clamp(CONFIG.UI.Transparency + (THEME.BgExtra or 0), 0, 0.92),
    BorderSizePixel = 0,
    Visible = false,
    ClipsDescendants = true,
    ZIndex = 4,
}, content)
PV.DockCorner = corner(PV.Dock, THEME.Radius or 16)
PV.DockStroke = new("UIStroke", {
    Color = EDGE, Thickness = 1, Transparency = THEME.RimT or 0.35,
}, PV.Dock)
PV.DockTitle = new("TextLabel", {
    Position = UDim2.fromOffset(12, 10),
    Size = UDim2.new(1, -24, 0, 18),
    BackgroundTransparency = 1,
    Text = "LIVE ESP PREVIEW",
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 5,
}, PV.Dock)
PV.DockSubTitle = new("TextLabel", {
    Position = UDim2.fromOffset(12, 27),
    Size = UDim2.new(1, -24, 0, 14),
    BackgroundTransparency = 1,
    Text = "R15 CHARACTER  /  ENEMY SAMPLE",
    Font = Enum.Font.GothamMedium,
    TextSize = 8,
    TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 5,
}, PV.Dock)

PV.Viewport = new("ViewportFrame", {
    Name = "R15Viewport",
    Position = UDim2.fromOffset(8, 48),
    Size = UDim2.new(1, -16, 1, -104),
    BackgroundColor3 = OFF,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Ambient = Color3.fromRGB(155, 162, 180),
    LightColor = Color3.fromRGB(255, 255, 255),
    LightDirection = Vector3.new(-0.55, -1, -0.7).Unit,
    ZIndex = 5,
}, PV.Dock)
PV.ViewportCorner = corner(PV.Viewport, THEME.RowRadius or 10)
PV.ViewportStroke = new("UIStroke", {
    Color = EDGE, Thickness = 1, Transparency = 0.45,
}, PV.Viewport)

PV.World = Instance.new("WorldModel")
PV.World.Name = "ESPPreviewWorld"
PV.World.Parent = PV.Viewport
PV.Camera = Instance.new("Camera")
PV.Camera.Name = "ESPPreviewCamera"
PV.Camera.FieldOfView = 36
PV.Camera.Parent = PV.Viewport
PV.Viewport.CurrentCamera = PV.Camera

-- These are 2D HUD elements layered over the 3D rig. That makes labels, box
-- geometry, health, and tracers render consistently in a ViewportFrame.
-- GuiObjects cannot be nested inside a ViewportFrame. Keep the HUD as a sibling
-- above the viewport and match its bounds so projected ESP geometry remains visible.
PV.Overlay = new("Frame", {
    Name = "ESPPreviewHUD",
    Position = PV.Viewport.Position,
    Size = PV.Viewport.Size,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = false,
    ZIndex = 20,
}, PV.Dock)

PV.Box = new("Frame", {
    Name = "PreviewBoundingBox",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(1, 1),
    BackgroundColor3 = c3(CONFIG.ESP.FillColor),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 22,
}, PV.Overlay)
PV.BoxStroke = new("UIStroke", {
    Color = c3(CONFIG.ESP.OutlineColor),
    Thickness = 1.5,
    Transparency = 0,
}, PV.Box)

PV.Tag = new("Frame", {
    Name = "PreviewNameplate",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(150, 23),
    BackgroundColor3 = ROW,
    BackgroundTransparency = math.clamp(GLASS, 0, 0.85),
    BorderSizePixel = 0,
    ZIndex = 25,
}, PV.Overlay)
PV.TagCorner = corner(PV.Tag, THEME.RowRadius and math.min(THEME.RowRadius, 6) or 4)
PV.TagStroke = new("UIStroke", {
    Color = EDGE, Thickness = 1, Transparency = 0.25,
}, PV.Tag)
PV.TagText = new("TextLabel", {
    Position = UDim2.fromOffset(7, 0),
    Size = UDim2.new(1, -14, 1, 0),
    BackgroundTransparency = 1,
    Text = "PlayerName   100 HP",
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = c3(CONFIG.ESP.TextColor),
    TextXAlignment = Enum.TextXAlignment.Center,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 26,
}, PV.Tag)

PV.HealthBack = new("Frame", {
    Name = "PreviewHealthBack",
    Size = UDim2.fromOffset(4, 100),
    BackgroundColor3 = OFF,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    ZIndex = 23,
}, PV.Overlay)
corner(PV.HealthBack, 2)
PV.HealthFill = new("Frame", {
    Name = "PreviewHealthFill",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(85, 220, 125),
    BorderSizePixel = 0,
    ZIndex = 24,
}, PV.HealthBack)
corner(PV.HealthFill, 2)

PV.Tracer = new("Frame", {
    Name = "PreviewTracer",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(1, 1),
    BackgroundColor3 = c3(CONFIG.ESP.Tracers.Color),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 21,
}, PV.Overlay)

PV.Status = new("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -8),
    Size = UDim2.new(1, -18, 0, 42),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 9,
    TextWrapped = true,
    TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
    ZIndex = 5,
}, PV.Dock)

local function removePreviewScripts(model)
    for _, object in ipairs(model:GetDescendants()) do
        if object:IsA("Script") or object:IsA("LocalScript") then
            object:Destroy()
        elseif object:IsA("BasePart") then
            object.Anchored = true
            object.CanCollide = false
            object.CanTouch = false
            object.CanQuery = false
            object.CastShadow = true
        end
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        humanoid.NameDisplayDistance = 0
    end
end

local function createPreviewRig()
    -- A clone of the local R15 avatar gives the preview real avatar proportions
    -- and accessories. If the local avatar isn't R15, build a neutral R15 dummy.
    local character = lp.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
            local ok, clone = pcall(function() return character:Clone() end)
            if ok and clone then return clone end
        end
    end

    local description = Instance.new("HumanoidDescription")
    description.BodyTypeScale = 0
    description.ProportionScale = 0
    description.HeightScale = 1
    description.WidthScale = 1
    description.DepthScale = 1
    local ok, model = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
    end)
    if not ok or not model then
        ok, model = pcall(function()
            return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
        end)
    end
    description:Destroy()
    if ok then return model end
    return nil
end

local function fitPreviewCamera()
    if not PV.Rig then return end
    local boxCF, boxSize = PV.Rig:GetBoundingBox()
    local focus = boxCF.Position + Vector3.new(0, boxSize.Y * 0.035, 0)
    local fov = math.rad(PV.Camera.FieldOfView)
    local viewportSize = PV.Viewport.AbsoluteSize
    local aspect = viewportSize.X / math.max(viewportSize.Y, 1)
    local fitHeight = (boxSize.Y * 0.5) / math.tan(fov * 0.5)
    local fitWidth = (boxSize.X * 0.5) / (math.tan(fov * 0.5) * math.max(aspect, 0.2))
    local distance = math.max(fitHeight, fitWidth) * 1.28 + boxSize.Z * 0.5
    distance = math.max(distance, 5)
    PV.Camera.CFrame = CFrame.lookAt(
        focus + Vector3.new(0, boxSize.Y * 0.045, distance),
        focus + Vector3.new(0, boxSize.Y * 0.045, 0)
    )
end

local function buildEspPreviewRig()
    task.spawn(function()
        local rig
        local ok, result = pcall(createPreviewRig)
        if ok then rig = result end
        if PV.Destroyed or not PV.Viewport.Parent or not PV.World.Parent then
            if rig then rig:Destroy() end
            return
        end
        if not rig then
            PV.Status.Text = "R15 preview could not be created on this client"
            return
        end

        local humanoid = rig:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
            rig:Destroy()
            PV.Status.Text = "Preview avatar is not an R15 rig"
            return
        end

        if PV.Rig then PV.Rig:Destroy() end
        PV.Rig = rig
        rig.Name = "Deathware_ESP_R15_Preview"
        removePreviewScripts(rig)
        local rootPart = rig:FindFirstChild("HumanoidRootPart")
        if rootPart and rootPart:IsA("BasePart") then
            rig.PrimaryPart = rootPart
        end
        rig.Parent = PV.World
        rig:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(180), 0))

        table.clear(PV.Parts)
        table.clear(PV.BaseColors)
        for _, object in ipairs(rig:GetDescendants()) do
            if object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
                object.Material = Enum.Material.SmoothPlastic
                PV.BaseColors[object] = object.Color
                object.Transparency = 0
                table.insert(PV.Parts, object)
                if object:IsA("MeshPart") then
                    pcall(function() object.TextureID = "" end)
                end
            elseif object:IsA("Decal") or object:IsA("Texture") or object:IsA("SurfaceAppearance")
                or object:IsA("Shirt") or object:IsA("Pants") or object:IsA("ShirtGraphic")
                or object:IsA("BodyColors") then
                object:Destroy()
            end
        end

        fitPreviewCamera()
        if refreshEspPreview then refreshEspPreview() end
    end)
end

local function previewProjection()
    if not PV.Rig or not PV.Rig.Parent then return nil end
    local boxCF, boxSize = PV.Rig:GetBoundingBox()
    local half = boxSize * 0.5
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local front = false

    for _, x in ipairs({ -half.X, half.X }) do
        for _, y in ipairs({ -half.Y, half.Y }) do
            for _, z in ipairs({ -half.Z, half.Z }) do
                local worldPoint = boxCF:PointToWorldSpace(Vector3.new(x, y, z))
                local screenPoint = PV.Camera:WorldToViewportPoint(worldPoint)
                if screenPoint.Z > 0 then
                    front = true
                    local px = screenPoint.X * PV.Viewport.AbsoluteSize.X
                    local py = screenPoint.Y * PV.Viewport.AbsoluteSize.Y
                    minX = math.min(minX, px)
                    minY = math.min(minY, py)
                    maxX = math.max(maxX, px)
                    maxY = math.max(maxY, py)
                end
            end
        end
    end

    local viewportSize = PV.Viewport.AbsoluteSize
    if not front or maxX <= 0 or maxY <= 0 or minX >= viewportSize.X or minY >= viewportSize.Y then
        return nil
    end

    minX = math.clamp(minX, 2, math.max(2, viewportSize.X - 2))
    minY = math.clamp(minY, 2, math.max(2, viewportSize.Y - 2))
    maxX = math.clamp(maxX, minX + 2, math.max(minX + 2, viewportSize.X - 2))
    maxY = math.clamp(maxY, minY + 2, math.max(minY + 2, viewportSize.Y - 2))
    return minX, minY, maxX, maxY, viewportSize
end

local function updateEspPreviewProjection()
    if not PV.Overlay then return end
    local E = CONFIG.ESP
    local T = E.Tracers
    local left, top, right, bottom, viewportSize = previewProjection()
    if not left then
        PV.Box.Visible = false
        PV.Tag.Visible = false
        PV.HealthBack.Visible = false
        PV.Tracer.Visible = false
        return
    end

    local width, height = right - left, bottom - top
    PV.Box.Position = UDim2.fromOffset(left, top)
    PV.Box.Size = UDim2.fromOffset(width, height)
    PV.Box.Visible = E.Enabled

    local tagWidth = math.clamp(width + 12, 112, math.max(112, viewportSize.X - 12))
    PV.Tag.Position = UDim2.fromOffset(
        math.clamp(left + width * 0.5 - tagWidth * 0.5, 4, math.max(4, viewportSize.X - tagWidth - 4)),
        math.max(3, top - 27)
    )
    PV.Tag.Size = UDim2.fromOffset(tagWidth, 22)
    PV.Tag.Visible = E.Enabled and E.Tags

    PV.HealthBack.Position = UDim2.fromOffset(math.max(2, left - 7), top)
    PV.HealthBack.Size = UDim2.fromOffset(4, height)
    PV.HealthBack.Visible = E.Enabled and E.Tags

    local tracerOn = E.Enabled and T.Enabled
    PV.Tracer.Visible = tracerOn
    if tracerOn then
        local startX, startY
        if T.Origin == "Center" then
            startX, startY = viewportSize.X * 0.5, viewportSize.Y * 0.5
        elseif T.Origin == "Mouse" then
            local mouse = UserInputService:GetMouseLocation()
            local vpPos = PV.Viewport.AbsolutePosition
            startX, startY = mouse.X - vpPos.X, mouse.Y - vpPos.Y
            startX = math.clamp(startX, 0, viewportSize.X)
            startY = math.clamp(startY, 0, viewportSize.Y)
        else
            startX, startY = viewportSize.X * 0.5, viewportSize.Y - 2
        end
        local endX, endY = left + width * 0.5, bottom
        local dx, dy = endX - startX, endY - startY
        PV.Tracer.Position = UDim2.fromOffset(startX, startY)
        PV.Tracer.Size = UDim2.fromOffset(math.max(1, math.sqrt(dx * dx + dy * dy)), math.max(1, T.Thickness))
        PV.Tracer.Rotation = math.deg(math.atan2(dy, dx))
    end
end

section("Visuals")
toggle("Enabled", function() return CONFIG.ESP.Enabled end, function(v)
    CONFIG.ESP.Enabled = v
    if refreshEspPreview then refreshEspPreview() end
end)
toggle("Name / hp tags", function() return CONFIG.ESP.Tags end, function(v)
    CONFIG.ESP.Tags = v
    if refreshEspPreview then refreshEspPreview() end
end)
toggle("Shooting range target ESP", function() return CONFIG.ESP.RangeTargetsEnabled end, function(v)
    CONFIG.ESP.RangeTargetsEnabled = v
end)
toggle("Shooting range dummy ESP", function() return CONFIG.ESP.RangeDummiesEnabled end, function(v)
    CONFIG.ESP.RangeDummiesEnabled = v
end)
toggle("Viewmodel chams", function() return CONFIG.ESP.ViewmodelChamsEnabled == true end, function(v)
    CONFIG.ESP.ViewmodelChamsEnabled = v
end)
toggle("Item chams (grenades / tripmines)", function() return CONFIG.ESP.ItemChamsEnabled == true end, function(v)
    CONFIG.ESP.ItemChamsEnabled = v
end)
button("Cycle chams style (Solid / Wireframe)", function()
    CONFIG.ESP.ChamsStyle = (CONFIG.ESP.ChamsStyle == "Wireframe") and "Solid" or "Wireframe"
    -- reset dirty flags so chams update immediately
    for _, entry in pairs(chamEntries) do entry.appliedStyle = nil end
end)
section("Filters")
toggle("Team check", function() return CONFIG.TeamCheck end, function(v)
    CONFIG.TeamCheck = v
    if refreshEspPreview then refreshEspPreview() end
end)
slider("Max distance", 100, 5000, 50, function() return CONFIG.MaxDistance end, function(v)
    CONFIG.MaxDistance = v
end)
section("Style")
slider("Fill transparency", 0, 1, 0.05, function() return CONFIG.ESP.FillTransparency end, function(v)
    CONFIG.ESP.FillTransparency = v
    if refreshEspPreview then refreshEspPreview() end
end)
color("Fill color", CONFIG.ESP.FillColor, function() if refreshEspPreview then refreshEspPreview() end end)
color("Outline color", CONFIG.ESP.OutlineColor, function() if refreshEspPreview then refreshEspPreview() end end)
color("Text color", CONFIG.ESP.TextColor, function() if refreshEspPreview then refreshEspPreview() end end)
slider("Text size", 10, 24, 1, function() return CONFIG.ESP.TextSize end, function(v)
    CONFIG.ESP.TextSize = v
    if refreshEspPreview then refreshEspPreview() end
end)

refreshEspPreview = function()
    if not PV.Dock or PV.Destroyed then return end
    local E = CONFIG.ESP
    local T = E.Tracers
    local fill = c3(E.FillColor)
    local outline = c3(E.OutlineColor)
    local textColor = c3(E.TextColor)

    -- Keep the preview chrome locked to the active menu theme (Obsidian /
    -- Liquid Glass / Frosted / Neon) so style switches restyle the rail too.
    PV.Dock.BackgroundColor3 = PANEL
    PV.Dock.BackgroundTransparency = math.clamp(CONFIG.UI.Transparency + (THEME.BgExtra or 0), 0, 0.92)
    if PV.DockCorner then
        PV.DockCorner.CornerRadius = UDim.new(0, THEME.Radius or 16)
    end
    PV.DockStroke.Color = EDGE
    PV.DockStroke.Transparency = THEME.RimT or 0.35
    PV.DockTitle.TextColor3 = TEXT
    PV.DockSubTitle.TextColor3 = DIM

    if PV.Viewport then
        PV.Viewport.BackgroundColor3 = OFF
        PV.Viewport.BackgroundTransparency = 0.12
        if PV.ViewportCorner then
            PV.ViewportCorner.CornerRadius = UDim.new(0, THEME.RowRadius or 10)
        end
        if PV.ViewportStroke then
            PV.ViewportStroke.Color = EDGE
            PV.ViewportStroke.Transparency = 0.4
        end
        -- Soft ambient that tracks the theme text/dim palette
        PV.Viewport.Ambient = DIM:Lerp(TEXT, 0.35)
        PV.Viewport.LightColor = Color3.new(1, 1, 1)
    end

    if PV.Tag then
        PV.Tag.BackgroundColor3 = ROW
        PV.Tag.BackgroundTransparency = math.clamp(GLASS, 0, 0.85)
        if PV.TagCorner then
            PV.TagCorner.CornerRadius = UDim.new(0, THEME.RowRadius and math.min(THEME.RowRadius, 6) or 4)
        end
        if PV.TagStroke then
            PV.TagStroke.Color = EDGE
            PV.TagStroke.Transparency = 0.25
        end
    end
    if PV.HealthBack then
        PV.HealthBack.BackgroundColor3 = OFF
        PV.HealthBack.BackgroundTransparency = 0.12
    end
    if PV.HealthFill then
        PV.HealthFill.BackgroundColor3 = GOOD
    end

    for _, part in ipairs(PV.Parts) do
        if part and part.Parent then
            local baseColor = PV.BaseColors[part] or part.Color
            part.Color = baseColor:Lerp(fill, 1 - math.clamp(E.FillTransparency, 0, 1))
            part.Transparency = 0
        end
    end

    if PV.Box then
        -- The real rig is color-filled in 3D; this is the 2D ESP bounds outline.
        PV.Box.BackgroundColor3 = fill
        PV.Box.BackgroundTransparency = 1
    end
    if PV.BoxStroke then
        PV.BoxStroke.Color = outline
        PV.BoxStroke.Thickness = 1.5
        PV.BoxStroke.Transparency = 0
    end
    if PV.TagText then
        PV.TagText.TextSize = math.clamp(E.TextSize - 2, 8, 22)
        PV.TagText.TextColor3 = textColor
    end
    if PV.Tracer then
        PV.Tracer.BackgroundColor3 = c3(T.Color)
    end

    if CONFIG.TeamCheck then
        PV.Status.Text = "ENEMY SAMPLE  *  TEAM CHECK ON\nSame-environment players with your TeamID are hidden"
        PV.Status.TextColor3 = GOOD
    else
        PV.Status.Text = "ALL-PLAYER SAMPLE  *  TEAM CHECK OFF\nEnemy and teammate ESP are both allowed"
        PV.Status.TextColor3 = accent()
    end
    updateEspPreviewProjection()
end

-- Keep the preview synchronized with every style change, including picker controls
-- whose callbacks do not run through the standard toggle / slider refresh path.
conns[#conns + 1] = RunService.RenderStepped:Connect(function()
    if PV.Destroyed then return end
    if PV.Dock and PV.Dock.Visible then
        if PV.Overlay then
            PV.Overlay.Position = PV.Viewport.Position
            PV.Overlay.Size = PV.Viewport.Size
        end
        local viewportSize = PV.Viewport.AbsoluteSize
        if viewportSize.X > 0 and viewportSize.Y > 0
            and (viewportSize - PV.FitSize).Magnitude > 1 then
            PV.FitSize = viewportSize
            fitPreviewCamera()
        end
        updateEspPreviewProjection()
    end
end)
refreshers[#refreshers + 1] = refreshEspPreview
refreshEspPreview()

section("Tracers")
toggle("Enabled", function() return CONFIG.ESP.Tracers.Enabled end, function(v)
    CONFIG.ESP.Tracers.Enabled = v
    if refreshEspPreview then refreshEspPreview() end
end)
cycle("Origin", { "Bottom", "Center", "Top", "Mouse" }, function() return CONFIG.ESP.Tracers.Origin end, function(v)
    CONFIG.ESP.Tracers.Origin = v
    if refreshEspPreview then refreshEspPreview() end
end)
cycle("Target", { "Head", "Feet" }, function() return CONFIG.ESP.Tracers.To end, function(v)
    CONFIG.ESP.Tracers.To = v
end)
slider("Thickness", 1, 5, 1, function() return CONFIG.ESP.Tracers.Thickness end, function(v)
    CONFIG.ESP.Tracers.Thickness = v
    if refreshEspPreview then refreshEspPreview() end
end)
color("Color", CONFIG.ESP.Tracers.Color, function() if refreshEspPreview then refreshEspPreview() end end)
toggle("Outline", function() return CONFIG.ESP.Tracers.Outline end, function(v) CONFIG.ESP.Tracers.Outline = v end)
color("Outline color", CONFIG.ESP.Tracers.OutlineColor)
slider("Outline thickness", 1, 5, 1, function() return CONFIG.ESP.Tracers.OutlineThickness end, function(v)
    CONFIG.ESP.Tracers.OutlineThickness = v
end)

section("Box")
toggle("2D box", function() return CONFIG.ESP.Box.Enabled end, function(v) CONFIG.ESP.Box.Enabled = v end)
cycle("Style", { "Full", "Corner" }, function() return CONFIG.ESP.Box.Style end, function(v) CONFIG.ESP.Box.Style = v end)
cycle("Fit", { "Dynamic", "Static" }, function() return CONFIG.ESP.Box.Fit end, function(v) CONFIG.ESP.Box.Fit = v end)
color("Box color", CONFIG.ESP.Box.Color)
slider("Box thickness", 1, 5, 1, function() return CONFIG.ESP.Box.Thickness end, function(v) CONFIG.ESP.Box.Thickness = v end)
toggle("Box fill", function() return CONFIG.ESP.Box.Fill.Enabled end, function(v) CONFIG.ESP.Box.Fill.Enabled = v end)
color("Fill color", CONFIG.ESP.Box.Fill.Color)
slider("Fill transparency", 0, 1, 0.05, function() return CONFIG.ESP.Box.Fill.Transparency end, function(v) CONFIG.ESP.Box.Fill.Transparency = v end)

section("Health")
toggle("Health bar", function() return CONFIG.ESP.HealthBar.Enabled end, function(v) CONFIG.ESP.HealthBar.Enabled = v end)
toggle("Reactive color", function() return CONFIG.ESP.HealthBar.Reactive end, function(v) CONFIG.ESP.HealthBar.Reactive = v end)
color("Bar color", CONFIG.ESP.HealthBar.Color)
toggle("Health number", function() return CONFIG.ESP.HealthText.Enabled end, function(v) CONFIG.ESP.HealthText.Enabled = v end)
color("Number color", CONFIG.ESP.HealthText.Color)

section("Skeleton")
toggle("Skeleton", function() return CONFIG.ESP.Skeleton.Enabled end, function(v) CONFIG.ESP.Skeleton.Enabled = v end)
color("Skeleton color", CONFIG.ESP.Skeleton.Color)
slider("Bone thickness", 1, 4, 1, function() return CONFIG.ESP.Skeleton.Thickness end, function(v) CONFIG.ESP.Skeleton.Thickness = v end)

section("Head marker")
toggle("Head marker", function() return CONFIG.ESP.HeadMarker.Enabled end, function(v) CONFIG.ESP.HeadMarker.Enabled = v end)
cycle("Shape", { "Circle", "Cross", "Diamond" }, function() return CONFIG.ESP.HeadMarker.Shape end, function(v) CONFIG.ESP.HeadMarker.Shape = v end)
toggle("Filled", function() return CONFIG.ESP.HeadMarker.Filled end, function(v) CONFIG.ESP.HeadMarker.Filled = v end)
color("Marker color", CONFIG.ESP.HeadMarker.Color)

section("Text")
toggle("Box name", function() return CONFIG.ESP.BoxName.Enabled end, function(v) CONFIG.ESP.BoxName.Enabled = v end)
color("Name color", CONFIG.ESP.BoxName.Color)
toggle("Distance", function() return CONFIG.ESP.DistanceText.Enabled end, function(v) CONFIG.ESP.DistanceText.Enabled = v end)
color("Distance color", CONFIG.ESP.DistanceText.Color)
toggle("Weapon", function() return CONFIG.ESP.WeaponText.Enabled end, function(v) CONFIG.ESP.WeaponText.Enabled = v end)
color("Weapon color", CONFIG.ESP.WeaponText.Color)
toggle("Use display names", function() return CONFIG.ESP.TextOpts.UseDisplayName end, function(v) CONFIG.ESP.TextOpts.UseDisplayName = v end)
cycle("Text case", { "Standard", "UPPERCASE", "lowercase" }, function() return CONFIG.ESP.TextOpts.Case end, function(v) CONFIG.ESP.TextOpts.Case = v end)
cycle("Surround", { "None", "[]", "()", "<>", "{}" }, function() return CONFIG.ESP.TextOpts.Surround end, function(v) CONFIG.ESP.TextOpts.Surround = v end)
note("2D box ESP ported from KHook. Box/health/skeleton/head marker/text are independent toggles over the character bounding box. These are separate from the billboard name/hp tag and the Highlight chams above.")

buildEspPreviewRig()
-- The first selectTab call can happen before the preview dock exists. Mirror the
-- current tab state now so it is visible immediately on startup when ESP is active.
PV.Dock.Visible = tabs.ESP.active

addTab("Visuals")
;(function()
    local V = CONFIG.Visuals

    local function textbox(label, get, set)
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
            BorderSizePixel = 0, LayoutOrder = nextOrder(),
        }, current)
        corner(row, THEME.RowRadius or 10)
        local l = new("TextLabel", {
            Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 14), BackgroundTransparency = 1,
            Text = label, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        local box = new("TextBox", {
            Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 22),
            BackgroundColor3 = OFF, BackgroundTransparency = 0.25, BorderSizePixel = 0,
            Text = get() or "", PlaceholderText = "rbxassetid://...", ClearTextOnFocus = false,
            Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT, PlaceholderColor3 = DIM,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        corner(box, 6)
        box.FocusLost:Connect(function()
            set(box.Text)
            box.Text = get() or ""
        end)
        refreshers[#refreshers + 1] = function()
            row.BackgroundColor3 = ROW
            row.BackgroundTransparency = GLASS
            l.TextColor3 = DIM
            box.BackgroundColor3 = OFF
            box.TextColor3 = TEXT
            box.PlaceholderColor3 = DIM
        end
        return box
    end

    section("Atmosphere")
    toggle("Lighting override", function() return V.Lighting end, function(v)
        V.Lighting = v
        Visuals.light()
    end)
    slider("Time of day", 0, 24, 0.25, function() return V.ClockTime end, function(v)
        V.ClockTime = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    slider("Brightness", 0, 5, 0.1, function() return V.Brightness end, function(v)
        V.Brightness = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    color("Ambient", V.Ambient, function() Visuals.light() end)
    color("Outdoor ambient", V.OutdoorAmbient, function() Visuals.light() end)
    slider("Exposure", -2, 2, 0.05, function() return V.Exposure end, function(v)
        V.Exposure = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    slider("Fog start", 0, 5000, 50, function() return V.FogStart end, function(v)
        V.FogStart = v
        Visuals.light()
    end)
    slider("Fog end", 0, 10000, 100, function() return V.FogEnd end, function(v)
        V.FogEnd = v
        Visuals.light()
    end)
    color("Fog color", V.FogColor, function() Visuals.light() end)
    toggle("Bloom", function() return V.Bloom end, function(v)
        V.Bloom = v
        Visuals.light()
    end)
    slider("Bloom intensity", 0, 4, 0.1, function() return V.BloomIntensity end, function(v)
        V.BloomIntensity = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    toggle("Color correction", function() return V.ColorCorrection end, function(v)
        V.ColorCorrection = v
        Visuals.light()
    end)
    slider("Saturation", -2, 2, 0.05, function() return V.Saturation end, function(v)
        V.Saturation = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    slider("Contrast", -1, 2, 0.05, function() return V.Contrast end, function(v)
        V.Contrast = v
        Visuals.light()
    end, function(v) return string.format("%.2f", v) end)
    color("Tint", V.Tint, function() Visuals.light() end)
    toggle("Fullbright", function() return V.Fullbright end, function(v)
        V.Fullbright = v
        Visuals.light()
    end)

    section("Sky")
    cycle("Sky preset", { "Off", "Stars", "Dusk", "Toxic", "Storm", "Custom" },
        function() return V.Sky end, function(v)
            V.Sky = v
            Visuals.sky()
        end)
    local faces = { "Back texture", "Down texture", "Front texture", "Left texture", "Right texture", "Up texture" }
    for i, label in ipairs(faces) do
        local idx = i
        textbox(label, function() return V.SkyCustom[idx] end, function(v)
            V.SkyCustom[idx] = tostring(v)
            V.Sky = "Custom"
            Visuals.sky()
            refreshAll()
        end)
    end
    note("Custom skyboxes need six texture IDs (back, down, front, left, right, up). Typing one switches the preset to Custom. The colour presets tint the horizon through Atmosphere and seed a star count, so pair them with Time of day for the full look.")

    section("3D weather")
    cycle("Weather", { "Off", "Rain", "Snow", "Storm", "Blizzard" }, function() return V.Weather end, function(v)
        V.Weather = v
        Visuals.weather()
    end)
    slider("Intensity", 0.2, 2.5, 0.1, function() return V.WeatherIntensity end, function(v)
        V.WeatherIntensity = v
        Visuals.weather()
    end, function(v) return string.format("%.2f", v) end)
    toggle("Weather audio", function() return V.WeatherSound end, function(v)
        V.WeatherSound = v
        Visuals.weather()
    end)
    slider("Audio volume", 0, 1, 0.05, function() return V.WeatherVolume end, function(v)
        V.WeatherVolume = v
        Visuals.volume()
    end)
    toggle("Lightning (storm)", function() return V.Lightning end, function(v)
        V.Lightning = v
    end)
    note("Particles spawn in a volume around your camera, so the weather is real 3D that drifts and falls as you move. Storm and Blizzard add wind, darker streaks and random lightning with a delayed rumble.")

    section("Lightning & thunder")
    slider("Bolt min distance", 10, 400, 5, function() return V.LightningRadiusMin end, function(v) V.LightningRadiusMin = v end)
    slider("Bolt max distance", 20, 800, 10, function() return V.LightningRadiusMax end, function(v) V.LightningRadiusMax = v end)
    slider("Bolt length", 100, 2000, 50, function() return V.LightningRayLength end, function(v) V.LightningRayLength = v end)
    slider("Bolt jitter", 0, 120, 5, function() return V.LightningJitter end, function(v) V.LightningJitter = v end)
    slider("Ground drop", 0, 200, 5, function() return V.LightningGroundDrop end, function(v) V.LightningGroundDrop = v end)
    slider("Interval min (s)", 0.5, 30, 0.5, function() return V.LightningInterval[1] end, function(v) V.LightningInterval[1] = v end,
        function(v) return string.format("%.1f", v) end)
    slider("Interval max (s)", 1, 60, 1, function() return V.LightningInterval[2] end, function(v) V.LightningInterval[2] = v end)
    slider("Thunder speed", 50, 1000, 10, function() return V.ThunderSpeed end, function(v) V.ThunderSpeed = v end)
    slider("Thunder falloff", 100, 3000, 50, function() return V.ThunderFalloff end, function(v) V.ThunderFalloff = v end)
    slider("Thunder volume floor", 0, 1, 0.05, function() return V.ThunderVolumeFloor end, function(v) V.ThunderVolumeFloor = v end,
        function(v) return string.format("%.2f", v) end)
    slider("Thunder pitch min", 0.1, 2, 0.05, function() return V.ThunderPitchMin end, function(v) V.ThunderPitchMin = v end,
        function(v) return string.format("%.2f", v) end)
    slider("Thunder pitch max", 0.1, 3, 0.05, function() return V.ThunderPitchMax end, function(v) V.ThunderPitchMax = v end,
        function(v) return string.format("%.2f", v) end)
    note("Bolts are drawn as jittered neon segments at a random bearing around you. Thunder arrives late by distance divided by thunder speed, and quiets with distance down to the volume floor -- raise the speed to tighten the gap between flash and clap.")

    section("Atmosphere")
    toggle("Atmosphere", function() return V.Atmosphere end, function(v)
        V.Atmosphere = v
        if Visuals then Visuals.postfx() end
    end)
    slider("Density", 0, 1, 0.01, function() return V.AtmoDensity end, function(v)
        V.AtmoDensity = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Offset", 0, 1, 0.01, function() return V.AtmoOffset end, function(v)
        V.AtmoOffset = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Haze", 0, 10, 0.1, function() return V.AtmoHaze end, function(v)
        V.AtmoHaze = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.1f", v) end)
    slider("Glare", 0, 10, 0.1, function() return V.AtmoGlare end, function(v)
        V.AtmoGlare = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.1f", v) end)
    color("Atmosphere color", V.AtmoColor, function() if Visuals then Visuals.postfx() end end)
    color("Decay color", V.AtmoDecay, function() if Visuals then Visuals.postfx() end end)

    section("Post processing")
    toggle("Depth of field", function() return V.DepthOfField end, function(v)
        V.DepthOfField = v; if Visuals then Visuals.postfx() end
    end)
    slider("Focus distance", 0, 500, 5, function() return V.DofFocus end, function(v)
        V.DofFocus = v; if Visuals then Visuals.postfx() end
    end)
    slider("In focus radius", 0, 200, 5, function() return V.DofInFocusRadius end, function(v)
        V.DofInFocusRadius = v; if Visuals then Visuals.postfx() end
    end)
    slider("Near intensity", 0, 1, 0.05, function() return V.DofNearIntensity end, function(v)
        V.DofNearIntensity = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Far intensity", 0, 1, 0.05, function() return V.DofFarIntensity end, function(v)
        V.DofFarIntensity = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    toggle("Sun rays", function() return V.SunRays end, function(v)
        V.SunRays = v; if Visuals then Visuals.postfx() end
    end)
    slider("Ray intensity", 0, 1, 0.01, function() return V.SunRaysIntensity end, function(v)
        V.SunRaysIntensity = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Ray spread", 0, 1, 0.01, function() return V.SunRaysSpread end, function(v)
        V.SunRaysSpread = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    toggle("Blur", function() return V.Blur end, function(v)
        V.Blur = v; if Visuals then Visuals.postfx() end
    end)
    slider("Blur size", 0, 56, 1, function() return V.BlurSize end, function(v)
        V.BlurSize = v; if Visuals then Visuals.postfx() end
    end)

    section("Shadows & environment")
    toggle("Override shadows", function() return V.ShadowOverride end, function(v)
        V.ShadowOverride = v; if Visuals then Visuals.postfx() end
    end)
    toggle("Global shadows", function() return V.GlobalShadows end, function(v)
        V.GlobalShadows = v; if Visuals then Visuals.postfx() end
    end)
    slider("Shadow softness", 0, 1, 0.05, function() return V.ShadowSoftness end, function(v)
        V.ShadowSoftness = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Env diffuse", 0, 1, 0.05, function() return V.EnvDiffuse end, function(v)
        V.EnvDiffuse = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Env specular", 0, 1, 0.05, function() return V.EnvSpecular end, function(v)
        V.EnvSpecular = v; if Visuals then Visuals.postfx() end
    end, function(v) return string.format("%.2f", v) end)
    slider("Latitude", -90, 90, 1, function() return V.Latitude end, function(v)
        V.Latitude = v; if Visuals then Visuals.postfx() end
    end)
    note("Turning Override shadows off restores the server's own shadow, environment and latitude values. Blur is Roblox's BlurEffect -- there is no true motion-blur post-effect to drive, so this is a full-screen blur rather than a per-pixel velocity blur. Lighting technology is set by the place and can't be changed at runtime.")

    section("Bullet tracers")
    toggle("Enabled", function() return V.BulletTracers.Enabled end, function(v)
        V.BulletTracers.Enabled = v
    end)
    color("Tracer color", V.BulletTracers.Color)
    slider("Width", 0.02, 0.35, 0.01, function() return V.BulletTracers.Width end, function(v)
        V.BulletTracers.Width = v
    end, function(v) return string.format("%.2f", v) end)
    slider("Lifetime", 0.05, 0.6, 0.01, function() return V.BulletTracers.Lifetime end, function(v)
        V.BulletTracers.Lifetime = v
    end, function(v) return string.format("%.2f", v) end)
    slider("Distance", 100, 2000, 50, function() return V.BulletTracers.Distance end, function(v)
        V.BulletTracers.Distance = v
    end)
    note("Local cosmetic beams from your camera to the hit point. Real clicks and triggerbot shots both draw one; other players never see them.")

    section("World")
    toggle("Gravity override", function() return V.Gravity end, function(v)
        V.Gravity = v
        Visuals.gravity()
    end)
    slider("Gravity", 0, 500, 5, function() return V.GravityValue end, function(v)
        V.GravityValue = v
        Visuals.gravity()
    end)
    button("Restore all visuals", function()
        V.Lighting = false
        V.Fullbright = false
        V.Sky = "Off"
        V.Weather = "Off"
        V.Gravity = false
        Visuals.updateAll()
        refreshAll()
        notify("Visuals restored")
    end)
end)()

addTab("Aim")
section("Camera aimbot")
toggle("Enabled", function() return CONFIG.Aim.Enabled end, function(v) CONFIG.Aim.Enabled = v end)
bind("Aim key",   function() return CONFIG.Aim.Key end,     function(v) CONFIG.Aim.Key = v end)
cycle("Aim mode", { "Hold", "Toggle", "Always" }, function() return CONFIG.Aim.Mode end, function(v)
    CONFIG.Aim.Mode = v
    holding = false
end)
cycle("Aim method", { "Camera", "Mouse" }, function() return CONFIG.Aim.Method end, function(v)
    CONFIG.Aim.Method = v
    if v == "Mouse" and not hasMouseMove then notify("Needs an executor with mousemoverel", "bad") end
end)
cycle("Target part", { "Head", "UpperTorso", "HumanoidRootPart" }, function() return CONFIG.Aim.Part end, function(v) CONFIG.Aim.Part = v end)
cycle("Target priority", { "Cursor", "Health", "Distance" }, function() return CONFIG.Aim.Priority end, function(v) CONFIG.Aim.Priority = v end)
section("Feel")
slider("Smoothing (low = slower)", 0.05, 1, 0.01,
    function() return CONFIG.Aim.Smooth end, function(v) CONFIG.Aim.Smooth = v end,
    function(v) return string.format("%.2f", v) end)
slider("FOV radius", 20, 600, 5, function() return CONFIG.Aim.FOV end, function(v) CONFIG.Aim.FOV = v end)
slider("Prediction (lead, sec)", 0, 0.3, 0.01,
    function() return CONFIG.Aim.Prediction end, function(v) CONFIG.Aim.Prediction = v end,
    function(v) return string.format("%.2f", v) end)
toggle("Wall check", function() return CONFIG.Aim.WallCheck end, function(v) CONFIG.Aim.WallCheck = v end)

section("Aim curve")
cycle("Curve", { "Linear", "Lock", "Spring", "AI" }, function() return CONFIG.Aim.Curve end, function(v) CONFIG.Aim.Curve = v end)
slider("Humanness", 0, 100, 1, function() return CONFIG.Aim.Humanness end, function(v) CONFIG.Aim.Humanness = v end)
slider("Reaction delay (s)", 0, 2, 0.01,
    function() return CONFIG.Aim.ReactionTime end, function(v) CONFIG.Aim.ReactionTime = v end,
    function(v) return string.format("%.2f", v) end)
slider("Switch delay (s)", 0, 2, 0.01,
    function() return CONFIG.Aim.SwitchDelay end, function(v) CONFIG.Aim.SwitchDelay = v end,
    function(v) return string.format("%.2f", v) end)
note("Lock snaps instantly. Linear is a constant-rate glide. Spring decelerates into the target. AI eases out of rest, moves fast mid-travel and settles soft. All four share the Smoothing slider as their speed.")

section("Target lock")
toggle("Target lock", function() return CONFIG.Aim.TargetLock.Enabled end, function(v)
    CONFIG.Aim.TargetLock.Enabled = v
    if not v then aimState.lockedOwner = nil end
end)
cycle("Lock mode", { "AutoLock", "ToggleLock", "ManualOnly" }, function() return CONFIG.Aim.TargetLock.Mode end, function(v)
    CONFIG.Aim.TargetLock.Mode = v
    aimState.lockedOwner = nil
end)
bind("Lock key", function() return CONFIG.Aim.TargetLock.Key end, function(v) CONFIG.Aim.TargetLock.Key = v end)
note("AutoLock grabs the first target and holds it. ToggleLock locks on the key and releases on the next tap. ManualOnly only ever aims at a target you locked by hand.")

section("Aim point")
cycle("Aim point", { "Center", "Surface" }, function() return CONFIG.Aim.AimPoint.Type end, function(v) CONFIG.Aim.AimPoint.Type = v end)
slider("Surface reduction (%)", 0, 100, 1,
    function() return CONFIG.Aim.AimPoint.SurfaceReduction end, function(v) CONFIG.Aim.AimPoint.SurfaceReduction = v end)
toggle("Preserve depth", function() return CONFIG.Aim.AimPoint.PreserveDepth end, function(v) CONFIG.Aim.AimPoint.PreserveDepth = v end)

section("Hitboxes")
cycle("Selection", { "ClosestToCrosshair", "Random" }, function() return CONFIG.Aim.Hitboxes.Selection end, function(v) CONFIG.Aim.Hitboxes.Selection = v end)
for _, hb in ipairs({ "Head", "UpperTorso", "LowerTorso", "LeftHand", "RightHand", "LeftFoot", "RightFoot" }) do
    local name = hb
    toggle(name, function() return CONFIG.Aim.Hitboxes.Allowed[name] == true end,
        function(v) CONFIG.Aim.Hitboxes.Allowed[name] = v end)
    slider(name .. " weight", 0, 100, 1,
        function() return CONFIG.Aim.Hitboxes.Weights[name] or 0 end,
        function(v) CONFIG.Aim.Hitboxes.Weights[name] = v end)
end
note("With no hitbox enabled the aimbot falls back to the single Target part above. Weights only apply to the Random selection mode.")

section("Training range")
toggle("Lock training bots", function() return CONFIG.Aim.TrainingBots end, function(v) CONFIG.Aim.TrainingBots = v end)
toggle("Lock training targets", function() return CONFIG.Aim.TrainingTargets end, function(v) CONFIG.Aim.TrainingTargets = v end)
note("\"Camera\" rotates the camera directly. If the game owns its camera and keeps snapping it back (the aim only works in short bursts), switch the method to \"Mouse\", which moves the mouse instead.")

section("Targeting circle")
toggle("Show ring", function() return CONFIG.Aim.ShowFOV end, function(v) CONFIG.Aim.ShowFOV = v end)
color("Ring color", CONFIG.Aim.FOVColor)
slider("Ring thickness", 0, 25, 0.5,
    function() return CONFIG.Aim.FOVCircle.Thickness end, function(v) CONFIG.Aim.FOVCircle.Thickness = v end,
    function(v) return string.format("%.1f", v) end)
toggle("Filled", function() return CONFIG.Aim.FOVCircle.Filled end, function(v) CONFIG.Aim.FOVCircle.Filled = v end)
color("Fill color", CONFIG.Aim.FOVCircle.FillColor)
slider("Fill transparency", 0, 1, 0.05,
    function() return CONFIG.Aim.FOVCircle.FillTransparency end, function(v) CONFIG.Aim.FOVCircle.FillTransparency = v end,
    function(v) return string.format("%.2f", v) end)
toggle("Animated", function() return CONFIG.Aim.FOVCircle.Animated end, function(v) CONFIG.Aim.FOVCircle.Animated = v end)
slider("Animation speed (deg/s)", 0, 360, 5,
    function() return CONFIG.Aim.FOVCircle.AnimSpeed end, function(v) CONFIG.Aim.FOVCircle.AnimSpeed = v end)
toggle("Follow target", function() return CONFIG.Aim.FOVCircle.FollowTarget end, function(v) CONFIG.Aim.FOVCircle.FollowTarget = v end)
slider("Follow speed", 1, 50, 1,
    function() return CONFIG.Aim.FOVCircle.FollowSpeed end, function(v) CONFIG.Aim.FOVCircle.FollowSpeed = v end)
slider("Follow damper", 0, 30, 0.5,
    function() return CONFIG.Aim.FOVCircle.FollowDamper end, function(v) CONFIG.Aim.FOVCircle.FollowDamper = v end,
    function(v) return string.format("%.1f", v) end)
slider("Snap distance", 0, 10, 0.5,
    function() return CONFIG.Aim.FOVCircle.SnapDistance end, function(v) CONFIG.Aim.FOVCircle.SnapDistance = v end,
    function(v) return string.format("%.1f", v) end)

addTab("Ragebot")
note("Resolver ragebot core: silent autoshoot payload, voided-target priority, void spam / fakepos. Enable and aim near targets.")
section("Main")
toggle("Enabled", function() return CONFIG.Ragebot.Enabled end, function(v)
    CONFIG.Ragebot.Enabled = v
    local ok, err = Ragebot.setEnabled(v)
    if v and not ok then
        notify(tostring(err or "Ragebot failed to install"), "bad")
        CONFIG.Ragebot.Enabled = false
    end
end)
toggle("Require aim key", function() return CONFIG.Ragebot.RequireKey end, function(v)
    CONFIG.Ragebot.RequireKey = v
end)
cycle("Hit part", { "Head", "Torso", "Pelvis" }, function() return CONFIG.Ragebot.HitPart end, function(v)
    CONFIG.Ragebot.HitPart = v
end)
slider("Hit chance %", 1, 100, 1, function() return CONFIG.Ragebot.HitChance end, function(v)
    CONFIG.Ragebot.HitChance = v
end)
slider("FOV (deg)", 10, 180, 5, function() return CONFIG.Ragebot.FOVRadius end, function(v)
    CONFIG.Ragebot.FOVRadius = v
end)
slider("Max distance (0=inf)", 0, 2000, 25, function() return CONFIG.Ragebot.MaxDistance end, function(v)
    CONFIG.Ragebot.MaxDistance = v
end)
slider("Shoot delay (s)", 0.01, 0.5, 0.01, function() return CONFIG.Ragebot.ShootDelay end, function(v)
    CONFIG.Ragebot.ShootDelay = v
end, function(v) return string.format("%.2f", v) end)
toggle("Wall check", function() return CONFIG.Ragebot.WallCheck end, function(v)
    CONFIG.Ragebot.WallCheck = v
end)
toggle("Team check", function() return CONFIG.Ragebot.TeamCheck end, function(v)
    CONFIG.Ragebot.TeamCheck = v
end)
toggle("Prediction (melee)", function() return CONFIG.Ragebot.Prediction end, function(v)
    CONFIG.Ragebot.Prediction = v
end)
toggle("Rapid fire", function() return CONFIG.Ragebot.RapidFire end, function(v)
    CONFIG.Ragebot.RapidFire = v
end)
slider("Shoot attempts", 1, 6, 1, function() return CONFIG.Ragebot.ShootAttempts end, function(v)
    CONFIG.Ragebot.ShootAttempts = v
end)
cycle("Target priority", { "Cursor", "Health", "Distance" }, function() return CONFIG.Ragebot.TargetPriority end, function(v)
    CONFIG.Ragebot.TargetPriority = v
end)
toggle("Prioritize voided enemies", function() return CONFIG.Ragebot.AutoPriorityVoided end, function(v)
    CONFIG.Ragebot.AutoPriorityVoided = v
end)
section("Void spam")
toggle("Void spam cycle", function() return CONFIG.Ragebot.VoidSpam end, function(v)
    CONFIG.Ragebot.VoidSpam = v
end)
toggle("Void on reload/empty", function() return CONFIG.Ragebot.VoidOnReload end, function(v)
    CONFIG.Ragebot.VoidOnReload = v
end)
slider("Hide time (s)", 0.05, 2, 0.05, function() return CONFIG.Ragebot.VoidHide end, function(v)
    CONFIG.Ragebot.VoidHide = v
end, function(v) return string.format("%.2f", v) end)
slider("Attack time (s)", 0.05, 2, 0.05, function() return CONFIG.Ragebot.VoidAttack end, function(v)
    CONFIG.Ragebot.VoidAttack = v
end, function(v) return string.format("%.2f", v) end)
section("Fake pos")
toggle("Fake pos on shot", function() return CONFIG.Ragebot.FakePos end, function(v)
    CONFIG.Ragebot.FakePos = v
end)
slider("Fake depth (studs)", 1, 18, 1, function() return CONFIG.Ragebot.FakePosY end, function(v)
    CONFIG.Ragebot.FakePosY = v
end)
slider("Fake hold (s)", 0.05, 1, 0.05, function() return CONFIG.Ragebot.FakePosHold end, function(v)
    CONFIG.Ragebot.FakePosHold = v
end, function(v) return string.format("%.2f", v) end)

addTab("Anti Aim")
section("Camera spoof")
toggle("Enabled", function() return CONFIG.AntiAim.Enabled end, function(v)
    CONFIG.AntiAim.Enabled = v
    local ok, err = AntiAim.setEnabled(v)
    if v then
        if ok then
            notify("Anti aim on", "good")
        else
            CONFIG.AntiAim.Enabled = false
            notify("Anti aim unavailable: " .. tostring(err), "bad")
            refreshAll()
        end
    else
        notify("Anti aim off")
        AntiAim.setEnabled(false)
    end
end)
cycle("Pitch", { "disabled", "offset", "random", "look up", "look down", "custom" },
    function() return CONFIG.AntiAim.Pitch end,
    function(v) CONFIG.AntiAim.Pitch = v end)
cycle("Yaw", { "disabled", "offset", "backwards", "random", "custom" },
    function() return CONFIG.AntiAim.Yaw end,
    function(v) CONFIG.AntiAim.Yaw = v end)
slider("Custom pitch (deg)", -180, 180, 5, function() return CONFIG.AntiAim.CustomPitch end, function(v)
    CONFIG.AntiAim.CustomPitch = v
end)
slider("Custom yaw (deg)", -180, 180, 5, function() return CONFIG.AntiAim.CustomYaw end, function(v)
    CONFIG.AntiAim.CustomYaw = v
end)
note("Hooks Utility.EncodeCameraRotation so pitch/yaw sent to the server can differ from what you see. Effectiveness depends on Rivals replication and your executor.")
section("Underground")
toggle("Floor hide", function() return CONFIG.AntiAim.FloorHide end, function(v)
    AntiAim.setFloorHide(v)
    notify(v and "Floor hide on" or "Floor hide off")
end)
toggle("Floor hide require aim key", function() return CONFIG.AntiAim.FloorHideRequireKey end, function(v)
    CONFIG.AntiAim.FloorHideRequireKey = v
end)
slider("Depth (studs)", 1, 20, 0.5, function() return CONFIG.AntiAim.FloorHideDepth end, function(v)
    CONFIG.AntiAim.FloorHideDepth = v
end, function(v) return string.format("%.1f", v) end)
note("Pushes your HRP down and pitches into the floor (UE-style underground). Disabled automatically while Ragebot is driving your CFrame.")

addTab("Silent")
if not canHook then
    note("This environment has no hookmetamethod / getnamecallmethod / checkcaller, so silent aim is unavailable here.")
end
section("Silent aim")
toggle("Enabled", function() return CONFIG.Silent.Enabled end, function(v)
    CONFIG.Silent.Enabled = v
    if v and not canHook then notify("Needs an executor with hookmetamethod", "bad") end
end)
toggle("Require aim key", function() return CONFIG.Silent.RequireKey end, function(v) CONFIG.Silent.RequireKey = v end)
cycle("Target part", { "Head", "UpperTorso", "HumanoidRootPart" }, function() return CONFIG.Silent.Part end, function(v) CONFIG.Silent.Part = v end)
cycle("Target priority", { "Cursor", "Health", "Distance" }, function() return CONFIG.Silent.Priority end, function(v) CONFIG.Silent.Priority = v end)
slider("FOV radius", 20, 600, 5, function() return CONFIG.Silent.FOV end, function(v) CONFIG.Silent.FOV = v end)
slider("Hit chance %", 1, 100, 1, function() return CONFIG.Silent.HitChance end, function(v) CONFIG.Silent.HitChance = v end)
slider("Prediction (lead, sec)", 0, 0.3, 0.01,
    function() return CONFIG.Silent.Prediction end, function(v) CONFIG.Silent.Prediction = v end,
    function(v) return string.format("%.2f", v) end)
toggle("Wall check", function() return CONFIG.Silent.WallCheck end, function(v) CONFIG.Silent.WallCheck = v end)
section("Redirect")
toggle("Mouse.Hit / Target", function() return CONFIG.Silent.Mouse end,   function(v) CONFIG.Silent.Mouse = v end)
toggle("Workspace raycasts", function() return CONFIG.Silent.Raycast end, function(v) CONFIG.Silent.Raycast = v end)
toggle("Camera rays",        function() return CONFIG.Silent.Rays end,    function(v) CONFIG.Silent.Rays = v end)
note("Games differ in how they aim shots. If one hook does nothing, try another. \"Require aim key\" reuses the key bound under Aim > Aim key, whether or not the camera aimbot itself is enabled. A game that sends a client-chosen aim position over a remote needs a hook written for that game.")
section("FOV ring")
toggle("Show ring", function() return CONFIG.Silent.ShowFOV end, function(v) CONFIG.Silent.ShowFOV = v end)
color("Ring color", CONFIG.Silent.FOVColor)

addTab("Trigger")
if not hasClickSim then
    note("This environment has no mouse1click (or mouse1press/mouse1release), so the triggerbot can't simulate a click here.")
end
section("Triggerbot")
toggle("Enabled", function() return CONFIG.Trigger.Enabled end, function(v)
    CONFIG.Trigger.Enabled = v
    if v and not hasClickSim then notify("Needs an executor with mouse1click", "bad") end
end)
toggle("Require aim key", function() return CONFIG.Trigger.RequireKey end, function(v) CONFIG.Trigger.RequireKey = v end)
cycle("Crosshair source", { "Camera", "Mouse" }, function() return CONFIG.Trigger.Source end, function(v) CONFIG.Trigger.Source = v end)
cycle("Require part", { "Any", "Head", "UpperTorso", "HumanoidRootPart" }, function() return CONFIG.Trigger.Part end, function(v) CONFIG.Trigger.Part = v end)
section("Scope")
toggle("Only when fully scoped", function() return CONFIG.Trigger.ScopeCheck end, function(v) CONFIG.Trigger.ScopeCheck = v end)
cycle("Detection", { "FOV", "Key" }, function() return CONFIG.Trigger.ScopeMode end, function(v) CONFIG.Trigger.ScopeMode = v end)
slider("Scoped FOV (max)", 5, 120, 1, function() return CONFIG.Trigger.ScopeFOV end, function(v) CONFIG.Trigger.ScopeFOV = v end)
button("Calibrate (scope in, 3s)", function()
    notify("Close the menu and scope in - sampling in 3s")
    task.delay(3, function()
        local f = workspace.CurrentCamera.FieldOfView
        CONFIG.Trigger.ScopeFOV = math.clamp(math.floor(f + 2), 5, 120)
        refreshAll()
        notify(string.format("Scoped FOV set to %d", CONFIG.Trigger.ScopeFOV), "good")
    end)
end)
bind("Scope key", function() return CONFIG.Trigger.ScopeKey end, function(v) CONFIG.Trigger.ScopeKey = v end)
slider("Scope-in delay (ms)", 0, 600, 10, function() return CONFIG.Trigger.ScopeDelay end, function(v) CONFIG.Trigger.ScopeDelay = v end)
note("Scope gating is OFF by default: with it on and no scope calibrated, the triggerbot never fires while unscoped. Turn it on only for scoped weapons. FOV detection counts you as scoped once camera FOV is at or below the threshold and has stopped changing. Press Calibrate, close the menu, and scope in; it samples the live FOV and sets the threshold just above it. For games whose scope doesn't change camera FOV, switch Detection to Key.")
section("Timing")
slider("Cooldown (ms)", 0, 500, 10, function() return CONFIG.Trigger.Cooldown end, function(v) CONFIG.Trigger.Cooldown = v end)
slider("Random jitter (ms)", 0, 200, 10, function() return CONFIG.Trigger.Jitter end, function(v) CONFIG.Trigger.Jitter = v end)
note("\"Camera\" fires when your crosshair (screen center) sits directly on an enemy - right for games with a locked, centered crosshair. \"Mouse\" checks the cursor position instead, for games where the cursor itself aims. \"Require aim key\" reuses the key bound under Aim > Aim key. The triggerbot stays idle while the menu is open.")

addTab("Cosmetics")
local cosNote = note("Cosmetics: loading...")
section("Unlock all")
toggle("Unlock all cosmetics", function() return CONFIG.Cosmetics.UnlockAll end, function(v)
    CONFIG.Cosmetics.UnlockAll = v
    if v and not Cos.ready then
        if Cos.loading then
            notify("Cosmetics still loading - will apply when ready")
        else
            notify("Cosmetics unavailable: " .. tostring(Cos.err), "bad")
        end
        return
    end
    Cos.sync()
end)
-- skin changer: built inside its own function so it adds no top-level locals
;(function()
    local NONE = "NONE_COSMETIC"
    local ALL = "All weapons"
    local LIMIT = 120
    local weapon, kind = ALL, "Wrap"
    local inverted, picking, query = false, false, ""
    local render

    section("Skin changer")
    local weaponBtn = rowButton("Weapon:  " .. ALL)
    local heldBtn = rowButton("Use held weapon")
    local typeBtn = rowButton("Type:  " .. kind)
    local invertBtn = rowButton("Inverted wrap:  off")
    local search = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = ROW, BackgroundTransparency = GLASS,
        BorderSizePixel = 0, Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false,
        Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = TEXT, PlaceholderColor3 = DIM,
        LayoutOrder = nextOrder(),
    }, current)
    corner(search)
    refreshers[#refreshers + 1] = function()
        search.BackgroundColor3 = ROW
        search.BackgroundTransparency = GLASS
        search.TextColor3 = TEXT
        search.PlaceholderColor3 = DIM
    end
    local info = note("")
    local grid = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = nextOrder(),
    }, current)
    new("UIGridLayout", {
        CellSize = UDim2.fromOffset(88, 96), CellPadding = UDim2.fromOffset(6, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, grid)

    local function tile(index, text, image, selected, onClick)
        local b = new("TextButton", {
            BackgroundColor3 = selected and accent() or ROW, BackgroundTransparency = selected and 0.35 or GLASS,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = index,
        }, grid)
        corner(b)
        if image then
            new("ImageLabel", {
                Name = "ESP_Preview", Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(64, 58),
                BackgroundTransparency = 1, Image = tostring(image), ScaleType = Enum.ScaleType.Fit,
            }, b)
        end
        new("TextLabel", {
            Position = image and UDim2.fromOffset(3, 63) or UDim2.fromOffset(3, 3),
            Size = image and UDim2.new(1, -6, 0, 30) or UDim2.new(1, -6, 1, -6),
            BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamMedium, TextSize = 11,
            TextColor3 = TEXT, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
        }, b)
        b.MouseButton1Click:Connect(function()
            playClick(1.1)
            onClick()
        end)
    end

    local function choose(value)
        if not Cos.ready then return notify("Cosmetics not ready", "bad") end
        if not CONFIG.Cosmetics.UnlockAll then
            CONFIG.Cosmetics.UnlockAll = true
            refreshAll()
        end
        Cos.sync()
        Cos.choose(weapon ~= ALL and weapon or nil, kind, value, inverted)
        render()
    end

    render = function()
        for _, c in ipairs(grid:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
        weaponBtn.Text = "  Weapon:  " .. weapon .. (picking and "  (pick below)" or "")
        typeBtn.Text = "  Type:  " .. kind
        invertBtn.Visible = kind == "Wrap" and not picking
        invertBtn.Text = "  Inverted wrap:  " .. (inverted and "on" or "off")
        if not Cos.ready then
            info.Text = Cos.loading and "Loading catalog..." or "Catalog unavailable."
            return
        end
        local q = query:lower()
        local function matchesQuery(text) return q == "" or text:lower():find(q, 1, true) ~= nil end

        if picking then
            info.Text = "Choose a weapon."
            local names = Cos.weapons()
            table.insert(names, 1, ALL)
            for i, name in ipairs(names) do
                if matchesQuery(name) then
                    tile(i, name, nil, name == weapon, function()
                        weapon, picking = name, false
                        if name ~= ALL then
                            inverted = select(2, Cos.choice(name, "Wrap"))
                        end
                        search.Text = ""
                        render()
                    end)
                end
            end
            return
        end

        if weapon == ALL and kind == "Skin" then
            info.Text = "Skins belong to one weapon: pick a weapon first."
            return
        end
        local chosen = weapon ~= ALL and Cos.choice(weapon, kind) or nil
        tile(1, "Real (unchanged)", nil, weapon ~= ALL and chosen == nil, function() choose(nil) end)
        tile(2, "None", nil, chosen == NONE, function() choose(NONE) end)
        local shown, total = 0, 0
        for _, o in ipairs(Cos.options(weapon ~= ALL and weapon or nil, kind)) do
            if matchesQuery(o.Name) then
                total = total + 1
                if shown < LIMIT then
                    shown = shown + 1
                    tile(shown + 2, o.Name, o.Image, chosen == o.Name, function() choose(o.Name) end)
                end
            end
        end
        info.Text = total > shown and string.format("Showing %d of %d - search to narrow it down.", shown, total)
            or string.format("%d available.", total)
    end

    weaponBtn.MouseButton1Click:Connect(function()
        picking = not picking
        playClick(1)
        search.Text = ""
        render()
    end)
    heldBtn.MouseButton1Click:Connect(function()
        playClick(1)
        local held = Cos.ready and Cos.heldWeapon()
        if not held then return notify("No held weapon found", "bad") end
        weapon, picking = held, false
        inverted = select(2, Cos.choice(held, "Wrap"))
        search.Text = ""
        render()
    end)
    typeBtn.MouseButton1Click:Connect(function()
        local types = { "Skin", "Wrap", "Charm", "Finisher" }
        kind = types[table.find(types, kind) % #types + 1]
        picking = false
        playClick(1.1)
        search.Text = ""
        render()
    end)
    invertBtn.MouseButton1Click:Connect(function()
        inverted = not inverted
        playClick(1.1)
        local chosen = weapon ~= ALL and Cos.choice(weapon, "Wrap")
        if chosen then choose(chosen) else render() end
    end)
    search:GetPropertyChangedSignal("Text"):Connect(function()
        if search.Text == query then return end
        query = search.Text
        render()
    end)
    Cos.menuRefresh = render
    render()
end)()

section("Types to unlock")
for _, t in ipairs({ "Skin", "Wrap", "Charm", "Finisher", "Emote" }) do
    toggle(t .. "s", function() return CONFIG.Cosmetics.Types[t] end, function(v)
        CONFIG.Cosmetics.Types[t] = v
        Cos.rebuild()
        Cos.menuRefresh()
    end)
end
-- the rarity list depends on the game's library, which loads asynchronously:
-- reserve layout slots here and fill them in once Cos.init finishes
local rarityPage, rarityBase = current, order
order = order + 24
section("Loadout")
button("Clear local equips", function()
    Cos.clearSel()
    Cos.menuRefresh()
    notify("Local equips cleared")
end)
note("Turn on Unlock all, open the in-game Equipment screen and equip as normal. Equips made while it is on are local only (the server never sees them), so other players see your real loadout. Emotes play locally when you use a wheel slot. Finishers play locally only when you are the killer. Changing Types or Rarities re-filters what shows as owned; anything you really own stays owned.")
refreshers[#refreshers + 1] = function() Cos.sync() end

Cos.onDone = function()
    if not Cos.ready then
        cosNote.Text = "Cosmetics unavailable here: " .. tostring(Cos.err)
        if Cos.menuRefresh then Cos.menuRefresh() end
        return
    end
    cosNote.Visible = false
    if #Cos.rarities > 0 then
        local savedOrder, savedCur = order, current
        order, current = rarityBase, rarityPage
        section("Rarities to unlock")
        for _, r in ipairs(Cos.rarities) do
            toggle(r, function() return CONFIG.Cosmetics.Rarities[r] ~= false end, function(v)
                CONFIG.Cosmetics.Rarities[r] = v
                Cos.rebuild()
                Cos.menuRefresh()
            end)
        end
        order, current = savedOrder, savedCur
    end
    refreshAll() -- paints the new toggles and applies Unlock all if it was already on
    if Cos.menuRefresh then Cos.menuRefresh() end
end

addTab("Movement")
section("Speed")
toggle("WalkSpeed", function() return CONFIG.Movement.WalkSpeed.Enabled end, function(v)
    CONFIG.Movement.WalkSpeed.Enabled = v
    Movement:updateWalkSpeed()
end)
slider("WS multiplier", 1, 10, 0.5, function() return CONFIG.Movement.WalkSpeed.Speed end, function(v)
    CONFIG.Movement.WalkSpeed.Speed = v
    Movement:updateWalkSpeed()
end)
toggle("JumpPower", function() return CONFIG.Movement.JumpPower.Enabled end, function(v)
    CONFIG.Movement.JumpPower.Enabled = v
    Movement:updateJumpPower()
end)
slider("JP multiplier", 1, 10, 0.5, function() return CONFIG.Movement.JumpPower.Speed end, function(v)
    CONFIG.Movement.JumpPower.Speed = v
    Movement:updateJumpPower()
end)
section("Advanced")
toggle("Flight", function() return CONFIG.Movement.Flight.Enabled end, function(v)
    CONFIG.Movement.Flight.Enabled = v
    Movement:updateFlight()
end)
slider("Flight speed", 10, 500, 10, function() return CONFIG.Movement.Flight.Speed end, function(v)
    CONFIG.Movement.Flight.Speed = v
end)
toggle("Noclip", function() return CONFIG.Movement.Noclip.Enabled end, function(v)
    CONFIG.Movement.Noclip.Enabled = v
    Movement:updateNoclip()
end)
toggle("AutoStrafe", function() return CONFIG.Movement.AutoStrafe.Enabled end, function(v)
    CONFIG.Movement.AutoStrafe.Enabled = v
end)
slider("Strafe speed", 10, 200, 5, function() return CONFIG.Movement.AutoStrafe.Speed end, function(v)
    CONFIG.Movement.AutoStrafe.Speed = v
end)
toggle("LongJump", function() return CONFIG.Movement.LongJump.Enabled end, function(v)
    CONFIG.Movement.LongJump.Enabled = v
end)
slider("LJ force", 10, 200, 5, function() return CONFIG.Movement.LongJump.Force end, function(v)
    CONFIG.Movement.LongJump.Force = v
end)
slider("LJ upward velocity", 5, 100, 5, function() return CONFIG.Movement.LongJump.UpwardVelocity end, function(v)
    CONFIG.Movement.LongJump.UpwardVelocity = v
end)
note("Flight: WASD + Space/LShift. AutoStrafe: A/D in midair. LongJump: impulse on jump. All movement features route through AC Bypass when active.")

section("Movement recorder")
toggle("Recorder enabled", function() return CONFIG.MovementRecorder.Enabled end, function(v) CONFIG.MovementRecorder.Enabled = v end)
toggle("Hide recorder notifications", function() return CONFIG.MovementRecorder.HideNotifications end, function(v) CONFIG.MovementRecorder.HideNotifications = v end)
slider("Sample rate (/s)", 5, 120, 5, function() return CONFIG.MovementRecorder.SampleRate end, function(v) CONFIG.MovementRecorder.SampleRate = v end)
bind("Record key", function() return CONFIG.MovementRecorder.RecordKey end, function(v) CONFIG.MovementRecorder.RecordKey = v end)
bind("Replay key", function() return CONFIG.MovementRecorder.ReplayKey end, function(v) CONFIG.MovementRecorder.ReplayKey = v end)
button("Start / stop recording", function()
    if not CONFIG.MovementRecorder.Enabled then notify("Enable the recorder first", "bad") return end
    MoveRec:toggleRecord()
end)
toggle("Loop replay", function() return CONFIG.MovementRecorder.Loop end, function(v) CONFIG.MovementRecorder.Loop = v end)

section("Playback alignment")
slider("Look align speed", 45, 720, 5, function() return CONFIG.MovementRecorder.LookAlignSpeed end, function(v) CONFIG.MovementRecorder.LookAlignSpeed = v end)
slider("Look smoothness", 0, 100, 1, function() return CONFIG.MovementRecorder.LookSmoothing end, function(v) CONFIG.MovementRecorder.LookSmoothing = v end)
slider("Align snap distance", 0.1, 5, 0.1, function() return CONFIG.MovementRecorder.AlignSnapDistance end, function(v) CONFIG.MovementRecorder.AlignSnapDistance = v end,
    function(v) return string.format("%.1f", v) end)

section("Recording library")
;(function()
    -- cycle() keeps a reference to this table, so refilling it in place makes the
    -- selector live without needing a dynamic dropdown widget.
    local recNames = { "(none)" }
    local selected = "(none)"
    local saveName = "my route"

    local function refreshNames()
        local names = MoveRec:getRecordingNames(MoveRec.mapKey())
        table.clear(recNames)
        if #names == 0 then
            recNames[1] = "(none)"
        else
            for i, n in ipairs(names) do recNames[i] = n end
        end
        if not table.find(recNames, selected) then selected = recNames[1] end
    end
    refreshNames()

    textbox("Recording name", function() return saveName end, function(v) saveName = v end, "my route")
    button("Save / overwrite recording", function()
        MoveRec:saveRecording(saveName)
        refreshNames()
        refreshAll()
    end)
    cycle("Selected", recNames, function() return selected end, function(v) selected = v end)
    button("Refresh library", function()
        refreshNames()
        refreshAll()
        notify(string.format("%d recording(s) on %s", #MoveRec:getRecordingNames(MoveRec.mapKey()), MoveRec.mapKey()))
    end)
    button("Replay / stop selected", function()
        if selected == "(none)" then notify("No recording selected", "bad") return end
        MoveRec:toggleReplay(selected)
    end)
    button("Delete selected", function()
        if selected == "(none)" then return end
        MoveRec:deleteRecording(selected)
        refreshNames()
        refreshAll()
    end)
end)()
note("Recordings are grouped by map and saved to deathware_recordings.json when the executor has file IO, otherwise they last the session. Replay writes go through the AC bypass, and the camera turns onto the route's opening angle before it starts moving. Loop replays until you stop it.")

addTab("Weapon Mods")
section("Animation")
toggle("No shoot animation", function() return CONFIG.ItemModifiers.NoShootAnimation end, function(v)
    CONFIG.ItemModifiers.NoShootAnimation = v; ItemModifiers:update()
end)
toggle("No sprint animation", function() return CONFIG.ItemModifiers.NoSprintAnimation end, function(v)
    CONFIG.ItemModifiers.NoSprintAnimation = v; ItemModifiers:update()
end)
toggle("No equip animation", function() return CONFIG.ItemModifiers.NoEquipAnimation end, function(v)
    CONFIG.ItemModifiers.NoEquipAnimation = v; ItemModifiers:update()
end)
toggle("No reload animation", function() return CONFIG.ItemModifiers.NoReloadAnimation end, function(v)
    CONFIG.ItemModifiers.NoReloadAnimation = v; ItemModifiers:update()
end)

section("Camera")
toggle("No camera shake", function() return CONFIG.ItemModifiers.NoCameraShake end, function(v)
    CONFIG.ItemModifiers.NoCameraShake = v; ItemModifiers:update()
end)
toggle("No camera sway", function() return CONFIG.ItemModifiers.NoCameraSway end, function(v)
    CONFIG.ItemModifiers.NoCameraSway = v; ItemModifiers:update()
end)
toggle("No motion / headbob", function() return CONFIG.ItemModifiers.NoMotion end, function(v)
    CONFIG.ItemModifiers.NoMotion = v; ItemModifiers:update()
end)

section("Weapon")
toggle("No spread", function() return CONFIG.ItemModifiers.NoSpread end, function(v)
    CONFIG.ItemModifiers.NoSpread = v; ItemModifiers:update()
end)
toggle("Full auto", function() return CONFIG.ItemModifiers.FullAuto end, function(v)
    CONFIG.ItemModifiers.FullAuto = v; ItemModifiers:update()
end)
toggle("Fast shoot", function() return CONFIG.ItemModifiers.FastShoot end, function(v)
    CONFIG.ItemModifiers.FastShoot = v; ItemModifiers:update()
end)
toggle("Fast projectile", function() return CONFIG.ItemModifiers.FastProjectile end, function(v)
    CONFIG.ItemModifiers.FastProjectile = v; ItemModifiers:update()
end)

section("Recoil")
toggle("Recoil modifier", function() return CONFIG.ItemModifiers.Recoil.Enabled end, function(v)
    CONFIG.ItemModifiers.Recoil.Enabled = v; ItemModifiers:update()
end)
slider("Recoil %", 0, 100, 1, function() return CONFIG.ItemModifiers.Recoil.Percentage end, function(v)
    CONFIG.ItemModifiers.Recoil.Percentage = v
end)

section("Cooldowns")
toggle("Fire cooldown mod", function() return CONFIG.ItemModifiers.FireCooldown.Enabled end, function(v)
    CONFIG.ItemModifiers.FireCooldown.Enabled = v; ItemModifiers:update()
end)
slider("Fire cooldown %", 1, 100, 1, function() return CONFIG.ItemModifiers.FireCooldown.Percentage end, function(v)
    CONFIG.ItemModifiers.FireCooldown.Percentage = v
end)
toggle("Aim speed mod", function() return CONFIG.ItemModifiers.AimSpeed.Enabled end, function(v)
    CONFIG.ItemModifiers.AimSpeed.Enabled = v; ItemModifiers:update()
end)
slider("Aim speed %", 100, 1000, 10, function() return CONFIG.ItemModifiers.AimSpeed.Percentage end, function(v)
    CONFIG.ItemModifiers.AimSpeed.Percentage = v
end)
toggle("Melee cooldown mod", function() return CONFIG.ItemModifiers.MeleeCooldown.Enabled end, function(v)
    CONFIG.ItemModifiers.MeleeCooldown.Enabled = v; ItemModifiers:update()
end)
slider("Melee cooldown %", 1, 100, 1, function() return CONFIG.ItemModifiers.MeleeCooldown.Percentage end, function(v)
    CONFIG.ItemModifiers.MeleeCooldown.Percentage = v
end)
toggle("Dash cooldown mod", function() return CONFIG.ItemModifiers.DashCooldown.Enabled end, function(v)
    CONFIG.ItemModifiers.DashCooldown.Enabled = v; ItemModifiers:update()
end)
slider("Dash cooldown %", 1, 100, 1, function() return CONFIG.ItemModifiers.DashCooldown.Percentage end, function(v)
    CONFIG.ItemModifiers.DashCooldown.Percentage = v
end)
toggle("Fire rate mod", function() return CONFIG.ItemModifiers.FireRate.Enabled end, function(v)
    CONFIG.ItemModifiers.FireRate.Enabled = v; ItemModifiers:update()
end)
slider("Fire rate %", 10, 500, 5, function() return CONFIG.ItemModifiers.FireRate.Percentage end, function(v)
    CONFIG.ItemModifiers.FireRate.Percentage = v
end)

section("Melee / Utility")
toggle("Extend melee range", function() return CONFIG.ItemModifiers.ExtendMeleeRange.Enabled end, function(v)
    CONFIG.ItemModifiers.ExtendMeleeRange.Enabled = v; ItemModifiers:update()
end)
slider("Melee range", 1, 50, 1, function() return CONFIG.ItemModifiers.ExtendMeleeRange.Range end, function(v)
    CONFIG.ItemModifiers.ExtendMeleeRange.Range = v
end)
toggle("Always backstab", function() return CONFIG.ItemModifiers.AlwaysBackstab end, function(v)
    CONFIG.ItemModifiers.AlwaysBackstab = v; ItemModifiers:update()
end)
toggle("Infinite double jumps", function() return CONFIG.ItemModifiers.InfiniteDoubleJumps end, function(v)
    CONFIG.ItemModifiers.InfiniteDoubleJumps = v; ItemModifiers:update()
end)
note("All modifiers work via metamethod hooks on game internals. Cooldown sliders are percentages of original values (lower = faster). Recoil 0% = no recoil. Aim speed 300% = 3x faster ADS.")

addTab("Chams")
section("Player chams")
toggle("Player chams", function() return CONFIG.Chams.Player.Enabled end, function(v)
    CONFIG.Chams.Player.Enabled = v
    if not v then EnhancedChams:clearAll() end
end)
dropdown("Mode", {"Legacy", "PerPart", "Glow"}, function() return CONFIG.Chams.Player.Mode end, function(v)
    EnhancedChams:clearAll()
    CONFIG.Chams.Player.Mode = v
end)
color("Fill color", CONFIG.Chams.Player.FillColor)
slider("Fill transparency", 0, 1, 0.05, function() return CONFIG.Chams.Player.FillTransparency end, function(v)
    CONFIG.Chams.Player.FillTransparency = v
end)
color("Outline color", CONFIG.Chams.Player.OutlineColor)
slider("Outline transparency", 0, 1, 0.05, function() return CONFIG.Chams.Player.OutlineTransparency end, function(v)
    CONFIG.Chams.Player.OutlineTransparency = v
end)
toggle("Glow overlay", function() return CONFIG.Chams.Player.GlowEnabled end, function(v)
    CONFIG.Chams.Player.GlowEnabled = v
end)
color("Glow color", CONFIG.Chams.Player.GlowColor)

section("Viewmodel highlight")
toggle("Arms highlight", function() return CONFIG.Chams.Viewmodel.Arms.Enabled end, function(v)
    CONFIG.Chams.Viewmodel.Arms.Enabled = v
end)
color("Arms fill", CONFIG.Chams.Viewmodel.Arms.FillColor)
slider("Arms fill alpha", 0, 1, 0.05, function() return CONFIG.Chams.Viewmodel.Arms.FillTransparency end, function(v)
    CONFIG.Chams.Viewmodel.Arms.FillTransparency = v
end)
color("Arms outline", CONFIG.Chams.Viewmodel.Arms.OutlineColor)
toggle("Item highlight", function() return CONFIG.Chams.Viewmodel.Item.Enabled end, function(v)
    CONFIG.Chams.Viewmodel.Item.Enabled = v
end)
color("Item fill", CONFIG.Chams.Viewmodel.Item.FillColor)
slider("Item fill alpha", 0, 1, 0.05, function() return CONFIG.Chams.Viewmodel.Item.FillTransparency end, function(v)
    CONFIG.Chams.Viewmodel.Item.FillTransparency = v
end)
color("Item outline", CONFIG.Chams.Viewmodel.Item.OutlineColor)
dropdown("Arms mode", {"Highlight", "Wireframe", "Material"}, function() return CONFIG.Chams.Viewmodel.Arms.Mode end, function(v)
    CONFIG.Chams.Viewmodel.Arms.Mode = v
end)
dropdown("Item mode", {"Highlight", "Wireframe", "Material"}, function() return CONFIG.Chams.Viewmodel.Item.Mode end, function(v)
    CONFIG.Chams.Viewmodel.Item.Mode = v
end)
dropdown("Arms material", {"ForceField", "Neon", "Glass", "SmoothPlastic", "Ghost"}, function() return CONFIG.Chams.Viewmodel.Arms.Material end, function(v)
    CONFIG.Chams.Viewmodel.Arms.Material = v
end)
dropdown("Item material", {"ForceField", "Neon", "Glass", "SmoothPlastic", "Ghost"}, function() return CONFIG.Chams.Viewmodel.Item.Material end, function(v)
    CONFIG.Chams.Viewmodel.Item.Material = v
end)
color("Arms material color", CONFIG.Chams.Viewmodel.Arms.MaterialColor)
color("Item material color", CONFIG.Chams.Viewmodel.Item.MaterialColor)

section("Viewmodel offset")
toggle("VM offset", function() return CONFIG.ViewModelOffset.Enabled end, function(v)
    CONFIG.ViewModelOffset.Enabled = v; ViewModelOffsetMod:update()
end)
slider("X", -5, 5, 0.1, function() return CONFIG.ViewModelOffset.X end, function(v) CONFIG.ViewModelOffset.X = v end)
slider("Y", -5, 5, 0.1, function() return CONFIG.ViewModelOffset.Y end, function(v) CONFIG.ViewModelOffset.Y = v end)
slider("Z", -5, 5, 0.1, function() return CONFIG.ViewModelOffset.Z end, function(v) CONFIG.ViewModelOffset.Z = v end)
slider("Pitch", -45, 45, 1, function() return CONFIG.ViewModelOffset.Pitch end, function(v) CONFIG.ViewModelOffset.Pitch = v end)
slider("Yaw", -45, 45, 1, function() return CONFIG.ViewModelOffset.Yaw end, function(v) CONFIG.ViewModelOffset.Yaw = v end)
slider("Roll", -45, 45, 1, function() return CONFIG.ViewModelOffset.Roll end, function(v) CONFIG.ViewModelOffset.Roll = v end)
note("Legacy = Roblox Highlight (default). PerPart = BoxHandleAdornment per body part with separate inner/outline. Glow = PerPart + emissive glow overlay. Viewmodel modes: Highlight uses Roblox Highlight, Wireframe uses thin adornments, Material overrides part materials.")

addTab("Feedback")
section("Hit feedback")
toggle("Hit feedback", function() return CONFIG.PlayerHit.Enabled end, function(v)
    CONFIG.PlayerHit.Enabled = v
    if v then
        task.spawn(function()
            if not HitFeedback:install() then
                notify("Hitmarker hook unavailable -- join a match", "bad")
            end
        end)
    end
end)
toggle("Play hit sound", function() return CONFIG.PlayerHit.Sound.Enabled end, function(v) CONFIG.PlayerHit.Sound.Enabled = v end)
toggle("Mute game hit sound", function() return CONFIG.PlayerHit.Sound.DisableGameSound end, function(v) CONFIG.PlayerHit.Sound.DisableGameSound = v end)
textbox("Headshot sound", function() return CONFIG.PlayerHit.Sound.HeadId end, function(v) CONFIG.PlayerHit.Sound.HeadId = v end, "rbxassetid://...")
slider("Headshot volume", 0.1, 10, 0.1, function() return CONFIG.PlayerHit.Sound.HeadVolume end, function(v) CONFIG.PlayerHit.Sound.HeadVolume = v end,
    function(v) return string.format("%.1f", v) end)
slider("Headshot pitch", 0.1, 3, 0.1, function() return CONFIG.PlayerHit.Sound.HeadPitch end, function(v) CONFIG.PlayerHit.Sound.HeadPitch = v end,
    function(v) return string.format("%.1f", v) end)
textbox("Body hit sound", function() return CONFIG.PlayerHit.Sound.BodyId end, function(v) CONFIG.PlayerHit.Sound.BodyId = v end, "rbxassetid://...")
slider("Body volume", 0.1, 10, 0.1, function() return CONFIG.PlayerHit.Sound.BodyVolume end, function(v) CONFIG.PlayerHit.Sound.BodyVolume = v end,
    function(v) return string.format("%.1f", v) end)
slider("Body pitch", 0.1, 3, 0.1, function() return CONFIG.PlayerHit.Sound.BodyPitch end, function(v) CONFIG.PlayerHit.Sound.BodyPitch = v end,
    function(v) return string.format("%.1f", v) end)

section("Hit visuals")
toggle("Hit chams", function() return CONFIG.PlayerHit.Chams.Enabled end, function(v) CONFIG.PlayerHit.Chams.Enabled = v end)
color("Hit chams color", CONFIG.PlayerHit.Chams.Color)
slider("Hit chams alpha", 0, 1, 0.05, function() return CONFIG.PlayerHit.Chams.Transparency end, function(v) CONFIG.PlayerHit.Chams.Transparency = v end,
    function(v) return string.format("%.2f", v) end)
slider("Hit chams duration", 0.1, 3, 0.1, function() return CONFIG.PlayerHit.Chams.Duration end, function(v) CONFIG.PlayerHit.Chams.Duration = v end,
    function(v) return string.format("%.1f", v) end)
cycle("Hit chams material", HitFeedback.MATERIALS, function() return CONFIG.PlayerHit.Chams.Material end, function(v) CONFIG.PlayerHit.Chams.Material = v end)
toggle("Hit flash", function() return CONFIG.PlayerHit.Flash.Enabled end, function(v) CONFIG.PlayerHit.Flash.Enabled = v end)
color("Hit flash color", CONFIG.PlayerHit.Flash.Color)
slider("Hit flash duration", 0.1, 3, 0.1, function() return CONFIG.PlayerHit.Flash.Duration end, function(v) CONFIG.PlayerHit.Flash.Duration = v end,
    function(v) return string.format("%.1f", v) end)
toggle("Hit notification", function() return CONFIG.PlayerHit.Notification.Enabled end, function(v) CONFIG.PlayerHit.Notification.Enabled = v end)
textbox("Hit text", function() return CONFIG.PlayerHit.Notification.Text end, function(v) CONFIG.PlayerHit.Notification.Text = v end, "hit %DNAME%")

section("Elimination feedback")
toggle("Elimination feedback", function() return CONFIG.PlayerElimination.Enabled end, function(v)
    CONFIG.PlayerElimination.Enabled = v
    if v then task.spawn(function() HitFeedback:install() end) end
end)
toggle("Play elimination sound", function() return CONFIG.PlayerElimination.Sound.Enabled end, function(v) CONFIG.PlayerElimination.Sound.Enabled = v end)
textbox("Elimination sound", function() return CONFIG.PlayerElimination.Sound.Id end, function(v) CONFIG.PlayerElimination.Sound.Id = v end, "rbxassetid://...")
slider("Elimination volume", 0.1, 10, 0.1, function() return CONFIG.PlayerElimination.Sound.Volume end, function(v) CONFIG.PlayerElimination.Sound.Volume = v end,
    function(v) return string.format("%.1f", v) end)
slider("Elimination pitch", 0.1, 3, 0.1, function() return CONFIG.PlayerElimination.Sound.Pitch end, function(v) CONFIG.PlayerElimination.Sound.Pitch = v end,
    function(v) return string.format("%.1f", v) end)
toggle("Elimination chams", function() return CONFIG.PlayerElimination.Chams.Enabled end, function(v) CONFIG.PlayerElimination.Chams.Enabled = v end)
color("Elim chams color", CONFIG.PlayerElimination.Chams.Color)
slider("Elim chams duration", 0.1, 3, 0.1, function() return CONFIG.PlayerElimination.Chams.Duration end, function(v) CONFIG.PlayerElimination.Chams.Duration = v end,
    function(v) return string.format("%.1f", v) end)
cycle("Elim chams material", HitFeedback.MATERIALS, function() return CONFIG.PlayerElimination.Chams.Material end, function(v) CONFIG.PlayerElimination.Chams.Material = v end)
toggle("Elimination flash", function() return CONFIG.PlayerElimination.Flash.Enabled end, function(v) CONFIG.PlayerElimination.Flash.Enabled = v end)
color("Elim flash color", CONFIG.PlayerElimination.Flash.Color)
slider("Elim flash duration", 0.1, 3, 0.1, function() return CONFIG.PlayerElimination.Flash.Duration end, function(v) CONFIG.PlayerElimination.Flash.Duration = v end,
    function(v) return string.format("%.1f", v) end)
toggle("Elimination notification", function() return CONFIG.PlayerElimination.Notification.Enabled end, function(v) CONFIG.PlayerElimination.Notification.Enabled = v end)
textbox("Elimination text", function() return CONFIG.PlayerElimination.Notification.Text end, function(v) CONFIG.PlayerElimination.Notification.Text = v end, "eliminated %DNAME%")
slider("Kill window (s)", 0.1, 2, 0.1, function() return CONFIG.PlayerElimination.KillWindow end, function(v) CONFIG.PlayerElimination.KillWindow = v end,
    function(v) return string.format("%.1f", v) end)
note("Hits come from the game's own hitmarker call, so they only fire for your shots. Eliminations are that signal correlated with an enemy dying inside the kill window -- Rivals' real elimination event sits behind KHook's replicated-effect framework, so this is a correlation and a kill landed by someone else in that window can register. Text supports %NAME% and %DNAME%. Hide the stock hitmarker graphic under Player > Removables.")

section("Sound ESP")
toggle("Sound ESP", function() return CONFIG.SoundESP.Enabled end, function(v) CONFIG.SoundESP.Enabled = v end)
cycle("Sound source", { "Enemies", "All", "Team", "Self" }, function() return CONFIG.SoundESP.Source end, function(v) CONFIG.SoundESP.Source = v end)
toggle("Footsteps", function() return CONFIG.SoundESP.Types.Footsteps end, function(v) CONFIG.SoundESP.Types.Footsteps = v end)
toggle("Other sounds", function() return CONFIG.SoundESP.Types.Other end, function(v) CONFIG.SoundESP.Types.Other = v end)
slider("Minimum volume", 0, 1, 0.01, function() return CONFIG.SoundESP.MinVolume end, function(v) CONFIG.SoundESP.MinVolume = v end,
    function(v) return string.format("%.2f", v) end)
slider("Render distance", 50, 2000, 10, function() return CONFIG.SoundESP.Distance end, function(v) CONFIG.SoundESP.Distance = v end)
slider("Fade time (s)", 0.1, 3, 0.1, function() return CONFIG.SoundESP.FadeTime end, function(v) CONFIG.SoundESP.FadeTime = v end,
    function(v) return string.format("%.1f", v) end)
cycle("Footstep mode", { "Circle", "Origin" }, function() return CONFIG.SoundESP.Footsteps.Mode end, function(v) CONFIG.SoundESP.Footsteps.Mode = v end)
toggle("Footstep loudness color", function() return CONFIG.SoundESP.Footsteps.UseLoudnessColor end, function(v) CONFIG.SoundESP.Footsteps.UseLoudnessColor = v end)
color("Footstep color", CONFIG.SoundESP.Footsteps.Color)
cycle("Other mode", { "Circle", "Origin" }, function() return CONFIG.SoundESP.Other.Mode end, function(v) CONFIG.SoundESP.Other.Mode = v end)
toggle("Other loudness color", function() return CONFIG.SoundESP.Other.UseLoudnessColor end, function(v) CONFIG.SoundESP.Other.UseLoudnessColor = v end)
color("Other color", CONFIG.SoundESP.Other.Color)
note("Footstep classification is name-based (footstep/step/walk/run/land/jump on the Sound or its parent); anything else counts as Other. Circle mode expands the ring as it fades, Origin holds it at a fixed size. Loudness color runs green (quiet) to red (loud).")

addTab("World")
section("Camera")
toggle("Third person", function() return CONFIG.ThirdPerson.Enabled end, function(v)
    CONFIG.ThirdPerson.Enabled = v
    ThirdPersonCam:update()
end)
slider("TP offset X", -10, 10, 0.5, function() return CONFIG.ThirdPerson.X end, function(v)
    CONFIG.ThirdPerson.X = v
    ThirdPersonCam:update()
end)
slider("TP offset Y", -10, 10, 0.5, function() return CONFIG.ThirdPerson.Y end, function(v)
    CONFIG.ThirdPerson.Y = v
    ThirdPersonCam:update()
end)
slider("TP offset Z", 0, 20, 0.5, function() return CONFIG.ThirdPerson.Z end, function(v)
    CONFIG.ThirdPerson.Z = v
    ThirdPersonCam:update()
end)
toggle("Camera FOV override", function() return CONFIG.CameraFov.Enabled end, function(v)
    CONFIG.CameraFov.Enabled = v
    CameraFovMod:update()
end)
slider("FOV value", 30, 150, 1, function() return CONFIG.CameraFov.Value end, function(v)
    CONFIG.CameraFov.Value = v
end)
section("Display")
toggle("Stretched resolution", function() return CONFIG.StretchedRes.Enabled end, function(v)
    CONFIG.StretchedRes.Enabled = v
    StretchedRes:update()
end)
slider("Res X", 640, 3840, 10, function() return CONFIG.StretchedRes.X end, function(v)
    CONFIG.StretchedRes.X = v
    StretchedRes:update()
end)
slider("Res Y", 480, 2160, 10, function() return CONFIG.StretchedRes.Y end, function(v)
    CONFIG.StretchedRes.Y = v
    StretchedRes:update()
end)
section("Custom crosshair")
toggle("Enabled", function() return CONFIG.CustomCrosshair.Enabled end, function(v)
    CONFIG.CustomCrosshair.Enabled = v
    CustomCrosshair:update()
end)
slider("Length", 2, 40, 1, function() return CONFIG.CustomCrosshair.Length end, function(v)
    CONFIG.CustomCrosshair.Length = v
    CustomCrosshair:update()
end)
slider("Thickness", 1, 8, 1, function() return CONFIG.CustomCrosshair.Thickness end, function(v)
    CONFIG.CustomCrosshair.Thickness = v
    CustomCrosshair:update()
end)
slider("Gap", 0, 30, 1, function() return CONFIG.CustomCrosshair.Gap end, function(v)
    CONFIG.CustomCrosshair.Gap = v
    CustomCrosshair:update()
end)
color("Crosshair color", CONFIG.CustomCrosshair.Color)
toggle("Outline", function() return CONFIG.CustomCrosshair.OutlineEnabled end, function(v)
    CONFIG.CustomCrosshair.OutlineEnabled = v
    CustomCrosshair:update()
end)
color("Outline color", CONFIG.CustomCrosshair.OutlineColor)
toggle("Center dot", function() return CONFIG.CustomCrosshair.DotEnabled end, function(v)
    CONFIG.CustomCrosshair.DotEnabled = v
    CustomCrosshair:update()
end)
slider("Dot size", 1, 10, 1, function() return CONFIG.CustomCrosshair.DotSize end, function(v)
    CONFIG.CustomCrosshair.DotSize = v
    CustomCrosshair:update()
end)
slider("Rotation", 0, 45, 1, function() return CONFIG.CustomCrosshair.Rotation end, function(v)
    CONFIG.CustomCrosshair.Rotation = v
    CustomCrosshair:update()
end)
section("Removables")
toggle("No flashbang", function() return CONFIG.Removables.NoFlashbang end, function(v) CONFIG.Removables.NoFlashbang = v end)
toggle("No burn effect", function() return CONFIG.Removables.NoBurnEffect end, function(v) CONFIG.Removables.NoBurnEffect = v end)
toggle("No ADS vignette", function() return CONFIG.Removables.NoAdsVignette end, function(v) CONFIG.Removables.NoAdsVignette = v end)
toggle("No scope overlay", function() return CONFIG.Removables.NoScopeOverlay end, function(v) CONFIG.Removables.NoScopeOverlay = v end)
toggle("No scope reticle", function() return CONFIG.Removables.NoScopeReticle end, function(v) CONFIG.Removables.NoScopeReticle = v end)
toggle("No gun tracers", function() return CONFIG.Removables.NoGunTracers end, function(v) CONFIG.Removables.NoGunTracers = v end)
toggle("No muzzle flash", function() return CONFIG.Removables.NoMuzzleFlash end, function(v) CONFIG.Removables.NoMuzzleFlash = v end)
toggle("No hitmarker", function() return CONFIG.Removables.NoHitmarker end, function(v) CONFIG.Removables.NoHitmarker = v end)

addTab("Player")
section("Flickbot")
toggle("Enabled", function() return CONFIG.Flickbot.Enabled end, function(v) CONFIG.Flickbot.Enabled = v end)
slider("Cooldown (ms)", 50, 2000, 50, function() return CONFIG.Flickbot.Cooldown end, function(v)
    CONFIG.Flickbot.Cooldown = v
end)
slider("Flick duration (ms)", 10, 500, 10, function() return CONFIG.Flickbot.FlickDuration end, function(v)
    CONFIG.Flickbot.FlickDuration = v
end)
cycle("Hit part", { "Head", "UpperTorso", "HumanoidRootPart" }, function() return CONFIG.Flickbot.HitPart end, function(v)
    CONFIG.Flickbot.HitPart = v
end)
slider("FOV", 10, 360, 5, function() return CONFIG.Flickbot.FOV end, function(v) CONFIG.Flickbot.FOV = v end)
toggle("Team check", function() return CONFIG.Flickbot.TeamCheck end, function(v) CONFIG.Flickbot.TeamCheck = v end)
note("Flickbot: snaps camera to target, fires, snaps back. Operates independently from aimbot.")
section("Device spoof")
toggle("Enabled", function() return CONFIG.DeviceSpoof.Enabled end, function(v)
    CONFIG.DeviceSpoof.Enabled = v
    DeviceSpoofMod:update()
end)
cycle("Spoof type", { "VR", "Console", "Tablet", "Phone" }, function() return CONFIG.DeviceSpoof.SpoofType end, function(v)
    CONFIG.DeviceSpoof.SpoofType = v
    if CONFIG.DeviceSpoof.Enabled then DeviceSpoofMod:update() end
end)
section("Player spoofer")
note("Spoofs your stats/name to other players via attribute overrides.")
toggle("Spoof name", function() return CONFIG.PlayerSpoofer.LocalPlayer.Name.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Name.Enabled = v
    PlayerSpoofer:update()
end)
toggle("Spoof display name", function() return CONFIG.PlayerSpoofer.LocalPlayer.DisplayName.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.DisplayName.Enabled = v
    PlayerSpoofer:update()
end)
toggle("Spoof winstreak", function() return CONFIG.PlayerSpoofer.LocalPlayer.Winstreak.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Winstreak.Enabled = v
    PlayerSpoofer:update()
end)
slider("Winstreak value", 0, 9999, 1, function() return CONFIG.PlayerSpoofer.LocalPlayer.Winstreak.Value end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Winstreak.Value = v
    if CONFIG.PlayerSpoofer.LocalPlayer.Winstreak.Enabled then PlayerSpoofer:update() end
end)
toggle("Spoof level", function() return CONFIG.PlayerSpoofer.LocalPlayer.Level.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Level.Enabled = v
    PlayerSpoofer:update()
end)
slider("Level value", 0, 9999, 1, function() return CONFIG.PlayerSpoofer.LocalPlayer.Level.Value end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Level.Value = v
    if CONFIG.PlayerSpoofer.LocalPlayer.Level.Enabled then PlayerSpoofer:update() end
end)
toggle("Spoof wins", function() return CONFIG.PlayerSpoofer.LocalPlayer.Wins.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Wins.Enabled = v
    PlayerSpoofer:update()
end)
slider("Wins value", 0, 99999, 100, function() return CONFIG.PlayerSpoofer.LocalPlayer.Wins.Value end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Wins.Value = v
    if CONFIG.PlayerSpoofer.LocalPlayer.Wins.Enabled then PlayerSpoofer:update() end
end)
toggle("Spoof elo", function() return CONFIG.PlayerSpoofer.LocalPlayer.Elo.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Elo.Enabled = v
    PlayerSpoofer:update()
end)
slider("Elo value", 0, 5000, 50, function() return CONFIG.PlayerSpoofer.LocalPlayer.Elo.Value end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.Elo.Value = v
    if CONFIG.PlayerSpoofer.LocalPlayer.Elo.Enabled then PlayerSpoofer:update() end
end)
toggle("Spoof leaderboard rank", function() return CONFIG.PlayerSpoofer.LocalPlayer.LeaderboardRank.Enabled end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.LeaderboardRank.Enabled = v
    PlayerSpoofer:update()
end)
slider("Rank value", 1, 1000, 1, function() return CONFIG.PlayerSpoofer.LocalPlayer.LeaderboardRank.Value end, function(v)
    CONFIG.PlayerSpoofer.LocalPlayer.LeaderboardRank.Value = v
    if CONFIG.PlayerSpoofer.LocalPlayer.LeaderboardRank.Enabled then PlayerSpoofer:update() end
end)

addTab("Menu")
section("Appearance")
cycle("Menu style", { "Obsidian", "Liquid Glass", "Frosted", "Neon" }, function() return CONFIG.UI.Appearance end, function(v)
    CONFIG.UI.Appearance = v
    refreshAll()
    bgRebuild()
    if Cos.menuRefresh then Cos.menuRefresh() end
    if Configs.redraw then Configs.redraw() end
    setStatus("Style: " .. v)
end)
toggle("Backdrop blur", function() return CONFIG.UI.Blur end, function(v)
    CONFIG.UI.Blur = v
    syncBlur()
end)
slider("Panel transparency", 0, 0.9, 0.02, function() return CONFIG.UI.Transparency end, function(v)
    CONFIG.UI.Transparency = v
    applyChrome()
end)
slider("Interface scale", 0.7, 1.4, 0.05, function() return CONFIG.UI.Scale end, function(v)
    CONFIG.UI.Scale = v
    uiScale.Scale = v
end)
color("Accent color", CONFIG.UI.Accent)

section("Window")
bind("Menu key",   function() return CONFIG.UI.ToggleKey end, function(v) CONFIG.UI.ToggleKey = v end)
bind("Unload key", function() return CONFIG.UI.UnloadKey end, function(v) CONFIG.UI.UnloadKey = v end)
toggle("Start open", function() return CONFIG.UI.StartOpen end, function(v) CONFIG.UI.StartOpen = v end)
toggle("Silent load", function() return CONFIG.UI.SilentLoad end, function(v) CONFIG.UI.SilentLoad = v end)
toggle("Free cursor while open", function() return CONFIG.UI.FreeCursor end, function(v)
    CONFIG.UI.FreeCursor = v
    modal.Modal = win.Visible and v
end)
button("Reset window size", function()
    win.Size = UDim2.fromOffset(620, 460)
    win.Position = UDim2.new(0.5, 0, 0.5, 0)
    bgRebuild()
end)

section("Background")
toggle("Enabled", function() return CONFIG.UI.Background end, function(v)
    CONFIG.UI.Background = v
    bg.Visible = v
    bgRebuild()
end)
cycle("Style", { "Particles", "Orbs", "Stars", "Grid" }, function() return CONFIG.UI.Bg.Style end, function(v)
    CONFIG.UI.Bg.Style = v
    bgRebuild()
end)
slider("Density", 0.2, 2.4, 0.1, function() return CONFIG.UI.Bg.Density end, function(v)
    CONFIG.UI.Bg.Density = v
    bgRebuild()
end)
slider("Speed", 0, 2.5, 0.05, function() return CONFIG.UI.Bg.Speed end, function(v) CONFIG.UI.Bg.Speed = v end)
slider("Opacity", 0.05, 1, 0.05, function() return CONFIG.UI.Bg.Opacity end, function(v) CONFIG.UI.Bg.Opacity = v end)
slider("Node size", 0.4, 2.4, 0.1, function() return CONFIG.UI.Bg.NodeScale end, function(v) CONFIG.UI.Bg.NodeScale = v end)
slider("Link distance", 0, 180, 5, function() return CONFIG.UI.Bg.LinkDistance end, function(v) CONFIG.UI.Bg.LinkDistance = v end)
slider("Cursor radius", 0, 220, 10, function() return CONFIG.UI.Bg.CursorRadius end, function(v) CONFIG.UI.Bg.CursorRadius = v end)
toggle("Cursor repel", function() return CONFIG.UI.Bg.Repel end, function(v) CONFIG.UI.Bg.Repel = v end)
toggle("Click ripple", function() return CONFIG.UI.Bg.ClickRipple end, function(v) CONFIG.UI.Bg.ClickRipple = v end)
cycle("Color mode", { "Accent", "Custom", "Rainbow" }, function() return CONFIG.UI.Bg.ColorMode end, function(v) CONFIG.UI.Bg.ColorMode = v end)
color("Background color", CONFIG.UI.Bg.Color)

section("Sound")
toggle("Button sounds", function() return CONFIG.UI.Sounds end, function(v) CONFIG.UI.Sounds = v end)
slider("Volume", 0, 1, 0.05, function() return CONFIG.UI.SoundVolume end, function(v) CONFIG.UI.SoundVolume = v end)

section("Reset")
button("Reset to defaults", function()
    merge(CONFIG, DEFAULTS)
    refreshAll()
    bgRebuild()
    if Visuals then Visuals.updateAll() end
    Cos.rebuild()
    Cos.import(nil)
    Cos.menuRefresh()
    if Configs.redraw then Configs.redraw() end
    notify("Reset to defaults (saved configs untouched)")
end)
Configs.buildUI()
section("Danger zone")
button("Unload", function()
    notify("Unloading...", "bad")
    task.delay(0.2, function() unload() end)
end)

-- window drag. Pointer deltas are in screen pixels while the window's offsets live
-- inside UIScale, so divide by the scale or the window drifts away from the cursor.
header.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        local sc = uiScale.Scale
        local startPos = win.Position
        local startMouse = input.Position
        active = function(p)
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + (p.X - startMouse.X) / sc,
                startPos.Y.Scale, startPos.Y.Offset + (p.Y - startMouse.Y) / sc)
        end
    end
end)

-- window resize (bottom-right grip). The window is center-anchored, so the position
-- shifts by half the size change to keep the top-left corner where it was.
resizeHandle.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        local sc = uiScale.Scale
        local startSize, startPos, startMouse = win.Size, win.Position, input.Position
        active = function(p)
            local w = math.clamp(startSize.X.Offset + (p.X - startMouse.X) / sc, MIN_W, MAX_W)
            local h = math.clamp(startSize.Y.Offset + (p.Y - startMouse.Y) / sc, MIN_H, MAX_H)
            win.Size = UDim2.fromOffset(w, h)
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + (w - startSize.X.Offset) / 2,
                startPos.Y.Scale, startPos.Y.Offset + (h - startSize.Y.Offset) / 2)
        end
    end
end)

conns[#conns + 1] = UserInputService.InputChanged:Connect(function(input)
    local t = input.UserInputType
    if active and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
        active(input.Position)
    end
end)

conns[#conns + 1] = UserInputService.InputEnded:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        active = nil
    end
    if matches(input, CONFIG.Aim.Key) and CONFIG.Aim.Mode ~= "Toggle" then
        holding = false
    end
    if matches(input, CONFIG.Trigger.ScopeKey) then
        scope.keyDown = false
    end
end)

-- losing window focus swallows key-up events, which would leave the aim key,
-- scope key or a slider drag stuck "held"
conns[#conns + 1] = UserInputService.WindowFocusReleased:Connect(function()
    if CONFIG.Aim.Mode ~= "Toggle" then holding = false end
    scope.keyDown = false
    active = nil
end)

conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input, processed)
    if listening then
        local name
        if input.UserInputType == Enum.UserInputType.Keyboard then
            name = input.KeyCode.Name
        elseif input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2
            or input.UserInputType == Enum.UserInputType.MouseButton3 then
            name = input.UserInputType.Name
        else
            return
        end
        local l = listening
        listening = nil
        if name ~= "Escape" then l.set(name) end
        l.refresh()
        return
    end

    -- The scope key and the aim key are read BEFORE the `processed` check on purpose.
    -- Shooters nearly always consume right-mouse (aim-down-sights) through their own
    -- input handling, which marks it processed; gating on that is why the aimbot and
    -- the key-gated triggerbot only worked some of the time.
    if matches(input, CONFIG.Trigger.ScopeKey) and not scope.keyDown then
        scope.keyDown = true
        scope.keyAt = tick()
    end
    if matches(input, CONFIG.Aim.Key) and CONFIG.Aim.Mode ~= "Always" then
        local typing = input.UserInputType == Enum.UserInputType.Keyboard
            and UserInputService:GetFocusedTextBox() ~= nil
        local onMenu = input.UserInputType ~= Enum.UserInputType.Keyboard and overWindow()
        if not typing and not onMenu then
            if CONFIG.Aim.Mode == "Toggle" then
                holding = not holding
            else
                holding = true
            end
        end
    end

    -- Movement recorder taps: record toggle and replay toggle.
    if CONFIG.MovementRecorder.Enabled then
        local typing = input.UserInputType == Enum.UserInputType.Keyboard
            and UserInputService:GetFocusedTextBox() ~= nil
        if not typing then
            if CONFIG.MovementRecorder.RecordKey ~= "None"
                and matches(input, CONFIG.MovementRecorder.RecordKey) then
                MoveRec:toggleRecord()
            elseif CONFIG.MovementRecorder.ReplayKey ~= "None"
                and matches(input, CONFIG.MovementRecorder.ReplayKey) then
                if MoveRec.replaying then MoveRec:stopReplay() end
            end
        end
    end

    -- Target lock is a tap bind: it claims (or in ToggleLock mode releases) a target.
    if CONFIG.Aim.TargetLock.Enabled and matches(input, CONFIG.Aim.TargetLock.Key) then
        local typing = input.UserInputType == Enum.UserInputType.Keyboard
            and UserInputService:GetFocusedTextBox() ~= nil
        local onMenu = input.UserInputType ~= Enum.UserInputType.Keyboard and overWindow()
        if not typing and not onMenu then
            aimState.lockRequested = true
        end
    end

    if processed then return end
end)

-------------------------------------------------------------------- unload
unload = function()
    scriptAlive = false -- stops the AC bypass re-arm loop and any other background task
    UserInputService.MouseIconEnabled = originalMouseIconEnabled
    PV.Destroyed = true
    pcall(Cos.revert)
    if ACBypass then pcall(function() ACBypass:stop() end) end
    if Ragebot then pcall(Ragebot.stop) end
    if AntiAim then pcall(AntiAim.stop) end
    if Movement then pcall(function() Movement:stop() end) end
    if ThirdPersonCam then pcall(function() ThirdPersonCam:stop() end) end
    if CameraFovMod then pcall(function() CameraFovMod:stop() end) end
    if StretchedRes then pcall(function() StretchedRes:stop() end) end
    if CustomCrosshair then pcall(function() CustomCrosshair:stop() end) end
    if DeviceSpoofMod then pcall(function() DeviceSpoofMod:stop() end) end
    if PlayerSpoofer then pcall(function() PlayerSpoofer:stop() end) end
    if Flickbot then pcall(function() CONFIG.Flickbot.Enabled = false end) end
    if ItemModifiers then pcall(function() ItemModifiers:destroy() end) end
    if EnhancedChams then pcall(function() EnhancedChams:clearAll() end) end
    if ViewModelOffsetMod then pcall(function() ViewModelOffsetMod:destroy() end) end
    if HitFeedback then pcall(function() HitFeedback:destroy() end) end
    if SoundESP then pcall(function() SoundESP:destroy() end) end
    if MoveRec then pcall(function() MoveRec:destroy() end) end
    if Visuals then pcall(Visuals.revert) end
    if shared then
        shared.state = nil
        if shared.restore then pcall(shared.restore) end
        shared.hooked = false
    end
    if blur then pcall(function() blur:Destroy() end) blur = nil end
    if PV.Rig then pcall(function() PV.Rig:Destroy() end); PV.Rig = nil end
    table.clear(PV.Parts)
    table.clear(PV.BaseColors)
    if PV.World then pcall(function() PV.World:Destroy() end) end
    if PV.Camera then pcall(function() PV.Camera:Destroy() end) end
    pcall(function() RunService:UnbindFromRenderStep("ESP_Aim") end)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    for p in pairs(entries) do clear(p) end
    if npcEntries then
        for m in pairs(npcEntries) do clearNpc(m) end
    end
    folder:Destroy()
    pcall(function() chamsFolder:Destroy() end)
    overlayGui:Destroy()
    cursorGui:Destroy()
    toastGui:Destroy()
    gui:Destroy()
    if loadGui then loadGui:Destroy() loadGui = nil end
    sndClick:Destroy()
    if getgenv then getgenv().ESP_UNLOAD = nil end
end

if getgenv then getgenv().ESP_UNLOAD = unload end

-------------------------------------------------------------------- startup
-- Startup is fault-tolerant: optional config/theme effects cannot block the menu.
task.spawn(function()
    pcall(Cos.init)
end)

local function showStartupError(message)
    warn("[Deathware startup] " .. tostring(message))
    if bootLabel and bootLabel.Parent then
        bootLabel.Text = "Deathware startup error:\\n" .. tostring(message):sub(1, 420)
        bootLabel.TextColor3 = Color3.fromRGB(255, 150, 150)
        if bootGui then bootGui.Enabled = true end
    end
end

local function openToStartState()
    CONFIG.UI.StartOpen = true
    local ok, err = pcall(function() setMenu(true, true) end)
    if not ok then showStartupError("open menu: " .. tostring(err)) end
end

local initStages = {
    { "refreshAll", function() refreshAll() end },
    { "background", function() bgRebuild() end },
    { "config", function() Configs.startup() end },
    { "initial tab", function() selectTab("ESP", true) end },
}
for _, stage in ipairs(initStages) do
    local ok, err = pcall(stage[2])
    if not ok then showStartupError(stage[1] .. ": " .. tostring(err)) end
end

-- Open immediately. The loader is now optional and never gates menu visibility.
openToStartState()

if not CONFIG.UI.SilentLoad then
    task.spawn(function()
        local ok, err = pcall(function()
            playLoader(function()
                if bootErrorConnection then
                    pcall(function() bootErrorConnection:Disconnect() end)
                    bootErrorConnection = nil
                end
                if bootGui and not (bootLabel and bootLabel.Text:find("startup error", 1, true)) then
                    pcall(function() bootGui:Destroy() end)
                    bootGui = nil
                end
                pcall(function()
                    notify("Deathware loaded - " .. (canHook and "silent aim ready" or "silent aim unavailable here"), "good")
                end)
            end)
        end)
        if not ok then showStartupError("loader: " .. tostring(err)) end
    end)
else
    if bootErrorConnection then
        pcall(function() bootErrorConnection:Disconnect() end)
        bootErrorConnection = nil
    end
    if bootGui and not (bootLabel and bootLabel.Text:find("startup error", 1, true)) then
        pcall(function() bootGui:Destroy() end)
        bootGui = nil
    end
end
end

-- The menu build is the one unprotected stretch of the script: if any row in it
-- errors, the whole thing used to die with no message, which looks exactly like
-- "the script didn't execute". Report it loudly instead, on screen and in the
-- console, so the actual failure is visible.
do
    local ok, err = pcall(Deathware_BuildMenu)
    if not ok then
        local msg = tostring(err)
        warn("[Deathware] MENU BUILD FAILED: " .. msg)
        warn(debug.traceback and debug.traceback("[Deathware] traceback", 2) or "")
        pcall(function()
            local sg = Instance.new("ScreenGui")
            sg.Name = "Deathware_Error"
            sg.IgnoreGuiInset = true
            sg.ResetOnSpawn = false
            sg.DisplayOrder = 100000
            sg.Parent = (gethui and gethui()) or game:GetService("CoreGui")
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -40, 0, 180)
            lbl.Position = UDim2.fromOffset(20, 20)
            lbl.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
            lbl.BackgroundTransparency = 0.1
            lbl.TextColor3 = Color3.fromRGB(255, 140, 140)
            lbl.Font = Enum.Font.Code
            lbl.TextSize = 14
            lbl.TextWrapped = true
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextYAlignment = Enum.TextYAlignment.Top
            lbl.Text = "Deathware menu build failed:\n\n" .. msg:sub(1, 600)
                .. "\n\nSend this text back and it can be fixed."
            lbl.Parent = sg
        end)
    end
end

--[[
    RAFAEL SCRIPT V3.0 - BLACK & WHITE MOBILE EDITION
    LocalScript for StarterPlayerScripts (own game)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")

local old = PG:FindFirstChild("RAFAEL_SCRIPT")
if old then old:Destroy() end

local WHITE, BLACK = Color3.new(1,1,1), Color3.new(0,0,0)
local function gray(n) return Color3.fromRGB(n,n,n) end

local connections = {}
local unlocked = false -- true only after the key
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

local S = { WalkSpeed = 16, FlySpeed = 60, JumpPower = 50, DashPower = 75 }
local on = {}          -- active toggles
local toggles = {}     -- label -> set(bool)
local character, humanoid, root

local original = {
    Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
    Gravity = workspace.Gravity, FOV = workspace.CurrentCamera.FieldOfView,
    MinZoom = LP.CameraMinZoomDistance, MaxZoom = LP.CameraMaxZoomDistance,
    CameraMode = LP.CameraMode,
}

-- ===== GUI =====
local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, r)
    create("UICorner", { CornerRadius = UDim.new(0, r or 8) }, obj)
    return obj
end

local function text(class, props, parent)
    props.TextColor3 = props.TextColor3 or WHITE
    props.Font = props.Font or Enum.Font.GothamBold
    props.TextSize = props.TextSize or 12
    props.BorderSizePixel = 0
    return create(class, props, parent)
end

local gui = create("ScreenGui", { Name = "RAFAEL_SCRIPT", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 }, PG)

local main = round(create("Frame", {
    Size = UDim2.fromOffset(400, 500), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = gray(12),
}, gui), 14)
create("UIStroke", { Color = gray(230), Thickness = 1.5, Transparency = 0.3 }, main)

-- fits the menu to small phone screens
local scale = create("UIScale", {}, main)
local function fit()
    local view = workspace.CurrentCamera.ViewportSize
    scale.Scale = math.min(1, (view.Y - 20) / 500, (view.X - 20) / 400)
end
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit)
fit()

local header = round(create("Frame", { Size = UDim2.new(1,0,0,52), BackgroundColor3 = gray(22) }, main), 14)
text("TextLabel", { Size = UDim2.new(1,-100,1,0), Position = UDim2.fromOffset(15,0), BackgroundTransparency = 1,
    Text = "RAFAEL SCRIPT", TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left }, header)

local function headerButton(label, x)
    return round(text("TextButton", { Size = UDim2.fromOffset(35,32), Position = UDim2.new(1,x,0,10),
        BackgroundColor3 = gray(50), Text = label, TextSize = 20 }, header))
end
local minimize, close = headerButton("—", -80), headerButton("×", -40)

local sidebar = round(create("Frame", { Position = UDim2.fromOffset(8,102), Size = UDim2.new(0,122,1,-110),
    BackgroundColor3 = gray(19) }, main))
create("UIListLayout", { Padding = UDim.new(0,3), HorizontalAlignment = Enum.HorizontalAlignment.Center }, sidebar)

local searchBox = round(create("TextBox", { Size = UDim2.new(1,-16,0,34), Position = UDim2.fromOffset(8,60),
    BackgroundColor3 = gray(28), BorderSizePixel = 0, Text = "", PlaceholderText = "🔍 Search...",
    PlaceholderColor3 = gray(150), TextColor3 = WHITE, Font = Enum.Font.Gotham, TextSize = 14,
    ClearTextOnFocus = false }, main))

local function listPage()
    local page = round(create("ScrollingFrame", { Position = UDim2.fromOffset(138,102), Size = UDim2.new(1,-146,1,-110),
        BackgroundColor3 = gray(17), BorderSizePixel = 0, ScrollBarThickness = 3, Visible = false,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, main))
    create("UIListLayout", { Padding = UDim.new(0,7), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center }, page)
    create("UIPadding", { PaddingTop = UDim.new(0,6), PaddingBottom = UDim.new(0,6) }, page)
    return page
end

local pages, tabs = {}, {}
local resultsPage = listPage()
local noResults = text("TextLabel", { Size = UDim2.new(1,-12,0,42), BackgroundTransparency = 1,
    Text = "Nothing found", TextColor3 = gray(150), Visible = false, LayoutOrder = 10000 }, resultsPage)

local entries, order = {}, 0
local function register(obj, page, label)
    order += 1
    obj.LayoutOrder = order
    if label then table.insert(entries, { obj = obj, page = page, label = string.lower(label .. " " .. page) }) end
end

local function section(page, name)
    local head = text("TextButton", { Size = UDim2.new(1,-16,0,26), BackgroundTransparency = 1, Text = "▼  " .. string.upper(name),
        TextSize = 11, TextColor3 = Color3.fromRGB(0,220,255), TextXAlignment = Enum.TextXAlignment.Left }, pages[page])
    register(head, page)
    local collapsed = false
    head.Activated:Connect(function()
        collapsed = not collapsed
        head.Text = (collapsed and "▶  " or "▼  ") .. string.upper(name)
        local items = pages[page]:GetChildren()
        table.sort(items, function(x, y)
            return (x:IsA("GuiObject") and x.LayoutOrder or 0) < (y:IsA("GuiObject") and y.LayoutOrder or 0)
        end)
        local inside = false
        for _, item in ipairs(items) do
            if item == head then
                inside = true
            elseif inside and item:IsA("GuiObject") then
                if item:GetAttribute("Header") then break end
                item:SetAttribute("Collapsed", collapsed)
                item.Visible = not collapsed
            end
        end
    end)
    head:SetAttribute("Header", true)
end

local currentPage = "Movement"
local function switchPage(name)
    currentPage = name
    searchBox.Text = ""
    pages[name].Position = UDim2.fromOffset(160,102)
    game:GetService("TweenService"):Create(pages[name], TweenInfo.new(0.2, Enum.EasingStyle.Quad),
        { Position = UDim2.fromOffset(138,102) }):Play()
    for n, page in pairs(pages) do
        page.Visible = n == name
        tabs[n].BackgroundColor3 = gray(n == name and 75 or 30)
    end
end

local icons = { Movement = "🏃", Visuals = "👁", Camera = "📷", Character = "🧍", World = "🌍", Utility = "🛠", Effects = "✨", Targets = "👥", Combat = "⚔", Extras = "⭐", AI = "🧠" }
for _, name in ipairs({ "Movement", "Visuals", "Camera", "Character", "Combat", "AI", "Extras", "World", "Effects", "Targets", "Utility" }) do
    pages[name] = listPage()
    tabs[name] = round(text("TextButton", { Size = UDim2.new(1,-8,0,31), Text = icons[name] .. "  " .. name }, sidebar))
    connect(tabs[name].Activated, function() switchPage(name) end)
end

connect(searchBox:GetPropertyChangedSignal("Text"), function()
    local query = string.lower(searchBox.Text)
    local searching = query ~= ""
    local found = 0
    for _, e in ipairs(entries) do
        local match = searching and string.find(e.label, query, 1, true) ~= nil
        if match then found += 1 end
        e.obj.Parent = match and resultsPage or pages[e.page]
        e.obj.Visible = match or not e.obj:GetAttribute("Collapsed")
    end
    resultsPage.Visible = searching
    noResults.Visible = searching and found == 0
    for n, page in pairs(pages) do page.Visible = not searching and n == currentPage end
end)

local function row(page, label)
    local b = round(text("TextButton", { Size = UDim2.new(1,-12,0,42), BackgroundColor3 = gray(30),
        Text = label, TextWrapped = true }, pages[page]))
    register(b, page, label)
    return b
end

local function addButton(page, label, fn)
    connect(row(page, label).Activated, fn)
end

-- callback only runs on changes, not at start
local function addToggle(page, label, fn, default)
    local b = row(page, label)
    b.TextXAlignment = Enum.TextXAlignment.Left
    create("UIPadding", { PaddingLeft = UDim.new(0,12), PaddingRight = UDim.new(0,10) }, b)
    local pill = round(create("Frame", { Size = UDim2.fromOffset(36,20), AnchorPoint = Vector2.new(1,0.5),
        Position = UDim2.fromScale(1,0.5), BorderSizePixel = 0 }, b), 10)
    local knob = round(create("Frame", { Size = UDim2.fromOffset(14,14), BorderSizePixel = 0 }, pill), 7)
    local function set(v)
        on[label] = v
        b:SetAttribute("On", v)
        pill.BackgroundColor3 = v and WHITE or gray(70)
        knob.BackgroundColor3 = v and BLACK or gray(200)
        knob.Position = UDim2.fromOffset(v and 19 or 3, 3)
    end
    set(default or false)
    toggles[label] = function(v)
        if on[label] == v then return end
        set(v)
        if fn then fn(v) end
    end
    connect(b.Activated, function() toggles[label](not on[label]) end)
end

local activeSlider
local function addSlider(page, label, min, max, initial, fn)
    local box = round(create("Frame", { Size = UDim2.new(1,-12,0,65), BackgroundColor3 = gray(30) }, pages[page]))
    register(box, page, label)
    local title = text("TextLabel", { Size = UDim2.new(1,0,0,32), BackgroundTransparency = 1 }, box)
    local bar = round(text("TextButton", { Size = UDim2.new(1,-84,0,14), Position = UDim2.fromOffset(42,42),
        BackgroundColor3 = gray(65), Text = "", AutoButtonColor = false }, box))
    local fill = round(create("Frame", { BackgroundColor3 = WHITE }, bar))

    local value = initial
    local function show(v)
        value = v
        title.Text = label .. ": " .. v
        fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
    end
    local function fromX(x)
        local pct = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local v = math.floor(min + pct * (max - min) + 0.5)
        show(v)
        fn(v)
    end
    connect(bar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            activeSlider = fromX
            box.Parent.ScrollingEnabled = false
            fromX(input.Position.X)
        end
    end)
    for _, step in ipairs({ -1, 1 }) do
        local b = round(text("TextButton", { Size = UDim2.fromOffset(30,28), BackgroundColor3 = gray(55), TextSize = 18,
            Position = step < 0 and UDim2.fromOffset(6,35) or UDim2.new(1,-36,0,35), Text = step < 0 and "−" or "+" }, box))
        connect(b.Activated, function()
            local v = math.clamp(value + step, min, max)
            show(v)
            fn(v)
        end)
    end
    show(initial)
    return show
end

-- ===== CHARACTER SETUP =====
local noclipped = {}
local flyAttachment, flyVelocity, flyAlign

local function stopFly()
    if flyAlign then
        flyAlign:Destroy()
        flyAlign = nil
        -- restore normal animations and rotation
        local animate = character and character:FindFirstChild("Animate")
        if animate then animate.Disabled = on["Disable Animate"] == true end
        if humanoid then humanoid.AutoRotate = on["Auto Rotate"] ~= false end
    end
    if flyVelocity then flyVelocity:Destroy() end
    if flyAttachment then flyAttachment:Destroy() end
    flyVelocity, flyAttachment = nil, nil
end

local function startFly()
    stopFly()
    if not root then return end
    flyAttachment = create("Attachment", {}, root)
    flyVelocity = create("LinearVelocity", { Attachment0 = flyAttachment, MaxForce = math.huge,
        RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero }, root)
    -- keeps the avatar upright
    flyAlign = create("AlignOrientation", { Attachment0 = flyAttachment, Mode = Enum.OrientationAlignmentMode.OneAttachment,
        MaxTorque = math.huge, Responsiveness = 40, CFrame = root.CFrame.Rotation }, root)
    if humanoid then
        humanoid.AutoRotate = false
        -- stop animations so it stands straight
        local animate = character:FindFirstChild("Animate")
        if animate then animate.Disabled = true end
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0.2) end
        end
    end
end

local function restoreCollision()
    for part in pairs(noclipped) do part.CanCollide = true end
    table.clear(noclipped)
end

local function applySpeed()
    if humanoid then humanoid.WalkSpeed = S.WalkSpeed * (on.Sprint and 1.5 or 1) end
end

local function applyJump()
    if humanoid then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = S.JumpPower
    end
end

local function setAnimate(disabled)
    local a = character and character:FindFirstChild("Animate")
    if a then a.Disabled = disabled end
end

local showSpeed, showJump
local speedChanged, jumpChanged = false, false

local function loadCharacter(char)
    character = char
    humanoid = char:WaitForChild("Humanoid")
    root = char:WaitForChild("HumanoidRootPart")
    table.clear(noclipped)
    -- use the game values until something is changed
    if not speedChanged then S.WalkSpeed = humanoid.WalkSpeed; if showSpeed then showSpeed(math.floor(S.WalkSpeed)) end end
    if not jumpChanged then S.JumpPower = humanoid.JumpPower; if showJump then showJump(math.floor(S.JumpPower)) end end
    -- reapply active features after respawn
    if speedChanged or on.Sprint then applySpeed() end
    if jumpChanged then applyJump() end
    if on.Fly then char:WaitForChild("Animate", 5); startFly() end
    if on["Platform Stand"] then humanoid.PlatformStand = true end
    if on.Freeze then root.Anchored = true end
    humanoid.AutoRotate = on["Auto Rotate"] ~= false
    if on["Disable Animate"] then char:WaitForChild("Animate", 5); setAnimate(true) end
end

-- ===== MOVEMENT =====
section("Movement", "Abilities")
addToggle("Movement", "Fly", function(v) if v and toggles["Hunt Player"] then toggles["Hunt Player"](false) end; if v then startFly() else stopFly() end end)
addToggle("Movement", "Infinite Jump")
addToggle("Movement", "Noclip", function(v) if not v then restoreCollision() end end)
addToggle("Movement", "Sprint", applySpeed)
addToggle("Movement", "Auto Jump")
addToggle("Movement", "Auto Rotate", function(v) if humanoid then humanoid.AutoRotate = v end end, true)
addToggle("Movement", "Platform Stand", function(v) if humanoid then humanoid.PlatformStand = v end end)

section("Movement", "Actions")
local lastDash = 0
addButton("Movement", "Dash", function()
    if not root or not humanoid or os.clock() - lastDash < 1 then return end
    local dir = humanoid.MoveDirection
    if dir.Magnitude == 0 then dir = root.CFrame.LookVector end
    lastDash = os.clock()
    root:ApplyImpulse(dir.Unit * S.DashPower * root.AssemblyMass)
end)
addButton("Movement", "Sit", function() if humanoid then humanoid.Sit = true end end)

section("Movement", "Settings")
showSpeed = addSlider("Movement", "Walk Speed", 1, 200, 16, function(v) S.WalkSpeed = v; speedChanged = true; applySpeed() end)
showJump = addSlider("Movement", "Jump Power", 1, 200, 50, function(v) S.JumpPower = v; jumpChanged = true; applyJump() end)
addSlider("Movement", "Fly Speed", 1, 200, 60, function(v) S.FlySpeed = v end)
addSlider("Movement", "Dash Power", 1, 200, 75, function(v) S.DashPower = v end)

-- ===== ORBIT =====
section("Combat", "Orbit")
local target
local orbitAngle, orbitRadius, orbitSpeed = 0, 8, 4
local targetButton = row("Combat", "Choose Orbit Target")

local function nextTarget()
    local others = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP then table.insert(others, pl) end
    end
    local i = table.find(others, target) or 0
    target = others[i % math.max(#others, 1) + 1]
    targetButton.Text = target and ("Target: " .. target.DisplayName) or "No other player here"
end
connect(targetButton.Activated, nextTarget)

addToggle("Combat", "Orbit", function(v)
    if not v then return end
    if toggles["Hunt Player"] then toggles["Hunt Player"](false) end
    toggles.Fly(false)
    if not target or not target.Parent then nextTarget() end
    if not target then toggles.Orbit(false) end
end)
addSlider("Combat", "Orbit Distance", 3, 50, orbitRadius, function(v) orbitRadius = v end)
addSlider("Combat", "Orbit Speed", 1, 20, orbitSpeed, function(v) orbitSpeed = v end)

connect(RunService.Heartbeat, function(dt)
    if not on.Orbit or not root then return end
    if not target or not target.Parent then toggles.Orbit(false); return end
    local other = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not other then return end
    orbitAngle += dt * orbitSpeed * 0.5
    local pos = other.Position + Vector3.new(math.cos(orbitAngle) * orbitRadius, 0, math.sin(orbitAngle) * orbitRadius)
    root.CFrame = CFrame.lookAt(pos, Vector3.new(other.Position.X, pos.Y, other.Position.Z))
    root.AssemblyLinearVelocity = Vector3.zero
end)

-- ===== COMBAT =====
section("Combat", "Aim & Fight")
local aimRadius, aimSmooth, auraRange = 150, 5, 10

local fovCircle = round(create("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5),
    BackgroundTransparency = 1, Visible = false }, gui), 500)
create("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.3 }, fovCircle)

local function enemy(pl)
    if pl == LP or (LP.Team and pl.Team == LP.Team) then return nil end
    local char = pl.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0 and char or nil
end

local function aimTarget(cam)
    local best, bestDistance = nil, aimRadius
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character }
    for _, pl in ipairs(Players:GetPlayers()) do
        local char = enemy(pl)
        local head = char and char:FindFirstChild("Head")
        if head then
            local point, visible = cam:WorldToViewportPoint(head.Position)
            local distance = (Vector2.new(point.X, point.Y) - cam.ViewportSize / 2).Magnitude
            if visible and distance < bestDistance then
                -- don't aim through walls
                local hit = workspace:Raycast(cam.CFrame.Position, head.Position - cam.CFrame.Position, params)
                if not hit or hit.Instance:IsDescendantOf(char) then best, bestDistance = head, distance end
            end
        end
    end
    return best
end

addToggle("Combat", "Aimbot", function(v) fovCircle.Visible = v end)
addSlider("Combat", "Aimbot Circle", 40, 400, aimRadius, function(v) aimRadius = v end)
addSlider("Combat", "Aimbot Smoothness", 1, 20, aimSmooth, function(v) aimSmooth = v end)

RunService:BindToRenderStep("RafaelAim", Enum.RenderPriority.Camera.Value + 2, function(dt)
    if not on.Aimbot then return end
    fovCircle.Size = UDim2.fromOffset(aimRadius * 2, aimRadius * 2)
    local cam = workspace.CurrentCamera
    local head = aimTarget(cam)
    if head then
        cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, head.Position), 1 - math.exp(-60 / aimSmooth * dt))
    end
end)

addToggle("Combat", "M1 Aura")
addSlider("Combat", "Aura Range", 4, 30, auraRange, function(v) auraRange = v end)

local lastHit = 0
connect(RunService.Heartbeat, function()
    if not on["M1 Aura"] or not root or os.clock() - lastHit < 0.2 then return end
    local tool = character:FindFirstChildOfClass("Tool")
    if not tool then return end
    for _, pl in ipairs(Players:GetPlayers()) do
        local char = enemy(pl)
        local other = char and char:FindFirstChild("HumanoidRootPart")
        if other and (other.Position - root.Position).Magnitude <= auraRange then
            lastHit = os.clock()
            tool:Activate()
            break
        end
    end
end)

-- ===== VISUALS =====
-- one loop keeps ESP and name tags up to date
local marks = {}
local flagged = {} -- player -> yellow (suspect) or red (cheater)
local function clearMark(pl)
    local m = marks[pl]
    if m then
        if m.highlight then m.highlight:Destroy() end
        if m.tag then m.tag:Destroy() end
        marks[pl] = nil
    end
end

local function updateMarks()
    for _, pl in ipairs(Players:GetPlayers()) do
        local char = pl.Character
        if pl ~= LP and char then
            local m = marks[pl] or {}
            marks[pl] = m
            if on.ESP then
                if not m.highlight or m.highlight.Parent ~= char then
                    if m.highlight then m.highlight:Destroy() end
                    m.highlight = create("Highlight", { FillTransparency = 0.65, OutlineColor = BLACK }, char)
                end
                m.highlight.FillColor = flagged[pl] or (on["Team Colors"] and pl.TeamColor.Color or WHITE)
            elseif m.highlight then
                m.highlight:Destroy(); m.highlight = nil
            end
            local head = char:FindFirstChild("Head")
            if on["Name Tags"] and head then
                if not m.tag or m.tag.Parent ~= head then
                    if m.tag then m.tag:Destroy() end
                    m.tag = create("BillboardGui", { Size = UDim2.fromOffset(130,25), StudsOffset = Vector3.new(0,2.5,0), AlwaysOnTop = true }, head)
                    text("TextLabel", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1,
                        Text = pl.DisplayName, TextStrokeTransparency = 0, TextScaled = true }, m.tag)
                end
            elseif m.tag then
                m.tag:Destroy(); m.tag = nil
            end
        end
    end
end
connect(Players.PlayerRemoving, clearMark)

addToggle("Visuals", "ESP", updateMarks)
addToggle("Visuals", "Team Colors", updateMarks)
addToggle("Visuals", "Name Tags", updateMarks)

local crosshair = text("TextLabel", { Size = UDim2.fromOffset(30,30), AnchorPoint = Vector2.new(.5,.5),
    Position = UDim2.fromScale(.5,.5), BackgroundTransparency = 1, Text = "+", TextSize = 28, Visible = false }, gui)
addToggle("Visuals", "Crosshair", function(v) crosshair.Visible = v end)

local function setHidden(value)
    if not character then return end
    for _, p in ipairs(character:GetDescendants()) do
        if p:IsA("BasePart") then p.LocalTransparencyModifier = value end
    end
end
addToggle("Visuals", "Hide Character", function(v) if not v then setHidden(0) end end)
addToggle("Visuals", "Hide Accessories", function(v) if not v then setHidden(0) end end)

-- ===== CAMERA =====
local showFov = addSlider("Camera", "FOV", 40, 120, math.floor(original.FOV), function(v) workspace.CurrentCamera.FieldOfView = v end)
addSlider("Camera", "Zoom (locked)", 5, 40, 12, function(v)
    -- order prevents min > max
    LP.CameraMaxZoomDistance = math.max(v, LP.CameraMinZoomDistance)
    LP.CameraMinZoomDistance = v
    LP.CameraMaxZoomDistance = v
end)
addToggle("Camera", "First Person", function(v) LP.CameraMode = v and Enum.CameraMode.LockFirstPerson or original.CameraMode end)
addToggle("Camera", "Mouse Lock", function(v) if not v then UIS.MouseBehavior = Enum.MouseBehavior.Default end end)

local function resetCamera()
    toggles["First Person"](false)
    LP.CameraMaxZoomDistance = original.MaxZoom
    LP.CameraMinZoomDistance = original.MinZoom
    workspace.CurrentCamera.FieldOfView = original.FOV
    showFov(math.floor(original.FOV))
end
addButton("Camera", "Reset Camera", resetCamera)

-- ===== CHARACTER =====
addToggle("Character", "Freeze", function(v) if root then root.Anchored = v end end)
addToggle("Character", "No Sit", function(v)
    if humanoid then humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, not v) end
end)
addToggle("Character", "Disable Animate", setAnimate)
addButton("Character", "Reset Character", function() if humanoid then humanoid.Health = 0 end end)

-- ===== WORLD =====
addToggle("World", "Full Bright", function(v)
    Lighting.Brightness = v and 3 or original.Brightness
    Lighting.GlobalShadows = not v and original.GlobalShadows
    Lighting.ClockTime = v and 14 or original.ClockTime
end)
addToggle("World", "Night Time", function(v) Lighting.ClockTime = v and 0 or original.ClockTime end)
addToggle("World", "Remove Fog", function(v) Lighting.FogEnd = v and 100000 or original.FogEnd end)
addToggle("World", "Low Gravity", function(v) workspace.Gravity = v and 80 or original.Gravity end)

-- effects remember their original state
local function effectToggle(label, class, prop)
    local saved = {}
    addToggle("World", label, function(v)
        if v then
            for _, obj in ipairs(Lighting:GetChildren()) do
                if obj:IsA(class) then
                    saved[obj] = obj[prop]
                    obj[prop] = if prop == "Density" then 0 else false
                end
            end
        else
            for obj, value in pairs(saved) do obj[prop] = value end
            table.clear(saved)
        end
    end)
end
effectToggle("Atmosphere Off", "Atmosphere", "Density")
effectToggle("Blur Off", "BlurEffect", "Enabled")
effectToggle("Bloom Off", "BloomEffect", "Enabled")

-- ===== EFFECTS =====
local TS = game:GetService("TweenService")
local fxColor = Color3.fromRGB(0, 220, 255)
local fxObjects, painted = {}, {} -- everything built / everything colorable
local jumpConnection, builtFor
local animated = {} -- functions for animated effects
local palette = { fxColor, Color3.fromRGB(255,40,80), Color3.fromRGB(170,80,255), Color3.fromRGB(60,255,120),
    Color3.fromRGB(255,190,30), Color3.new(1,1,1) }
local colorIndex = 1

local function paint(obj, prop, isSequence)
    obj[prop] = isSequence and ColorSequence.new(fxColor) or fxColor
    table.insert(painted, { obj, prop, isSequence })
end

local function keep(obj)
    table.insert(fxObjects, obj)
    return obj
end

local function clearEffects()
    for _, obj in ipairs(fxObjects) do obj:Destroy() end
    table.clear(fxObjects)
    table.clear(painted)
    table.clear(animated)
    if jumpConnection then jumpConnection:Disconnect(); jumpConnection = nil end
end

local function neonPart(size, parent)
    return create("Part", { Size = size, Material = Enum.Material.Neon, Color = fxColor, CanCollide = false,
        CanQuery = false, CanTouch = false, Massless = true, CastShadow = false }, parent)
end

-- neon ring that expands and fades
local function jumpCircle(endRadius)
    if not root or not humanoid then return end
    local center = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 - 0.1, 0)
    local count, startRadius = 40, 1.5
    for i = 1, count do
        local angle = i / count * math.pi * 2
        local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
        local part = neonPart(Vector3.new(0.35, 0.15, 0.15), nil)
        part.Anchored = true
        part.CFrame = CFrame.lookAt(center + dir * startRadius, center)
        part.Parent = workspace
        TS:Create(part, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            CFrame = CFrame.lookAt(center + dir * endRadius, center),
            Size = Vector3.new(1.6, 0.05, 0.1), Transparency = 1,
        }):Play()
        game:GetService("Debris"):AddItem(part, 0.7)
    end
end

local function buildHat(head)
    local layers = 7
    for i = 0, layers - 1 do
        local width = 3.2 - i * 0.45
        local disc = keep(neonPart(Vector3.new(0.14, width, width), nil))
        disc.Shape = Enum.PartType.Cylinder
        disc.Color = i % 2 == 0 and fxColor or gray(15)
        disc.Material = i % 2 == 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic
        disc.CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + i * 0.13, 0) * CFrame.Angles(0, 0, math.rad(90))
        create("WeldConstraint", { Part0 = head, Part1 = disc }, disc)
        disc.Parent = character
        if i % 2 == 0 then paint(disc, "Color") end
    end
    paint(keep(create("PointLight", { Range = 8, Brightness = 2 }, head)), "Color")
end

local function attach(base, size, offset)
    local part = keep(neonPart(size, nil))
    local weld = create("Weld", { Part0 = base, Part1 = part, C0 = offset }, part)
    part.Parent = character
    paint(part, "Color")
    return part, weld
end

local function buildWings()
    local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    if not torso then return end
    for _, side in ipairs({ -1, 1 }) do
        for i = 1, 6 do
            local length = 4.2 - i * 0.4
            local function pose(flap)
                return CFrame.new(side * 0.3, 0.6 - i * 0.22, 0.7) * CFrame.Angles(0, -side * flap, side * math.rad(48 - i * 14))
                    * CFrame.new(side * length / 2, 0, 0)
            end
            local _, weld = attach(torso, Vector3.new(length, 0.14, 0.08), pose(0.3))
            table.insert(animated, function(t) weld.C0 = pose(0.35 + math.sin(t * 3) * 0.25) end)
        end
    end
end

local function buildHalo(head)
    for i = 1, 24 do
        local a = i / 24 * math.pi * 2
        attach(head, Vector3.new(0.3, 0.1, 0.1), CFrame.new(math.cos(a), 2, math.sin(a)) * CFrame.Angles(0, math.pi / 2 - a, 0))
    end
end

local function buildOrbs()
    for i = 1, 5 do
        local orb, weld = attach(root, Vector3.new(0.6, 0.6, 0.6), CFrame.new(4, 0, 0))
        orb.Shape = Enum.PartType.Ball
        table.insert(animated, function(t)
            local a = t * 2 + i / 5 * math.pi * 2
            weld.C0 = CFrame.new(math.cos(a) * 4, math.sin(a * 2) * 0.8, math.sin(a) * 4)
        end)
    end
end

local function rebuildEffects()
    clearEffects()
    builtFor = nil
    if not character or not root or root.Parent ~= character then return end
    local head = character:FindFirstChild("Head")
    if not head then return end
    builtFor = character

    if on["Ninja Hut"] then buildHat(head) end
    if on["Jump Circles"] or on["Landing Wave"] then
        jumpConnection = humanoid.StateChanged:Connect(function(_, state)
            if state == Enum.HumanoidStateType.Jumping and on["Jump Circles"] then jumpCircle(8) end
            if state == Enum.HumanoidStateType.Landed and on["Landing Wave"] then jumpCircle(14) end
        end)
    end
    if on["Wings"] then buildWings() end
    if on["Halo"] then buildHalo(head) end
    if on["Orbit Balls"] then buildOrbs() end
    if on["Neon Trail"] then
        local a = keep(create("Attachment", { Position = Vector3.new(0, 1.2, 0) }, root))
        local b = keep(create("Attachment", { Position = Vector3.new(0, -1.5, 0) }, root))
        paint(keep(create("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.8, LightEmission = 1,
            Transparency = NumberSequence.new(0.2, 1), WidthScale = NumberSequence.new(1, 0) }, root)), "Color", true)
    end
    if on["Sparks"] then
        paint(keep(create("ParticleEmitter", { Rate = 35, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(1, 4),
            SpreadAngle = Vector2.new(180, 180), LightEmission = 1, Size = NumberSequence.new(0.35, 0) }, root)), "Color", true)
    end
    if on["Aura"] then
        paint(keep(create("Highlight", { FillTransparency = 0.8, DepthMode = Enum.HighlightDepthMode.Occluded }, character)), "FillColor")
        paint(painted[#painted][1], "OutlineColor")
        paint(keep(create("PointLight", { Range = 16, Brightness = 3 }, root)), "Color")
    end
end

for _, name in ipairs({ "Ninja Hut", "Jump Circles", "Landing Wave", "Wings", "Halo", "Orbit Balls", "Neon Trail", "Sparks", "Aura" }) do
    addToggle("Effects", name, rebuildEffects)
end

local bloom
addToggle("Effects", "Extra Glow", function(v)
    if v then
        bloom = create("BloomEffect", { Intensity = 1, Size = 30, Threshold = 1 }, Lighting)
    elseif bloom then
        bloom:Destroy(); bloom = nil
    end
end)
addToggle("Effects", "Rainbow", function(v)
    if not v then fxColor = palette[colorIndex]; rebuildEffects() end
end)

addButton("Effects", "Change Color", function()
    colorIndex = colorIndex % #palette + 1
    fxColor = palette[colorIndex]
    rebuildEffects()
end)

connect(RunService.Heartbeat, function()
    for _, step in ipairs(animated) do step(os.clock()) end
    -- rebuild after respawn
    if character and builtFor ~= character then rebuildEffects() end
    if on["Rainbow"] then
        fxColor = Color3.fromHSV(os.clock() * 0.2 % 1, 1, 1)
        for _, e in ipairs(painted) do
            e[1][e[2]] = e[3] and ColorSequence.new(fxColor) or fxColor
        end
    end
end)

-- ===== MENU EFFECTS =====
do
    local tween = game:GetService("TweenService")
    local stroke = main:FindFirstChildOfClass("UIStroke")
    stroke.Thickness, stroke.Transparency, stroke.Color = 2.5, 0, WHITE
    local gradient = create("UIGradient", { Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0,220,255)), ColorSequenceKeypoint.new(0.5, gray(40)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(170,80,255)) }) }, stroke)
    connect(RunService.RenderStepped, function() gradient.Rotation = os.clock() * 90 % 360 end)
    connect(main:GetPropertyChangedSignal("Visible"), function()
        if not main.Visible then return end
        fit()
        local goal = scale.Scale
        scale.Scale = goal * 0.85
        tween:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = goal }):Play()
    end)
end

-- ===== ESP EFFECTS =====
local espParts = {} -- player -> { char, mine, list }

local function clearEsp(pl)
    local e = espParts[pl]
    if not e then return end
    for _, obj in ipairs(e.list) do obj:Destroy() end
    espParts[pl] = nil
end

local function refreshEsp()
    for pl in pairs(espParts) do clearEsp(pl) end
end
for _, name in ipairs({ "ESP Tracer", "ESP Info", "ESP Ground Ring", "ESP Pulse", "ESP Rainbow" }) do
    addToggle("Visuals", name, refreshEsp)
end
connect(Players.PlayerRemoving, clearEsp)

connect(RunService.RenderStepped, function()
    local rainbow = Color3.fromHSV(os.clock() * 0.25 % 1, 1, 1)
    local pulse = (math.sin(os.clock() * 5) + 1) / 2
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == LP then continue end
        local char = pl.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local e = espParts[pl]
        if e and (e.char ~= char or e.mine ~= root) then clearEsp(pl); e = nil end
        if not hrp or not hum or not root then continue end
        if not e then
            e = { char = char, mine = root, list = {} }
            espParts[pl] = e
            local function add(obj) table.insert(e.list, obj); return obj end
            if on["ESP Tracer"] then
                local a = add(create("Attachment", {}, root))
                local b = add(create("Attachment", {}, hrp))
                e.beam = add(create("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = true,
                    Width0 = 0.12, Width1 = 0.12, LightEmission = 1 }, hrp))
            end
            if on["ESP Info"] then
                local board = add(create("BillboardGui", { Size = UDim2.fromOffset(150,28), AlwaysOnTop = true,
                    StudsOffset = Vector3.new(0,-4,0), Adornee = hrp }, hrp))
                e.info = text("TextLabel", { Size = UDim2.new(1,0,0,18), BackgroundTransparency = 1,
                    TextStrokeTransparency = 0 }, board)
                local back = round(create("Frame", { Size = UDim2.new(0.6,0,0,5), Position = UDim2.new(0.2,0,0,21),
                    BackgroundColor3 = BLACK, BorderSizePixel = 0 }, board), 3)
                e.health = round(create("Frame", { Size = UDim2.fromScale(1,1), BorderSizePixel = 0 }, back), 3)
            end
            if on["ESP Ground Ring"] then
                e.ring = add(create("CylinderHandleAdornment", { Adornee = hrp, Height = 0.1, AlwaysOnTop = true,
                    CFrame = CFrame.new(0,-2.8,0) * CFrame.Angles(math.rad(90),0,0), ZIndex = 1 }, hrp))
            end
        end
        local color = flagged[pl] or on["ESP Rainbow"] and rainbow or (on["Team Colors"] and pl.TeamColor.Color or WHITE)
        if e.beam then e.beam.Color = ColorSequence.new(color) end
        if e.info then
            e.info.Text = math.floor((hrp.Position - root.Position).Magnitude) .. " Studs | " .. math.floor(hum.Health) .. " HP"
            local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            e.health.Size = UDim2.fromScale(pct, 1)
            e.health.BackgroundColor3 = Color3.fromHSV(pct * 0.33, 1, 1)
        end
        if e.ring then
            local r = 2.5 + (on["ESP Pulse"] and pulse or 0)
            e.ring.Radius, e.ring.InnerRadius, e.ring.Color3 = r, r - 0.25, color
        end
        local m = marks[pl]
        if m and m.highlight then
            if flagged[pl] then m.highlight.FillColor = flagged[pl]; m.highlight.OutlineColor = flagged[pl]
            elseif on["ESP Rainbow"] then m.highlight.FillColor = rainbow; m.highlight.OutlineColor = rainbow end
            m.highlight.FillTransparency = on["ESP Pulse"] and 0.4 + pulse * 0.5 or 0.65
        end
    end
end)

-- ===== PLAYER ACTIONS =====
addToggle("Targets", "Spectate", function(v)
    if not v then workspace.CurrentCamera.CameraSubject = humanoid end
end)
addButton("Targets", "Teleport to Player", function()
    local other = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if other and character then character:PivotTo(other.CFrame * CFrame.new(0,0,4)) end
end)
connect(RunService.RenderStepped, function()
    if not on["Spectate"] then return end
    local hum = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    workspace.CurrentCamera.CameraSubject = hum or humanoid
end)

-- ===== HUNT PLAYER =====
local huntSpeed = 50
local huntMark

local function clearHunt()
    if huntMark then huntMark:Destroy(); huntMark = nil end
end

addToggle("Targets", "Hunt Player", function(v)
    if not v then clearHunt(); return end
    toggles.Fly(false)
    toggles.Orbit(false)
    if not target or not target.Parent then nextTarget() end
    if not target then toggles["Hunt Player"](false) end
end)
addSlider("Targets", "Hunt Speed", 10, 200, huntSpeed, function(v) huntSpeed = v end)

connect(RunService.Heartbeat, function(dt)
    if not on["Hunt Player"] then return end
    if not target or not target.Parent then toggles["Hunt Player"](false); return end
    local other = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not other or not root then return end

    -- red marker above the hunted player
    if not huntMark or huntMark.Parent ~= other then
        clearHunt()
        huntMark = create("BillboardGui", { Size = UDim2.fromOffset(120,30), StudsOffset = Vector3.new(0,4.5,0),
            AlwaysOnTop = true }, other)
        text("TextLabel", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "🎯 TARGET",
            TextColor3 = Color3.fromRGB(255,40,60), TextSize = 20, TextStrokeTransparency = 0 }, huntMark)
    end

    local offset = other.Position - root.Position
    local distance = offset.Magnitude
    if distance > 4 then
        local pos = root.Position + offset.Unit * math.min(huntSpeed * dt, distance - 4)
        local look = Vector3.new(other.Position.X, pos.Y, other.Position.Z)
        if (look - pos).Magnitude > 0.1 then
            root.CFrame = CFrame.lookAt(pos, look)
        else
            root.CFrame = root.CFrame.Rotation + pos
        end
        root.AssemblyLinearVelocity = Vector3.zero
    end
end)

-- ===== SPIN =====
local spinSpeed = 20
section("Character", "Spin")
addToggle("Character", "Spin", function(v)
    if flyAlign then flyAlign.Enabled = not v end
    if humanoid then humanoid.AutoRotate = not v and on["Auto Rotate"] ~= false and not on.Fly end
end)
addSlider("Character", "Spin Speed", 1, 60, spinSpeed, function(v) spinSpeed = v end)

connect(RunService.Heartbeat, function(dt)
    if not on.Spin or not root then return end
    if flyAlign then flyAlign.Enabled = false end
    humanoid.AutoRotate = false
    root.CFrame = root.CFrame * CFrame.Angles(0, spinSpeed * dt, 0)
end)

-- ===== AVATAR EXTRAS =====
do
    local saved = {} -- original look
    local function bodyParts()
        local list = {}
        if character then
            for _, part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") and part ~= root then table.insert(list, part) end
            end
        end
        return list
    end
    local function restoreLook()
        for part, look in pairs(saved) do
            part.Material, part.Color, part.Transparency = look[1], look[2], look[3]
        end
        table.clear(saved)
    end
    local function applyLook()
        restoreLook()
        if not (on["Neon Body"] or on["Rainbow Body"] or on["Ghost Mode"]) then return end
        for _, part in ipairs(bodyParts()) do
            saved[part] = { part.Material, part.Color, part.Transparency }
            if on["Neon Body"] then part.Material = Enum.Material.Neon end
            if on["Ghost Mode"] and part.Transparency < 1 then
                part.Material, part.Transparency = Enum.Material.ForceField, 0.3
            end
        end
    end

    section("Character", "Appearance")
    addToggle("Character", "Neon Body", applyLook)
    addToggle("Character", "Rainbow Body", applyLook)
    addToggle("Character", "Ghost Mode", applyLook)
    addSlider("Character", "Size %", 50, 300, 100, function(v)
        if character then character:ScaleTo(v / 100) end
    end)

    section("Character", "Moves")
    local flip = 0
    addButton("Character", "Backflip", function()
        if not root or flip > 0 or on.Fly then return end
        root:ApplyImpulse(Vector3.new(0, 55 * root.AssemblyMass, 0))
        flip = math.pi * 2
    end)
    addToggle("Character", "Moonwalk", function(v)
        if humanoid then humanoid.AutoRotate = not v and on["Auto Rotate"] ~= false end
    end)
    addToggle("Character", "No Falling Over", function(v)
        if not humanoid then return end
        humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not v)
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not v)
    end)

    local lookFor
    connect(RunService.Heartbeat, function(dt)
        if not root or not humanoid then return end
        if lookFor ~= character then
            lookFor = character
            table.clear(saved)
            applyLook()
        end
        if on["Rainbow Body"] then
            local color = Color3.fromHSV(os.clock() * 0.2 % 1, 0.9, 1)
            for part in pairs(saved) do part.Color = color end
        end
        if flip > 0 then
            local step = math.min(flip, dt * 10)
            flip -= step
            root.CFrame = root.CFrame * CFrame.Angles(-step, 0, 0)
        end
        local move = humanoid.MoveDirection
        if on.Moonwalk and move.Magnitude > 0.1 then
            humanoid.AutoRotate = false
            root.CFrame = CFrame.lookAt(root.Position, root.Position - Vector3.new(move.X, 0, move.Z))
        end
    end)
end

-- ===== EXTRAS =====
do
    local function toggle(name, fn) addToggle("Extras", name, fn) end
    local function button(name, fn) addButton("Extras", name, fn) end
    local function teleport(cf) if character and cf then character:PivotTo(cf) end end

    section("Extras", "Teleport")
    local savedSpot, safeSpot
    local history = {}
    toggle("Click Teleport")
    button("Save Position", function() if root then savedSpot = root.CFrame end end)
    button("Go to Position", function() teleport(savedSpot) end)
    button("Rewind 5 Seconds", function() teleport(history[1]); table.clear(history) end)
    toggle("Anti-Void")
    connect(UIS.TouchTapInWorld, function(pos, processed)
        if processed or not on["Click Teleport"] or not character then return end
        local ray = workspace.CurrentCamera:ScreenPointToRay(pos.X, pos.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { character }
        local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
        if hit then teleport(CFrame.new(hit.Position + Vector3.new(0, 4, 0))) end
    end)

    section("Extras", "Movement")
    local platform, turbo = nil, false
    toggle("Air Walk", function(v)
        if platform then platform:Destroy(); platform = nil end
        if v and root and humanoid then
            platform = create("Part", { Size = Vector3.new(12, 1, 12), Anchored = true, Transparency = 1 }, nil)
            platform.Position = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.5, 0)
            platform.Parent = workspace
        end
    end)
    toggle("Glide")
    toggle("Spider")
    toggle("Trampoline")
    button("Turbo (3s)", function()
        if not humanoid or turbo then return end
        turbo = true
        humanoid.WalkSpeed = S.WalkSpeed * 3
        task.delay(3, function() turbo = false; applySpeed() end)
    end)
    button("Super Jump", function()
        if root then root:ApplyImpulse(Vector3.new(0, 150 * root.AssemblyMass, 0)) end
    end)

    section("Extras", "Vision & World")
    local xray, prompts, effects = {}, {}, {}
    local light, radar
    toggle("X-Ray", function(v)
        for part in pairs(xray) do part.LocalTransparencyModifier = 0 end
        table.clear(xray)
        if not v then return end
        for _, part in ipairs(workspace:GetDescendants()) do
            local model = part:FindFirstAncestorOfClass("Model")
            if part:IsA("BasePart") and not part:IsA("Terrain") and not (model and model:FindFirstChildOfClass("Humanoid")) then
                part.LocalTransparencyModifier = 0.6
                xray[part] = true
            end
        end
    end)
    toggle("Flashlight", function(v)
        if light then light:Destroy(); light = nil end
        if v and root then light = create("SpotLight", { Range = 60, Brightness = 5, Angle = 70 }, root) end
    end)
    toggle("Radar", function(v)
        if radar then radar:Destroy(); radar = nil end
        if not v then return end
        radar = round(create("Frame", { Size = UDim2.fromOffset(120,120), Position = UDim2.new(1,-130,0,60),
            BackgroundColor3 = gray(10), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, gui), 60)
        create("UIStroke", { Color = Color3.fromRGB(0,220,255), Thickness = 1.5 }, radar)
        round(create("Frame", { Size = UDim2.fromOffset(6,6), AnchorPoint = Vector2.new(.5,.5),
            Position = UDim2.fromScale(.5,.5), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, radar), 3)
    end)
    toggle("Instant Interact", function(v)
        for prompt, duration in pairs(prompts) do prompt.HoldDuration = duration end
        table.clear(prompts)
        if not v then return end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ProximityPrompt") then prompts[obj] = obj.HoldDuration; obj.HoldDuration = 0 end
        end
    end)
    toggle("FPS Boost", function(v)
        for obj in pairs(effects) do obj.Enabled = true end
        table.clear(effects)
        if not v then return end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if (obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire"))
                and obj.Enabled and not obj:IsDescendantOf(character) then
                effects[obj] = true
                obj.Enabled = false
            end
        end
    end)
    toggle("Infinite Zoom", function(v) LP.CameraMaxZoomDistance = v and 5000 or original.MaxZoom end)

    local timer = 0
    connect(RunService.Heartbeat, function(dt)
        if not root or not humanoid then return end
        local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
        local velocity = root.AssemblyLinearVelocity

        timer += dt
        if timer >= 0.1 then
            timer = 0
            table.insert(history, root.CFrame)
            if #history > 50 then table.remove(history, 1) end
            if grounded then safeSpot = root.CFrame end
        end
        if on["Anti-Void"] and root.Position.Y < workspace.FallenPartsDestroyHeight + 80 and safeSpot then
            root.AssemblyLinearVelocity = Vector3.zero
            teleport(safeSpot)
        end
        if on["Glide"] and velocity.Y < -12 then
            root.AssemblyLinearVelocity = Vector3.new(velocity.X, -12, velocity.Z)
        end
        if on["Spider"] and humanoid.MoveDirection.Magnitude > 0.1 then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { character }
            if workspace:Raycast(root.Position, humanoid.MoveDirection * 2.5, params) then
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, 30, velocity.Z)
            end
        end
        if on["Trampoline"] and grounded then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            root.AssemblyLinearVelocity = Vector3.new(velocity.X, 80, velocity.Z)
        end

        if radar then
            for _, child in ipairs(radar:GetChildren()) do
                if child.Name == "Dot" then child:Destroy() end
            end
            local yaw = select(2, workspace.CurrentCamera.CFrame:ToOrientation())
            local view = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
            for _, pl in ipairs(Players:GetPlayers()) do
                local other = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                if other then
                    local offset = view:PointToObjectSpace(other.Position)
                    local point = Vector2.new(offset.X, offset.Z) / 200
                    if point.Magnitude > 0.5 then point = point.Unit * 0.5 end
                    round(create("Frame", { Name = "Dot", Size = UDim2.fromOffset(6,6), AnchorPoint = Vector2.new(.5,.5),
                        Position = UDim2.fromScale(0.5 + point.X * 0.9, 0.5 + point.Y * 0.9),
                        BackgroundColor3 = flagged[pl] or WHITE, BorderSizePixel = 0 }, radar), 3)
                end
            end
        end
    end)
end

-- ===== DODGE AI =====
do
    local range, distance, chatPause = 12, 10, 20
    local lastDodge, lastChat, lastHealth, pending = 0, 0, nil, nil
    local lines = { "Not today!", "Too slow!", "Nice try!", "Missed me!", "You can't touch this!",
        "Almost had me!", "Better luck next time!", "Dodged!" }
    local HttpService = game:GetService("HttpService")

    -- what the AI has learned
    local function newBrain()
        return { attacks = {}, dirs = { Left = { 0, 0 }, Right = { 0, 0 }, Back = { 0, 0 } }, dodges = 0, hits = 0, range = 0 }
    end
    local brain, changed, ready = newBrain(), false, false

    local info = text("TextLabel", { Size = UDim2.new(1,-12,0,78), BackgroundColor3 = gray(30), TextWrapped = true }, pages.AI)
    round(info)
    register(info, "AI", "ai level stats")

    local function refresh()
        local known = 0
        for _ in pairs(brain.attacks) do known += 1 end
        local total = brain.dodges + brain.hits
        local rate = total > 0 and math.floor(brain.dodges / total * 100) or 0
        info.Text = "AI Level " .. (1 + math.floor(total / 10)) .. "\nKnown attacks: " .. known
            .. "\nDodged: " .. brain.dodges .. "  Hit: " .. brain.hits .. "  (" .. rate .. "%)"
    end
    refresh()

    local function learn(direction, success)
        local stats = brain.dirs[direction]
        stats[1] += 1
        if success then stats[2] += 1; brain.dodges += 1 else brain.hits += 1 end
        changed = true
        refresh()
    end

    -- mostly the best direction so far, sometimes a random one to keep learning
    local function chooseDirection()
        local names = { "Left", "Right", "Back" }
        if math.random() < 0.2 then return names[math.random(3)] end
        local best, bestScore = nil, -1
        for _, name in ipairs(names) do
            local stats = brain.dirs[name]
            local score = (stats[2] + 1) / (stats[1] + 2) + math.random() * 0.05
            if score > bestScore then best, bestScore = name, score end
        end
        return best
    end

    local function say()
        if not on["Dodge Chat"] or os.clock() - lastChat < chatPause or math.random() > 0.5 then return end
        lastChat = os.clock()
        local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
        local general = channels and channels:FindFirstChild("RBXGeneral")
        if general then
            task.spawn(function() pcall(general.SendAsync, general, lines[math.random(#lines)]) end)
        end
    end

    -- animated dash: smooth slide with trail, afterimages and camera kick
    local function ghost()
        for _, part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") and part ~= root then
                local copy = neonPart(part.Size, nil)
                copy.Anchored, copy.CFrame, copy.Transparency = true, part.CFrame, 0.5
                copy.Parent = workspace
                game:GetService("TweenService"):Create(copy, TweenInfo.new(0.35), { Transparency = 1 }):Play()
                game:GetService("Debris"):AddItem(copy, 0.4)
            end
        end
    end

    local function dash(offset)
        local body, hrp = character, root
        local a = create("Attachment", { Position = Vector3.new(0, 1.5, 0) }, hrp)
        local b = create("Attachment", { Position = Vector3.new(0, -2, 0) }, hrp)
        local trail = create("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.35, LightEmission = 1,
            Color = ColorSequence.new(fxColor), Transparency = NumberSequence.new(0.1, 1) }, hrp)
        local camera = workspace.CurrentCamera
        local tween = game:GetService("TweenService")
        local fov = camera.FieldOfView
        tween:Create(camera, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
            { FieldOfView = fov + 12 }):Play()

        task.spawn(function()
            local start, duration, done, nextGhost = os.clock(), 0.2, 0, 0
            while body.Parent and hrp.Parent do
                local t = math.min((os.clock() - start) / duration, 1)
                local eased = 1 - (1 - t) ^ 3
                body:PivotTo(body:GetPivot() + offset * (eased - done))
                done = eased
                hrp.AssemblyLinearVelocity = Vector3.zero
                if t >= nextGhost then nextGhost += 0.3; ghost() end
                if t >= 1 then break end
                RunService.Heartbeat:Wait()
            end
            task.wait(0.35)
            trail:Destroy(); a:Destroy(); b:Destroy()
        end)
    end

    local function dodge(from)
        if os.clock() - lastDodge < 0.8 then return end
        lastDodge = os.clock()
        local away = root.Position - from.Position
        away = Vector3.new(away.X, 0, away.Z)
        away = away.Magnitude > 0.1 and away.Unit or -root.CFrame.LookVector
        local direction = chooseDirection()
        local side = away:Cross(Vector3.yAxis)
        local offset = direction == "Back" and away or ((direction == "Left" and -side or side) + away * 0.3).Unit
        offset *= distance
        -- don't dodge into walls
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { character }
        local hit = workspace:Raycast(root.Position, offset, params)
        if hit then offset = offset.Unit * math.max(hit.Distance - 2, 0) end
        pending = { direction = direction, time = os.clock() }
        dash(offset)
        say()

        if not on["Counter Attack"] then return end
        task.delay(0.4, function()
            if not on["Counter Attack"] or not from.Parent or not character or not root or humanoid.Health <= 0 then return end
            local backpack = LP:FindFirstChildOfClass("Backpack")
            local tool = character:FindFirstChildOfClass("Tool") or (backpack and backpack:FindFirstChildOfClass("Tool"))
            if not tool then return end
            if tool.Parent ~= character then humanoid:EquipTool(tool) end
            local to = from.Position - root.Position
            to = Vector3.new(to.X, 0, to.Z)
            if to.Magnitude > 30 or to.Magnitude < 0.1 then return end
            root.CFrame = CFrame.lookAt(root.Position, root.Position + to)
            dash(to.Unit * math.max(to.Magnitude - 3.5, 0))
            task.wait(0.22)
            if tool.Parent == character then tool:Activate() end
        end)
    end

    section("AI", "Dodge System")
    addToggle("AI", "Auto Dodge", function() lastHealth, pending = nil, nil end)
    addToggle("AI", "Learning", nil, true)
    addToggle("AI", "Counter Attack")
    addToggle("AI", "Dodge Chat", nil, true)
    addSlider("AI", "Dodge Range", 5, 30, range, function(v) range = v end)
    addSlider("AI", "Dodge Distance", 5, 25, distance, function(v) distance = v end)
    addSlider("AI", "Chat Pause (s)", 10, 120, chatPause, function(v) chatPause = v end)
    addButton("AI", "Reset AI", function() brain = newBrain(); changed = true; refresh() end)

    local recent = {} -- attack animations seen in the last second
    connect(RunService.Heartbeat, function()
        if not on["Auto Dodge"] or not root or not humanoid or humanoid.Health <= 0 then lastHealth, pending = nil, nil; return end
        local now = os.clock()
        local hurt = lastHealth ~= nil and humanoid.Health < lastHealth
        lastHealth = humanoid.Health
        for id, seen in pairs(recent) do
            if now - seen > 1 then recent[id] = nil end
        end

        -- was the last dodge successful?
        if pending and (hurt or now - pending.time > (on["Counter Attack"] and 0.38 or 1)) then
            if on.Learning then learn(pending.direction, not hurt) end
            pending = nil
        end

        local reach = math.max(range, on.Learning and brain.range or 0)
        for _, pl in ipairs(Players:GetPlayers()) do
            local char = enemy(pl)
            local other = char and char:FindFirstChild("HumanoidRootPart")
            local gap = other and (other.Position - root.Position).Magnitude
            -- only react to enemies who hold a weapon or tool
            if other and char:FindFirstChildOfClass("Tool") and gap <= math.max(reach, 30) then
                local animator = char:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
                local facing = other.CFrame.LookVector:Dot((root.Position - other.Position).Unit) > 0.3
                local attack = false
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        local id = track.Animation and track.Animation.AnimationId
                        if id and track.TimePosition < 0.15 then
                            local action = track.Priority.Value >= Enum.AnimationPriority.Action.Value
                            recent[id] = now
                            if action or (on.Learning and brain.attacks[id]) then attack = true end
                        end
                    end
                end
                if hurt and on.Learning then
                    -- remember which animations hurt us and from how far away
                    for id in pairs(recent) do brain.attacks[id] = true end
                    brain.range = math.clamp(math.max(brain.range, math.ceil(gap)), 0, 30)
                    changed = true
                    refresh()
                end
                if gap <= reach and (hurt or (attack and facing)) then
                    dodge(other)
                    return
                end
            end
        end
    end)

    -- load and save (needs RafaelBrainServer, otherwise it only learns until you leave)
    local function remote()
        return game:GetService("ReplicatedStorage"):FindFirstChild("RafaelBrain")
    end
    task.spawn(function()
        local store = game:GetService("ReplicatedStorage"):WaitForChild("RafaelBrain", 10)
        if not store then return end
        local ok, data = pcall(store.InvokeServer, store, "load")
        if not ok or data == false then return end
        ready = true
        if type(data) == "string" then
            local decoded, saved = pcall(HttpService.JSONDecode, HttpService, data)
            if decoded and type(saved) == "table" and saved.dirs then brain = saved; refresh() end
        end
    end)
    task.spawn(function()
        while gui.Parent do
            task.wait(30)
            local store = remote()
            if store and ready and changed then
                changed = false
                pcall(store.InvokeServer, store, "save", HttpService:JSONEncode(brain))
            end
        end
    end)

    -- ===== AUTO SAVE (fall rescue) =====
    section("AI", "Rescue")
    local spot -- last solid ground you stood on = where you fell from
    addToggle("AI", "Auto Save", function() spot = nil end)
    connect(LP.CharacterAdded, function() spot = nil end)
    connect(RunService.Heartbeat, function()
        if not on["Auto Save"] or not root or not humanoid or on.Fly then return end
        if humanoid.FloorMaterial ~= Enum.Material.Air then
            -- only save if there is anchored ground right under your center, so you don't land half over the edge
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { character }
            params.RespectCanCollide = true
            local hit = workspace:Raycast(root.Position, Vector3.new(0, -(humanoid.HipHeight + root.Size.Y / 2 + 1.5), 0), params)
            if hit and (hit.Instance:IsA("Terrain") or hit.Instance.Anchored) then spot = root.CFrame end
        end
        if not spot then return end
        local falling = root.AssemblyLinearVelocity.Y < -50 and root.Position.Y < spot.Position.Y - 25
        if falling or root.Position.Y < workspace.FallenPartsDestroyHeight + 80 then
            root.AssemblyLinearVelocity = Vector3.zero
            character:PivotTo(spot + Vector3.new(0, 1, 0))
        end
    end)
end

-- ===== EXPLOITER RADAR =====
do
    local YELLOW, RED = Color3.fromRGB(255,210,0), Color3.fromRGB(255,30,30)
    local data = {} -- player -> movement history
    local timer = 0

    local function alarm(red)
        local s = create("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 1,
            PlaybackSpeed = red and 0.6 or 1.1 }, game:GetService("SoundService"))
        s:Play()
        game:GetService("Debris"):AddItem(s, 3)
    end

    local function removeVisual(d)
        if d.tag then d.tag:Destroy(); d.tag = nil end
        if d.highlight then d.highlight:Destroy(); d.highlight = nil end
    end

    local function forget(pl)
        if data[pl] then removeVisual(data[pl]) end
        data[pl], flagged[pl] = nil, nil
    end

    section("Targets", "Exploiter Radar")
    local info = text("TextLabel", { Size = UDim2.new(1,-12,0,70), BackgroundColor3 = gray(30), TextWrapped = true,
        Text = "Radar off" }, pages.Targets)
    round(info)
    register(info, "Targets", "exploiter radar cheater")
    addToggle("Targets", "Cheater Radar", function(v)
        for pl in pairs(data) do forget(pl) end
        info.Text = v and "Watching..." or "Radar off"
    end)
    connect(Players.PlayerRemoving, forget)

    connect(RunService.Heartbeat, function(dt)
        if not on["Cheater Radar"] then return end
        timer += dt
        if timer < 0.2 then return end
        local step = timer
        timer = 0
        local names = {}

        for _, pl in ipairs(Players:GetPlayers()) do
            if pl == LP then continue end
            local char = pl.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local d = data[pl] or { score = 0, level = 0, air = 0 }
            data[pl] = d
            if not hrp or not hum or hum.Health <= 0 then d.last = nil; continue end

            if d.char ~= char then d.char, d.last, d.air, d.born = char, nil, 0, os.clock() end
            local pos = hrp.Position
            -- short grace period after spawning, seats and vehicles don't count
            if d.last and os.clock() - d.born > 3 and not hum.Sit then
                local move = pos - d.last
                local flatSpeed = Vector3.new(move.X, 0, move.Z).Magnitude / step
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { char }
                params.RespectCanCollide = true

                if move.Magnitude > 60 then
                    d.score += 4 -- teleport
                elseif flatSpeed > math.max(hum.WalkSpeed, 16) * 1.8 + 10 then
                    d.score += 1 -- speed
                end
                -- flying: far above the ground without falling for more than 2 seconds
                local below = workspace:Raycast(pos, Vector3.new(0, -12, 0), params)
                d.air = (not below and math.abs(move.Y / step) < 6) and d.air + step or 0
                if d.air > 2 then d.score += 0.8 end
                -- noclip: moved straight through a solid wall
                local wall = move.Magnitude > 1 and move.Magnitude < 60 and workspace:Raycast(d.last, move, params)
                if wall and wall.Instance.Anchored and not wall.Instance:IsA("Terrain") then d.score += 2 end
            end
            d.last = pos
            d.score = math.clamp(d.score - step * 0.25, 0, 20)

            local level = d.score >= 12 and 2 or d.score >= 4 and 1 or 0
            if level > d.level then
                d.level = level -- a mark stays until the radar is switched off or the player leaves
                alarm(level == 2)
                removeVisual(d)
            end

            if d.level > 0 then
                local color = d.level == 2 and RED or YELLOW
                flagged[pl] = color
                table.insert(names, (d.level == 2 and "CHEATER: " or "Suspect: ") .. pl.DisplayName)
                local head = char:FindFirstChild("Head")
                if head and (not d.tag or d.tag.Parent ~= head) then
                    if d.tag then d.tag:Destroy() end
                    d.tag = create("BillboardGui", { Size = UDim2.fromOffset(130,24), StudsOffset = Vector3.new(0,4,0),
                        AlwaysOnTop = true }, head)
                    text("TextLabel", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, TextColor3 = color,
                        Text = d.level == 2 and "⚠ CHEATER" or "? SUSPECT", TextSize = 16, TextStrokeTransparency = 0 }, d.tag)
                end
                -- colored ESP: reuse the normal ESP outline if it is on
                local m = marks[pl]
                if m and m.highlight and m.highlight.Parent == char then
                    if d.highlight then d.highlight:Destroy(); d.highlight = nil end
                    m.highlight.FillColor, m.highlight.OutlineColor = color, color
                elseif not d.highlight or d.highlight.Parent ~= char then
                    if d.highlight then d.highlight:Destroy() end
                    d.highlight = create("Highlight", { FillColor = color, OutlineColor = color, FillTransparency = 0.5 }, char)
                end
            end
        end
        info.Text = #names > 0 and table.concat(names, "\n") or "Watching... nobody suspicious"
        info.Size = UDim2.new(1,-12,0, math.max(#names * 16 + 12, 40))
    end)
end

-- ===== THROW PARTS (needs RafaelPartsServer) =====
addButton("Combat", "Throw Parts At Target", function()
    local remote = game:GetService("ReplicatedStorage"):FindFirstChild("RafaelParts")
    if remote and target then remote:FireServer(target) end
end)

-- ===== SKY =====
do
    local aurora, segments, oldTime
    local snow, snowPart
    local starsOn, nextStar = false, 0

    local function skyPart(size, color, parent)
        local part = neonPart(size, nil)
        part.Anchored, part.Color = true, color
        part.Parent = parent
        return part
    end

    addToggle("World", "Aurora Sky", function(v)
        if v then
            oldTime = Lighting.ClockTime
            aurora = create("Folder", { Name = "RafaelAurora" }, workspace)
            segments = {}
            for band = 1, 3 do
                for i = 1, 40 do
                    local part = skyPart(Vector3.new(34, 90, 1), WHITE, aurora)
                    part.Transparency = 0.75
                    table.insert(segments, { part = part, band = band, i = i })
                end
            end
        else
            if aurora then aurora:Destroy(); aurora = nil end
            if oldTime then Lighting.ClockTime = oldTime end
        end
    end)

    addToggle("World", "Snowfall", function(v)
        if v then
            snowPart = skyPart(Vector3.new(120, 1, 120), WHITE, workspace)
            snowPart.Transparency = 1
            snow = create("ParticleEmitter", { Rate = 250, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(6, 10),
                EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(15, 15), LightEmission = 0.6,
                Size = NumberSequence.new(0.25) }, snowPart)
        elseif snowPart then
            snowPart:Destroy(); snowPart, snow = nil, nil
        end
    end)

    addToggle("World", "Shooting Stars", function(v) starsOn = v end)

    connect(RunService.RenderStepped, function()
        local t = os.clock()
        local center = workspace.CurrentCamera.CFrame.Position
        if aurora then
            Lighting.ClockTime = 0
            for _, seg in ipairs(segments) do
                local x = (seg.i - 20) * 30
                local wave = math.sin(seg.i * 0.3 + t * 0.6 + seg.band * 2)
                local pos = center + Vector3.new(x, 260 + seg.band * 35 + wave * 25, -350 + seg.band * 220 + wave * 60)
                seg.part.CFrame = CFrame.new(pos)
                seg.part.Size = Vector3.new(30, 60 + 40 * math.abs(math.sin(seg.i * 0.5 - t)), 1)
                seg.part.Color = Color3.fromHSV(0.38 + 0.4 * (math.sin(seg.i * 0.15 + t * 0.3 + seg.band) + 1) / 2, 0.8, 1)
            end
        end
        if snowPart then snowPart.CFrame = CFrame.new(center + Vector3.new(0, 40, 0)) end
        if starsOn and t > nextStar then
            nextStar = t + 0.5 + math.random()
            local start = center + Vector3.new(math.random(-300, 300), math.random(150, 250), math.random(-300, 300))
            local goal = start + Vector3.new(math.random(-200, 200), -90, math.random(-200, 200))
            local star = skyPart(Vector3.new(0.6, 0.6, 14), WHITE, workspace)
            star.CFrame = CFrame.lookAt(start, goal)
            game:GetService("TweenService"):Create(star, TweenInfo.new(1),
                { CFrame = CFrame.lookAt(goal, goal + (goal - start)), Transparency = 1 }):Play()
            game:GetService("Debris"):AddItem(star, 1.1)
        end
    end)
end

-- ===== UTILITY / HUD =====
for _, name in ipairs({ "FPS", "Coordinates", "Players", "Health", "Clock", "Ping" }) do
    addToggle("Utility", name)
end

local function resetAll()
    for _, set in pairs(toggles) do set(false) end
    toggles["Auto Rotate"](true)
    resetCamera()
    if humanoid and speedChanged then humanoid.WalkSpeed = game:GetService("StarterPlayer").CharacterWalkSpeed end
    if humanoid and jumpChanged then humanoid.JumpPower = game:GetService("StarterPlayer").CharacterJumpPower end
    speedChanged, jumpChanged = false, false
    if character then loadCharacter(character) end
end
addButton("Utility", "Reset All", resetAll)

local hud = round(text("TextLabel", { Size = UDim2.fromOffset(220,0), AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.fromOffset(10,60), BackgroundColor3 = gray(10), BackgroundTransparency = 0.15,
    Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left, Visible = false }, gui))

-- ===== INPUT =====
local dragInput, dragStart, startPos
header.Active, main.Active = true, true
connect(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragInput, dragStart, startPos = input, input.Position, main.Position
    end
end)

connect(UIS.InputChanged, function(input)
    local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
    if not isMouse and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if activeSlider then
        activeSlider(input.Position.X)
    elseif dragInput and (isMouse or input == dragInput) then
        local d = input.Position - dragStart
        local view = workspace.CurrentCamera.ViewportSize
        local maxX, maxY = view.X / 2 - 40, view.Y / 2 - 40
        main.Position = UDim2.new(0.5, math.clamp(startPos.X.Offset + d.X, -maxX, maxX),
            0.5, math.clamp(startPos.Y.Offset + d.Y, -maxY, maxY))
    end
end)

connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeSlider = nil
        if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragInput = nil end
        for _, page in pairs(pages) do page.ScrollingEnabled = true end
        resultsPage.ScrollingEnabled = true
    end
end)

connect(UIS.InputBegan, function(input, processed)
    if processed then return end
    if unlocked and input.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

connect(UIS.JumpRequest, function()
    if on["Infinite Jump"] and humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ===== LOOPS =====
connect(RunService.Stepped, function()
    if not on.Noclip or not character then return end
    for _, p in ipairs(character:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            noclipped[p] = true
            p.CanCollide = false
        end
    end
end)

-- after the camera, otherwise LocalTransparencyModifier gets overwritten
RunService:BindToRenderStep("RafaelHide", Enum.RenderPriority.Camera.Value + 1, function()
    if on["Hide Character"] then
        setHidden(1)
    elseif on["Hide Accessories"] and character then
        for _, a in ipairs(character:GetChildren()) do
            local h = a:IsA("Accessory") and a:FindFirstChild("Handle")
            if h then h.LocalTransparencyModifier = 1 end
        end
    end
end)

local elapsed, frames = 0, 0
connect(RunService.RenderStepped, function(dt)
    if on["Mouse Lock"] then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end
    if on["Auto Jump"] and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then humanoid.Jump = true end
    if flyVelocity and humanoid then
        -- joystick forward = fly where the camera looks
        local cam = workspace.CurrentCamera.CFrame
        local flat = Vector3.yAxis:Cross(cam.RightVector).Unit
        local move = humanoid.MoveDirection
        local forward = move:Dot(flat)
        local side = move - flat * forward
        -- boost pitch slightly so you can still fly straight up
        local pitch = math.asin(math.clamp(cam.LookVector.Y, -1, 1))
        pitch = math.clamp(pitch * 1.15, -math.pi / 2, math.pi / 2)
        local aim = flat * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)
        flyVelocity.VectorVelocity = flyVelocity.VectorVelocity:Lerp((aim * forward + side) * S.FlySpeed, 1 - math.exp(-12 * dt))
        if flyAlign then flyAlign.CFrame = CFrame.lookAt(Vector3.zero, flat) end
    end

    -- update ESP and HUD only 4x per second
    elapsed += dt
    frames += 1
    if elapsed < 0.25 then return end
    local fps = math.floor(frames / elapsed + 0.5)
    elapsed, frames = 0, 0
    local island = gui:FindFirstChild("Island")
    if island then island.Info.Text = os.date("%H:%M:%S") .. "  •  " .. fps .. " FPS" end
    if on.ESP or on["Name Tags"] then updateMarks() end

    local lines = {}
    if on.FPS then table.insert(lines, "FPS: " .. fps) end
    if on.Coordinates and root then
        local p = root.Position
        table.insert(lines, string.format("XYZ: %d, %d, %d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z)))
    end
    if on.Players then table.insert(lines, "Players: " .. #Players:GetPlayers()) end
    if on.Health and humanoid then table.insert(lines, "Health: " .. math.floor(humanoid.Health)) end
    if on.Clock then table.insert(lines, "Time: " .. os.date("%H:%M:%S")) end
    if on.Ping then
        local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString() end)
        table.insert(lines, "Ping: " .. (ok and ping or "N/A"))
    end
    hud.Text = table.concat(lines, "\n")
    hud.Visible = #lines > 0
end)

-- ===== MENU =====
local tweens = game:GetService("TweenService")
local openButton = round(text("TextButton", { Name = "Island", Size = UDim2.fromOffset(240,40), AnchorPoint = Vector2.new(0.5,0),
    Position = UDim2.new(0.5,0,0,10), BackgroundColor3 = BLACK, Text = "", AutoButtonColor = false,
    ClipsDescendants = true, Visible = false, ZIndex = 10 }, gui), 20)

-- rotating glowing border
local islandStroke = create("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 2 }, openButton)
local islandGradient = create("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,220,255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170,80,255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255,40,140)) }) }, islandStroke)

local dot = round(create("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0,22,0.5,0),
    Size = UDim2.fromOffset(10,10), BorderSizePixel = 0 }, openButton), 10)
local islandTitle = text("TextLabel", { Size = UDim2.new(1,-90,0,18), Position = UDim2.fromOffset(42,4),
    BackgroundTransparency = 1, Text = "RAFAEL SCRIPT", TextSize = 13 }, openButton)
local islandInfo = text("TextLabel", { Name = "Info", Size = UDim2.new(1,-90,0,14), Position = UDim2.fromOffset(42,22),
    BackgroundTransparency = 1, Text = os.date("%H:%M:%S"), TextSize = 10, TextColor3 = gray(160) }, openButton)

-- dancing bars on the right
local waves = {}
for i = 1, 5 do
    waves[i] = round(create("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(1,-46 + i * 6,0.5,0),
        Size = UDim2.fromOffset(3,8), BorderSizePixel = 0 }, openButton), 2)
end

-- moving light stripe
local shine = create("Frame", { Size = UDim2.new(0,40,1,0), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, openButton)
create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0,1),
    NumberSequenceKeypoint.new(0.5,0.85), NumberSequenceKeypoint.new(1,1) }) }, shine)

connect(RunService.RenderStepped, function()
    if not openButton.Visible then return end
    local t = os.clock()
    local color = Color3.fromHSV(t * 0.15 % 1, 0.8, 1)
    islandGradient.Rotation = t * 150 % 360
    islandStroke.Thickness = 2 + math.sin(t * 3) * 0.7
    dot.BackgroundColor3 = color
    dot.Size = UDim2.fromOffset(10 + math.sin(t * 5) * 2, 10 + math.sin(t * 5) * 2)
    for i, bar in ipairs(waves) do
        bar.BackgroundColor3 = color
        bar.Size = UDim2.fromOffset(3, 6 + math.abs(math.sin(t * 6 + i * 0.9)) * 16)
    end
    shine.Position = UDim2.new((t % 2.5) / 1.5, -40, 0, 0)
end)

connect(main:GetPropertyChangedSignal("Visible"), function()
    openButton.Visible = unlocked and not main.Visible
    if openButton.Visible then
        openButton.Size = UDim2.fromOffset(40,40)
        tweens:Create(openButton, TweenInfo.new(0.6, Enum.EasingStyle.Elastic), { Size = UDim2.fromOffset(240,40) }):Play()
    end
end)
addButton("Utility", "Hide Menu", function() main.Visible = false end)
local opening = false
connect(openButton.Activated, function()
    if opening then return end
    opening = true
    tweens:Create(openButton, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(280,50) }):Play()
    task.wait(0.2)
    opening = false
    if gui.Parent then main.Visible = true end
end)

local minimized = false
connect(minimize.Activated, function()
    minimized = not minimized
    sidebar.Visible = not minimized
    searchBox.Visible = not minimized
    switchPage(currentPage)
    if minimized then pages[currentPage].Visible = false end
    main.Size = UDim2.fromOffset(400, minimized and 52 or 500)
end)

connect(close.Activated, function() main.Visible = false end)

local function shutdown()
    resetAll()
    RunService:UnbindFromRenderStep("RafaelAim")
    for pl in pairs(marks) do clearMark(pl) end
    RunService:UnbindFromRenderStep("RafaelHide")
    for _, c in ipairs(connections) do c:Disconnect() end
    gui:Destroy()
end
addButton("Utility", "Close Script", shutdown)

connect(LP.CharacterAdded, loadCharacter)
if LP.Character then loadCharacter(LP.Character) end
switchPage("Movement")

-- ===== SOUNDS =====
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local function play(file, pitch, volume)
    local s = Instance.new("Sound")
    s.SoundId = "rbxasset://sounds/" .. file
    s.PlaybackSpeed = pitch or 1
    s.Volume = volume or 0.5
    s.Parent = SoundService -- keeps playing even if the menu closes
    s:Play()
    game:GetService("Debris"):AddItem(s, 3)
end

for _, b in ipairs(gui:GetDescendants()) do
    if b:IsA("TextButton") and b ~= close then
        connect(b.Activated, function()
            -- wait so the toggle state is updated
            task.defer(function()
                local pitch = 1
                local state = b:GetAttribute("On")
                if state ~= nil then pitch = state and 1.3 or 0.8 end
                play("clickfast.wav", pitch)
            end)
        end)
    end
end
close.Activated:Connect(function() play("clickfast.wav", 0.6) end)

-- ===== DESIGN =====
do
    local cyan, violet = Color3.fromRGB(0,220,255), Color3.fromRGB(170,80,255)
    local function shade(obj, top, bottom, rotation)
        create("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = rotation or 90 }, obj)
    end

    -- gradient backgrounds
    main.BackgroundColor3, header.BackgroundColor3, sidebar.BackgroundColor3 = WHITE, WHITE, WHITE
    shade(main, Color3.fromRGB(22,20,34), Color3.fromRGB(8,8,12))
    shade(header, Color3.fromRGB(42,32,66), Color3.fromRGB(16,22,34), 0)
    shade(sidebar, Color3.fromRGB(26,24,38), Color3.fromRGB(14,14,20))

    -- gradient title, subtitle and glow line
    for _, label in ipairs(header:GetChildren()) do
        if label:IsA("TextLabel") then
            label.Size, label.Position = UDim2.new(1,-100,0,26), UDim2.fromOffset(15,6)
            shade(label, cyan, violet, 0)
        end
    end
    text("TextLabel", { Size = UDim2.new(1,-100,0,14), Position = UDim2.fromOffset(15,32), BackgroundTransparency = 1,
        Text = "V4  •  Mobile Edition", TextSize = 10, TextColor3 = gray(160),
        TextXAlignment = Enum.TextXAlignment.Left }, header)
    local line = create("Frame", { Size = UDim2.new(1,-24,0,2), Position = UDim2.new(0,12,1,-1),
        BackgroundColor3 = WHITE, BorderSizePixel = 0 }, header)
    shade(line, cyan, violet, 0)

    -- colored bar on the active tab
    for _, tab in pairs(tabs) do
        tab.TextXAlignment = Enum.TextXAlignment.Left
        create("UIPadding", { PaddingLeft = UDim.new(0,10) }, tab)
        local mark = round(create("Frame", { Size = UDim2.fromOffset(3,22), Position = UDim2.new(0,-7,0.5,-11),
            BackgroundColor3 = cyan, BorderSizePixel = 0 }, tab), 2)
        local function update()
            local active = tab.BackgroundColor3 == gray(75)
            mark.Visible = active
            tab.TextColor3 = active and cyan or gray(210)
        end
        connect(tab:GetPropertyChangedSignal("BackgroundColor3"), update)
        update()
    end

    -- cards inside pages
    for _, page in pairs(pages) do
        for _, item in ipairs(page:GetChildren()) do
            if item:IsA("Frame") or (item:IsA("TextButton")) then
                shade(item, WHITE, gray(185))
            end
        end
    end
end

-- ===== BUTTON EFFECT =====
local function glow(b)
    if not b:IsA("TextButton") or b.Name == "Island" then return end
    local edge = create("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2,
        Color = Color3.fromRGB(0,220,255), Transparency = 1 }, b)
    connect(b.Activated, function()
        edge.Transparency = 0
        TweenService:Create(edge, TweenInfo.new(0.4), { Transparency = 1 }):Play()
    end)
end
for _, b in ipairs(gui:GetDescendants()) do glow(b) end

-- ===== PLAYER LIST =====
local playerRows = {}
local function updateList()
    for pl, b in pairs(playerRows) do
        if pl.Parent ~= Players then b:Destroy(); playerRows[pl] = nil end
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and not playerRows[pl] then
            local b = round(text("TextButton", { Size = UDim2.new(1,-12,0,42), LayoutOrder = 5000,
                BackgroundColor3 = gray(30), Text = pl.DisplayName .. "  (@" .. pl.Name .. ")", TextWrapped = true },
                pages.Targets))
            playerRows[pl] = b
            glow(b)
            connect(b.Activated, function()
                target = pl
                targetButton.Text = "Target: " .. pl.DisplayName
                play("clickfast.wav", 1.1)
            end)
        end
    end
    for pl, b in pairs(playerRows) do b.BackgroundColor3 = gray(pl == target and 90 or 30) end
end
connect(RunService.Heartbeat, updateList)

-- ===== LOADING SCREEN =====
local oldKey = PG:FindFirstChild("RAFAEL_KEY")
if oldKey then oldKey:Destroy() end
local oldLoader = PG:FindFirstChild("RAFAEL_LOADING")
if oldLoader then oldLoader:Destroy() end

local loader = create("ScreenGui", { Name = "RAFAEL_LOADING", ResetOnSpawn = false,
    IgnoreGuiInset = true, DisplayOrder = 100 }, PG)
local screen = create("CanvasGroup", { Size = UDim2.fromScale(1,1), BackgroundColor3 = BLACK,
    BorderSizePixel = 0 }, loader)
create("TextButton", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "",
    Modal = true }, screen) -- blocks input behind it

text("TextLabel", { Size = UDim2.new(1,0,0,40), Position = UDim2.new(0,0,0.5,-50),
    BackgroundTransparency = 1, Text = "RAFAEL SCRIPT", TextSize = 28 }, screen)
local status = text("TextLabel", { Size = UDim2.new(1,0,0,20), Position = UDim2.new(0,0,0.5,22),
    BackgroundTransparency = 1, Text = "Loading... 0%", TextColor3 = gray(160) }, screen)

local track = round(create("Frame", { Size = UDim2.fromOffset(240,6), AnchorPoint = Vector2.new(0.5,0.5),
    Position = UDim2.fromScale(0.5,0.5), BackgroundColor3 = gray(45), BorderSizePixel = 0 }, screen), 3)
local bar = round(create("Frame", { Size = UDim2.fromScale(0,1), BackgroundColor3 = WHITE,
    BorderSizePixel = 0 }, track), 3)

main.Visible = false
task.spawn(function()
    local duration = 2.5
    TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
        { Size = UDim2.fromScale(1,1) }):Play()
    local start = os.clock()
    while os.clock() - start < duration do
        status.Text = "Loading... " .. math.floor(bar.Size.X.Scale * 100) .. "%"
        task.wait()
    end
    status.Text = "Ready"
    play("electronicpingshort.wav", 1, 0.4)
    task.wait(0.4)
    local fade = TweenService:Create(screen, TweenInfo.new(0.4), { GroupTransparency = 1 })
    fade:Play()
    fade.Completed:Wait()
    loader:Destroy()
    if not gui.Parent then return end

    local keyGui = create("ScreenGui", { Name = "RAFAEL_KEY", ResetOnSpawn = false, DisplayOrder = 100 }, PG)
    local box = round(create("Frame", { Size = UDim2.fromOffset(260,170), AnchorPoint = Vector2.new(0.5,0.5),
        Position = UDim2.fromScale(0.5,0.45), BackgroundColor3 = gray(12) }, keyGui), 14)
    create("UIStroke", { Color = gray(200), Thickness = 1.5 }, box)
    local title = text("TextLabel", { Size = UDim2.new(1,0,0,45), BackgroundTransparency = 1,
        Text = "🔑 Enter Key", TextSize = 17 }, box)
    local input = round(create("TextBox", { Size = UDim2.new(1,-30,0,40), Position = UDim2.fromOffset(15,52),
        BackgroundColor3 = gray(30), TextColor3 = WHITE, Text = "", PlaceholderText = "Key...", Font = Enum.Font.Gotham,
        TextSize = 18, ClearTextOnFocus = false, BorderSizePixel = 0 }, box))
    local button = round(text("TextButton", { Size = UDim2.new(1,-30,0,42), Position = UDim2.fromOffset(15,108),
        BackgroundColor3 = WHITE, TextColor3 = BLACK, Text = "Confirm", TextSize = 15 }, box))
    button.Activated:Connect(function()
        if input.Text:gsub("%s", "") == "2395" then
            unlocked = true
            play("electronicpingshort.wav", 1.2)
            keyGui:Destroy()
            main.Visible = true
        else
            title.Text = "Wrong Key"
            input.Text = ""
            play("clickfast.wav", 0.5)
        end
    end)
end)
print("RAFAEL SCRIPT V3.0 loaded")

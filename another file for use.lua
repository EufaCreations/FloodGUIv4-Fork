-- TRINITY HACKS BOII
-- Fly, Speed, Jump Boost, ESP, Role ESP, Item ESP, Ceiling Walk, Black Hole, ScriptBlox browser, Click TP, Noclip, Hitbox Expand, Fullbright, Aimbot
-- Client-side (FE compatible). UI: WindUI (needs an executor: uses loadstring + HttpGet).
-- Open/close the menu with Insert or the window's own minimize/open button.
-- Lock On: sticks to the nearest player/NPC in the aim circle. Press Z to release/switch.
--
-- TRACE: prints "[Trinity TRACE] ..." checkpoints to your executor's console (F9) as the
-- script loads, so if it fails, the LAST line printed shows exactly how far it got.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local WindUI -- loaded further down
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local mouse = lp:GetMouse()

local function trace(msg)
	print("[Trinity TRACE] " .. tostring(msg))
end
trace("script started")

-- Minimal, dependency-free crash reporter: this does not rely on anything defined later in
-- the script, so it still works even if the crash happens on the very first line below.
local function reportCrash(msg)
	warn("[Trinity] Script failed: " .. tostring(msg))
	local ok = pcall(function()
		local parent
		pcall(function() parent = gethui and gethui() end)
		parent = parent or lp:WaitForChild("PlayerGui", 5)
		local gui = Instance.new("ScreenGui")
		gui.Name = "TrinityCrash"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 999
		gui.Parent = parent
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.9, 0.3)
		label.Position = UDim2.fromScale(0.05, 0.35)
		label.BackgroundColor3 = Color3.new(0, 0, 0)
		label.BackgroundTransparency = 0.2
		label.TextColor3 = Color3.fromRGB(255, 80, 80)
		label.TextWrapped = true
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = "TRINITY SCRIPT FAILED:\n" .. tostring(msg)
			.. "\n\n(Send this text to whoever made the script.)"
		label.Parent = gui
	end)
	if not ok then
		print("[Trinity] Script failed and the fallback GUI also failed: " .. tostring(msg))
	end
end

-- Everything below is wrapped in one big pcall. If ANY part of this script errors, you get a
-- clear on-screen message (and a console warning) instead of the script silently doing
-- nothing, no matter which feature the error came from.
local function main()
trace("main() started - setting up state/config")

local state = {
	Fly = false, Speed = false, Jump = false, ESP = false, ClickTP = false,
	Noclip = false, Hitbox = false, Fullbright = false, Aimbot = false,
	TeamCheck = true, WallCheck = true,
	LockOn = false, NPCs = true, Reach = false, Invisible = false,
	Follow = false, Orbit = false, Stare = false, BlackHole = false,
	AnimLoop = true,
	ReturnOnDeath = false, ESPNPCs = true, ChaseESP = true, KillMessages = true, SBVerified = false, SBFree = false, SBNoPatched = true, SBNoKey = false, SBThisGame = false, HitboxVisible = true, ReachBox = true, RoleESP = false, CeilingWalk = false, ItemESP = false, ItemPrompts = false, AntiKick = true, NoFog = false, TimeLock = false, GodMode = false, SwimAir = false, Gravity = false, Dodge = false, DodgeAnim = true, DodgeLunge = true, DodgeSide = true,
	AntiFling = false, Xray = false,
}
local cfg = {
	FlySpeed = 60, WalkSpeed = 50, JumpPower = 120, HitboxSize = 15,
	ReachSize = 15,  -- tool handle size
	TpDistance = 3,  -- studs behind the player when teleporting
	FollowDistance = 5, -- studs behind the target
	FollowHeight = 3,   -- studs above the target (float height)
	FollowSmooth = 1,   -- 1 = glued to the target, higher = slower catch-up
	OrbitRadius = 8,    -- studs
	OrbitSpeed = 90,    -- degrees per second
	AnimSpeed = 100,    -- animation speed in percent (100 = normal)
	AimFOV = 150,    -- aim circle radius in pixels
	AimSmooth = 1,   -- 1 = instant lock, higher = slower/smoother
	FlingTime = 2,   -- seconds spent on each fling attempt
	FlingPower = 100, -- fling strength (100 = default, higher = harder)
	TimeOfDay = 14,   -- hour used by Lock Time of Day (24 = midnight)
	SwimSpeed = 40,   -- up/down speed while swimming on air
	GravityValue = 0, -- gravity used by Custom Gravity (0 = none, ~196 = normal)
	DodgeRange = 15,    -- studs: how close an attacker must be to trigger a dodge
	DodgeDistance = 10, -- studs you jump away
	DodgeCooldown = 1,  -- seconds between dodges
	DodgeLungeSpeed = 35, -- studs/sec toward you that counts as a lunge
	AntiFlingSpeed = 200, -- velocity (studs/sec) above which you get stopped
	CeilingSpeed = 30, -- studs/sec while walking on the ceiling
	CeilingReach = 40,
	BlackHoleRange = 60,       -- studs: how far away parts get pulled in from
	BlackHoleOrbitRadius = 12, -- studs: how far the orbit is from you
	BlackHoleSpeed = 60,       -- degrees/sec the parts orbit at
	BlackHolePull = 2,         -- 1 = snaps instantly to its orbit spot, higher = floats in slower
	BlackHoleMax = 30,         -- most parts it will grab at once
	ChaseScanRange = 60, -- studs: how far out Chase ESP looks for threats (locked to 60-70)
	ChaseSpeed = 8,       -- studs/sec closing speed that counts as "chasing"
	ChaseConfirm = 2,     -- consecutive closing scans needed before it's flagged (cuts down false alarms)
	ItemRange = 300, -- Item ESP: how far away (studs) items are shown
	XrayAmount = 70, -- X-Ray: how see-through walls get, in percent (95 = almost invisible)
	KillRange = 20, -- studs: how close you must be to a death for it to count as your kill
}
local default = { WalkSpeed = 16, JumpPower = 50 }

-- Background image (executor): put a PNG/JPG in your executor's workspace folder
-- and set its file name here. Leave "" for the default WindUI background.
local BG_FILE = "trinity_bg.png"
-- Or use a Roblox asset ID instead (0 = off):
local BG_IMAGE_ID = 0
local MIN_VAL, MAX_VAL = 1, 99999 -- allowed range for every adjustable value
local MENU_KEY = Enum.KeyCode.Insert -- WindUI open/close key

local function getChar() return lp.Character end
local function getHum() local c = getChar() return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = getChar() return c and c:FindFirstChild("HumanoidRootPart") end
local killAlert -- defined further down, once the message/banner helpers exist; fires on a nearby kill

---------------------------------------------------------------- FLY
local bv, bg
local function stopFly()
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	local hum = getHum()
	if hum then hum.PlatformStand = false end
end

local function updateFly()
	local hum, root = getHum(), getRoot()
	if not (hum and root) then return end
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		bv.Velocity = Vector3.zero
		bv.Parent = root
		bg = Instance.new("BodyGyro")
		bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
		bg.P = 9e4
		bg.Parent = root
	end
	hum.PlatformStand = true
	local rel = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
	local flat = Vector2.new(rel.X, rel.Z)
	if flat.Magnitude > 0 then flat = flat.Unit end
	local dir = cam.CFrame.RightVector * flat.X + cam.CFrame.LookVector * -flat.Y
	if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
	if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
	bv.Velocity = dir * cfg.FlySpeed
	bg.CFrame = cam.CFrame
end

---------------------------------------------------------------- ROLE DETECTION (for Role ESP)
-- Reads a player's role from what they carry or which team they are on:
--   Knife            -> Murderer (red)
--   Gun / Revolver   -> Sheriff  (blue)
--   Team             -> the team's name and color
--   nobody has tools -> "Player" (white); if the server uses knife/gun roles -> "Innocent" (green)
-- Built for Murder Mystery style games. Other games just show team names.
local toolRole, getRole
do
	local ROLE_COLORS = {
		Murderer = Color3.fromRGB(255, 40, 40),
		Sheriff = Color3.fromRGB(60, 140, 255),
		Innocent = Color3.fromRGB(60, 220, 90),
	}

	toolRole = function(plr)
		local role
		for _, container in ipairs({ plr.Character, plr:FindFirstChild("Backpack") }) do
			if container then
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then
						local n = item.Name:lower()
						if n:find("knife") then return "Murderer" end
						if n:find("gun") or n:find("revolver") or n:find("pistol") then role = "Sheriff" end
					end
				end
			end
		end
		return role
	end

	getRole = function(plr, toolBased, schemeInUse)
		if toolBased then return toolBased, ROLE_COLORS[toolBased] end
		if plr.Team then return plr.Team.Name, plr.TeamColor.Color end
		if schemeInUse then return "Innocent", ROLE_COLORS.Innocent end
		return "Player", Color3.new(1, 1, 1)
	end
end

---------------------------------------------------------------- ESP (players + NPCs)
local targets = {} -- [model] = humanoid (filled by the target list below)
local espObjects = {} -- [model] = { highlight, billboard }

local function removeESP(model)
	if espObjects[model] then
		for _, o in ipairs(espObjects[model]) do o:Destroy() end
		espObjects[model] = nil
	end
end

local function addESP(model, isNPC)
	removeESP(model)
	local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
	if not head then return end
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.6
	hl.FillColor = isNPC and Color3.fromRGB(255, 170, 0) or Color3.fromRGB(255, 60, 60) -- NPCs orange, players red
	hl.Parent = model
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(160, 30)
	g.StudsOffset = Vector3.new(0, 2.5, 0)
	g.AlwaysOnTop = true
	g.Adornee = head
	g.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Name = "Info"
	label.Parent = g
	-- click the highlighted player/NPC in the 3D world to warp right next to them
	local cd = Instance.new("ClickDetector")
	cd.MaxActivationDistance = 1000
	cd.Parent = head
	cd.MouseClick:Connect(function(clicker)
		if clicker ~= lp then return end
		local char, myRoot = getChar(), getRoot()
		local root = model:FindFirstChild("HumanoidRootPart") or head
		if not (char and myRoot and root and root.Parent) then return end
		local dir = myRoot.Position - root.Position
		dir = Vector3.new(dir.X, 0, dir.Z)
		dir = (dir.Magnitude < 0.1) and Vector3.new(0, 0, 1) or dir.Unit
		local standPos = root.Position + dir * 4 + Vector3.new(0, 2, 0)
		char:PivotTo(CFrame.lookAt(standPos, root.Position))
		myRoot.AssemblyLinearVelocity = Vector3.zero
		myRoot.AssemblyAngularVelocity = Vector3.zero
	end)
	espObjects[model] = { hl, g, cd }
end

local function refreshESP()
	if not (state.ESP or state.RoleESP) then
		for model in pairs(espObjects) do removeESP(model) end
		return
	end
	local mine = getRoot()

	-- work out every player's role once per refresh (Role ESP)
	local roleCache, schemeInUse = {}, false
	if state.RoleESP then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				local r = toolRole(p)
				roleCache[p] = r
				if r then schemeInUse = true end
			end
		end
	end

	for model, hum in pairs(targets) do
		local plr = Players:GetPlayerFromCharacter(model)
		-- players show for ESP or Role ESP; NPCs only for normal ESP
		local wanted = plr ~= nil or (state.ESP and state.ESPNPCs)
		local show = model.Parent ~= nil and hum.Health > 0 and wanted
		if show then
			local e = espObjects[model]
			if not (e and e[1].Parent == model) then addESP(model, plr == nil) end
			e = espObjects[model]
			local root = model:FindFirstChild("HumanoidRootPart")
			if e and root and mine and e[2].Parent then
				local name = plr and plr.DisplayName or model.Name
				local text = name .. " [" .. math.floor((root.Position - mine.Position).Magnitude) .. "]"
				if plr and state.RoleESP then
					local role, color = getRole(plr, roleCache[plr], schemeInUse)
					text = text .. " - " .. role
					if plr.Team and plr.Team.Name ~= role then text = text .. " (" .. plr.Team.Name .. ")" end
					e[1].FillColor = color
					e[1].OutlineColor = color
					e[2].Info.TextColor3 = color
				else
					e[1].FillColor = plr and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(255, 170, 0)
					e[1].OutlineColor = Color3.new(1, 1, 1)
					e[2].Info.TextColor3 = Color3.new(1, 1, 1)
				end
				e[2].Info.Text = text
			end
		else
			removeESP(model)
		end
	end
	-- drop ESP for models that were removed from the target list
	for model in pairs(espObjects) do
		if not targets[model] or not model.Parent then removeESP(model) end
	end
end

---------------------------------------------------------------- FULLBRIGHT
local lightOrig, atmoOrig = nil, {}

local function applyFullbright()
	if not lightOrig then
		lightOrig = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
			GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		}
	end
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.FogEnd = 1e6
	Lighting.GlobalShadows = false
	Lighting.Ambient = Color3.new(1, 1, 1)
	Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
	for _, a in ipairs(Lighting:GetChildren()) do
		if a:IsA("Atmosphere") then
			if atmoOrig[a] == nil then atmoOrig[a] = a.Density end
			a.Density = 0
		end
	end
end

local function restoreLighting()
	if lightOrig then
		for k, v in pairs(lightOrig) do Lighting[k] = v end
		lightOrig = nil
	end
	for a, d in pairs(atmoOrig) do
		if a.Parent then a.Density = d end
	end
	table.clear(atmoOrig)
end

---------------------------------------------------------------- NO FOG
-- Pushes fog far away and clears Atmosphere density/haze. Re-applied every frame
-- because many games keep resetting their fog.
local applyNoFog, restoreNoFog
do
	local fogOrig, hazeOrig = nil, {}

	applyNoFog = function()
		if not fogOrig then
			fogOrig = {
				FogStart = Lighting.FogStart,
				FogEnd = lightOrig and lightOrig.FogEnd or Lighting.FogEnd, -- Fullbright may already have changed it
			}
		end
		Lighting.FogStart = 1e6
		Lighting.FogEnd = 1e6
		for _, a in ipairs(Lighting:GetChildren()) do
			if a:IsA("Atmosphere") then
				if atmoOrig[a] == nil then atmoOrig[a] = a.Density end
				if hazeOrig[a] == nil then hazeOrig[a] = a.Haze end
				a.Density = 0
				a.Haze = 0
			end
		end
	end

	restoreNoFog = function()
		if fogOrig then
			Lighting.FogStart = fogOrig.FogStart
			Lighting.FogEnd = fogOrig.FogEnd
			fogOrig = nil
		end
		for a, h in pairs(hazeOrig) do
			if a.Parent then a.Haze = h end
			if a.Parent and atmoOrig[a] ~= nil and not state.Fullbright then a.Density = atmoOrig[a] end
		end
		table.clear(hazeOrig)
	end
end

---------------------------------------------------------------- DAY / NIGHT
-- Holds the clock at cfg.TimeOfDay (1-24, 24 = midnight). Client-side only.
local applyTime, restoreTime
do
	local timeOrig = nil

	applyTime = function()
		if timeOrig == nil then
			timeOrig = lightOrig and lightOrig.ClockTime or Lighting.ClockTime -- Fullbright may have changed it
		end
		Lighting.ClockTime = cfg.TimeOfDay % 24
	end

	restoreTime = function()
		if timeOrig ~= nil then
			Lighting.ClockTime = timeOrig
			timeOrig = nil
		end
	end
end

---------------------------------------------------------------- TARGET LIST (players + NPCs)
local function trackHumanoid(h)
	if not h:IsA("Humanoid") then return end
	local model = h.Parent
	if model and model:IsA("Model") and model ~= lp.Character then
		targets[model] = h
		h.Died:Connect(function()
			if not state.KillMessages or not killAlert then return end
			local myRoot = getRoot()
			local deadRoot = model:FindFirstChild("HumanoidRootPart")
			if myRoot and deadRoot and (deadRoot.Position - myRoot.Position).Magnitude <= cfg.KillRange then
				killAlert()
			end
		end)
	end
end

for _, d in ipairs(workspace:GetDescendants()) do trackHumanoid(d) end
workspace.DescendantAdded:Connect(trackHumanoid)
workspace.DescendantRemoving:Connect(function(d)
	if d:IsA("Humanoid") then targets[d.Parent] = nil end
end)

---------------------------------------------------------------- ESP ITEMS
-- Marks items lying in the world: dropped Tools (yellow) and, optionally, anything with a
-- pickup/interact prompt (cyan). Items that someone is holding are skipped.
-- Roblox draws at most ~31 highlights at once, so lower 'Item Range' if you see gaps.
local trackItem, getItemPart, removeItemESP, clearItemESP, addItemESP, refreshItemESP
do
	local itemTools, itemPrompts = {}, {}
	local itemObjects = {} -- [instance] = { highlight, billboard }
	local TOOL_COLOR = Color3.fromRGB(255, 220, 60)
	local PROMPT_COLOR = Color3.fromRGB(80, 220, 255)

	trackItem = function(d)
		if d:IsA("Tool") then
			itemTools[d] = true
		elseif d:IsA("ProximityPrompt") then
			itemPrompts[d] = true
		end
	end

	for _, d in ipairs(workspace:GetDescendants()) do trackItem(d) end
	workspace.DescendantAdded:Connect(trackItem)
	workspace.DescendantRemoving:Connect(function(d)
		itemTools[d] = nil
		itemPrompts[d] = nil
	end)

	getItemPart = function(inst)
		if inst:IsA("Tool") then
			return inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
		end
		local p = inst.Parent -- ProximityPrompt
		if not p then return nil end
		if p:IsA("BasePart") then return p end
		if p:IsA("Attachment") then return p.Parent:IsA("BasePart") and p.Parent or nil end
		return p:FindFirstChildWhichIsA("BasePart", true)
	end

	removeItemESP = function(inst)
		local e = itemObjects[inst]
		if e then
			for _, o in ipairs(e) do o:Destroy() end
			itemObjects[inst] = nil
		end
	end

	clearItemESP = function()
		for inst in pairs(itemObjects) do removeItemESP(inst) end
	end

	local function teleportToItemPart(part)
		local char, root = getChar(), getRoot()
		if not (char and root and part and part.Parent) then return end
		local dir = root.Position - part.Position
		dir = Vector3.new(dir.X, 0, dir.Z)
		dir = (dir.Magnitude < 0.1) and Vector3.new(0, 0, 1) or dir.Unit
		local standPos = part.Position + dir * 3 + Vector3.new(0, 2, 0)
		char:PivotTo(CFrame.lookAt(standPos, part.Position))
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end

	addItemESP = function(inst, part, color)
		removeItemESP(inst)
		local hl = Instance.new("Highlight")
		hl.FillColor = color
		hl.OutlineColor = color
		hl.FillTransparency = 0.5
		hl.Adornee = part
		hl.Parent = part
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(140, 26)
		g.StudsOffset = Vector3.new(0, 2, 0)
		g.AlwaysOnTop = true
		g.Adornee = part
		g.Parent = part
		local label = Instance.new("TextLabel")
		label.Name = "Info"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = color
		label.TextStrokeTransparency = 0
		label.TextScaled = true
		label.Parent = g
		-- click the glowing item in the world to warp right next to it
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = math.clamp(cfg.ItemRange, 32, 1000)
		cd.Parent = part
		cd.MouseClick:Connect(function(clicker)
			if clicker == lp then teleportToItemPart(part) end
		end)
		itemObjects[inst] = { hl, g, cd }
	end

	local lastItemRefresh = 0
	refreshItemESP = function()
		if not state.ItemESP then
			if next(itemObjects) then clearItemESP() end
			return
		end
		if os.clock() - lastItemRefresh < 0.2 then return end -- 5 updates per second is plenty
		lastItemRefresh = os.clock()
		local mine = getRoot()
		if not mine then return end

		local seen = {}
		local function show(inst, part, name, color)
			if not (part and part.Parent) then return end
			local dist = (part.Position - mine.Position).Magnitude
			if dist > cfg.ItemRange then return end
			seen[inst] = true
			local e = itemObjects[inst]
			if not (e and e[1].Parent == part) then
				addItemESP(inst, part, color)
				e = itemObjects[inst]
			end
			if e and e[2].Parent then e[2].Info.Text = name .. " [" .. math.floor(dist) .. "]" end
		end

		for tool in pairs(itemTools) do
			local holder = tool.Parent
			local held = holder and holder:IsA("Model") and holder:FindFirstChildOfClass("Humanoid")
			if holder and not held then
				show(tool, getItemPart(tool), tool.Name, TOOL_COLOR)
			end
		end

		if state.ItemPrompts then
			for prompt in pairs(itemPrompts) do
				if prompt.Enabled and prompt.Parent then
					local name = prompt.ObjectText ~= "" and prompt.ObjectText
						or (prompt.ActionText ~= "" and prompt.ActionText)
						or prompt.Parent.Name
					show(prompt, getItemPart(prompt), name, PROMPT_COLOR)
				end
			end
		end

		-- remove marks for items that are gone, held, out of range or turned off
		for inst in pairs(itemObjects) do
			if not seen[inst] then removeItemESP(inst) end
		end
	end
end

---------------------------------------------------------------- HITBOX EXPAND
-- Resizing a player's real body part makes them look frozen on your screen (their physics
-- gets disturbed). So instead this adds a separate bigger box INSIDE each target's model that
-- follows the real part. The box is anchored, doesn't collide and exists only on your client,
-- so the player keeps moving normally. Hit checks that look for "a Humanoid in the parent of
-- whatever got hit" (most games) treat the box as part of that player.
local hitboxes = {} -- [model] = { box = Part, src = BasePart }
local hitboxPartName = "HumanoidRootPart"
local HITBOX_NAME = "TrinityHitbox"

local function removeHitbox(model)
	local h = hitboxes[model]
	if h then
		if h.box then h.box:Destroy() end
		hitboxes[model] = nil
	end
end

local function restoreHitboxes()
	for model in pairs(hitboxes) do removeHitbox(model) end
end

local function makeHitbox(model, src)
	local box = Instance.new("Part")
	box.Name = HITBOX_NAME
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = true
	box.CanQuery = true
	box.CastShadow = false
	box.Massless = true
	box.Material = Enum.Material.SmoothPlastic
	box.Color = Color3.fromRGB(255, 60, 60)
	box.Size = Vector3.one * cfg.HitboxSize
	box.CFrame = src.CFrame
	box.Parent = model
	return box
end

local function applyHitboxes()
	local want = Vector3.one * cfg.HitboxSize
	local transparency = state.HitboxVisible and 0.7 or 1
	for model, hum in pairs(targets) do
		local plr = Players:GetPlayerFromCharacter(model)
		local allowed = plr ~= nil or state.NPCs
		local sameTeam = plr and state.TeamCheck and lp.Team ~= nil and plr.Team == lp.Team
		local h = hitboxes[model]
		if allowed and not sameTeam and model.Parent ~= nil and hum.Health > 0 then
			local src = model:FindFirstChild(hitboxPartName) -- the real part (our box has another name)
			if src and src:IsA("BasePart") then
				if not (h and h.box.Parent == model and h.src == src) then
					removeHitbox(model)
					h = { box = makeHitbox(model, src), src = src }
					hitboxes[model] = h
				end
				if h.box.Size ~= want then h.box.Size = want end
				h.box.Transparency = transparency
			end
		elseif h then
			removeHitbox(model)
		end
	end
	-- forget boxes whose target is gone (respawn / left)
	for model in pairs(hitboxes) do
		if not targets[model] or model.Parent == nil then removeHitbox(model) end
	end
end

-- keeps every box glued to its player's real part (runs every frame)
local function followHitboxes()
	for _, h in pairs(hitboxes) do
		if h.src.Parent and h.box.Parent then h.box.CFrame = h.src.CFrame end
	end
end

---------------------------------------------------------------- REACH
-- Enlarges the handle of the tool you are holding. A yellow box + label shows the exact
-- area the enlarged handle covers, so you can see how far your reach goes ('Show Reach Box').
local clearReachVis, restoreReachHandle, restoreReach, showReachBox, applyReach
do
	local reachOrig = {}
	local reachVis = {} -- [handle] = { adornment, billboard }

	clearReachVis = function(handle)
		local v = reachVis[handle]
		if v then
			for _, o in ipairs(v) do o:Destroy() end
			reachVis[handle] = nil
		end
	end

	restoreReachHandle = function(handle)
		clearReachVis(handle)
		local o = reachOrig[handle]
		if o then
			if handle.Parent then
				handle.Size = o.Size
				handle.Massless = o.Massless
				handle.CanCollide = o.CanCollide
			end
			reachOrig[handle] = nil
		end
	end

	restoreReach = function()
		for handle in pairs(reachOrig) do restoreReachHandle(handle) end
	end

	showReachBox = function(handle)
		local v = reachVis[handle]
		if not (v and v[1].Parent == handle) then
			clearReachVis(handle)
			local box = Instance.new("BoxHandleAdornment")
			box.Adornee = handle
			box.AlwaysOnTop = true
			box.ZIndex = 1
			box.Transparency = 0.6
			box.Color3 = Color3.fromRGB(255, 200, 0)
			box.Size = handle.Size
			box.Parent = handle
			local g = Instance.new("BillboardGui")
			g.Size = UDim2.fromOffset(160, 24)
			g.AlwaysOnTop = true
			g.Adornee = handle
			g.Parent = handle
			local label = Instance.new("TextLabel")
			label.Name = "Info"
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.TextColor3 = Color3.fromRGB(255, 220, 60)
			label.TextStrokeTransparency = 0
			label.TextScaled = true
			label.Parent = g
			v = { box, g }
			reachVis[handle] = v
		end
		v[1].Size = handle.Size
		v[2].StudsOffset = Vector3.new(0, handle.Size.Y / 2 + 1.5, 0)
		v[2].Info.Text = "Reach: " .. cfg.ReachSize .. " studs"
	end

	applyReach = function()
		local char = getChar()
		local tool = char and char:FindFirstChildOfClass("Tool")
		local handle = tool and tool:FindFirstChild("Handle")
		-- restore handles of tools that were unequipped / dropped
		for h in pairs(reachOrig) do
			if h ~= handle then restoreReachHandle(h) end
		end
		if handle and handle:IsA("BasePart") then
			if not reachOrig[handle] then
				reachOrig[handle] = { Size = handle.Size, Massless = handle.Massless, CanCollide = handle.CanCollide }
			end
			local want = Vector3.one * cfg.ReachSize
			if handle.Size ~= want then handle.Size = want end
			handle.Massless = true
			handle.CanCollide = false
			if state.ReachBox then showReachBox(handle) else clearReachVis(handle) end
		end
	end
end

---------------------------------------------------------------- TELEPORT TO PLAYERS
local selectedPlayerName = nil

local function notify(title, text)
	pcall(function()
		WindUI:Notify({ Title = title, Content = text, Duration = 3 })
	end)
end

local function pick(list) return list[math.random(#list)] end

local showBanner -- defined in the WELCOME BANNER section below
local notifyFail -- defined in the WINDUI section below: shows a notification AND a "that didn't work" banner

local function playerNames()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp then list[#list + 1] = plr.Name end
	end
	table.sort(list)
	return list
end

local function teleportToPlayer(plr)
	local char = getChar()
	local myRoot = getRoot()
	local theirRoot = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (char and myRoot) then
		notifyFail("Teleport", "Your character isn't loaded.")
		return false
	end
	if not theirRoot then
		notifyFail("Teleport", (plr and plr.Name or "Player") .. " has no character right now.")
		return false
	end
	-- stand TpDistance studs behind them, facing them
	local spot = (theirRoot.CFrame * CFrame.new(0, 0, cfg.TpDistance)).Position
	char:PivotTo(CFrame.lookAt(spot, theirRoot.Position))
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.AssemblyAngularVelocity = Vector3.zero
	notify("Teleport", "Teleported to " .. plr.Name)
	return true
end

local function teleportToNearest()
	local myRoot = getRoot()
	if not myRoot then return end
	local best, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		local root = plr ~= lp and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - myRoot.Position).Magnitude
			if not bestDist or d < bestDist then best, bestDist = plr, d end
		end
	end
	if best then teleportToPlayer(best) else notifyFail("Teleport", "No other players found.") end
end

---------------------------------------------------------------- INVISIBLE (FE)
-- Classic seat/weld trick: the server keeps your character parked far away
-- while you move around locally. Patched or unreliable in many games.
local goInvisible, goVisible
local invisSeat = nil
do
	local INVIS_SPOT = Vector3.new(-25.95, 84, 3537.55)
	local invisBusy = false

	goInvisible = function()
		if invisSeat or invisBusy then return end
		local char, root = getChar(), getRoot()
		local torso = char and (char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
		if not (char and root and torso) then
			notifyFail("Invisible", "Character isn't ready.")
			return
		end
		invisBusy = true
		local saved = root.CFrame
		char:MoveTo(INVIS_SPOT)
		task.wait(0.15)
		local seat = Instance.new("Seat")
		seat.Name = "TrinityInvisSeat"
		seat.Transparency = 1
		seat.CanCollide = false
		seat.Anchored = false
		seat.Position = INVIS_SPOT
		seat.Parent = workspace
		local weld = Instance.new("Weld")
		weld.Part0 = seat
		weld.Part1 = torso
		weld.Parent = seat
		task.wait()
		seat.CFrame = saved
		invisSeat = seat
		invisBusy = false
		notify("Invisible", "ON - toggle off or reset if you get stuck.")
	end

	goVisible = function()
		if invisSeat then
			local cf = invisSeat.CFrame
			invisSeat:Destroy()
			invisSeat = nil
			local root = getRoot()
			if root then root.CFrame = cf end
		end
	end
end

---------------------------------------------------------------- FOLLOW / ORBIT / STARE
-- Uses the player picked in the Teleport tab dropdown.
local orbitAngle = 0

RunService.Stepped:Connect(function(_, dt)
	if not (state.Follow or state.Orbit or state.Stare) then return end
	local myRoot = getRoot()
	local plr = selectedPlayerName and Players:FindFirstChild(selectedPlayerName)
	local tRoot = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (myRoot and tRoot) then return end

	local tpos = tRoot.Position
	local pos = myRoot.Position

	if state.Orbit then
		orbitAngle = (orbitAngle + math.rad(cfg.OrbitSpeed) * dt) % (math.pi * 2)
		local goal = tpos + Vector3.new(
			math.cos(orbitAngle) * cfg.OrbitRadius,
			cfg.FollowHeight,
			math.sin(orbitAngle) * cfg.OrbitRadius
		)
		pos = pos:Lerp(goal, 1 / math.max(cfg.FollowSmooth, 1))
	elseif state.Follow then
		local goal = (tRoot.CFrame * CFrame.new(0, cfg.FollowHeight, cfg.FollowDistance)).Position
		pos = pos:Lerp(goal, 1 / math.max(cfg.FollowSmooth, 1))
	end

	local cf
	local flatTarget = Vector3.new(tpos.X, pos.Y, tpos.Z)
	if (state.Stare or state.Orbit) and (flatTarget - pos).Magnitude > 0.05 then
		cf = CFrame.lookAt(pos, flatTarget)            -- face the target
	elseif state.Follow then
		cf = CFrame.new(pos) * (tRoot.CFrame - tRoot.CFrame.Position) -- same direction as the target
	else
		cf = CFrame.new(pos) * (myRoot.CFrame - myRoot.CFrame.Position)
	end

	myRoot.CFrame = cf
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.AssemblyAngularVelocity = Vector3.zero
end)

---------------------------------------------------------------- ANIMATIONS
-- Plays animations on your own character (the server replicates them to others).
local currentTrack = nil
local selectedEmote = "dance"
local customAnimId = ""

local function getAnimator()
	local hum = getHum()
	return hum and hum:FindFirstChildOfClass("Animator")
end

local function stopAllAnimations()
	local animator = getAnimator()
	if currentTrack then
		pcall(function() currentTrack:Stop() end)
		currentTrack = nil
	end
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if track.Priority == Enum.AnimationPriority.Action4 or track.Priority == Enum.AnimationPriority.Action3 then
				track:Stop()
			end
		end
	end
end

local function playCustomAnimation(id)
	local animator = getAnimator()
	if not animator then
		notifyFail("Animation", "Your character isn't ready.")
		return
	end
	if id == "" then
		notifyFail("Animation", "Type an animation ID first.")
		return
	end
	stopAllAnimations()
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. id
	local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
	if not ok or not track then
		notifyFail("Animation", "Couldn't load that animation ID.")
		return
	end
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = state.AnimLoop
	track:Play()
	track:AdjustSpeed(cfg.AnimSpeed / 100)
	currentTrack = track
end

-- Emote library ---------------------------------------------------
local emoteMap = {} -- display name -> { kind = "builtin" | "anim" | "owned", value = ... }

local builtinEmotes = { "dance", "dance2", "dance3", "wave", "point", "cheer", "laugh", "salute", "shrug", "stadium", "tilt" }

-- extra emotes played by animation ID (R15 rigs)
local libraryEmotes = {
	{ "Dance 1 (classic)", 507771019 },
	{ "Dance 2 (classic)", 507771955 },
	{ "Dance 3 (classic)", 507772104 },
	{ "Floss Dance", 5917570207 },
	{ "Victory Dance", 15506503658 },
	{ "Monkey", 3716636630 },
	{ "TWICE Feel Special", 14900153406 },
	{ "Curtsy", 4646306583 },
	{ "Hello", 3576686446 },
	{ "Point 2", 3576823880 },
	{ "Quiet Waves", 7466046574 },
}

-- Rebuilds the list. With fetchOwned it also adds every emote on your avatar (marked with a star).
local function rebuildEmotes(fetchOwned)
	table.clear(emoteMap)
	for _, n in ipairs(builtinEmotes) do emoteMap[n] = { kind = "builtin", value = n } end
	for _, e in ipairs(libraryEmotes) do emoteMap[e[1]] = { kind = "anim", value = e[2] } end

	if fetchOwned then
		local hum = getHum()
		local desc = hum and hum:FindFirstChildOfClass("HumanoidDescription")
		if not desc then
			pcall(function() desc = Players:GetHumanoidDescriptionFromUserId(lp.UserId) end)
		end
		if desc then
			local ok, emotes = pcall(function() return desc:GetEmotes() end)
			if ok and emotes then
				for name, ids in pairs(emotes) do
					if type(ids) == "table" and ids[1] then
						emoteMap["★ " .. name] = { kind = "owned", value = ids[1] }
					end
				end
			end
		end
	end

	local names = {}
	for n in pairs(emoteMap) do names[#names + 1] = n end
	table.sort(names)
	return names
end
rebuildEmotes(false)

local function playEmoteByName(name)
	local e = emoteMap[name]
	local hum = getHum()
	if not (e and hum) then
		notifyFail("Animation", "Pick an emote first.")
		return
	end
	if e.kind == "builtin" then
		local ok, played = pcall(function() return hum:PlayEmote(e.value) end)
		if not (ok and played) then
			notifyFail("Animation", "Emote not available (R15 + emotes enabled needed).")
		end
	elseif e.kind == "anim" then
		playCustomAnimation(tostring(e.value))
	else -- owned emote, played by its catalog asset ID
		stopAllAnimations()
		local ok, track = pcall(function() return hum:PlayEmoteAndGetAnimTrackById(e.value) end)
		if ok and track then
			currentTrack = track
		else
			notifyFail("Animation", "Couldn't play that emote here.")
		end
	end
end

-- keep speed / loop settings live while an animation plays
RunService.Heartbeat:Connect(function()
	if currentTrack and currentTrack.IsPlaying then
		currentTrack:AdjustSpeed(cfg.AnimSpeed / 100)
		currentTrack.Looped = state.AnimLoop
	end
end)

---------------------------------------------------------------- AIMBOT / LOCK ON
local aimOrigin, aimPart, isValid, clearLock, setLock, getTarget, aimAt
do
	local touchOnly = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	local lockedModel, lockMarker = nil, nil

	aimOrigin = function()
		if touchOnly then return cam.ViewportSize / 2 end
		return UIS:GetMouseLocation()
	end

	aimPart = function(model)
		return model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
	end

	isValid = function(model, hum)
		return model.Parent ~= nil and hum.Health > 0 and aimPart(model) ~= nil
	end

	clearLock = function()
		lockedModel = nil
		if lockMarker then lockMarker:Destroy() lockMarker = nil end
	end

	setLock = function(model)
		clearLock()
		lockedModel = model
		lockMarker = Instance.new("Highlight")
		lockMarker.FillTransparency = 1
		lockMarker.OutlineColor = Color3.fromRGB(255, 220, 0)
		lockMarker.Parent = model
	end

	-- nearest valid player/NPC to the aim point inside the FOV circle
	getTarget = function()
		local origin = aimOrigin()
		local best, bestDist = nil, cfg.AimFOV
		for model, hum in pairs(targets) do
			local plr = Players:GetPlayerFromCharacter(model)
			local allowed = plr ~= nil or state.NPCs
			local sameTeam = plr and state.TeamCheck and lp.Team ~= nil and plr.Team == lp.Team
			local part = isValid(model, hum) and aimPart(model)
			if allowed and part and not sameTeam then
				local pos, onScreen = cam:WorldToViewportPoint(part.Position)
				if onScreen then
					local d = (Vector2.new(pos.X, pos.Y) - origin).Magnitude
					if d < bestDist then
						local visible = true
						if state.WallCheck then
							rayParams.FilterDescendantsInstances = { lp.Character, model }
							local from = cam.CFrame.Position
							visible = workspace:Raycast(from, part.Position - from, rayParams) == nil
						end
						if visible then best, bestDist = model, d end
					end
				end
			end
		end
		return best
	end

	aimAt = function(part)
		local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
		cam.CFrame = cam.CFrame:Lerp(goal, 1 / math.max(cfg.AimSmooth, 1))
	end

	RunService:BindToRenderStep("TrinityAim", Enum.RenderPriority.Camera.Value + 1, function()
		-- Lock On: sticks to one target until it dies/leaves or you press Z
		if state.LockOn then
			if lockedModel then
				local hum = targets[lockedModel]
				if not (hum and isValid(lockedModel, hum)) then clearLock() end
			end
			if not lockedModel then
				local m = getTarget()
				if m then setLock(m) end
			end
			if lockedModel then aimAt(aimPart(lockedModel)) end
			return
		end

		-- Aimbot: hold right mouse, follows whoever is nearest the cursor
		if not state.Aimbot then return end
		local holding = touchOnly or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if not holding then return end
		local m = getTarget()
		if m then aimAt(aimPart(m)) end
	end)
end

---------------------------------------------------------------- GOD MODE
-- Client-side: keeps your health full and blocks the Dead state on your end. It only
-- fully protects you in games that trust the client with health; games that handle
-- damage on the server can still kill you.
local applyGod, removeGod
local godMaxOrig = nil
do

	applyGod = function()
		local hum = getHum()
		if not hum then return end
		if godMaxOrig == nil and hum.MaxHealth ~= math.huge then godMaxOrig = hum.MaxHealth end
		pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
		if hum.MaxHealth ~= math.huge then hum.MaxHealth = math.huge end
		hum.Health = hum.MaxHealth
	end

	removeGod = function()
		local hum = getHum()
		if hum then
			pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
			local max = godMaxOrig or 100
			hum.MaxHealth = max
			hum.Health = max
		end
		godMaxOrig = nil
	end
end

lp.CharacterAdded:Connect(function() godMaxOrig = nil end)

---------------------------------------------------------------- GRAVITY
-- Sets workspace.Gravity to cfg.GravityValue (0 = no gravity). Client-side.
local normalGravity = workspace.Gravity -- captured when the script loads

local function applyGravity()
	workspace.Gravity = cfg.GravityValue
end

local function restoreGravity()
	if not state.SwimAir then workspace.Gravity = normalGravity end
end

---------------------------------------------------------------- SWIM ON AIR
-- Forces the swimming state and removes gravity so you can swim through the air.
-- Move with your normal controls; Space / jump = up, Shift = down, otherwise you hover.

local function applySwim()
	local hum, root = getHum(), getRoot()
	if not (hum and root) then return end
	workspace.Gravity = 0
	if hum:GetState() ~= Enum.HumanoidStateType.Swimming then
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
			hum:ChangeState(Enum.HumanoidStateType.Swimming)
		end)
	end
	local y = 0
	if UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then
		y = cfg.SwimSpeed
	elseif UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
		y = -cfg.SwimSpeed
	end
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, y, v.Z)
end

local function restoreSwim()
	workspace.Gravity = state.Gravity and cfg.GravityValue or normalGravity
	local hum = getHum()
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
end

---------------------------------------------------------------- AUTO DODGE
-- When a nearby player/NPC looks like it is attacking you, you sidestep away.
-- "Attacking" = they face you and play a non-looping action animation, or they
-- lunge toward you fast. It is a guess from what your client can see, so it can
-- miss real attacks and sometimes trigger on emotes.
local isAttackingMe, dodgeFrom, applyDodge
do
	local dodgeParams = RaycastParams.new()
	dodgeParams.FilterType = Enum.RaycastFilterType.Exclude
	local lastDodge = 0

	local ATTACK_PRIORITIES = {
		[Enum.AnimationPriority.Action] = true,
		[Enum.AnimationPriority.Action2] = true,
		[Enum.AnimationPriority.Action3] = true,
		[Enum.AnimationPriority.Action4] = true,
	}

	isAttackingMe = function(hum, theirRoot, myPos)
		local toMe = myPos - theirRoot.Position
		if toMe.Magnitude < 0.1 then return true end
		local toMeDir = toMe.Unit
		-- lunging straight at you
		if state.DodgeLunge and theirRoot.AssemblyLinearVelocity:Dot(toMeDir) > cfg.DodgeLungeSpeed then return true end
		-- swinging / attacking animation while facing you
		if state.DodgeAnim and theirRoot.CFrame.LookVector:Dot(toMeDir) > 0.3 then
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if ATTACK_PRIORITIES[track.Priority] and not track.Looped then return true end
				end
			end
		end
		return false
	end

	dodgeFrom = function(threatPos)
		local myRoot = getRoot()
		if not myRoot then return end
		local pos = myRoot.Position
		local away = Vector3.new(pos.X - threatPos.X, 0, pos.Z - threatPos.Z)
		if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
		away = away.Unit
		local dir = away -- straight back
		if state.DodgeSide then
			local side = Vector3.yAxis:Cross(away) * (math.random() < 0.5 and -1 or 1)
			dir = (away * 0.5 + side).Unit -- back and to the side
		end
		local dist = cfg.DodgeDistance
		dodgeParams.FilterDescendantsInstances = { getChar() }
		local hit = workspace:Raycast(pos, dir * dist, dodgeParams)
		if hit then dist = math.max(hit.Distance - 2, 0) end -- stop short of walls
		if dist < 2 then return end
		myRoot.CFrame = CFrame.new(pos + dir * dist) * (myRoot.CFrame - myRoot.CFrame.Position)
	end

	applyDodge = function()
		local myRoot, myHum = getRoot(), getHum()
		if not (myRoot and myHum and myHum.Health > 0) then return end
		if os.clock() - lastDodge < cfg.DodgeCooldown then return end
		local myPos = myRoot.Position
		for model, hum in pairs(targets) do
			local theirRoot = model.Parent and model:FindFirstChild("HumanoidRootPart")
			if theirRoot and hum.Health > 0 and (theirRoot.Position - myPos).Magnitude <= cfg.DodgeRange then
				local plr = Players:GetPlayerFromCharacter(model)
				local allowed = plr ~= nil or state.NPCs
				local sameTeam = plr and state.TeamCheck and lp.Team ~= nil and plr.Team == lp.Team
				if allowed and not sameTeam and isAttackingMe(hum, theirRoot, myPos) then
					lastDodge = os.clock()
					dodgeFrom(theirRoot.Position)
					return
				end
			end
		end
	end
end

---------------------------------------------------------------- CEILING WALK
-- Glues you to the ceiling above you and lets you walk on it upside down. Move with your
-- normal controls. Needs a ceiling within 'Ceiling Reach' studs above you; if there is none
-- you just fall as usual. Turn Fly off first (both fight over your character's physics).
local stopCeiling, updateCeiling
local ceilGyro = nil
do
	local ceilParams = RaycastParams.new()
	ceilParams.FilterType = Enum.RaycastFilterType.Exclude
	local ceilLook = Vector3.new(0, 0, -1)

	stopCeiling = function()
		if ceilGyro then ceilGyro:Destroy() ceilGyro = nil end
		local hum, root = getHum(), getRoot()
		if hum then hum.PlatformStand = false end
		if root then
			local pos = root.Position
			root.CFrame = CFrame.lookAt(pos, pos + ceilLook) -- upright again
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end

	updateCeiling = function()
		local hum, root, char = getHum(), getRoot(), getChar()
		if not (hum and root and char) then return end
		hum.PlatformStand = true
		if not ceilGyro or ceilGyro.Parent ~= root then
			if ceilGyro then ceilGyro:Destroy() end
			ceilGyro = Instance.new("BodyGyro")
			ceilGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
			ceilGyro.P = 9e4
			ceilGyro.Parent = root
		end

		-- walk direction from your controls (relative to the camera), flat
		local move = hum.MoveDirection
		move = Vector3.new(move.X, 0, move.Z)
		if move.Magnitude > 0.05 then ceilLook = move.Unit end

		-- face the walk direction, upside down
		local up = Vector3.new(0, -1, 0)
		ceilGyro.CFrame = CFrame.fromMatrix(root.Position, ceilLook:Cross(up), up, -ceilLook)

		-- stay stuck just below the ceiling
		ceilParams.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, cfg.CeilingReach, 0), ceilParams)
		local vy = root.AssemblyLinearVelocity.Y
		if hit then
			local offset = (hum.RigType == Enum.HumanoidRigType.R6) and 3 or (hum.HipHeight + root.Size.Y / 2)
			local targetY = hit.Position.Y - offset
			vy = math.clamp((targetY - root.Position.Y) * 12, -80, 80)
		end
		root.AssemblyLinearVelocity = Vector3.new(move.X * cfg.CeilingSpeed, vy, move.Z * cfg.CeilingSpeed)
	end
end

---------------------------------------------------------------- BLACK HOLE
-- Pulls nearby unanchored parts (debris, dropped bricks, loose map pieces, etc.) into orbit
-- around you. Client-side only: parts the server actively owns and moves can fight back or
-- snap away, so results depend on the game. Skips characters/NPCs, tools, and parts this
-- script made itself.
local bhRelease, bhReleaseAll, bhEligible, bhScan, bhUpdate, bhIsCaptured
do
	local bhCaptured = {} -- [part] = { anchored, collide, angle, height }
	local bhLastScan = 0
	local BH_OWN_NAMES = { TrinityHitbox = true, TrinityInvisSeat = true }

	bhRelease = function(part)
		local o = bhCaptured[part]
		if o then
			if part.Parent then
				part.Anchored = o.anchored
				part.CanCollide = o.collide
			end
			bhCaptured[part] = nil
		end
	end

	bhReleaseAll = function()
		for part in pairs(bhCaptured) do bhRelease(part) end
	end

	bhIsCaptured = function(part)
		return bhCaptured[part] ~= nil
	end

	bhEligible = function(part)
		if not part:IsA("BasePart") then return false end
		if part:IsA("Terrain") then return false end
		if part.Anchored or part.Locked then return false end
		if BH_OWN_NAMES[part.Name] then return false end
		if bhCaptured[part] then return false end
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then return false end -- skip characters/NPCs
		if part:FindFirstAncestorWhichIsA("Tool") then return false end
		return true
	end

	-- scans the workspace for new parts to grab; throttled and run off the main thread
	-- since walking every descendant every frame would be slow
	bhScan = function()
		local myRoot = getRoot()
		if not myRoot then return end
		local count = 0
		for _ in pairs(bhCaptured) do count = count + 1 end
		for _, d in ipairs(workspace:GetDescendants()) do
			if count >= cfg.BlackHoleMax then break end
			if bhEligible(d) then
				local ok, dist = pcall(function() return (d.Position - myRoot.Position).Magnitude end)
				if ok and dist <= cfg.BlackHoleRange then
					bhCaptured[d] = {
						anchored = d.Anchored, collide = d.CanCollide,
						angle = math.random() * math.pi * 2,
						height = math.random(-3, 3),
					}
					d.CanCollide = false
					count = count + 1
				end
			end
		end
	end

	bhUpdate = function(dt)
		local myRoot = getRoot()
		if not myRoot then return end
		if os.clock() - bhLastScan > 1 then
			bhLastScan = os.clock()
			task.spawn(bhScan)
		end
		for part, o in pairs(bhCaptured) do
			if not part.Parent then
				bhCaptured[part] = nil
			else
				o.angle = (o.angle + math.rad(cfg.BlackHoleSpeed) * dt) % (math.pi * 2)
				local target = myRoot.Position + Vector3.new(
					math.cos(o.angle) * cfg.BlackHoleOrbitRadius,
					o.height,
					math.sin(o.angle) * cfg.BlackHoleOrbitRadius
				)
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
				part.CFrame = CFrame.new(part.Position:Lerp(target, 1 / math.max(cfg.BlackHolePull, 1)))
			end
		end
	end
end

RunService.Stepped:Connect(function(_, dt)
	if state.BlackHole then bhUpdate(dt) end
end)

local refreshChaseESP, clearChaseESP
do
	---------------------------------------------------------------- CHASE / TARGET ALERTS
	-- A random warning message whenever something starts actively closing in on you: a normal
	-- Humanoid NPC (zombie, mob, whatever the game calls it) or a Chase Threat (see below).
	-- Shared with both so you get warned either way, with one global cooldown so a pile of
	-- enemies doesn't spam the screen.
	local CHASE_ALERT_TEXTS = {
		"dont be blind boy. This [Entity name] is near",
		"beware. Its near. Dont get too close from it",
		"get ready",
		"uh oh. Try to out run it",
		"I can sense a bad disturbance",
		"Try to make sure the one is chasing you aint getting you. Understand?",
		"You may have me. But that doesnt mean ur immortal forever yk? . Becareful",
	}
	local lastChaseAlert = 0
	local function chaseAlert(name)
		if os.clock() - lastChaseAlert < 6 then return end -- don't spam when several things chase you at once
		lastChaseAlert = os.clock()
		local msg = pick(CHASE_ALERT_TEXTS):gsub("%[Entity name%]", function() return name end)
		showBanner(msg, 3)
	end

	-- shown whenever a tracked player/NPC dies close enough to you to count as your kill
	local KILL_TEXTS = {
		"Good job on killing that loser",
		"heh. So glad im not THAT guy HAHAHAHAHAHA!",
		"well done!",
		"FANTASTIC!",
		"Splendid work my friend",
		"You seem to make things MORE intresting huh pall?",
		"So many souls to play with.. so little time.. wouldn't you agree?",
		"GET REKT. HAHAHA!",
		"Nice work buddy. Proud of ya!",
		"That guys time was short anyways Hahaha!",
		"Wonderful SPREE!",
		"YOU ARE A GOD!",
	}
	local lastKillAlert = 0
	killAlert = function()
		if os.clock() - lastKillAlert < 2 then return end -- a fast multi-kill still shows one message at a time
		lastKillAlert = os.clock()
		showBanner(pick(KILL_TEXTS), 3)
	end

	---------------------------------------------------------------- ESP CHASE THREATS
	-- Extends "ESP: Include NPCs" to anything that hunts you down even without a Humanoid (a
	-- plain Part or Model moved entirely by script/CFrame - common for jumpscare-style chasers).
	-- It uses a spatial query (GetPartBoundsInRadius), not a full workspace walk, so it stays
	-- cheap even on big maps, and it judges "chasing" by the THREAT's own movement toward you,
	-- not just shrinking distance, so walking up to a stationary object never falsely flags it.
	local RESERVED_PART_NAMES = { TrinityHitbox = true, TrinityInvisSeat = true }
	local chaseHistory = {} -- [entity] = { part, pos, dist, t, streak }
	local chaseAlerted = setmetatable({}, { __mode = "k" }) -- non-Humanoid entities already warned about
	local npcAlerted = setmetatable({}, { __mode = "k" }) -- Humanoid NPCs already warned about
	local chaseObjects = {} -- [entity] = { highlight, billboard }
	local CHASE_COLOR = Color3.fromRGB(230, 30, 230)
	local lastChaseScan = 0
	local chaseOverlap = OverlapParams.new()
	chaseOverlap.FilterType = Enum.RaycastFilterType.Exclude

	local function chasePart(entity)
		if entity:IsA("Model") then
			return entity.PrimaryPart or entity:FindFirstChildWhichIsA("BasePart", true)
		end
		return entity
	end

	local function removeChaseESP(entity)
		local e = chaseObjects[entity]
		if e then
			for _, o in ipairs(e) do o:Destroy() end
			chaseObjects[entity] = nil
		end
	end

	clearChaseESP = function()
		for entity in pairs(chaseObjects) do removeChaseESP(entity) end
		table.clear(chaseHistory)
	end

	local function addChaseESP(entity, part)
		removeChaseESP(entity)
		local hl = Instance.new("Highlight")
		hl.FillColor = CHASE_COLOR
		hl.OutlineColor = CHASE_COLOR
		hl.FillTransparency = 0.5
		hl.Adornee = entity
		hl.Parent = entity
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(170, 26)
		g.StudsOffset = Vector3.new(0, 2.5, 0)
		g.AlwaysOnTop = true
		g.Adornee = part
		g.Parent = part
		local label = Instance.new("TextLabel")
		label.Name = "Info"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = CHASE_COLOR
		label.TextStrokeTransparency = 0
		label.TextScaled = true
		label.Parent = g
		chaseObjects[entity] = { hl, g }
	end

	-- is this BasePart worth tracking at all? (excludes players, our own NPC-ESP targets,
	-- tools, terrain, parts Black Hole currently has, and this script's own parts)
	local function chaseEligiblePart(part)
		if not part:IsA("BasePart") or part:IsA("Terrain") then return nil end
		if RESERVED_PART_NAMES[part.Name] then return nil end
		if bhIsCaptured and bhIsCaptured(part) then return nil end
		if part:FindFirstAncestorWhichIsA("Tool") then return nil end
		local model = part:FindFirstAncestorOfClass("Model")
		local entity = model or part
		if entity == getChar() then return nil end
		if model then
			if model:FindFirstChildOfClass("Humanoid") then return nil end -- already handled by normal NPC ESP
			if Players:GetPlayerFromCharacter(model) then return nil end
		end
		return entity
	end

	local function scanChaseThreats()
		local root = getRoot()
		if not root then return end
		chaseOverlap.FilterDescendantsInstances = { getChar() }
		local ok, parts = pcall(function()
			return workspace:GetPartBoundsInRadius(root.Position, cfg.ChaseScanRange, chaseOverlap)
		end)
		if not ok or not parts then return end
		local now = os.clock()
		local seen = {}
		for _, part in ipairs(parts) do
			local entity = chaseEligiblePart(part)
			if entity and not seen[entity] then
				seen[entity] = true
				local hist = chaseHistory[entity]
				local p = (hist and hist.part and hist.part.Parent) and hist.part or chasePart(entity)
				if p then
					local pos = p.Position
					if hist then
						local dt = now - hist.t
						if dt > 0.05 then
							-- the threat's OWN velocity, not how fast you are walking toward it
							local vel = (pos - hist.pos) / dt
							local toPlayer = root.Position - pos
							local dist = toPlayer.Magnitude
							local towardSpeed = dist > 0.5 and vel:Dot(toPlayer.Unit) or 0
							if towardSpeed > cfg.ChaseSpeed and dist < cfg.ChaseScanRange then
								hist.streak = (hist.streak or 0) + 1
							else
								hist.streak = 0
							end
							hist.pos, hist.t, hist.dist, hist.part = pos, now, dist, p
						end
					else
						chaseHistory[entity] = { part = p, pos = pos, t = now, dist = (root.Position - pos).Magnitude, streak = 0 }
					end
				end
			end
		end
		-- forget threats no longer nearby or that disappeared
		for entity in pairs(chaseHistory) do
			if not seen[entity] or entity.Parent == nil then
				chaseHistory[entity] = nil
				removeChaseESP(entity)
			end
		end
	end

	-- also warns about ordinary Humanoid NPCs closing in fast, using their real physics velocity
	-- (no need to estimate it from position deltas, since Humanoid NPCs are normally simulated)
	local function checkNPCAlerts()
		local myRoot = getRoot()
		if not myRoot then return end
		for model, hum in pairs(targets) do
			if Players:GetPlayerFromCharacter(model) == nil and hum.Health > 0 then
				local root = model:FindFirstChild("HumanoidRootPart")
				if root then
					local toPlayer = myRoot.Position - root.Position
					local dist = toPlayer.Magnitude
					if dist > 0.5 and dist < cfg.ChaseScanRange
						and root.AssemblyLinearVelocity:Dot(toPlayer.Unit) > cfg.ChaseSpeed then
						if not npcAlerted[model] then
							chaseAlert(model.Name)
							npcAlerted[model] = true
						end
					else
						npcAlerted[model] = nil
					end
				end
			end
		end
	end

	refreshChaseESP = function()
		if not state.ChaseESP then
			if next(chaseObjects) then clearChaseESP() end
			return
		end
		if os.clock() - lastChaseScan > 0.3 then
			lastChaseScan = os.clock()
			scanChaseThreats()
		end
		checkNPCAlerts()
		local showVisual = state.ESP and state.ESPNPCs
		for entity, hist in pairs(chaseHistory) do
			local chasing = (hist.streak or 0) >= cfg.ChaseConfirm
			if chasing and hist.part and hist.part.Parent then
				if showVisual then
					if not chaseObjects[entity] then addChaseESP(entity, hist.part) end
					local e = chaseObjects[entity]
					if e and e[2].Parent then
						e[2].Info.Text = (entity.Name or "Threat") .. " CHASING! [" .. math.floor(hist.dist) .. "]"
					end
				elseif chaseObjects[entity] then
					removeChaseESP(entity)
				end
				if not chaseAlerted[entity] then
					chaseAlert(entity.Name or "something")
					chaseAlerted[entity] = true
				end
			else
				removeChaseESP(entity)
				chaseAlerted[entity] = nil
			end
		end
	end

end

---------------------------------------------------------------- MAIN LOOPS
RunService.RenderStepped:Connect(function()
	if state.Fly then updateFly() end
	if state.Hitbox then followHitboxes() end
end)

RunService.Stepped:Connect(function()
	if state.CeilingWalk then updateCeiling() end
	if state.Hitbox then applyHitboxes() followHitboxes() end
	if state.Reach then applyReach() end
	if state.Noclip or state.Follow or state.Orbit then
		local char = getChar()
		if char then
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local hum = getHum()
	if hum then
		if state.Speed then hum.WalkSpeed = cfg.WalkSpeed end
		if state.Jump then
			hum.UseJumpPower = true
			hum.JumpPower = cfg.JumpPower
		end
	end
	refreshESP()
	refreshItemESP()
	refreshChaseESP()
	if state.Fullbright then applyFullbright() end
	if state.NoFog then applyNoFog() end
	if state.TimeLock then applyTime() end
	if state.GodMode then applyGod() end
	if state.Gravity then applyGravity() end
	if state.SwimAir then applySwim() end
	if state.Dodge then applyDodge() end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Z then clearLock() return end -- release lock / pick a new target
	if not state.ClickTP then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local root = getRoot()
		if root and mouse.Hit then
			root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
		end
	end
end)

lp.CharacterAdded:Connect(function()
	stopFly()
	ceilGyro = nil
	bhReleaseAll()
	if invisSeat then invisSeat:Destroy() invisSeat = nil end
	if state.Invisible then
		task.wait(1)
		goInvisible()
	end
end)

---------------------------------------------------------------- RETURN TO DEATH SPOT
local deathCFrame = nil
local lastAliveCFrame = nil

local function hookDeath(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Died:Connect(function()
		local root = char:FindFirstChild("HumanoidRootPart")
		deathCFrame = root and root.CFrame or lastAliveCFrame
	end)
end

-- remember the last position while alive (fallback if the body is removed instantly)
RunService.Heartbeat:Connect(function()
	local hum, root = getHum(), getRoot()
	if hum and root and hum.Health > 0 then
		lastAliveCFrame = root.CFrame
	end
end)

local deathMessages = {
	"Death isnt a option for you",
	"Who do they think they are?",
	"These brats think they won?",
	"Oh nah bro. You aint dying just like that",
	"YOUR NOT DONE YET!",
	"Fools think they got this?",
	"Run that back..",
	"WOW!. WHAT A RUSH!",
}

local function returnToDeathSpot(char)
	if not deathCFrame then return end
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root then return end
	local announced = false
	-- some games reposition you on spawn, so re-apply briefly
	for _ = 1, 5 do
		if not state.ReturnOnDeath or not char.Parent then break end
		char:PivotTo(deathCFrame + Vector3.new(0, 3, 0))
		if not announced then
			announced = true
			showBanner(pick(deathMessages), 3)
		end
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.1)
	end
end

if lp.Character then task.spawn(hookDeath, lp.Character) end
lp.CharacterAdded:Connect(function(char)
	task.spawn(hookDeath, char)
	if state.ReturnOnDeath then
		task.spawn(returnToDeathSpot, char)
	end
end)

---------------------------------------------------------------- FLING
-- Spins your character at huge speed and sticks to the target's root part so the
-- collision launches them. Client-side physics: results depend on the game
-- (many patch or limit it). Turn Fly off first, it fights the spin.
local flingBusy = false
local flingAllRunning = false

local function flingPlayer(plr, duration)
	local hum, myRoot = getHum(), getRoot()
	local tRoot = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (hum and myRoot and tRoot) then return false end
	flingBusy = true
	local saved = myRoot.CFrame
	local oldProps = myRoot.CustomPhysicalProperties
	myRoot.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5)
	local spin = Instance.new("BodyAngularVelocity")
	spin.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	spin.P = 1e9
	spin.AngularVelocity = Vector3.new(0, 9e3 * cfg.FlingPower, 0) -- live: re-read below
	spin.Parent = myRoot
	local t0 = os.clock()
	while os.clock() - t0 < duration do
		if not (myRoot.Parent and tRoot.Parent and hum.Health > 0) then break end
		if tRoot.AssemblyLinearVelocity.Magnitude > 300 then break end -- they got launched
		myRoot.CFrame = tRoot.CFrame
		local lin = 90 * cfg.FlingPower
		spin.AngularVelocity = Vector3.new(0, 9e3 * cfg.FlingPower, 0)
		myRoot.AssemblyLinearVelocity = Vector3.new(lin, lin, lin)
		RunService.Heartbeat:Wait()
	end
	spin:Destroy()
	if myRoot.Parent then
		myRoot.CustomPhysicalProperties = oldProps
		myRoot.AssemblyLinearVelocity = Vector3.zero
		myRoot.AssemblyAngularVelocity = Vector3.zero
		myRoot.CFrame = saved -- back to where you were
	end
	flingBusy = false
	return true
end

---------------------------------------------------------------- KILL NPC (FE)
-- Best-effort LOCAL kill: sets the nearest NPC's health to 0 and forces the Dead state on
-- your own client. In most games with server-validated Humanoids, the server just resyncs
-- the real health right back a moment later and nothing really happens besides a brief
-- visual glitch on your screen. It only actually kills the NPC for everyone when the game
-- trusts the client with that Humanoid's health (common for simple dummies/ragdoll props,
-- rare for anything with real combat/anti-cheat).
local function killNearestNPC()
	local myRoot = getRoot()
	if not myRoot then
		notifyFail("Kill NPC", "Your character isn't loaded.")
		return
	end
	local best, bestHum, bestDist
	for model, hum in pairs(targets) do
		if Players:GetPlayerFromCharacter(model) == nil and hum.Health > 0 then
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then
				local d = (root.Position - myRoot.Position).Magnitude
				if not bestDist or d < bestDist then
					best, bestHum, bestDist = model, hum, d
				end
			end
		end
	end
	if not best then
		notifyFail("Kill NPC", "No NPC found nearby.")
		return
	end
	pcall(function() bestHum.Health = 0 end)
	pcall(function() bestHum:ChangeState(Enum.HumanoidStateType.Dead) end)
	pcall(function() best:BreakJoints() end)
	notify("Kill NPC", "Tried to kill " .. best.Name .. " (" .. math.floor(bestDist)
		.. " studs away). Only fully works in games that trust the client with its health.")
end

---------------------------------------------------------------- ANTI KICK
-- Blocks client-side :Kick() calls aimed at your player (local anti-cheat scripts etc).
-- It can NOT stop kicks or bans issued by the server. Needs an executor with
-- hookmetamethod / hookfunction; unsupported executors just skip it.
local antiKickSupported = false
local kickMessages = {
	"This game cant kick a GOD",
	"Seriously?. Bad security",
	"THEY CANT KICK YOU!",
	"THEY TRIED TO KICK YOU?. WOW!",
}

local function announceKick()
	task.spawn(function()
		if showBanner then showBanner(pick(kickMessages), 3) end
	end)
end

do
	local wrap = newcclosure or function(f) return f end

	local okNamecall = pcall(function()
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			if state.AntiKick and self == lp and getnamecallmethod():lower() == "kick" then
				announceKick()
				return
			end
			return oldNamecall(self, ...)
		end))
	end)

	-- also catches direct calls like lp.Kick(lp)
	local okFunction = pcall(function()
		local oldKick
		oldKick = hookfunction(lp.Kick, wrap(function(self, ...)
			if state.AntiKick and self == lp then
				announceKick()
				return
			end
			return oldKick(self, ...)
		end))
	end)

	antiKickSupported = okNamecall or okFunction
end

---------------------------------------------------------------- ANTI FLING
-- 1) Makes other players' character parts non-collidable on your client, so
--    they can't shove or spin-launch you.
-- 2) If your velocity spikes anyway, it zeroes it and snaps you back to your
--    last safe position.
-- Your own Fling is ignored (flingBusy) so the two features don't fight.
local afParts = setmetatable({}, { __mode = "k" })
local afLastSafe = nil
local afLastMsg = 0
local afMessages = {
	"CANT FLING ME IDIOT",
	"pathetic attempt",
	"USELESS ACT",
	"stupid idiot thinks he can fling you",
}

-- shows a random message, at most once every 3 seconds so it doesn't spam
local function announceAntiFling()
	if os.clock() - afLastMsg < 3 then return end
	afLastMsg = os.clock()
	task.spawn(function()
		if showBanner then showBanner(pick(afMessages), 3) end
	end)
end

local function restoreAntiFling()
	for part in pairs(afParts) do
		if part.Parent then part.CanCollide = true end
	end
	table.clear(afParts)
	afLastSafe = nil
end

RunService.Stepped:Connect(function()
	if not state.AntiFling or flingBusy then return end
	local myRoot = getRoot()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr ~= lp and plr.Character
		if char then
			-- someone spinning fast right next to you = a fling attempt that just got blocked
			local theirRoot = char:FindFirstChild("HumanoidRootPart")
			if theirRoot and myRoot
				and theirRoot.AssemblyAngularVelocity.Magnitude > 50
				and (theirRoot.Position - myRoot.Position).Magnitude < 15 then
				announceAntiFling()
			end
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then
					afParts[p] = true
					p.CanCollide = false
				end
			end
		end
	end
end)

RunService.Heartbeat:Connect(function()
	if not state.AntiFling or flingBusy then afLastSafe = nil return end
	local root = getRoot()
	if not root then return end
	-- don't fight your own Fly / Swim speeds
	local limit = cfg.AntiFlingSpeed
	if state.Fly then limit = math.max(limit, cfg.FlySpeed * 2) end
	if state.SwimAir then limit = math.max(limit, cfg.SwimSpeed * 2) end
	if root.AssemblyLinearVelocity.Magnitude > limit or root.AssemblyAngularVelocity.Magnitude > 100 then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		if afLastSafe then root.CFrame = afLastSafe end
		announceAntiFling()
	else
		afLastSafe = root.CFrame
	end
end)

---------------------------------------------------------------- X-RAY
-- Makes walls and objects see-through on YOUR screen (client-side) so you can
-- see players/NPCs behind them. Players' and NPCs' bodies are left solid.
local xrayParts = setmetatable({}, { __mode = "k" })
local xrayConn = nil

local function xrayAmount()
	return math.clamp(cfg.XrayAmount, 0, 95) / 100
end

local function xrayApplyPart(p)
	if not p:IsA("BasePart") then return end
	local model = p:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return end -- skip characters / NPCs
	if p.Transparency >= 1 then return end -- already invisible
	xrayParts[p] = true
	p.LocalTransparencyModifier = xrayAmount()
end

local function applyXray()
	for _, d in ipairs(workspace:GetDescendants()) do xrayApplyPart(d) end
	if not xrayConn then
		xrayConn = workspace.DescendantAdded:Connect(function(d)
			if state.Xray then xrayApplyPart(d) end
		end)
	end
end

local function restoreXray()
	if xrayConn then xrayConn:Disconnect() xrayConn = nil end
	for p in pairs(xrayParts) do
		if p.Parent then p.LocalTransparencyModifier = 0 end
	end
	table.clear(xrayParts)
end

---------------------------------------------------------------- TOGGLES
local function onToggle(name, on)
	if name == "AntiKick" and on and not antiKickSupported then
		notifyFail("Anti Kick", "Your executor doesn't support the needed hooks.")
	end
	if name == "Invisible" then
		if on then task.spawn(goInvisible) else goVisible() end
		return
	end
	if name == "Xray" and on then applyXray() end
	if name == "CeilingWalk" and on and state.Fly then notifyFail("Ceiling Walk", "Turn Fly off first, they fight each other.") end
	if on then return end
	if name == "Xray" then restoreXray() end
	if name == "ESP" or name == "ESPNPCs" or name == "ChaseESP" then clearChaseESP() end
	if name == "CeilingWalk" then stopCeiling() end
	if name == "BlackHole" then bhReleaseAll() end
	if name == "ItemESP" or name == "ItemPrompts" then clearItemESP() end
	if name == "Fly" then stopFly() end
	if name == "Hitbox" then restoreHitboxes() end
	if name == "Reach" then restoreReach() end
	if name == "Fullbright" then restoreLighting() end
	if name == "NoFog" then restoreNoFog() end
	if name == "TimeLock" then restoreTime() end
	if name == "GodMode" then removeGod() end
	if name == "SwimAir" then restoreSwim() end
	if name == "Gravity" then restoreGravity() end
	if name == "LockOn" then clearLock() end
	if name == "AntiFling" then restoreAntiFling() end
	if name == "Speed" then
		local h = getHum() if h then h.WalkSpeed = default.WalkSpeed end
	end
	if name == "Jump" then
		local h = getHum() if h then h.JumpPower = default.JumpPower end
	end
end

---------------------------------------------------------------- AIM CIRCLE
local function safeParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	return (ok and h) or lp:WaitForChild("PlayerGui")
end

local circleGui = Instance.new("ScreenGui")
circleGui.Name = "TrinityCircle"
circleGui.ResetOnSpawn = false
circleGui.IgnoreGuiInset = true
circleGui.Parent = safeParent()

local circle = Instance.new("Frame")
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.Visible = false
circle.Parent = circleGui
Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
local stroke = Instance.new("UIStroke", circle)
stroke.Color = Color3.fromRGB(255, 70, 70)
stroke.Thickness = 1.5

RunService.RenderStepped:Connect(function()
	circle.Visible = state.Aimbot or state.LockOn
	if circle.Visible then
		local o = aimOrigin()
		circle.Position = UDim2.fromOffset(o.X, o.Y)
		circle.Size = UDim2.fromOffset(cfg.AimFOV * 2, cfg.AimFOV * 2)
	end
end)

---------------------------------------------------------------- WELCOME BANNER
-- Big on-screen text that shakes and pulses between red and dark red.
local bannerGui = Instance.new("ScreenGui")
bannerGui.Name = "TrinityBanner"
bannerGui.ResetOnSpawn = false
bannerGui.IgnoreGuiInset = true
bannerGui.DisplayOrder = 100
bannerGui.Parent = safeParent()

local bannerLabel = Instance.new("TextLabel")
bannerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
bannerLabel.Position = UDim2.fromScale(0.5, 0.22)
bannerLabel.Size = UDim2.fromScale(0.9, 0.12)
bannerLabel.BackgroundTransparency = 1
bannerLabel.Font = Enum.Font.Creepster -- horror font (try Enum.Font.Nosifer for a dripping look)
bannerLabel.TextScaled = true
bannerLabel.TextTransparency = 1
bannerLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
bannerLabel.TextStrokeTransparency = 1
bannerLabel.Visible = false
bannerLabel.Parent = bannerGui

local BANNER_RED, BANNER_DARK_RED = Color3.fromRGB(255, 30, 30), Color3.fromRGB(100, 0, 0)
local bannerId = 0

function showBanner(text, duration)
	duration = duration or 4
	bannerId += 1
	local id = bannerId -- a newer banner replaces this one
	bannerLabel.Text = text
	bannerLabel.Visible = true
	task.spawn(function()
		local t0 = os.clock()
		while bannerId == id do
			local t = os.clock() - t0
			if t >= duration then break end
			-- fade in (0.3s) and out (0.5s)
			local alpha = math.clamp(math.min(t / 0.3, (duration - t) / 0.5), 0, 1)
			bannerLabel.TextTransparency = 1 - alpha
			bannerLabel.TextStrokeTransparency = 1 - alpha * 0.7
			-- red <-> dark red pulse
			bannerLabel.TextColor3 = BANNER_DARK_RED:Lerp(BANNER_RED, (math.sin(t * 9) + 1) / 2)
			-- shake
			bannerLabel.Position = UDim2.new(0.5, math.random(-7, 7), 0.22, math.random(-5, 5))
			bannerLabel.Rotation = math.random(-15, 15) / 10
			RunService.Heartbeat:Wait()
		end
		if bannerId == id then
			bannerLabel.Visible = false
			bannerLabel.Rotation = 0
		end
	end)
end

-- Full-screen black flash that plays once, right when the welcome banner shows: solid black
-- for a second, then fades away to reveal the game (and the banner) underneath.
local blackoutGui = Instance.new("ScreenGui")
blackoutGui.Name = "TrinityBlackout"
blackoutGui.ResetOnSpawn = false
blackoutGui.IgnoreGuiInset = true
blackoutGui.DisplayOrder = 99 -- just under the banner text (100), so the message reads over the fade
blackoutGui.Parent = safeParent()

local blackout = Instance.new("Frame")
blackout.Size = UDim2.fromScale(1, 1)
blackout.BackgroundColor3 = Color3.new(0, 0, 0)
blackout.BackgroundTransparency = 0
blackout.BorderSizePixel = 0
blackout.Parent = blackoutGui

local function playBlackout(holdTime, fadeTime)
	blackout.BackgroundTransparency = 0
	blackout.Visible = true
	task.spawn(function()
		task.wait(holdTime)
		local t0 = os.clock()
		while os.clock() - t0 < fadeTime do
			blackout.BackgroundTransparency = math.clamp((os.clock() - t0) / fadeTime, 0, 1)
			RunService.Heartbeat:Wait()
		end
		blackout.BackgroundTransparency = 1
		blackout.Visible = false
	end)
end

local WELCOME_TEXTS = {
	"WELCOME BACK!... OLD FRIEND HAHAHAHAH",
	"GOOD TO SEE YOU PALL!",
	"hello there. Are you ready to Play?. Good",
	"HELLOO THERE! HAHAH",
}
playBlackout(1, 1.2)
showBanner(pick(WELCOME_TEXTS), 4.5)

---------------------------------------------------------------- WINDUI
-- Tries the recommended "latest release" link first, then the old raw link.
local WINDUI_URLS = {
	"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
	"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
}
local loadErr
for _, url in ipairs(WINDUI_URLS) do
	trace("trying to load WindUI from " .. url)
	local ok, res = pcall(function() return loadstring(game:HttpGet(url))() end)
	if ok and type(res) == "table" then
		WindUI = res
		trace("WindUI loaded OK from " .. url)
		break
	end
	trace("WindUI load from " .. url .. " failed: " .. tostring(res))
	loadErr = res
end
if not WindUI then
	showBanner("WINDUI FAILED TO LOAD", 6)
	warn("[Trinity] Could not load WindUI: " .. tostring(loadErr))
	return
end

local windowOpts = {
	Title = "TRINITY HACKS BOII",
	Icon = "skull",
	Author = "Trinity",
	Folder = "TrinityHacks", -- where WindUI stores its own config/cache; every official example sets this
	Theme = "Dark",
	Size = UDim2.fromOffset(580, 420),
	ToggleKey = MENU_KEY,
}

-- optional background image
do
	local bgImage
	if BG_FILE ~= "" then
		local ok, res = pcall(function()
			if isfile and isfile(BG_FILE) then return getcustomasset(BG_FILE) end
		end)
		if ok and res then bgImage = res end
	end
	if not bgImage and BG_IMAGE_ID ~= 0 then bgImage = "rbxassetid://" .. BG_IMAGE_ID end
	if bgImage then windowOpts.Background = bgImage end
end

-- Everything below builds the actual menu. Wrapped in one pcall so that if ANY single
-- element call errors (a WindUI version mismatch, for example), you get a clear message
-- in the console and a banner instead of the whole script silently doing nothing.
local function buildMenu()
trace("buildMenu() started - creating the window")
local Window = WindUI:CreateWindow(windowOpts)
trace("window created - building tabs")

-- pop-up shown whenever a button is pressed or a toggle is switched on
local CELEBRATE_TEXTS = {
	"IT WORKED HAHAHA! SHOW THEM WHO IS THE REAL GOD!",
	"Great choice FrIĕñď",
	"Nice pick HAHAHAH SHOW EM WHATS UP!",
	"GO REKT THOSE NOOBS",
	"you are in control..GO SHOW EM",
	"HAHAHA YOU ARE UNSTOPPABLE!",
}
local function celebrate()
	showBanner(pick(CELEBRATE_TEXTS), 2.5)
end

-- shown whenever a button/toggle didn't do anything: missing requirement, nothing to act on, etc.
local FAIL_TEXTS = {
	"Bro. I think you missing something",
	"Dude for real?",
	"Wow dude.. ay atleast what your doing is almost valid.. or something",
	"Something is missing",
	"check before using it dawg",
	"Cool work dude",
	"Hmm. Seems like your missing some things.. oor maybe ur in the wrong game. Whatever",
}
local function fail()
	showBanner(pick(FAIL_TEXTS), 2.5)
end
function notifyFail(title, text)
	notify(title, text)
	fail()
end

-- helpers
local function addToggle(tab, title, name, desc)
	tab:Toggle({
		Title = title,
		Desc = desc,
		Value = state[name],
		Callback = function(v)
			state[name] = v
			onToggle(name, v)
			if v then celebrate() end
		end,
	})
end

-- number box: type any value, it is clamped to 1-99999
local function addNumber(tab, title, key, minVal, maxVal)
	local lo = minVal or MIN_VAL
	local hi = maxVal or MAX_VAL
	local input
	input = tab:Input({
		Title = title,
		Placeholder = tostring(lo) .. "-" .. tostring(hi),
		Value = tostring(cfg[key]),
		Callback = function(text)
			local n = tonumber(text)
			if not n then return end
			cfg[key] = math.clamp(math.floor(n), lo, hi)
			if key == "HitboxSize" and state.Hitbox then restoreHitboxes() end
			if key == "XrayAmount" and state.Xray then applyXray() end
			if tostring(cfg[key]) ~= text and input and input.Set then
				pcall(function() input:Set(tostring(cfg[key])) end)
			end
		end,
	})
end

-- Movement
local Move = Window:Tab({ Title = "Movement", Icon = "wind" })
addToggle(Move, "Fly", "Fly", "WASD/joystick, Space = up, Shift = down")
addNumber(Move, "Fly Speed", "FlySpeed")
addToggle(Move, "Speed", "Speed")
addNumber(Move, "Walk Speed", "WalkSpeed")
addToggle(Move, "Jump Boost", "Jump")
addNumber(Move, "Jump Power", "JumpPower")
addToggle(Move, "Noclip", "Noclip")
addToggle(Move, "Click Teleport", "ClickTP", "Click / tap to teleport")
addToggle(Move, "Ceiling Walk", "CeilingWalk", "Walk upside down on the ceiling above you (turn Fly off first)")
addNumber(Move, "Ceiling Walk Speed", "CeilingSpeed")
addNumber(Move, "Ceiling Reach (studs)", "CeilingReach")
addToggle(Move, "Black Hole", "BlackHole", "Pulls nearby loose/unanchored parts into orbit around you")
addNumber(Move, "Black Hole Range (studs)", "BlackHoleRange")
addNumber(Move, "Black Hole Orbit Radius", "BlackHoleOrbitRadius")
addNumber(Move, "Black Hole Orbit Speed (deg/sec)", "BlackHoleSpeed")
addNumber(Move, "Black Hole Pull Smooth (1 = instant)", "BlackHolePull")
addNumber(Move, "Black Hole Max Parts", "BlackHoleMax")
addToggle(Move, "Return To Death Spot", "ReturnOnDeath", "Respawn where you last died")
Move:Button({
	Title = "Teleport To Last Death",
	Callback = function()
		celebrate()
		local char = getChar()
		if char and deathCFrame then
			char:PivotTo(deathCFrame + Vector3.new(0, 3, 0))
		else
			notifyFail("Death Spot", "No death recorded yet.")
		end
	end,
})
addToggle(Move, "Anti Kick", "AntiKick", "Blocks client-side kick attempts (not server kicks/bans)")
addToggle(Move, "God Mode", "GodMode", "Keeps your health full (client-side, depends on the game)")
addToggle(Move, "Swim On Air", "SwimAir", "Swim through the air. Space / jump = up, Shift = down")
addNumber(Move, "Swim Up/Down Speed", "SwimSpeed")
addToggle(Move, "Custom Gravity", "Gravity", "Uses the gravity value below (0 = no gravity)")
addNumber(Move, "Gravity (0 = none, ~196 = normal)", "GravityValue", 0)

-- Combat
local Combat = Window:Tab({ Title = "Combat", Icon = "crosshair" })
addToggle(Combat, "Aimbot", "Aimbot", "Hold right mouse (always on for mobile)")
addToggle(Combat, "Lock On", "LockOn", "Sticks to one target. Press Z to release/switch")
addToggle(Combat, "Target NPCs", "NPCs", "Include NPCs / dummies as targets")
addToggle(Combat, "Team Check", "TeamCheck")
addToggle(Combat, "Wall Check", "WallCheck")
addNumber(Combat, "Aim FOV (px)", "AimFOV")
addNumber(Combat, "Aim Smooth (1 = instant)", "AimSmooth")
addToggle(Combat, "Hitbox Expand", "Hitbox", "Enlarges other players' / NPCs' hitboxes (client-side)")
addNumber(Combat, "Hitbox Size", "HitboxSize")
addToggle(Combat, "Show Hitbox", "HitboxVisible", "Shows the enlarged hitbox as a red see-through box so you can see its size")
Combat:Dropdown({
	Title = "Hitbox Part",
	Values = { "HumanoidRootPart", "Head" },
	Value = "HumanoidRootPart",
	Callback = function(v)
		if type(v) == "table" then v = v.Title or v[1] end
		if v then
			restoreHitboxes()
			hitboxPartName = v
		end
	end,
})
addToggle(Combat, "Reach", "Reach", "Enlarges the handle of the tool you hold")
addNumber(Combat, "Reach Size", "ReachSize")
addToggle(Combat, "Show Reach Box", "ReachBox", "Shows a yellow box + label around your tool so you can see how far your reach is")
addToggle(Combat, "Auto Dodge", "Dodge", "Sidesteps away when a nearby player/NPC attacks you (uses Team Check / Target NPCs)")
addNumber(Combat, "Dodge Trigger Range", "DodgeRange")
addNumber(Combat, "Dodge Distance", "DodgeDistance")
addNumber(Combat, "Dodge Cooldown (sec)", "DodgeCooldown")
addToggle(Combat, "Dodge: Attack Animations", "DodgeAnim", "Trigger when an enemy facing you plays a swing/attack animation")
addToggle(Combat, "Dodge: Lunges", "DodgeLunge", "Trigger when an enemy rushes at you fast")
addNumber(Combat, "Lunge Speed (studs/sec)", "DodgeLungeSpeed")
addToggle(Combat, "Dodge: Sidestep", "DodgeSide", "On = back and to the side, off = straight back")
addToggle(Combat, "Kill Messages", "KillMessages", "Shows a random hype message when a tracked player/NPC dies close enough to count as your kill")
addNumber(Combat, "Kill Credit Range (studs)", "KillRange")
Combat:Button({
	Title = "Kill Nearest NPC (FE, best-effort)",
	Desc = "Client-side only; many games resync its health and undo this instantly",
	Callback = function()
		celebrate()
		killNearestNPC()
	end,
})
addToggle(Combat, "Anti Fling", "AntiFling", "Players can't push/launch you; velocity spikes get cancelled")
addNumber(Combat, "Anti Fling Speed Limit", "AntiFlingSpeed")

-- Visuals
local Visuals = Window:Tab({ Title = "Visuals", Icon = "eye" })
addToggle(Visuals, "ESP", "ESP", "Highlight + name + distance")
addToggle(Visuals, "ESP: Include NPCs", "ESPNPCs", "Show NPCs / dummies too (orange)")
addToggle(Visuals, "ESP: Chase Threats", "ChaseESP", "Warns you when an NPC (Humanoid or not) starts closing in on you; also highlights non-Humanoid chasers in purple when ESP + Include NPCs are on")
addNumber(Visuals, "Chase Scan Range (studs, locked 60-70)", "ChaseScanRange", 60, 70)
addNumber(Visuals, "Chase Trigger Speed (studs/sec)", "ChaseSpeed")
addToggle(Visuals, "Team / Role ESP", "RoleESP", "Shows each player's role (Murderer red, Sheriff blue, Innocent green) and their team name, colored to match")
addToggle(Visuals, "ESP Items", "ItemESP", "Marks dropped tools / items lying around with name + distance")
addToggle(Visuals, "Items: Include Interactables", "ItemPrompts", "Also marks anything with a pickup/interact prompt (cyan)")
addNumber(Visuals, "Item Range (studs)", "ItemRange")
addToggle(Visuals, "Fullbright", "Fullbright")
addToggle(Visuals, "No Fog", "NoFog", "Removes fog and atmosphere haze")
addToggle(Visuals, "X-Ray", "Xray", "See through walls and objects (client-side)")
addNumber(Visuals, "X-Ray Amount % (95 = almost invisible)", "XrayAmount")
Visuals:Button({
	Title = "Set Day",
	Callback = function()
		celebrate()
		cfg.TimeOfDay = 14
		Lighting.ClockTime = 14
	end,
})
Visuals:Button({
	Title = "Set Night",
	Callback = function()
		celebrate()
		cfg.TimeOfDay = 24
		Lighting.ClockTime = 0
	end,
})
addToggle(Visuals, "Lock Time of Day", "TimeLock", "Holds the clock at the hour below (Fullbright also sets it to 14 unless this is on)")
addNumber(Visuals, "Time of Day (1-24, 24 = midnight)", "TimeOfDay")
addToggle(Visuals, "Invisible (FE)", "Invisible", "Built-in seat/weld version. May not work in every game")

-- External "FE INVIS BUGGLOL" script. It is OBFUSCATED, so nobody can read what it does.
-- It only runs if you press this button. Delete this block if you don't trust it.
local JUNGLE_INVIS_URL = "https://pastefy.app/4g8JRtP2/raw"
local jungleLoaded = false
Visuals:Button({
	Title = "Run Jungle FE Invis (external, unverified)",
	Desc = "Runs obfuscated third-party code. Use at your own risk; reset your character to undo it.",
	Callback = function()
		celebrate()
		if jungleLoaded then
			notify("Jungle Invis", "Already ran. Reset your character to undo it.")
			return
		end
		jungleLoaded = true
		local ok, err = pcall(function()
			loadstring(game:HttpGet(JUNGLE_INVIS_URL))()
		end)
		if not ok then
			jungleLoaded = false
			notifyFail("Jungle Invis", "Failed to load: " .. tostring(err))
		end
	end,
})

-- Teleport
local TP = Window:Tab({ Title = "Teleport", Icon = "map-pin" })
local names = playerNames()
selectedPlayerName = names[1]

local function playerDropdownCallback(v)
	if type(v) == "table" then v = v.Title or v[1] end
	selectedPlayerName = v
end
local playerDropdown = TP:Dropdown({
	Title = "Player",
	Values = names,
	Value = names[1],
	Callback = playerDropdownCallback,
})

-- WindUI's Dropdown has no way to change its Values list after creation, so the list is
-- refreshed by destroying the old dropdown and building a new one in its place.
local function refreshPlayerList()
	local list = playerNames()
	local stillThere = false
	for _, n in ipairs(list) do if n == selectedPlayerName then stillThere = true end end
	if not stillThere then selectedPlayerName = list[1] end
	pcall(function()
		if playerDropdown and playerDropdown.Destroy then playerDropdown:Destroy() end
		playerDropdown = TP:Dropdown({
			Title = "Player",
			Values = list,
			Value = selectedPlayerName,
			Callback = playerDropdownCallback,
		})
	end)
end
Players.PlayerAdded:Connect(function() task.wait(0.5) refreshPlayerList() end)
Players.PlayerRemoving:Connect(function() task.wait(0.5) refreshPlayerList() end)

TP:Button({
	Title = "Teleport to Selected Player",
	Callback = function()
		celebrate()
		local plr = selectedPlayerName and Players:FindFirstChild(selectedPlayerName)
		if plr then teleportToPlayer(plr) else notifyFail("Teleport", "Pick a player first.") end
	end,
})
TP:Button({ Title = "Teleport to Nearest Player", Callback = function() celebrate() teleportToNearest() end })
TP:Button({ Title = "Refresh Player List", Callback = function() celebrate() refreshPlayerList() end })
addNumber(TP, "Distance Behind Player", "TpDistance")

-- Fling (uses the player selected above)
TP:Button({
	Title = "Fling Selected Player",
	Callback = function()
		celebrate()
		if flingBusy then notifyFail("Fling", "Already flinging.") return end
		local plr = selectedPlayerName and Players:FindFirstChild(selectedPlayerName)
		if not plr then notifyFail("Fling", "Pick a player first.") return end
		task.spawn(function()
			if not flingPlayer(plr, cfg.FlingTime) then
				notifyFail("Fling", "Couldn't reach that player.")
			end
		end)
	end,
})
TP:Button({
	Title = "Fling All Players",
	Callback = function()
		celebrate()
		if flingBusy or flingAllRunning then notifyFail("Fling", "Already flinging.") return end
		flingAllRunning = true
		task.spawn(function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= lp and not getRoot() then break end
				if plr ~= lp then flingPlayer(plr, cfg.FlingTime) end
			end
			flingAllRunning = false
		end)
	end,
})
addNumber(TP, "Fling Time (sec per player)", "FlingTime")
addNumber(TP, "Fling Power (100 = default)", "FlingPower")

-- Follow / Orbit / Stare (use the player selected above)
addToggle(TP, "Follow (float behind)", "Follow", "Hovers behind the selected player and follows them")
addToggle(TP, "Orbit", "Orbit", "Circles the selected player (overrides Follow)")
addToggle(TP, "Stare", "Stare", "Always face the selected player")
addNumber(TP, "Follow Distance", "FollowDistance")
addNumber(TP, "Float Height", "FollowHeight")
addNumber(TP, "Follow Smooth (1 = instant)", "FollowSmooth")
addNumber(TP, "Orbit Radius", "OrbitRadius")
addNumber(TP, "Orbit Speed (deg/sec)", "OrbitSpeed")

-- Animations
local Anim = Window:Tab({ Title = "Animations", Icon = "music" })
local function emoteDropdownCallback(v)
	if type(v) == "table" then v = v.Title or v[1] end
	if v then selectedEmote = v end
end
local emoteDropdown = Anim:Dropdown({
	Title = "Emote",
	Values = rebuildEmotes(false),
	Value = "dance",
	Callback = emoteDropdownCallback,
})
Anim:Button({
	Title = "Play Emote",
	Callback = function()
		celebrate()
		playEmoteByName(selectedEmote)
	end,
})

-- WindUI's Dropdown has no way to change its Values list after creation, so the list is
-- refreshed by destroying the old dropdown and building a new one in its place.
local function rebuildEmoteDropdown(list)
	pcall(function()
		if emoteDropdown and emoteDropdown.Destroy then emoteDropdown:Destroy() end
		emoteDropdown = Anim:Dropdown({
			Title = "Emote",
			Values = list,
			Value = selectedEmote,
			Callback = emoteDropdownCallback,
		})
	end)
end

local function refreshEmoteList()
	local list = rebuildEmotes(true)
	rebuildEmoteDropdown(list)
	notify("Animation", "Emote list updated (" .. #list .. " emotes).")
end
Anim:Button({
	Title = "Load My Emotes (adds your owned emotes)",
	Callback = function()
		celebrate()
		task.spawn(refreshEmoteList)
	end,
})
-- load owned emotes automatically in the background
task.spawn(function()
	task.wait(1)
	local list = rebuildEmotes(true)
	rebuildEmoteDropdown(list)
end)
Anim:Input({
	Title = "Custom Animation ID",
	Placeholder = "e.g. 507771019",
	Value = "",
	Callback = function(text)
		customAnimId = tostring(text):match("%d+") or ""
	end,
})
Anim:Button({
	Title = "Play Custom Animation",
	Callback = function()
		celebrate()
		playCustomAnimation(customAnimId)
	end,
})
addToggle(Anim, "Loop Custom Animation", "AnimLoop")
addNumber(Anim, "Animation Speed % (100 = normal)", "AnimSpeed")
Anim:Button({
	Title = "Stop Animation",
	Callback = function()
		celebrate()
		stopAllAnimations()
	end,
})

-- ScriptBlox (search scriptblox.com and run scripts from it)
local SB = Window:Tab({ Title = "ScriptBlox", Icon = "search" })
local sbQuery = ""
local sbList = {}        -- display name -> script data
local sbSelected = nil
local sbPending = nil    -- { name, t }: the "press Run twice" safety check

local function sbRequest(query)
	local url = "https://scriptblox.com/api/script/search?q=" .. HttpService:UrlEncode(query) .. "&max=20"
	if state.SBVerified then url = url .. "&verified=1" end
	if state.SBFree then url = url .. "&mode=free" end
	if state.SBNoPatched then url = url .. "&patched=0" end
	if state.SBNoKey then url = url .. "&key=0" end
	if state.SBThisGame then url = url .. "&placeId=" .. tostring(game.PlaceId) end
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if not ok then return nil, "Request failed: " .. tostring(body) end
	local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
	if not ok2 or type(data) ~= "table" then return nil, "Couldn't read ScriptBlox's answer." end
	if data.message then return nil, tostring(data.message) end
	local scripts = data.result and data.result.scripts
	if type(scripts) ~= "table" then return nil, "No results in the answer." end
	return scripts
end

local sbDropdown -- created below
local function sbSearch()
	if sbQuery == "" then
		notifyFail("ScriptBlox", "Type something to search for first.")
		return
	end
	notify("ScriptBlox", "Searching...")
	local scripts, err = sbRequest(sbQuery)
	if not scripts then
		notifyFail("ScriptBlox", err)
		return
	end
	table.clear(sbList)
	local names = {}
	for i, sc in ipairs(scripts) do
		local gname = type(sc.game) == "table" and sc.game.name or "Universal"
		local title = tostring(sc.title or "?")
		if #title > 38 then title = title:sub(1, 38) .. ".." end
		local tags = (sc.verified and " (verified)" or "") .. (sc.key and " (key)" or "") .. (sc.isPatched and " (patched)" or "")
		local name = i .. ". " .. title .. " - " .. tostring(gname) .. tags
		sbList[name] = sc
		names[#names + 1] = name
	end
	if #names == 0 then
		notifyFail("ScriptBlox", "No scripts found. Try other words or turn some filters off.")
		return
	end
	sbSelected = names[1]
	-- WindUI's Dropdown has no way to change its Values list after creation, so the list is
	-- refreshed by destroying the old dropdown and building a new one in its place.
	pcall(function()
		if sbDropdown and sbDropdown.Destroy then sbDropdown:Destroy() end
		sbDropdown = SB:Dropdown({
			Title = "Results",
			Values = names,
			Value = sbSelected,
			Callback = function(v)
				if type(v) == "table" then v = v.Title or v[1] end
				sbSelected = v
			end,
		})
	end)
	notify("ScriptBlox", "Found " .. #names .. " scripts. Pick one in the Results list.")
end

local function sbGetCode(sc)
	if type(sc.script) == "string" and sc.script ~= "" then return sc.script end
	if sc.slug then -- the search answer had no code, ask for the raw script
		local ok, body = pcall(function() return game:HttpGet("https://scriptblox.com/raw/" .. tostring(sc.slug)) end)
		if ok and type(body) == "string" and body ~= "" then return body end
	end
	return nil
end

local function sbShowInfo()
	local sc = sbSelected and sbList[sbSelected]
	if not sc then notifyFail("ScriptBlox", "Pick a script first.") return end
	local gname = type(sc.game) == "table" and sc.game.name or "Universal"
	notify(tostring(sc.title or "Script"), "Game: " .. tostring(gname)
		.. " | Views: " .. tostring(sc.views or 0)
		.. " | " .. tostring(sc.scriptType or "free")
		.. (sc.verified and " | verified" or "")
		.. (sc.key and " | needs a key" or "")
		.. (sc.isPatched and " | PATCHED" or ""))
end

local function sbRun()
	local sc = sbSelected and sbList[sbSelected]
	if not sc then notifyFail("ScriptBlox", "Pick a script first.") return end
	-- safety: running someone else's code needs a second press
	if not (sbPending and sbPending.name == sbSelected and os.clock() - sbPending.t < 8) then
		sbPending = { name = sbSelected, t = os.clock() }
		notify("ScriptBlox", "This runs code written by someone else that you can't review here. Press Run again within 8 seconds to confirm.")
		return
	end
	sbPending = nil
	task.spawn(function()
		if sc.isPatched then notify("ScriptBlox", "Marked as patched, it probably won't work.") end
		local code = sbGetCode(sc)
		if not code then notifyFail("ScriptBlox", "Couldn't get that script's code.") return end
		local fn, err = loadstring(code)
		if not fn then notifyFail("ScriptBlox", "That script has an error: " .. tostring(err)) return end
		local ok, e = pcall(fn)
		if ok then
			notify("ScriptBlox", "Ran: " .. tostring(sc.title or "script"))
		else
			notifyFail("ScriptBlox", "The script errored: " .. tostring(e))
		end
	end)
end

local function sbCopy()
	local sc = sbSelected and sbList[sbSelected]
	if not sc then notifyFail("ScriptBlox", "Pick a script first.") return end
	local clip = setclipboard or toclipboard
	if not clip then notifyFail("ScriptBlox", "Your executor can't copy to the clipboard.") return end
	task.spawn(function()
		local code = sbGetCode(sc)
		if code then
			clip(code)
			notify("ScriptBlox", "Script copied to your clipboard.")
		else
			notifyFail("ScriptBlox", "Couldn't get that script's code.")
		end
	end)
end

SB:Input({
	Title = "Search",
	Placeholder = "e.g. infinite yield, arsenal, admin",
	Value = "",
	Callback = function(text) sbQuery = tostring(text) end,
})
SB:Button({
	Title = "Search ScriptBlox",
	Desc = "Type your words above and confirm, then press this",
	Callback = function()
		celebrate()
		task.spawn(sbSearch)
	end,
})
addToggle(SB, "Only This Game", "SBThisGame", "Only scripts made for the game you are in")
addToggle(SB, "Verified Only", "SBVerified", "Only scripts ScriptBlox has verified")
addToggle(SB, "Free Only", "SBFree", "Hide paid scripts")
addToggle(SB, "Hide Patched", "SBNoPatched", "Skip scripts marked as patched")
addToggle(SB, "Hide Key Scripts", "SBNoKey", "Skip scripts that need a key")
sbDropdown = SB:Dropdown({
	Title = "Results",
	Values = { "(search first)" },
	Value = "(search first)",
	Callback = function(v)
		if type(v) == "table" then v = v.Title or v[1] end
		sbSelected = v
	end,
})
SB:Button({ Title = "Show Info", Callback = function() celebrate() sbShowInfo() end })
SB:Button({
	Title = "Run Selected Script",
	Desc = "Runs third-party code. Press twice to confirm.",
	Callback = function()
		celebrate()
		sbRun()
	end,
})
SB:Button({ Title = "Copy Script", Callback = function() celebrate() sbCopy() end })

-- Info (explains every feature)
local Info = Window:Tab({ Title = "Info", Icon = "info" })

local function addInfo(title, desc)
	local ok = pcall(function() Info:Paragraph({ Title = title, Desc = desc }) end)
	if not ok then -- fallback if this WindUI version has no Paragraph
		Info:Button({ Title = title, Desc = desc, Callback = function() notify(title, desc) end })
	end
end

local infoEntries = {
	{ "GENERAL", "Open/close the menu with Insert. Number boxes take 1-99999 (some allow 0). Turning a toggle off restores the game's normal values. Everything is client-side, so results depend on the game." },

	{ "[Movement] Fly", "Toggle on, then move with WASD/joystick. Space = up, Shift = down. 'Fly Speed' sets how fast." },
	{ "[Movement] Speed / Jump Boost", "Toggle on to override your walk speed / jump power. Set the values in 'Walk Speed' and 'Jump Power'. Off = back to normal." },
	{ "[Movement] Noclip", "Walk through walls and objects while on." },
	{ "[Movement] Click Teleport", "Toggle on, then click (or tap) anywhere in the world to teleport there." },
	{ "[Movement] Ceiling Walk", "Glues you to the ceiling above you so you walk upside down. Move with your normal controls. 'Ceiling Walk Speed' sets how fast, 'Ceiling Reach' is how far above you (in studs) it looks for a ceiling. With no ceiling in range you simply fall. Turn Fly off first. Turning it off puts you upright again." },
	{ "[Movement] Black Hole", "Pulls nearby loose (unanchored) parts into a ring that orbits around you, like a black hole. 'Black Hole Range' is how far away it looks for parts, 'Black Hole Orbit Radius' is how far the ring sits from you, 'Black Hole Orbit Speed' is how fast parts circle, 'Black Hole Pull Smooth' is how quickly a newly grabbed part floats into place (1 = instant), and 'Black Hole Max Parts' caps how many it grabs at once. Turning it off lets every captured part go and puts it back the way it was. Skips players, NPCs, tools and this script's own parts. Client-side: parts the server actively controls can fight back or snap away, so results depend on the game." },
	{ "[Movement] Return To Death Spot", "When on, you respawn where you last died, with a message banner. 'Teleport To Last Death' jumps there any time. Only remembered for this session." },
	{ "[Movement] Anti Kick", "Blocks client-side Kick() calls aimed at you and shows a banner. It cannot stop kicks or bans done by the server. Needs an executor with hookmetamethod/hookfunction." },
	{ "[Movement] God Mode", "Keeps your health full and blocks the Dead state on your side. Only fully works in games that let the client control health." },
	{ "[Movement] Swim On Air", "Swim through the air: no gravity, swim movement. Space/jump = up, Shift = down, nothing = hover. 'Swim Up/Down Speed' sets the vertical speed." },
	{ "[Movement] Custom Gravity", "Toggle on to use the 'Gravity' value: 0 = no gravity, about 196 = normal, higher = heavier. Off = original gravity. Swim On Air overrides it while it is on." },

	{ "[Combat] Aimbot", "Hold right mouse (always active on mobile) to aim the camera at the nearest target inside the red circle. 'Aim FOV' = circle size, 'Aim Smooth' = 1 is instant, higher is smoother." },
	{ "[Combat] Lock On", "Sticks to one target inside the circle (yellow outline) until it dies or leaves. Press Z to release and pick a new one." },
	{ "[Combat] Target NPCs / Team Check / Wall Check", "Target NPCs: include NPCs/dummies. Team Check: ignore your teammates. Wall Check: ignore targets hidden behind walls. These also affect Hitbox, Dodge and ESP rules where noted." },
	{ "[Combat] Hitbox Expand", "Adds a bigger box around every other player/NPC (on your screen only). It is a separate box that follows the real body part, so players keep moving normally instead of looking frozen. 'Hitbox Size' sets the size and 'Hitbox Part' picks HumanoidRootPart or Head to follow. 'Show Hitbox' draws it as a red see-through box so you can see how big it is. Respects Target NPCs and Team Check. It only helps in games that check hits on your client." },
	{ "[Combat] Reach", "Enlarges the handle of the tool you are holding so it hits from farther away. 'Reach Size' sets the size. 'Show Reach Box' draws a yellow box and a label (Reach: N studs) so you can see exactly how far your reach goes. Client-side, so it only helps in games that check hits on your client." },
	{ "[Combat] Auto Dodge", "When a nearby player/NPC looks like it is attacking you, you sidestep away. Settings: 'Dodge Trigger Range' (how close), 'Dodge Distance' (how far you move), 'Dodge Cooldown' (seconds between dodges)." },
	{ "[Combat] Dodge detection", "'Dodge: Attack Animations' triggers on swings from enemies facing you. 'Dodge: Lunges' triggers on fast rushes (set 'Lunge Speed'). 'Dodge: Sidestep' on = back and to the side, off = straight back. It is a guess, so it can miss ranged attacks or trigger on emotes." },
	{ "[Combat] Anti Fling", "Makes other players non-collidable on your screen and cancels sudden speed spikes, snapping you back to your last safe spot. 'Anti Fling Speed Limit' is how fast you can move before it triggers (default 200). Your own Fling still works while it's on. Shows a shaking red message when it blocks someone's fling attempt (max once every 3 seconds)." },
	{ "[Combat] Kill Messages", "Shows a random hype message whenever a tracked player or NPC dies within 'Kill Credit Range' of you (default 20 studs). It is a guess, not real kill credit: this script can't see who actually did the damage, so it just assumes a nearby death is probably yours. At most one message every 2 seconds, even on a fast multi-kill." },
	{ "[Combat] Kill Nearest NPC (FE)", "Finds the closest living NPC and sets its health to 0 on your own client, then forces it into the Dead state. This is a local, best-effort trick, not a real exploit: in most games the server owns that NPC's real health and simply resyncs it right back a moment later, so nothing actually happens past a brief visual glitch on your screen. It only truly kills the NPC for everyone in games that happen to trust the client with that Humanoid's health, which is uncommon outside simple dummies or test NPCs. There is no way to make this work reliably against a server-authoritative NPC; that would need an exploit in the game itself, not this menu." },

	{ "[Visuals] ESP", "Highlights players (red) with name and distance. 'ESP: Include NPCs' adds NPCs in orange. Click directly on a highlighted player or NPC in the 3D world to warp right next to them, no extra toggle needed." },
	{ "[Visuals] ESP: Chase Threats", "Watches for anything closing in on you fast: ordinary Humanoid NPCs and, separately, non-Humanoid chasers (a plain Part or Model moved by script/CFrame, like a jumpscare chaser). Either kind pops up a random warning message the moment it starts closing in, even with ESP turned off. Turning on ESP + ESP: Include NPCs as well also draws a purple highlight and 'CHASING!' label on the non-Humanoid kind (ordinary NPCs already show through normal NPC ESP). It judges chasing by the thing's OWN movement toward you, not shrinking distance, so walking toward a stationary prop or NPC never falsely triggers it. 'Chase Scan Range' sets how far out it looks and is locked between 60 and 70 studs, and 'Chase Trigger Speed' sets how fast something must be closing in to count. Only one warning plays at a time, at most every 6 seconds, even if several things are chasing you. It skips players, tools, and anything this script itself created (Hitbox Expand boxes, Black Hole parts, the Invisible seat)." },
	{ "[Visuals] Team / Role ESP", "Shows each player's role and team next to their name and colors their highlight to match. A Knife = Murderer (red), a Gun or Revolver = Sheriff (blue), everyone else = Innocent (green) in games that use those tools. If the game has teams, the team name is added in brackets, and in games without knife/gun roles the highlight uses the team color instead. Works on its own, no need to turn ESP on. It only reads what your client can see, so a role stays hidden until the tool is in a Backpack or in their hands." },
	{ "[Visuals] ESP Items", "Marks items lying in the world with their name and distance. Dropped Tools show in yellow. 'Items: Include Interactables' also marks anything with a pickup/interact prompt in cyan (this can be a lot in some games). Items that a player or NPC is holding are skipped. 'Item Range' sets how far away items are shown. Click directly on a marked item in the 3D world to warp right next to it, no extra toggle needed. Works on its own, no need to turn ESP on. Roblox only draws about 31 highlights at once, so lower the range if some items are missing." },
	{ "[Visuals] Fullbright / No Fog", "Fullbright makes everything bright with no shadows. No Fog removes fog and atmosphere haze. Both restore the original look when turned off." },
	{ "[Visuals] X-Ray", "Makes walls and objects see-through so you can see players behind them. Players and NPCs stay solid. 'X-Ray Amount %' sets how see-through (70 default, max 95). Turning it off restores everything. Client-side only." },
	{ "[Visuals] Day / Night", "'Set Day' and 'Set Night' change the time once. 'Lock Time of Day' holds the clock at the hour in 'Time of Day' (1-24, 24 = midnight). Turn it on if the game or Fullbright keeps changing the time." },
	{ "[Visuals] Invisible (FE)", "Built-in seat/weld trick that parks your real character away while you move locally. Toggle off or reset if you get stuck. Patched in many games." },
	{ "[Visuals] Run Jungle FE Invis", "Runs an external, obfuscated third-party script when you press it. Nobody can read what it does, so only use it if you trust it. Reset your character to undo." },

	{ "[Teleport] Player list", "Pick a player in the dropdown. 'Refresh Player List' updates it. Teleport to Selected / Nearest Player moves you next to them ('Distance Behind Player' sets how far)." },
	{ "[Teleport] Follow / Orbit / Stare", "Use the selected player. Follow hovers behind them, Orbit circles them, Stare always faces them. Tune with Follow Distance, Float Height, Follow Smooth (1 = instant), Orbit Radius and Orbit Speed." },
	{ "[Teleport] Fling", "'Fling Selected Player' or 'Fling All Players' spins your character to launch people on contact, then returns you. 'Fling Time' = seconds per player, 'Fling Power' = strength (100 = default). Turn Fly off first. Results depend on the game." },

	{ "[Animations] Emotes", "Pick an emote and press 'Play Emote'. 'Load My Emotes' adds the emotes you own (marked with a star). 'Stop Animation' stops it." },
	{ "[Animations] Custom animation", "Type an animation ID and press 'Play Custom Animation'. 'Loop Custom Animation' repeats it and 'Animation Speed %' changes the speed (100 = normal)." },


	{ "[ScriptBlox] Browser", "Type what you want (a game or script name), confirm it, then press 'Search ScriptBlox'. The filters narrow the search: Only This Game, Verified Only, Free Only, Hide Patched (on by default) and Hide Key Scripts. Pick a result in the Results list, then 'Show Info' tells you the game, views and whether it is verified, needs a key or is patched. 'Copy Script' puts the code on your clipboard. 'Run Selected Script' runs it, but only after you press it a second time within 8 seconds. Scripts on ScriptBlox are written by other people and this menu can't check them, so only run ones you trust. Needs an executor that can make web requests." },
	{ "MESSAGES", "Pressing a button or turning a toggle on shows a random hype message. Coming back from death, blocked kicks and blocked flings show their own messages. All of them use the shaking red text." },
}

for _, e in ipairs(infoEntries) do addInfo(e[1], e[2]) end

Move:Select()
trace("buildMenu() finished - menu should be visible now")
end
local menuOk, menuErr = pcall(buildMenu)
if not menuOk then
	warn("[Trinity] The menu failed to build: " .. tostring(menuErr))
	pcall(function() showBanner("MENU BUILD FAILED - open your executor's console (F9) for the error", 8) end)
end

trace("main() finished")
end -- main()

local mainOk, mainErr = pcall(main)
if mainOk then
	trace("script finished loading with no errors")
else
	reportCrash(mainErr)
end

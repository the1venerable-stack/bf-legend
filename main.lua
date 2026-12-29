--[[
	BF LEGEND ULTRA v14.0 — X Blue Edition (Codex & Delta)
	Complete 100% Rebuilt & Verified Single-Owner Luau Architecture for Blox Fruits v31.0.2+ (Sea 1/2/3, Lv. 1–3000)

	Architecture & Core Guarantees:
	  1. Single-Owner Combat & Tool Engine:
	     • TASKS dispatcher is the sole owner of weapon selection & target locking (RT.activeMode, RT.activeTarget).
	     • Fast-attack loop (Combat.stepAttack) never calls EquipTool, eliminating animation resets on weapon switch.
	     • Physical unstored fruit protection: Combat.isFruit strictly excludes physical "* Fruit" items in Backpack.
	     • Weapon-switch settle window (0.15s) + round-robin skill caster prevents melee skill leaks & VIM cursor collisions.
	  2. High-Speed Fruit M1 & Gun M1 Pipeline:
	     • Safe hover offset (13–18 studs) + active camera/CFrame aim + optional Codex __namecall aim hook.
	     • Combines RegisterAttack/RegisterHit (auto Head <-> HRP probe), LeftClickRemote (0.075s 1..4 combo),
	       tool:Activate(), firesignal(tool.Activated), and non-blocking world tap fallback.
	  3. Transparency-Safe Gift & Candy Collector (Sea 1 / Sea 2 / Sea 3):
	     • Never discards gifts with invisible HumanoidRootPart/Hitbox (World.findVisiblePart).
	     • Guard scanner strictly targets real holiday/gift event mobs so it never gets stuck farming normal island NPCs.
	     • Nearest-island-first chunked background scanner (yields every 300 nodes) synchronized with Sea 1/2/3 island patrol.
	  4. X Blue UI Theme:
	     • Floating draggable Dark-Navy button (#0B1F44) with bold white "X" & glowing azure border.
	     • High-contrast Bright Light-Blue menu (#E0F0FF) with ice-white cards (#F6FBFF) and deep-navy typography (#0A1D3A).
--]]

if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- ===================== 1) Executor Capabilities =====================
local ENV = {}
do
	local function fn(x)
		return type(x) == "function" and x or nil
	end

	ENV.getgenv = fn(getgenv)
	ENV.genv = (ENV.getgenv and ENV.getgenv()) or _G
	ENV.cloneref = fn(cloneref)
	ENV.gethui = fn(gethui)
	ENV.protectgui = (type(syn) == "table" and fn(syn.protect_gui)) or fn(protect_gui) or fn(protectgui)
	ENV.sethiddenproperty = fn(sethiddenproperty)
	ENV.isnetworkowner = fn(isnetworkowner)
	ENV.firetouchinterest = fn(firetouchinterest)
	ENV.fireproximityprompt = fn(fireproximityprompt)
	ENV.fireclickdetector = fn(fireclickdetector)
	ENV.firesignal = fn(firesignal)
	ENV.getconnections = fn(getconnections)
	ENV.hookmetamethod = fn(hookmetamethod)
	ENV.newcclosure = fn(newcclosure)
	ENV.getnamecallmethod = fn(getnamecallmethod)
	ENV.checkcaller = fn(checkcaller) or function()
		return false
	end
	ENV.setfpscap = fn(setfpscap)
	ENV.setclipboard = fn(setclipboard) or fn(toclipboard)
	ENV.readfile = fn(readfile)
	ENV.writefile = fn(writefile)
	ENV.isfile = fn(isfile)
	ENV.isfolder = fn(isfolder)
	ENV.makefolder = fn(makefolder)
	ENV.queueTeleport = fn(queue_on_teleport) or (type(syn) == "table" and fn(syn.queue_on_teleport)) or fn(queueonteleport)
	ENV.request = fn(request) or fn(http_request) or (type(http) == "table" and fn(http.request)) or (type(syn) == "table" and fn(syn.request))
	ENV.identifyexecutor = fn(identifyexecutor) or fn(getexecutorname)

	local execName = "Standard"
	if ENV.identifyexecutor then
		local ok, res = pcall(ENV.identifyexecutor)
		if ok and res and tostring(res) ~= "" then
			execName = tostring(res)
		end
	end
	local low = execName:lower()
	ENV.executorName = execName
	ENV.isCodex = low:find("codex", 1, true) ~= nil
	ENV.isDelta = low:find("delta", 1, true) ~= nil
	ENV.executorKind = ENV.isCodex and "Codex" or (ENV.isDelta and "Delta" or execName)
	ENV.canHookAim = (ENV.hookmetamethod ~= nil and ENV.newcclosure ~= nil and ENV.getnamecallmethod ~= nil)

	local cnt = 0
	for _, k in ipairs({
		"cloneref", "gethui", "protectgui", "sethiddenproperty", "isnetworkowner",
		"firetouchinterest", "fireproximityprompt", "fireclickdetector",
		"firesignal", "getconnections", "hookmetamethod", "setclipboard",
		"readfile", "writefile", "queueTeleport",
	}) do
		if ENV[k] ~= nil then
			cnt = cnt + 1
		end
	end
	ENV.capCount = cnt
end

if type(ENV.genv.__BFLegend_Cleanup) == "function" then
	pcall(ENV.genv.__BFLegend_Cleanup)
end

-- ===================== 2) Services & Sea Resolution =====================
local Svc = {}
do
	local function get(name)
		local ok, s = pcall(game.GetService, game, name)
		if not ok or not s then
			return nil
		end
		if ENV.cloneref then
			local ok2, ref = pcall(ENV.cloneref, s)
			if ok2 and ref then
				return ref
			end
		end
		return s
	end

	Svc.Players = get("Players")
	Svc.RS = get("ReplicatedStorage")
	Svc.WS = get("Workspace")
	Svc.Tween = get("TweenService")
	Svc.Run = get("RunService")
	Svc.UIS = get("UserInputService")
	Svc.VU = get("VirtualUser")
	Svc.VIM = get("VirtualInputManager")
	Svc.TP = get("TeleportService")
	Svc.HTTP = get("HttpService")
	Svc.SG = get("StarterGui")
	Svc.Light = get("Lighting")
	Svc.GS = get("GuiService")
	Svc.CoreGui = get("CoreGui")
	Svc.CS = get("CollectionService")
end

local lp = Svc.Players and Svc.Players.LocalPlayer
if not lp and Svc.Players then
	local t0 = os.clock()
	while not lp and (os.clock() - t0 < 10) do
		task.wait(0.1)
		lp = Svc.Players.LocalPlayer
	end
end
if not lp then
	return
end

local unpackFn = table.unpack or unpack

local KNOWN_SEAS = {
	[2753915549] = 1,
	[85211729168715] = 1,
	[4442272183] = 2,
	[79091703265657] = 2,
	[7449423635] = 3,
	[100117331123089] = 3,
}

-- ===================== 3) Settings & Single-Owner Runtime State =====================
local S = {
	-- Leveling & Combat
	autoLevel = false,
	farmMode = "فوق الوحش",
	farmHeight = 14,
	bringMobs = true,
	bringRadius = 280,
	verifiedBring = true,
	fastAttack = true,
	hitAllMobs = true,
	fastDelay = 0.015,
	killAura = false,
	auraRadius = 65,
	auraPrediction = false,
	autoEquip = true,
	weapon = "auto",
	farmWeaponMode = "بوكسات",
	bossWeaponMode = "بوكسات",
	autoHaki = true,
	autoKen = false,
	autoRaceV3 = false,
	autoRaceV4 = false,
	-- Smart Mastery
	smartMastery = false,
	masteryFinisher = "الفاكهة (سكلات)",
	masterySource = "وحش المهمة (Auto Quest)",
	masteryHealthPct = 22,
	masteryZ = true,
	masteryX = true,
	masteryC = true,
	masteryV = true,
	masteryF = false,
	skillDelay = 0.30,
	autoMasteryFruit = false,
	autoMasterySword = false,
	autoMasteryGun = false,
	-- Advanced Farming
	autoNearest = false,
	autoFarmMob = false,
	farmMob = "",
	autoFarmIsland = false,
	farmIsland = "",
	autoMaterial = false,
	material = "",
	autoChest = false,
	autoChestTP = false,
	autoBerry = false,
	berryHop = false,
	autoFactory = false,
	autoPirateRaid = false,
	autoCakePrince = false,
	autoBones = false,
	acceptBoneQuest = false,
	autoRandomBone = false,
	-- Bosses
	autoBoss = false,
	boss = "",
	autoAllBoss = false,
	autoElite = false,
	eliteHop = false,
	bossAcceptQuest = false,
	autoIndra = false,
	autoKillIndra = false,
	autoSummonCakePrince = false,
	doughKingHop = false,
	autoTyrant = false,
	autoSummonTyrant = false,
	-- Fruits
	autoFruitTP = false,
	autoFruitFly = false,
	autoStoreFruit = false,
	autoRandomFruit = false,
	fruitTarget = "Venom",
	fruitSniper = false,
	fruitSniperTP = false,
	-- Events & Candy Gifts (v31)
	autoChristmas = false,
	autoGiftBoxes = false,
	giftIslandPatrol = true,
	autoKrampus = false,
	autoPresentDrop = false,
	autoSantaDelivery = false,
	autoWinterGacha = false,
	autoSeaLairs = false,
	autoCollectRelics = false,
	autoChefIngredients = false,
	autoMagnetEvent = false,
	volcano = false,
	dinoBones = false,
	dragonEggs = false,
	kitsune = false,
	sukuna = false,
	yinyang = false,
	mirage = false,
	-- Sea & Boat
	seaAttack = false,
	autoShark = false,
	pressF = false,
	autoPressW = false,
	autoSail = false,
	shipSpeed = 300,
	shipNoclip = false,
	seaZone = "Zone 1",
	autoBuyBoat = false,
	-- Raids & Dungeon
	raidChip = "Flame",
	autoBuyChip = false,
	autoStartRaid = false,
	raidGetFruit = false,
	autoRaid = false,
	autoNextIsland = false,
	autoAwaken = false,
	autoStartLaw = false,
	autoKillLaw = false,
	autoDungeon = false,
	-- Items & Races
	autoRengoku = false,
	autoCDK = false,
	autoTTK = false,
	autoAccessory = false,
	accessory = "",
	autoGun = false,
	gun = "",
	autoRaceV2 = false,
	autoTrialV4 = false,
	autoPullLever = false,
	-- Fishing
	fishRod = "Fishing Rod",
	fishBait = "Basic Bait",
	autoBuyRod = false,
	autoFishing = false,
	autoCatch = false,
	autoSellFish = false,
	autoCompleteFishQuest = false,
	-- Stats
	statName = "Melee",
	statAmount = 1,
	autoStats = false,
	-- Movement & Teleport
	tweenSpeed = 300,
	usePortals = true,
	walkSpeed = 32,
	jumpPower = 50,
	fly = false,
	flySpeed = 150,
	noclip = false,
	infJump = false,
	walkOnWater = false,
	tpPlayer = "",
	attackPlayer = false,
	tpIsland = "",
	tpNpc = "",
	-- ESP
	espPlayers = false,
	espEnemies = false,
	espBoss = false,
	espFruits = false,
	espChest = false,
	espGifts = false,
	espSeaLairs = false,
	espNpcs = false,
	espFlowers = false,
	espBerries = false,
	espIsland = false,
	espMirage = false,
	espGear = false,
	espSea = false,
	espDealer = false,
	espRange = 1800,
	-- System
	uiScale = 1.0,
	useHiddenUI = true,
	codexAimHook = false,
	fpsCap = 60,
	antiAfk = true,
	whiteScreen = false,
	autoHop = false,
	hopDelay = 60,
	autoRejoinKick = true,
	autoSaveCfg = true,
	safeMode = false,
	removeVFX = false,
	disableNotify = false,
}

local RT = {
	stopped = false,
	conns = {},
	activeTween = nil,
	isMoving = false,
	isHover = false,
	hoverPos = nil,
	lookTarget = nil,
	aimLockPos = nil,
	currentTask = "خامل",
	-- Single-owner combat context
	activeMode = "بوكسات",
	activeTarget = nil,
	activeAimPos = nil,
	activeNameFilter = nil,
	activeIsGift = false,
	activeGiftPart = nil,
	activeFloorPct = nil,
	activeContextAt = 0,
	equippedMode = "",
	lastEquipAt = 0,
	lastHitAt = 0,
	lastBusoAt = 0,
	lastSkillAt = 0,
	skillCycleIdx = 0,
	lastFruitM1At = 0,
	lastFruitActAt = 0,
	lastTapAt = 0,
	fruitCombo = 0,
	fruitUseHead = true,
	fruitProbeMob = nil,
	fruitProbeHP = 0,
	fruitProbeSince = 0,
	fruitLastDmgAt = 0,
	fruitLastDmgDelta = 0,
	fruitNeedsTap = false,
	fruitLastPipe = "idle",
	modeFinishing = false,
	masteryFinishing = false,
	-- Wave & Quest state
	currentMob = nil,
	lastMobPos = nil,
	lastKilledPos = nil,
	waveSet = setmetatable({}, {__mode = "k"}),
	questLabelRef = nil,
	spawnPatrolIdx = 1,
	lastSpawnStepAt = 0,
	qs = {
		id = nil,
		index = nil,
		mob = nil,
		acceptedAt = 0,
		goneSince = nil,
		wrongSince = nil,
		lastAttempt = 0,
		failCount = 0,
		bypassUntil = 0,
	},
	-- Gift & Candy engine state
	visitedChests = setmetatable({}, {__mode = "k"}),
	visitedGifts = setmetatable({}, {__mode = "k"}),
	giftCandidates = {},
	candyCandidates = {},
	giftScanRunning = false,
	lastGiftScan = 0,
	scanDoneAt = 0,
	giftStatusText = "",
	lockedGift = nil,
	lockedGiftPart = nil,
	lockedGiftPos = nil,
	lockedGiftSince = 0,
	lockedGiftGraceUntil = 0,
	giftPatrolIdx = 0,
	giftPatrolArrivedAt = 0,
	giftPatrolMaxWait = 0,
	-- Navigation & Physics state
	portalFailCount = 0,
	portalCooldownUntil = 0,
	noclipActive = false,
	visitedRaidIslands = {},
	bossSpotCheck = {},
	flyBV = nil,
	flyBG = nil,
	farmBV = nil,
	waterPart = nil,
	holdingW = false,
	uiRoot = nil,
	whiteGui = nil,
	whiteLbl = nil,
	afkDisabled = false,
	aimHookInstalled = false,
	vfxConn = nil,
}

-- ===================== 4) Core Utilities =====================
local Util = {}

function Util.char()
	return lp.Character
end

function Util.root()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

function Util.hum()
	local c = lp.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

function Util.bag()
	return lp:FindFirstChild("Backpack")
end

function Util.enemies()
	return Svc.WS and Svc.WS:FindFirstChild("Enemies")
end

function Util.seaBeasts()
	return Svc.WS and Svc.WS:FindFirstChild("SeaBeasts")
end

function Util.alive()
	local h = Util.hum()
	return h ~= nil and h.Health > 0 and Util.root() ~= nil
end

function Util.lvl()
	local d = lp:FindFirstChild("Data")
	local l = d and d:FindFirstChild("Level")
	return l and tonumber(l.Value) or 1
end

function Util.vec(v)
	if typeof(v) == "Vector3" then
		return v
	end
	if typeof(v) == "CFrame" then
		return v.Position
	end
	if type(v) == "table" and v[1] and v[2] and v[3] then
		return Vector3.new(v[1], v[2], v[3])
	end
	return nil
end

function Util.boat()
	local h = Util.hum()
	local seat = h and h.SeatPart
	return seat and seat:FindFirstAncestorOfClass("Model") or nil
end

function Util.getTool(name)
	if not name or name == "" then
		return nil
	end
	local low = name:lower()
	for _, box in ipairs({Util.char(), Util.bag()}) do
		if box then
			for _, t in ipairs(box:GetChildren()) do
				if t:IsA("Tool") and (t.Name == name or t.Name:lower():find(low, 1, true)) then
					return t
				end
			end
		end
	end
	return nil
end

function Util.equipTool(name)
	local t = Util.getTool(name)
	local h = Util.hum()
	local c = Util.char()
	if t and h and c and h.Health > 0 then
		local cur = c:FindFirstChildOfClass("Tool")
		if cur ~= t then
			pcall(function()
				h:EquipTool(t)
			end)
			RT.lastEquipAt = os.clock()
		end
		return t
	end
	return nil
end

function Util.toast(title, text)
	if S.disableNotify or not Svc.SG then
		return
	end
	pcall(function()
		Svc.SG:SetCore("SendNotification", {
			Title = tostring(title or "BF Legend"),
			Text = tostring(text or ""),
			Duration = 4,
		})
	end)
end

function Util.connect(sig, fn)
	if not sig then
		return nil
	end
	local c = sig:Connect(fn)
	RT.conns[#RT.conns + 1] = c
	return c
end

function Util.getGuiParent()
	if S.useHiddenUI and ENV.gethui then
		local ok, h = pcall(ENV.gethui)
		if ok and typeof(h) == "Instance" then
			return h
		end
	end
	if Svc.CoreGui then
		local ok = pcall(function()
			return Svc.CoreGui.Name
		end)
		if ok then
			return Svc.CoreGui
		end
	end
	return lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 10)
end

function Util.applyAntiAfk(enable)
	if enable and ENV.getconnections and not RT.afkDisabled then
		pcall(function()
			for _, conn in ipairs(ENV.getconnections(lp.Idled)) do
				if conn.Disable then
					conn:Disable()
					RT.afkDisabled = true
				elseif conn.Disconnect then
					conn:Disconnect()
					RT.afkDisabled = true
				end
			end
		end)
	end
end

function Util.applyRemoveVFX(enable)
	if not enable then
		if RT.vfxConn then
			pcall(function()
				RT.vfxConn:Disconnect()
			end)
			RT.vfxConn = nil
		end
		return
	end
	pcall(function()
		if Svc.Light then
			Svc.Light.GlobalShadows = false
			Svc.Light.FogEnd = 1e6
		end
		local function muteVfx(v)
			if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") then
				v.Enabled = false
			end
		end
		for _, v in ipairs(Svc.WS:GetDescendants()) do
			muteVfx(v)
		end
		if not RT.vfxConn then
			RT.vfxConn = Util.connect(Svc.WS.DescendantAdded, function(v)
				if S.removeVFX then
					pcall(muteVfx, v)
				end
			end)
		end
	end)
end

local CFG_DIR = "BFLegendUltra"
local CFG_PATH = CFG_DIR .. "/config_v14.json"
local CFG_FALLBACK = "BFLegend_Config_v14.json"

function Util.saveConfig()
	if not (ENV.writefile and Svc.HTTP) then
		return false
	end
	local ok = pcall(function()
		local enc = Svc.HTTP:JSONEncode(S)
		if ENV.isfolder and ENV.makefolder and not ENV.isfolder(CFG_DIR) then
			pcall(ENV.makefolder, CFG_DIR)
		end
		if ENV.isfolder and ENV.isfolder(CFG_DIR) then
			ENV.writefile(CFG_PATH, enc)
		else
			ENV.writefile(CFG_FALLBACK, enc)
		end
	end)
	return ok
end

function Util.loadConfig()
	if not (ENV.readfile and ENV.isfile and Svc.HTTP) then
		return nil
	end
	local path = (ENV.isfile(CFG_PATH) and CFG_PATH) or (ENV.isfile(CFG_FALLBACK) and CFG_FALLBACK)
	if not path then
		return nil
	end
	local ok, data = pcall(function()
		return Svc.HTTP:JSONDecode(ENV.readfile(path))
	end)
	return (ok and type(data) == "table") and data or nil
end

-- ===================== 5) Remotes (Net) & Game Verification =====================
local Net = {
	Remotes = Svc.RS and Svc.RS:WaitForChild("Remotes", 15) or nil,
	CommF = nil,
	atk = nil,
	hit = nil,
	commE = nil,
	lastCheck = 0,
}
Net.CommF = Net.Remotes and Net.Remotes:WaitForChild("CommF_", 10) or nil

local SEA = KNOWN_SEAS[game.PlaceId]
if not SEA then
	if not Net.CommF then
		Util.toast("BF Legend Ultra 14.0", "يعمل داخل Blox Fruits فقط.")
		return
	end
	local mp = Svc.WS and Svc.WS:FindFirstChild("Map")
	if mp and (mp:FindFirstChild("Turtle") or mp:FindFirstChild("Port Town") or mp:FindFirstChild("Castle On The Sea") or mp:FindFirstChild("Tiki Outpost")) then
		SEA = 3
	elseif mp and (mp:FindFirstChild("Dressrosa") or mp:FindFirstChild("GreenZone") or mp:FindFirstChild("Cafe") or mp:FindFirstChild("Kingdom of Rose")) then
		SEA = 2
	else
		SEA = (Util.lvl() >= 1500 and 3) or (Util.lvl() >= 700 and 2) or 1
	end
end

if not Net.CommF then
	Util.toast("BF Legend Ultra 14.0", "تعذر الاتصال بـ CommF_ — أعد الدخول.")
	return
end

function Net.comm(...)
	local args = {...}
	local ok, res = pcall(function()
		return Net.CommF:InvokeServer(unpackFn(args))
	end)
	return ok and res or nil
end

function Net.resolve()
	if Net.atk and Net.hit and Net.atk.Parent and Net.hit.Parent then
		return Net.atk, Net.hit
	end
	if os.clock() - Net.lastCheck < 1.2 then
		return Net.atk, Net.hit
	end
	Net.lastCheck = os.clock()
	pcall(function()
		local mods = Svc.RS:FindFirstChild("Modules")
		local folder = mods and mods:FindFirstChild("Net")
		if folder then
			Net.atk = folder:FindFirstChild("RE/RegisterAttack") or folder:FindFirstChild("RegisterAttack")
			Net.hit = folder:FindFirstChild("RE/RegisterHit") or folder:FindFirstChild("RegisterHit")
		end
		if not Net.atk or not Net.hit then
			for _, root in ipairs({mods, Net.Remotes}) do
				if root then
					for _, ch in ipairs(root:GetDescendants()) do
						if ch:IsA("RemoteEvent") then
							local nl = ch.Name:lower()
							if not Net.atk and nl:find("registerattack", 1, true) then
								Net.atk = ch
							end
							if not Net.hit and nl:find("registerhit", 1, true) then
								Net.hit = ch
							end
						end
					end
				end
			end
		end
		if Net.Remotes then
			Net.commE = Net.Remotes:FindFirstChild("CommE")
		end
	end)
	return Net.atk, Net.hit
end
Net.resolve()

-- ===================== 6) World Database (v31 / Lv 1–3000) =====================
local DB = {}

DB.Quests = {
	[1] = {
		{min=1,   max=9,    mob="Bandit",              id="BanditQuest1",   index=1, npcPos={1059.37,15.45,1550.42},    mobPos={1045.96,27.00,1560.82}},
		{min=10,  max=14,   mob="Monkey",              id="JungleQuest",    index=1, npcPos={-1598.09,35.55,153.38},    mobPos={-1448.51,67.85,11.46}},
		{min=15,  max=29,   mob="Gorilla",             id="JungleQuest",    index=2, npcPos={-1598.09,35.55,153.38},    mobPos={-1129.88,40.46,-525.42}},
		{min=30,  max=39,   mob="Pirate",              id="BuggyQuest1",    index=1, npcPos={-1141.07,4.10,3831.55},    mobPos={-1103.51,13.75,3896.09}},
		{min=40,  max=59,   mob="Brute",               id="BuggyQuest1",    index=2, npcPos={-1141.07,4.10,3831.55},    mobPos={-1140.08,14.80,4322.92}},
		{min=60,  max=74,   mob="Desert Bandit",       id="DesertQuest",    index=1, npcPos={894.49,5.14,4392.43},      mobPos={924.79,6.44,4481.58}},
		{min=75,  max=89,   mob="Desert Officer",      id="DesertQuest",    index=2, npcPos={894.49,5.14,4392.43},      mobPos={1608.28,8.61,4371.00}},
		{min=90,  max=99,   mob="Snow Bandit",         id="SnowQuest",      index=1, npcPos={1389.74,88.15,-1298.91},   mobPos={1354.34,87.27,-1393.94}},
		{min=100, max=119,  mob="Snowman",             id="SnowQuest",      index=2, npcPos={1389.74,88.15,-1298.91},   mobPos={1201.64,144.57,-1550.06}},
		{min=120, max=149,  mob="Chief Petty Officer", id="MarineQuest2",   index=1, npcPos={-5039.59,27.35,4324.68},   mobPos={-4881.23,22.65,4273.75}},
		{min=150, max=174,  mob="Sky Bandit",          id="SkyQuest",       index=1, npcPos={-4839.53,716.37,-2619.44}, mobPos={-4953.20,295.74,-2899.22}},
		{min=175, max=189,  mob="Dark Master",         id="SkyQuest",       index=2, npcPos={-4839.53,716.37,-2619.44}, mobPos={-5259.84,391.39,-2229.03}},
		{min=190, max=209,  mob="Prisoner",            id="PrisonerQuest",  index=1, npcPos={5308.93,1.66,475.12},      mobPos={5098.97,-0.32,474.23}},
		{min=210, max=249,  mob="Dangerous Prisoner",  id="PrisonerQuest",  index=2, npcPos={5308.93,1.66,475.12},      mobPos={5654.56,15.63,866.29}},
		{min=250, max=274,  mob="Toga Warrior",        id="ColosseumQuest", index=1, npcPos={-1580.05,6.35,-2986.48},   mobPos={-1820.21,51.68,-2740.66}},
		{min=275, max=299,  mob="Gladiator",           id="ColosseumQuest", index=2, npcPos={-1580.05,6.35,-2986.48},   mobPos={-1292.83,56.38,-3339.03}},
		{min=300, max=324,  mob="Military Soldier",    id="MagmaQuest",     index=1, npcPos={-5313.37,10.95,8515.29},   mobPos={-5411.16,11.08,8454.29}},
		{min=325, max=374,  mob="Military Spy",        id="MagmaQuest",     index=2, npcPos={-5313.37,10.95,8515.29},   mobPos={-5802.86,86.26,8828.85}},
		{min=375, max=399,  mob="Fishman Warrior",     id="FishmanQuest",   index=1, npcPos={61122.65,18.49,1569.40},   mobPos={60878.30,18.48,1543.75}},
		{min=400, max=449,  mob="Fishman Commando",    id="FishmanQuest",   index=2, npcPos={61122.65,18.49,1569.40},   mobPos={61922.63,18.48,1493.93}},
		{min=450, max=474,  mob="God's Guard",         id="SkyExp1Quest",   index=1, npcPos={-4721.89,843.87,-1949.97}, mobPos={-4710.04,845.27,-1927.30}},
		{min=475, max=524,  mob="Shanda",              id="SkyExp1Quest",   index=2, npcPos={-7859.10,5544.19,-381.48}, mobPos={-7678.48,5566.40,-497.21}},
		{min=525, max=549,  mob="Royal Squad",         id="SkyExp2Quest",   index=1, npcPos={-7906.82,5634.66,-1412.00},mobPos={-7624.25,5658.13,-1467.35}},
		{min=550, max=624,  mob="Royal Soldier",       id="SkyExp2Quest",   index=2, npcPos={-7906.82,5634.66,-1412.00},mobPos={-7836.75,5645.66,-1790.62}},
		{min=625, max=649,  mob="Galley Pirate",       id="FountainQuest",  index=1, npcPos={5259.82,37.35,4050.03},    mobPos={5551.02,78.90,3930.41}},
		{min=650, max=9999, mob="Galley Captain",      id="FountainQuest",  index=2, npcPos={5259.82,37.35,4050.03},    mobPos={5441.95,42.50,4950.09}},
	},
	[2] = {
		{min=1,    max=724,  mob="Raider",            id="Area1Quest",        index=1, npcPos={-429.54,71.77,1836.18},     mobPos={-728.32,52.77,2345.77}},
		{min=725,  max=774,  mob="Mercenary",         id="Area1Quest",        index=2, npcPos={-429.54,71.77,1836.18},     mobPos={-1004.32,80.15,1424.61}},
		{min=775,  max=799,  mob="Swan Pirate",       id="Area2Quest",        index=1, npcPos={632.70,73.11,918.67},       mobPos={1068.66,137.61,1322.10}},
		{min=800,  max=874,  mob="Factory Staff",     id="Area2Quest",        index=2, npcPos={632.70,73.11,918.67},       mobPos={73.07,81.86,-27.47}},
		{min=875,  max=899,  mob="Marine Lieutenant", id="MarineQuest3",      index=1, npcPos={-2440.80,71.71,-3216.07},  mobPos={-2821.37,75.89,-3070.08}},
		{min=900,  max=949,  mob="Marine Captain",    id="MarineQuest3",      index=2, npcPos={-2440.80,71.71,-3216.07},  mobPos={-1861.23,80.17,-3254.69}},
		{min=950,  max=974,  mob="Zombie",            id="ZombieQuest",       index=1, npcPos={-5497.06,47.59,-795.24},   mobPos={-5657.77,78.96,-928.68}},
		{min=975,  max=999,  mob="Vampire",           id="ZombieQuest",       index=2, npcPos={-5497.06,47.59,-795.24},   mobPos={-6037.66,32.18,-1340.65}},
		{min=1000, max=1049, mob="Snow Trooper",      id="SnowMountainQuest", index=1, npcPos={609.86,400.12,-5372.26},   mobPos={549.14,427.38,-5563.69}},
		{min=1050, max=1099, mob="Winter Warrior",    id="SnowMountainQuest", index=2, npcPos={609.86,400.12,-5372.26},   mobPos={1142.74,475.63,-5199.41}},
		{min=1100, max=1124, mob="Lab Subordinate",   id="IceSideQuest",      index=1, npcPos={-6064.07,15.24,-4902.98},  mobPos={-5707.47,15.95,-4513.39}},
		{min=1125, max=1174, mob="Horned Warrior",    id="IceSideQuest",      index=2, npcPos={-6064.07,15.24,-4902.98},  mobPos={-6341.36,15.95,-5723.16}},
		{min=1175, max=1199, mob="Magma Ninja",       id="FireSideQuest",     index=1, npcPos={-5428.03,15.06,-5299.43},  mobPos={-5449.67,76.65,-5808.20}},
		{min=1200, max=1249, mob="Lava Pirate",       id="FireSideQuest",     index=2, npcPos={-5428.03,15.06,-5299.43},  mobPos={-5213.33,49.73,-4701.45}},
		{min=1250, max=1274, mob="Ship Deckhand",     id="ShipQuest1",        index=1, npcPos={1037.80,125.09,32911.60},  mobPos={1206.06,149.57,33092.49}},
		{min=1275, max=1299, mob="Ship Engineer",     id="ShipQuest1",        index=2, npcPos={1037.80,125.09,32911.60},  mobPos={1036.78,64.28,33074.14}},
		{min=1300, max=1324, mob="Ship Steward",      id="ShipQuest2",        index=1, npcPos={968.80,125.09,33244.12},   mobPos={1006.88,149.01,33366.95}},
		{min=1325, max=1349, mob="Ship Officer",      id="ShipQuest2",        index=2, npcPos={968.80,125.09,33244.12},   mobPos={1182.53,204.90,33445.61}},
		{min=1350, max=1374, mob="Arctic Warrior",    id="FrostQuest",        index=1, npcPos={5667.66,26.80,-6486.09},   mobPos={5966.24,62.97,-6179.38}},
		{min=1375, max=1424, mob="Snow Lurker",       id="FrostQuest",        index=2, npcPos={5667.66,26.80,-6486.09},   mobPos={5407.07,69.19,-6880.88}},
		{min=1425, max=1449, mob="Sea Soldier",       id="ForgottenQuest",    index=1, npcPos={-3054.45,235.54,-10142.82},mobPos={-2898.78,27.01,-9776.41}},
		{min=1450, max=9999, mob="Water Fighter",     id="ForgottenQuest",    index=2, npcPos={-3054.45,235.54,-10142.82},mobPos={-3309.07,325.17,-10422.44}},
	},
	[3] = {
		{min=1,    max=1524, mob="Pirate Millionaire",    id="PiratePortQuest",     index=1, npcPos={-290.08,42.90,5581.59},     mobPos={-246.00,47.31,5584.10}},
		{min=1525, max=1574, mob="Pistol Billionaire",    id="PiratePortQuest",     index=2, npcPos={-290.08,42.90,5581.59},     mobPos={-187.33,86.24,6013.51}},
		{min=1575, max=1599, mob="Dragon Crew Warrior",   id="DragonCrewQuest",     index=1, npcPos={6735.11,127.42,-711.15},    mobPos={7014.84,196.36,-1024.29}},
		{min=1600, max=1624, mob="Dragon Crew Archer",    id="DragonCrewQuest",     index=2, npcPos={6735.11,127.42,-711.15},    mobPos={6792.60,535.42,454.47}},
		{min=1625, max=1649, mob="Hydra Enforcer",        id="VenomCrewQuest",      index=1, npcPos={5206.40,1004.10,748.35},    mobPos={4704.02,1043.86,679.61}},
		{min=1650, max=1699, mob="Venomous Assailant",    id="VenomCrewQuest",      index=2, npcPos={5206.40,1004.10,748.35},    mobPos={4731.27,1090.17,1078.17}},
		{min=1700, max=1724, mob="Marine Commodore",      id="MarineTreeIsland",    index=1, npcPos={2180.55,27.82,-6741.55},    mobPos={2286.00,73.13,-7159.80}},
		{min=1725, max=1774, mob="Marine Rear Admiral",   id="MarineTreeIsland",    index=2, npcPos={2180.55,27.82,-6741.55},    mobPos={3656.77,160.52,-7001.59}},
		{min=1775, max=1799, mob="Fishman Raider",        id="DeepForestIsland3",   index=1, npcPos={-10581.66,330.87,-8761.19}, mobPos={-10407.52,331.76,-8368.51}},
		{min=1800, max=1824, mob="Fishman Captain",       id="DeepForestIsland3",   index=2, npcPos={-10581.66,330.87,-8761.19}, mobPos={-10994.70,352.38,-9002.11}},
		{min=1825, max=1849, mob="Forest Pirate",         id="DeepForestIsland",    index=1, npcPos={-13234.04,331.49,-7625.40}, mobPos={-13274.47,332.37,-7769.58}},
		{min=1850, max=1899, mob="Mythological Pirate",   id="DeepForestIsland",    index=2, npcPos={-13234.04,331.49,-7625.40}, mobPos={-13680.60,501.08,-6991.18}},
		{min=1900, max=1924, mob="Jungle Pirate",         id="DeepForestIsland2",   index=1, npcPos={-12680.38,389.97,-9902.02}, mobPos={-12256.16,331.73,-10485.83}},
		{min=1925, max=1974, mob="Musketeer Pirate",      id="DeepForestIsland2",   index=2, npcPos={-12680.38,389.97,-9902.02}, mobPos={-13457.90,391.54,-9859.17}},
		{min=1975, max=1999, mob="Reborn Skeleton",       id="HauntedQuest1",       index=1, npcPos={-9479.22,141.22,5566.09},   mobPos={-8763.72,165.72,6159.86}},
		{min=2000, max=2024, mob="Living Zombie",         id="HauntedQuest1",       index=2, npcPos={-9479.22,141.22,5566.09},   mobPos={-10144.13,138.62,5838.08}},
		{min=2025, max=2049, mob="Demonic Soul",          id="HauntedQuest2",       index=1, npcPos={-9516.99,172.02,6078.47},   mobPos={-9505.87,172.10,6158.99}},
		{min=2050, max=2074, mob="Posessed Mummy",        id="HauntedQuest2",       index=2, npcPos={-9516.99,172.02,6078.47},   mobPos={-9582.02,6.25,6205.47}},
		{min=2075, max=2099, mob="Peanut Scout",          id="NutsIslandQuest",     index=1, npcPos={-2104.39,38.10,-10194.22},  mobPos={-2143.24,47.72,-10029.99}},
		{min=2100, max=2124, mob="Peanut President",      id="NutsIslandQuest",     index=2, npcPos={-2104.39,38.10,-10194.22},  mobPos={-1859.35,38.10,-10422.42}},
		{min=2125, max=2149, mob="Ice Cream Chef",        id="IceCreamIslandQuest", index=1, npcPos={-820.65,65.82,-10965.80},   mobPos={-872.24,65.81,-10919.95}},
		{min=2150, max=2199, mob="Ice Cream Commander",   id="IceCreamIslandQuest", index=2, npcPos={-820.65,65.82,-10965.80},   mobPos={-558.06,112.04,-11290.77}},
		{min=2200, max=2224, mob="Cookie Crafter",        id="CakeQuest1",          index=1, npcPos={-2021.32,37.80,-12028.73},  mobPos={-2374.13,37.79,-12125.30}},
		{min=2225, max=2249, mob="Cake Guard",            id="CakeQuest1",          index=2, npcPos={-2021.32,37.80,-12028.73},  mobPos={-1598.30,43.77,-12244.58}},
		{min=2250, max=2274, mob="Baking Staff",          id="CakeQuest2",          index=1, npcPos={-1927.92,37.80,-12842.54},  mobPos={-1887.80,77.61,-12998.35}},
		{min=2275, max=2299, mob="Head Baker",            id="CakeQuest2",          index=2, npcPos={-1927.92,37.80,-12842.54},  mobPos={-2216.18,82.88,-12869.29}},
		{min=2300, max=2324, mob="Cocoa Warrior",         id="ChocQuest1",          index=1, npcPos={233.23,29.88,-12201.23},    mobPos={-21.55,80.57,-12352.38}},
		{min=2325, max=2349, mob="Chocolate Bar Battler", id="ChocQuest1",          index=2, npcPos={233.23,29.88,-12201.23},    mobPos={582.59,77.18,-12463.16}},
		{min=2350, max=2374, mob="Sweet Thief",           id="ChocQuest2",          index=1, npcPos={150.51,30.69,-12774.50},    mobPos={165.18,76.05,-12600.83}},
		{min=2375, max=2399, mob="Candy Rebel",           id="ChocQuest2",          index=2, npcPos={150.51,30.69,-12774.50},    mobPos={134.86,77.24,-12876.54}},
		{min=2400, max=2424, mob="Candy Pirate",          id="CandyQuest1",         index=1, npcPos={-1150.04,20.38,-14446.33},  mobPos={-1310.50,26.01,-14562.40}},
		{min=2425, max=2449, mob="Snow Demon",            id="CandyQuest1",         index=2, npcPos={-1150.04,20.38,-14446.33},  mobPos={-880.22,71.25,-14538.90}},
		{min=2450, max=2474, mob="Isle Outlaw",           id="TikiQuest1",          index=1, npcPos={-16547.75,61.14,-173.41},   mobPos={-16442.85,116.14,-264.45}},
		{min=2475, max=2499, mob="Island Boy",            id="TikiQuest1",          index=2, npcPos={-16547.75,61.14,-173.41},   mobPos={-16303.14,188.16,-268.92}},
		{min=2500, max=2524, mob="Sun-kissed Warrior",    id="TikiQuest2",          index=1, npcPos={-16539.08,55.69,1051.57},   mobPos={-16349.88,92.10,1123.50}},
		{min=2525, max=2549, mob="Isle Champion",         id="TikiQuest2",          index=2, npcPos={-16539.08,55.69,1051.57},   mobPos={-16748.46,94.38,1129.71}},
		{min=2550, max=2574, mob="Serpent Hunter",        id="TikiQuest3",          index=1, npcPos={-16665.19,104.60,1579.69},  mobPos={-16780.40,121.50,1545.20}},
		{min=2575, max=2599, mob="Skull Slayer",          id="TikiQuest3",          index=2, npcPos={-16665.19,104.60,1579.69},  mobPos={-16959.27,110.61,1669.60}},
		{min=2600, max=2624, mob="Reef Bandit",           id="SubmergedQuest1",     index=1, npcPos={10882,-2040,9195},          mobPos={11106,-2058,9154}},
		{min=2625, max=2649, mob="Coral Pirate",          id="SubmergedQuest1",     index=2, npcPos={10882,-2040,9195},          mobPos={10655,-2018,9254}},
		{min=2650, max=2674, mob="Sea Chanter",           id="SubmergedQuest2",     index=1, npcPos={10890,-1975,10045},         mobPos={10699,-1988,9995}},
		{min=2675, max=2699, mob="Ocean Prophet",         id="SubmergedQuest2",     index=2, npcPos={10890,-1975,10045},         mobPos={11110,-1950,10128}},
		{min=2700, max=2724, mob="High Disciple",         id="SubmergedQuest3",     index=1, npcPos={9650,-1930,9860},           mobPos={9760,-1932,9775}},
		{min=2725, max=9999, mob="Grand Devotee",         id="SubmergedQuest3",     index=2, npcPos={9650,-1930,9860},           mobPos={9577,-1928,9936}},
	},
}

DB.Islands = {
	[1] = {
		["WindMill"] = {979.79,16.51,1429.04}, ["Marine"] = {-2566.42,6.85,2045.25},
		["Middle Town"] = {-690.33,15.09,1582.23}, ["Jungle"] = {-1612.79,36.85,149.12},
		["Pirate Village"] = {-1181.30,4.75,3803.54}, ["Desert"] = {944.15,20.91,4373.30},
		["Snow Island"] = {1347.80,104.66,-1319.73}, ["MarineFord"] = {-4914.82,50.96,4281.02},
		["Colosseum"] = {-1427.62,7.28,-2792.77}, ["Sky Island 1"] = {-4869.10,733.46,-2667.01},
		["Sky Island 2"] = {-4607.82,872.54,-1667.55}, ["Sky Island 3"] = {-7894.61,5547.14,-380.29},
		["Prison"] = {4875.33,5.65,734.85}, ["Magma Village"] = {-5247.71,12.88,8504.96},
		["Under Water Island"] = {61163.85,11.67,1819.78}, ["Fountain City"] = {5127.12,59.50,4105.44},
		["Shank Room"] = {-1442.16,29.87,-28.35}, ["Mob Island"] = {-2850.20,7.39,5354.99},
	},
	[2] = {
		["The Cafe"] = {-380.47,77.22,255.82}, ["Frist Spot"] = {-11.31,29.27,2771.52},
		["Dark Area"] = {3780.03,22.65,-3498.58}, ["Flamingo Mansion"] = {-483.73,332.03,595.32},
		["Flamingo Room"] = {2284.41,15.15,875.72}, ["Green Zone"] = {-2448.53,73.01,-3210.63},
		["Factory"] = {424.12,211.16,-427.54}, ["Colossuim"] = {-1503.62,219.79,1369.31},
		["Zombie Island"] = {-5622.03,492.19,-781.78}, ["Two Snow Mountain"] = {753.14,408.23,-5274.61},
		["Punk Hazard"] = {-6127.65,15.95,-5040.28}, ["Cursed Ship"] = {923.40,125.05,32885.87},
		["Ice Castle"] = {6148.41,294.38,-6741.11}, ["Forgotten Island"] = {-3032.76,317.89,-10075.37},
		["Ussop Island"] = {4816.86,8.45,2863.81}, ["Mini Sky Island"] = {-288.74,49326.31,-35248.59},
	},
	[3] = {
		["Mansion"] = {-12471.16,374.94,-7551.67}, ["Port Town"] = {-290.73,6.72,5343.55},
		["Great Tree"] = {2681.27,1682.80,-7190.98}, ["Castle On The Sea"] = {-5074.45,314.51,-2991.05},
		["MiniSky"] = {-260.65,49325.80,-35253.57}, ["Hydra Island"] = {5228.88,604.23,345.04},
		["Floating Turtle"] = {-13274.52,531.82,-7579.22}, ["Haunted Castle"] = {-9515.37,164.00,5786.06},
		["Ice Cream Island"] = {-902.56,79.93,-10988.84}, ["Peanut Island"] = {-2062.74,50.47,-10232.56},
		["Cake Island"] = {-1884.77,19.32,-11666.89}, ["Chocolate Island"] = {231.74,25.33,-12199.05},
		["Candy Cane Land"] = {-1150.04,35.0,-14446.33}, ["Tiki Outpost"] = {-16220.0,160.0,430.0},
		["Submerged Island"] = {10800.0,-2000.0,9600.0}, ["Temple Of Time"] = {28286.35,14896.53,102.62},
	},
}

DB.ExtraIslands = {
	[1] = {"North Pole", "Underwater City", "Upper Skylands", "Skylands"},
	[2] = {"North Pole", "Christmas Island"},
	[3] = {"Tiki Outpost", "Submerged Island", "North Pole", "Christmas Island", "Temple Of Time"},
}

DB.GiftPatrol = {
	[1] = {
		{name = "Frozen Village", pos = Vector3.new(1347.80, 118, -1319.73)},
		{name = "North Pole", island = "North Pole"},
		{name = "Middle Town", pos = Vector3.new(-690.33, 30, 1582.23)},
		{name = "Pirate Village", pos = Vector3.new(-1181.30, 22, 3803.54)},
		{name = "Desert", pos = Vector3.new(944.15, 36, 4373.30)},
		{name = "MarineFord", pos = Vector3.new(-4914.82, 65, 4281.02)},
		{name = "Jungle", pos = Vector3.new(-1612.79, 52, 149.12)},
	},
	[2] = {
		{name = "Kingdom of Rose (Cafe)", pos = Vector3.new(-380.47, 92, 255.82)},
		{name = "Kingdom of Rose (Area 2)", pos = Vector3.new(632.70, 88, 918.67)},
		{name = "North Pole", island = "North Pole"},
		{name = "Factory / Rose", pos = Vector3.new(424.12, 225, -427.54)},
		{name = "Green Zone", pos = Vector3.new(-2448.53, 88, -3210.63)},
		{name = "Hot and Cold", pos = Vector3.new(-6127.65, 35, -5040.28)},
		{name = "Snow Mountain", pos = Vector3.new(753.14, 420, -5274.61)},
		{name = "Graveyard", pos = Vector3.new(-5622.03, 505, -781.78)},
		{name = "Ice Castle", pos = Vector3.new(6148.41, 310, -6741.11)},
		{name = "Forgotten Island", pos = Vector3.new(-3032.76, 330, -10075.37)},
	},
	[3] = {
		{name = "Port Town", pos = Vector3.new(-290.73, 24, 5343.55)},
		{name = "North Pole", island = "North Pole"},
		{name = "Cake Island", pos = Vector3.new(-1884.77, 36, -11666.89)},
		{name = "Chocolate Island", pos = Vector3.new(231.74, 40, -12199.05)},
		{name = "Ice Cream Island", pos = Vector3.new(-902.56, 95, -10988.84)},
		{name = "Peanut Island", pos = Vector3.new(-2062.74, 66, -10232.56)},
		{name = "Castle On The Sea", pos = Vector3.new(-5074.45, 330, -2991.05)},
		{name = "Hydra Island", pos = Vector3.new(5228.88, 620, 345.04)},
		{name = "Great Tree", pos = Vector3.new(2681.27, 1695, -7190.98)},
		{name = "Floating Turtle", pos = Vector3.new(-12471.16, 390, -7551.67)},
		{name = "Haunted Castle", pos = Vector3.new(-9515.37, 180, 5786.06)},
		{name = "Tiki Outpost", pos = Vector3.new(-16220.0, 175, 430.0)},
	},
}

DB.Portals = {
	[1] = {
		{pos = Vector3.new(61163.85, 11.67, 1819.78), zone = function(p) return p.X > 40000 end},
		{pos = Vector3.new(-7894.62, 5545.49, -380.29), zone = function(p) return p.Y > 4000 end},
		{pos = Vector3.new(-4607.82, 872.54, -1667.55), zone = function(p) return p.Y > 650 and p.Y < 4000 end},
	},
	[2] = {
		{pos = Vector3.new(923.21, 126.97, 32852.83), zone = function(p) return p.Z > 25000 end},
		{pos = Vector3.new(2284.91, 15.15, 905.48), zone = function() return false end},
	},
	[3] = {
		{pos = Vector3.new(-12471.16, 374.94, -7551.67)},
		{pos = Vector3.new(-5074.45, 314.51, -2991.05)},
		{pos = Vector3.new(5747.82, 610.45, -276.22)},
		{pos = Vector3.new(28286.35, 14896.53, 102.62), zone = function(p) return p.Y > 10000 end},
	},
}

DB.NPCs = {
	[1] = {
		["Blox Fruit Gacha"] = Vector3.new(-1442.16, 29.87, -28.35),
		["Blox Fruit Dealer"] = Vector3.new(-1412, 7, 1445),
		["Ability Teacher"] = Vector3.new(1352, 88, -1350),
		["Sword Dealer"] = Vector3.new(1025, 16, 1435),
		["Bandit Quest Giver"] = Vector3.new(1059.37, 15.45, 1550.42),
		["Jungle Adventurer"] = Vector3.new(-1598.09, 35.55, 153.38),
	},
	[2] = {
		["Blox Fruit Gacha"] = Vector3.new(-354, 73, 315),
		["Blox Fruit Dealer"] = Vector3.new(-380.47, 77.22, 255.82),
		["Alchemist (Race V2)"] = Vector3.new(-2779, 73, -3570),
		["Arowe (Race V3)"] = Vector3.new(-1965, 73, -2965),
		["Bartilo"] = Vector3.new(-462, 73, 300),
		["Manager"] = Vector3.new(-380, 77, 290),
		["Raid Lab (Hot & Cold)"] = Vector3.new(-6438, 250, -4501),
		["Area 2 Quest Giver"] = Vector3.new(632.70, 73.11, 918.67),
	},
	[3] = {
		["Blox Fruit Gacha"] = Vector3.new(-12550, 337, -7500),
		["Blox Fruit Dealer"] = Vector3.new(-12540, 337, -7480),
		["Elite Hunter"] = Vector3.new(-5419, 314, -2823),
		["Raid Lab (Castle)"] = Vector3.new(-5017, 314, -2823),
		["Death King"] = Vector3.new(-9515.37, 164, 5786.06),
		["Drip Mama"] = Vector3.new(-2140, 38, -12028),
		["Submarine Worker"] = Vector3.new(-16220, 160, 430),
		["Chef Trainer"] = Vector3.new(-16220, 160, 430),
		["Mysterious Scientist"] = Vector3.new(-5017, 314, -2823),
	},
}

DB.Bosses = {
	["The Gorilla King"] = Vector3.new(-1128, 40, -525), ["Bobby"] = Vector3.new(-1140, 15, 4322),
	["Yeti"] = Vector3.new(1201, 144, -1550), ["Mob Leader"] = Vector3.new(-2850, 7, 5354),
	["Vice Admiral"] = Vector3.new(-4950, 29, 4320), ["Warden"] = Vector3.new(5200, 38, 700),
	["Chief Warden"] = Vector3.new(5200, 38, 700), ["Swan"] = Vector3.new(5230, 38, 740),
	["Magma Admiral"] = Vector3.new(-5530, 12, 8850), ["Magma General"] = Vector3.new(-5530, 12, 8850),
	["Fishman Lord"] = Vector3.new(61350, 31, 1100), ["Wysper"] = Vector3.new(-7925, 5550, -640),
	["Sky Warlord"] = Vector3.new(-7925, 5550, -640), ["Thunder God"] = Vector3.new(-7750, 5634, -2330),
	["Lightning God"] = Vector3.new(-7750, 5634, -2330), ["Cyborg"] = Vector3.new(6130, 10, 3915),
	["Saber Expert"] = Vector3.new(-1458, 30, -50), ["Greybeard"] = Vector3.new(-5040, 28, 4320),
	["Diamond"] = Vector3.new(-1736, 198, -236), ["Jeremy"] = Vector3.new(2316, 449, 787),
	["Fajita"] = Vector3.new(-2085, 73, -3270), ["Don Swan"] = Vector3.new(2288, 15, 860),
	["Smoke Admiral"] = Vector3.new(-5078, 24, -5352), ["Awakened Ice Admiral"] = Vector3.new(6473, 297, -6944),
	["Tide Keeper"] = Vector3.new(-3795, 105, -11420), ["Darkbeard"] = Vector3.new(3780, 22, -3498),
	["Cursed Captain"] = Vector3.new(916, 181, 33422), ["Order"] = Vector3.new(-6217, 28, -5053),
	["Stone"] = Vector3.new(-1049, 40, 6791), ["Island Empress"] = Vector3.new(5730, 602, 199),
	["Kilo Admiral"] = Vector3.new(2889, 424, -7233), ["Captain Elephant"] = Vector3.new(-13393, 319, -8423),
	["Beautiful Pirate"] = Vector3.new(5370, 22, -89), ["Cake Queen"] = Vector3.new(-710, 381, -11150),
	["Longma"] = Vector3.new(-10218, 332, -9444), ["Soul Reaper"] = Vector3.new(-9524, 315, 6656),
	["Dough King"] = Vector3.new(-2100, 70, -12165), ["Cake Prince"] = Vector3.new(-2100, 70, -12165),
	["rip_indra True Form"] = Vector3.new(-5333, 424, -2673), ["Tyrant of the Skies"] = Vector3.new(-16500, 180, 1500),
	["Krampus"] = true, ["Leviathan"] = true, ["Terror Shark"] = true, ["Frost Warden"] = true,
	["Terror of the Skies"] = true, ["Ashen Tyrant"] = true, ["Abyss Walker"] = true,
	["Hellfire Gas"] = true, ["The Great Pumpkin"] = true,
}

DB.Materials = {
	[1] = {
		{name="Leather", mob="Pirate", pos={-1211.87,4.78,3916.83}},
		{name="Scrap Metal", mob="Brute", pos={-1132.42,14.84,4293.30}},
		{name="Magma Ore", mob="Military Spy", pos={-5850.28,77.28,8848.67}},
		{name="Angel Wings", mob="Royal Soldier", pos={-7827.15,5606.91,-1705.58}},
		{name="Fish Tail", mob="Fishman Warrior", pos={60878.30,18.48,1543.75}},
	},
	[2] = {
		{name="Leather", mob="Marine Captain", pos={-2010.50,73,-3326.62}},
		{name="Scrap Metal", mob="Mercenary", pos={-972.30,73.04,1419.29}},
		{name="Magma Ore", mob="Lava Pirate", pos={-5234.60,51.95,-4732.27}},
		{name="Mystic Droplet", mob="Water Fighter", pos={-3214.21,298.69,-10543.68}},
		{name="Vampire Fang", mob="Vampire", pos={-5999.20,6.43,-1290.05}},
		{name="Radioactive Material", mob="Factory Staff", pos={73.07,81.86,-27.47}},
		{name="Ectoplasm", mob="Ship Deckhand", pos={1206.05,149.56,33092.48}},
	},
	[3] = {
		{name="Leather", mob="Jungle Pirate", pos={-11975.78,331.77,-10620.03}},
		{name="Scrap Metal", mob="Pirate Millionaire", pos={-289.63,43.82,5583.66}},
		{name="Conjured Cocoa", mob="Chocolate Bar Battler", pos={744.79,24.76,-12637.72}},
		{name="Dragon Scale", mob="Dragon Crew Warrior", pos={5824.06,51.38,-1106.69}},
		{name="Gunpowder", mob="Pistol Billionaire", pos={-379.61,73.84,5928.52}},
		{name="Fish Tail", mob="Fishman Raider", pos={-10407.52,331.76,-8368.51}},
		{name="Mini Tusk", mob="Mythological Pirate", pos={-13516.04,469.81,-6899.16}},
		{name="Demonic Wisp", mob="Demonic Soul", pos={-9503.38,172.13,6143.06}},
		{name="Bones", mob="Reborn Skeleton", pos={-8763.72,165.72,6159.86}},
	},
}

DB.Melee = {
	["combat"]=true, ["dark step"]=true, ["black leg"]=true, ["electric"]=true,
	["water kung fu"]=true, ["dragon breath"]=true, ["superhuman"]=true,
	["death step"]=true, ["sharkman karate"]=true, ["electric claw"]=true,
	["dragon talon"]=true, ["godhuman"]=true, ["sanguine art"]=true,
	["fishman karate"]=true, ["dragon claw"]=true, ["advanced combat"]=true,
}

DB.Fruits = {
	"Rocket","Spin","Chop","Blade","Spring","Bomb","Smoke","Spike","Flame","Ice","Sand",
	"Dark","Eagle","Diamond","Light","Rubber","Ghost","Magma","Quake","Buddha","Love",
	"Spider","String","Sound","Phoenix","Bird","Portal","Door","Rumble","Lightning","Pain","Paw",
	"Blizzard","Creation","Barrier","Gravity","Mammoth","T-Rex","Dough","Mochi","Shadow","Venom",
	"Control","Spirit","Soul","Dragon","Leopard","Kitsune","Gas","Yeti","Tiger","Magnet",
	"Revive","Kilo","Falcon","Human","Oni",
}

DB.Swords = {
	"Katana","Cutlass","Iron Mace","Dual Katana","Triple Katana","Pipe","Dual-Headed Blade",
	"Bisento","Soul Cane","Trident","Wardens Sword","Saber","Pole (1st Form)","Pole (2nd Form)",
	"Shark Saw","Jitte","Longsword","Gravity Cane","Gravity Blade","Koko","Midnight Blade",
	"Rengoku","Saddi","Shisui","Wando","True Triple Katana","Twin Hooks","Buddy Sword",
	"Canvander","Cavender","Dark Dagger","Spikey Trident","Tushita","Yama","Hallow Scythe",
	"Cursed Dual Katana","Dark Blade","Triple Dark Blade","Fox Lamp","Shark Anchor",
	"Dragon Trident","Dragonheart",
}

DB.Guns = {
	"Slingshot","Musket","Flintlock","Refined Slingshot","Refined Musket","Refined Flintlock",
	"Cannon","Bazooka","Kabucha","Acidum Rifle","Bizarre Rifle","Serpent Bow","Soul Guitar",
	"Skull Guitar","Dual Flintlock","Venom Bow","Dragonstorm",
}

DB.SwordSet = {}
for _, n in ipairs(DB.Swords) do
	DB.SwordSet[n:lower()] = true
end

DB.GunSet = {}
for _, n in ipairs(DB.Guns) do
	DB.GunSet[n:lower()] = true
end

DB.FruitSet = {}
for _, n in ipairs(DB.Fruits) do
	local fl = n:lower()
	DB.FruitSet[fl] = true
	DB.FruitSet[fl .. "-" .. fl] = true
end
DB.FruitSet["human: buddha"] = true
DB.FruitSet["bird: phoenix"] = true
DB.FruitSet["bird: falcon"] = true

DB.Accessories = {
	"Black Cape","Swordsman Hat","Tomoe Ring","Pale Scarf","Swan Glasses","Dark Coat","Lei",
	"Valkyrie Helmet","Bandanna","Pretty Helmet","Skeleton Key","Krampus Antlers Crown","Elf Hat","Santa Hat",
}
DB.RaidChips = {"Flame","Ice","Quake","Light","Dark","String","Rumble","Magma","Human: Buddha","Sand","Bird: Phoenix","Dough","Shadow","Control","Spirit","Venom","Dragon","Kitsune","Magnet"}
DB.Stats = {"Melee","Defense","Sword","Gun","Demon Fruit"}
DB.CombatModes = {"بوكسات","سيوف","فاكهة","فاكهة كلك","جن"}
DB.Rods = {"Fishing Rod","Bronze Rod","Iron Rod","Coral Rod","Sunken Rod","Mythical Rod","Leviathan Rod","Magnet Rod"}
DB.Baits = {"Basic Bait","Apple Bait","Golden Bait","Bread Bait","Shrimp Bait","Truffle Bait","Mystery Bait","Shark Bait"}
DB.SeaZones = {"Zone 1","Zone 2","Zone 3","Zone 4","Zone 5","Zone 6"}
DB.Codes = {
	"EASTEREXP","LIGHTNINGABUSE","SUB2GAMERROBOT_EXP1","SUB2GAMERROBOT_RESET1","KITT_RESET",
	"Sub2CaptainMaui","kittgaming","Sub2Fer999","Enyu_is_Pro","Magicbus","JCWK","Starcodeheo",
	"Bluxxy","fudd10_v2","Sub2NoobMaster123","Sub2UncleKizaru","Sub2Daigrock","Axiore","TantaiGaming",
	"StrawHatMaine","Sub2OfficialNoobie","Fudd10","Bignews","TheGreatAce","CHANDLER",
}

-- ===================== 7) Navigation Engine =====================
local Nav = {lastPortal = 0}

function Nav.tryPortal(destPos)
	if not S.usePortals or S.autoRaid or S.autoDungeon then
		return false
	end
	local now = os.clock()
	if now - Nav.lastPortal < 1.2 then
		return false
	end
	local r = Util.root()
	if not r then
		return false
	end
	local cur = r.Position

	if SEA == 1 and cur.X > 40000 and destPos.X < 40000 then
		Nav.lastPortal = now
		Net.comm("requestEntrance", Vector3.new(3864.68, 6.73, -1926.21))
		task.wait(0.35)
		return true
	end
	if SEA == 2 and cur.Z > 25000 and destPos.Z < 25000 then
		Nav.lastPortal = now
		Net.comm("requestEntrance", Vector3.new(-6508.55, 89.03, -132.83))
		task.wait(0.35)
		return true
	end

	local list = DB.Portals[SEA]
	if not list then
		return false
	end

	for _, p in ipairs(list) do
		if p.zone and p.zone(destPos) and not p.zone(cur) then
			Nav.lastPortal = now
			Net.comm("requestEntrance", p.pos)
			task.wait(0.35)
			local nr = Util.root()
			if nr and (nr.Position - p.pos).Magnitude < 2500 then
				return true
			end
		end
	end

	if now < (RT.portalCooldownUntil or 0) then
		return false
	end
	if destPos.Y < -500 or cur.Y < -500 then
		return false
	end
	local curDist = (destPos - cur).Magnitude
	if curDist < 3200 then
		return false
	end

	local bp, bd = nil, curDist - 1200
	for _, p in ipairs(list) do
		if not p.zone then
			local d = (destPos - p.pos).Magnitude
			if d < bd then
				bd = d
				bp = p.pos
			end
		end
	end

	if bp then
		Nav.lastPortal = now
		Net.comm("requestEntrance", bp)
		task.wait(0.35)
		local nr = Util.root()
		local moved = nr ~= nil and (nr.Position - cur).Magnitude > 120
		if moved and (destPos - nr.Position).Magnitude < curDist - 600 then
			RT.portalFailCount = 0
			return true
		end
		RT.portalFailCount = (RT.portalFailCount or 0) + 1
		if RT.portalFailCount >= 2 then
			RT.portalFailCount = 0
			RT.portalCooldownUntil = os.clock() + 45
		end
	end
	return false
end

function Nav.restoreCollisions()
	if not RT.noclipActive then
		return
	end
	RT.noclipActive = false
	local c, h = Util.char(), Util.hum()
	if c then
		for _, name in ipairs({"HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso"}) do
			local p = c:FindFirstChild(name)
			if p and p:IsA("BasePart") then
				pcall(function()
					p.CanCollide = true
				end)
			end
		end
	end
	if h and h.Health > 0 and not h.Sit and not S.fly then
		pcall(function()
			if h:GetState() == Enum.HumanoidStateType.Physics or h.PlatformStand then
				h.PlatformStand = false
			end
		end)
	end
end

function Nav.stopHover()
	RT.isHover = false
	RT.hoverPos = nil
	RT.lookTarget = nil
	if RT.farmBV then
		pcall(function()
			RT.farmBV:Destroy()
		end)
		RT.farmBV = nil
	end
	local h = Util.hum()
	if h and not RT.isMoving and not S.fly then
		pcall(function()
			h.PlatformStand = false
		end)
	end
end

function Nav.cancelMove()
	if RT.activeTween then
		pcall(function()
			RT.activeTween:Cancel()
		end)
		RT.activeTween = nil
	end
	RT.isMoving = false
	local h = Util.hum()
	if h and not RT.isHover and not S.fly then
		pcall(function()
			h.PlatformStand = false
		end)
	end
end

function Nav.stopFly()
	if RT.flyBV then
		pcall(function()
			RT.flyBV:Destroy()
		end)
		RT.flyBV = nil
	end
	if RT.flyBG then
		pcall(function()
			RT.flyBG:Destroy()
		end)
		RT.flyBG = nil
	end
end

function Nav.goTo(target, speed, stopCheck)
	if RT.stopped then
		return false
	end
	local r = Util.root()
	local pos = Util.vec(target)
	if not r or not pos then
		return false
	end
	local h = Util.hum()
	if h and h.Sit and not S.autoSail and not S.pressF then
		pcall(function()
			h.Sit = false
		end)
	end

	Nav.tryPortal(pos)
	r = Util.root()
	if not r then
		return false
	end
	local d = (pos - r.Position).Magnitude
	if d <= 10 then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
		return true
	end

	local function seg(segPos, ovSpd, retried)
		local cr, ch = Util.root(), Util.hum()
		if not cr then
			return false
		end
		local dist = (segPos - cr.Position).Magnitude
		if dist <= 10 then
			cr.AssemblyLinearVelocity = Vector3.zero
			cr.CFrame = CFrame.new(segPos) * (cr.CFrame - cr.CFrame.Position)
			return true
		end
		Nav.cancelMove()
		RT.isMoving = true
		if ch then
			pcall(function()
				ch.PlatformStand = true
			end)
		end
		local spd = math.clamp(ovSpd or speed or S.tweenSpeed or 300, 80, 350)
		local dur = math.max(0.03, dist / spd)
		local tw = Svc.Tween:Create(cr, TweenInfo.new(dur, Enum.EasingStyle.Linear), {
			CFrame = CFrame.new(segPos) * (cr.CFrame - cr.CFrame.Position),
		})
		RT.activeTween = tw
		local done = false
		local conn = tw.Completed:Connect(function()
			done = true
		end)
		tw:Play()
		local t0, bestD, rebounced = os.clock(), dist, false
		while not done do
			if RT.stopped or not Util.alive() or (stopCheck and stopCheck()) or (os.clock() - t0 > dur + 3.5) then
				pcall(function()
					tw:Cancel()
				end)
				if conn then
					conn:Disconnect()
				end
				if RT.activeTween == tw then
					RT.activeTween = nil
				end
				RT.isMoving = false
				local nh = Util.hum()
				if nh and not RT.isHover and not S.fly then
					pcall(function()
						nh.PlatformStand = false
					end)
				end
				return false
			end
			local nr = Util.root()
			if nr then
				local cd = (segPos - nr.Position).Magnitude
				if cd < bestD then
					bestD = cd
				elseif cd > bestD + 140 then
					rebounced = true
					pcall(function()
						tw:Cancel()
					end)
					break
				end
				nr.AssemblyLinearVelocity = Vector3.zero
				nr.AssemblyAngularVelocity = Vector3.zero
			end
			Svc.Run.Heartbeat:Wait()
		end
		if conn then
			conn:Disconnect()
		end
		if RT.activeTween == tw then
			RT.activeTween = nil
		end
		RT.isMoving = false
		if rebounced and not retried and not RT.stopped and Util.alive() and (not stopCheck or not stopCheck()) then
			task.wait(0.15)
			return seg(segPos, math.max(180, math.min(250, spd * 0.8)), true)
		end
		local nh = Util.hum()
		if nh and not RT.isHover and not S.fly then
			pcall(function()
				nh.PlatformStand = false
			end)
		end
		return not rebounced
	end

	-- Safe vertical lift before long horizontal cruise to protect Devil Fruit users from sea water
	if d > 900 and pos.Y > -150 and r.Position.Y > -150 then
		local cruiseY = math.max(pos.Y + 14, r.Position.Y, 125)
		if r.Position.Y < 95 then
			if not seg(Vector3.new(r.Position.X, cruiseY, r.Position.Z)) then
				return false
			end
		end
		if math.abs(cruiseY - pos.Y) > 18 then
			if not seg(Vector3.new(pos.X, cruiseY, pos.Z)) then
				return false
			end
		end
	end
	return seg(pos)
end

function Nav.smartTP(target)
	Nav.cancelMove()
	local r = Util.root()
	local pos = Util.vec(target)
	if not r or not pos then
		return
	end
	Nav.tryPortal(pos)
	r = Util.root()
	if not r then
		return
	end
	if (pos - r.Position).Magnitude <= 320 then
		pcall(function()
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
		end)
	else
		Nav.goTo(pos, math.clamp(S.tweenSpeed or 300, 250, 320))
	end
end

function Nav.touch(part, useTweenFallback)
	if not part or not part.Parent then
		return
	end
	local r = Util.root()
	if not r then
		return
	end
	local ok = false
	if ENV.firetouchinterest then
		ok = pcall(function()
			ENV.firetouchinterest(r, part, 0)
			task.wait(0.04)
			ENV.firetouchinterest(r, part, 1)
		end)
	end
	if (r.Position - part.Position).Magnitude <= 35 then
		pcall(function()
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = part.CFrame
		end)
		task.wait(0.06)
	elseif not ok then
		if useTweenFallback then
			Nav.goTo(part.Position)
		else
			Nav.smartTP(part.Position)
		end
	end
end

function Nav.prompt(pr)
	if not pr or not pr:IsA("ProximityPrompt") then
		return
	end
	pcall(function()
		if ENV.fireproximityprompt then
			ENV.fireproximityprompt(pr)
		else
			pr:InputHoldBegin()
			task.wait(pr.HoldDuration or 0.1)
			pr:InputHoldEnd()
		end
	end)
end

function Nav.clicks(parent)
	if not parent or not ENV.fireclickdetector then
		return
	end
	for _, d in ipairs(parent:GetDescendants()) do
		if d:IsA("ClickDetector") then
			pcall(ENV.fireclickdetector, d)
		end
	end
end

function Nav.islandPos(name)
	if not name or name == "" then
		return nil
	end
	local base = DB.Islands[SEA]
	if base and base[name] then
		return Util.vec(base[name])
	end
	local map = Svc.WS:FindFirstChild("Map")
	local mdl = map and (map:FindFirstChild(name) or map:FindFirstChild(name, true))
	if mdl then
		if mdl:IsA("Model") then
			local ok, cf = pcall(function()
				return mdl:GetBoundingBox()
			end)
			if ok and cf then
				return cf.Position + Vector3.new(0, 14, 0)
			end
		elseif mdl:IsA("BasePart") then
			return mdl.Position + Vector3.new(0, 14, 0)
		end
	end
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations")
	local n = loc and loc:FindFirstChild(name)
	if n and n:IsA("BasePart") then
		return n.Position + Vector3.new(0, 14, 0)
	end
	return nil
end

function Nav.findNPC(name)
	if not name or name == "" then
		return nil
	end
	local nf = Svc.WS:FindFirstChild("NPCs")
	if not nf then
		return nil
	end
	local low = name:lower()
	for _, m in ipairs(nf:GetChildren()) do
		if m:IsA("Model") and m.Name:lower():find(low, 1, true) then
			return m
		end
	end
	return nil
end

function Nav.npcPos(name)
	local m = Nav.findNPC(name)
	if m then
		local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
		if p then
			return p.Position + Vector3.new(0, 4, 0)
		end
	end
	local tbl = DB.NPCs[SEA]
	return (tbl and tbl[name]) or nil
end

function Nav.findByName(names, maxDist, rootFolder, requireVis)
	local r = Util.root()
	if not r or not names or #names == 0 then
		return nil
	end
	local best, bd, lows = nil, maxDist or math.huge, {}
	for i, k in ipairs(names) do
		lows[i] = k:lower()
	end
	local function hit(n)
		local nl = n:lower()
		for i = 1, #lows do
			if nl:find(lows[i], 1, true) then
				return true
			end
		end
		return false
	end
	local q, head, seen = {rootFolder or Svc.WS}, 1, 0
	while head <= #q and seen < 40000 do
		local cur = q[head]
		head = head + 1
		seen = seen + 1
		if seen % 1500 == 0 then
			task.wait()
		end
		for _, ch in ipairs(cur:GetChildren()) do
			if ch:IsA("BasePart") or ch:IsA("Model") or ch:IsA("Folder") then
				if (ch:IsA("BasePart") or ch:IsA("Model")) and hit(ch.Name) then
					local p = ch:IsA("BasePart") and ch or (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildWhichIsA("BasePart", true))
					if p and p:IsA("BasePart") and (not requireVis or p.Transparency < 1) then
						local d = (p.Position - r.Position).Magnitude
						if d < bd then
							bd = d
							best = p
						end
					end
				end
				if (ch:IsA("Model") or ch:IsA("Folder")) and ch.Name ~= "BFL_ESP" then
					q[#q + 1] = ch
				end
			end
		end
	end
	return best
end

function Nav.findModelByName(names, maxDist, rootFolder)
	local r = Util.root()
	if not r or not names or #names == 0 then
		return nil
	end
	local best, bd, lows = nil, maxDist or math.huge, {}
	for i, k in ipairs(names) do
		lows[i] = k:lower()
	end
	local function hit(n)
		local nl = n:lower()
		for i = 1, #lows do
			if nl:find(lows[i], 1, true) then
				return true
			end
		end
		return false
	end
	local q, head, seen = {rootFolder or Svc.WS}, 1, 0
	while head <= #q and seen < 40000 do
		local cur = q[head]
		head = head + 1
		seen = seen + 1
		if seen % 1500 == 0 then
			task.wait()
		end
		for _, ch in ipairs(cur:GetChildren()) do
			if ch:IsA("Model") then
				if hit(ch.Name) then
					local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildWhichIsA("BasePart", true)
					if hrp then
						local d = (hrp.Position - r.Position).Magnitude
						if d < bd then
							bd = d
							best = ch
						end
					end
				end
				q[#q + 1] = ch
			elseif ch:IsA("Folder") then
				q[#q + 1] = ch
			end
		end
	end
	return best
end

function Nav.boardNearestBoat()
	if Util.boat() then
		return true
	end
	local r, h = Util.root(), Util.hum()
	if not r or not h or h.Health <= 0 then
		return false
	end
	local boats = Svc.WS:FindFirstChild("Boats")
	local bestSeat, bestD = nil, 450
	for _, container in ipairs({boats, Svc.WS}) do
		if container then
			for _, m in ipairs(container:GetChildren()) do
				if m:IsA("Model") then
					local vs = m:FindFirstChildWhichIsA("VehicleSeat", true)
					if vs and not vs.Occupant then
						local d = (vs.Position - r.Position).Magnitude
						if d < bestD then
							bestD = d
							bestSeat = vs
						end
					end
				end
			end
			if bestSeat then
				break
			end
		end
	end
	if bestSeat then
		if bestD > 18 then
			Nav.smartTP(bestSeat.Position + Vector3.new(0, 3, 0))
		end
		pcall(function()
			bestSeat:Sit(h)
		end)
		local pr = bestSeat:FindFirstChildWhichIsA("ProximityPrompt", true) or (bestSeat.Parent and bestSeat.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
		if pr then
			Nav.prompt(pr)
		end
		return Util.boat() ~= nil
	end
	return false
end

function Nav.httpGet(url)
	if type(game.HttpGet) == "function" then
		return game:HttpGet(url)
	end
	if ENV.request then
		local res = ENV.request({Url = url, Method = "GET"})
		return res and res.Body
	end
	error("HTTP غير متاح في هذا المنفّذ")
end

function Nav.serverHop(lowPlayers)
	local ok, err = pcall(function()
		local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
			.. "/servers/Public?sortOrder=" .. (lowPlayers and "Asc" or "Desc") .. "&limit=100"
		local data = Svc.HTTP:JSONDecode(Nav.httpGet(url))
		if data and data.data then
			for _, srv in ipairs(data.data) do
				if srv.id ~= game.JobId and tonumber(srv.playing) and tonumber(srv.maxPlayers) and srv.playing < srv.maxPlayers then
					Svc.TP:TeleportToPlaceInstance(game.PlaceId, srv.id, lp)
					return
				end
			end
		end
		Svc.TP:Teleport(game.PlaceId, lp)
	end)
	if not ok then
		Util.toast("BF Legend Ultra 14.0", "تعذر التبديل: " .. tostring(err))
	end
end

-- ===================== 8) Single-Owner Combat Engine =====================
local Combat = {}

function Combat.installCodexAimHook()
	if RT.aimHookInstalled or not ENV.canHookAim then
		return false
	end
	RT.aimHookInstalled = true
	local ok = pcall(function()
		local old
		old = ENV.hookmetamethod(game, "__namecall", ENV.newcclosure(function(self, ...)
			if not RT.stopped and S.codexAimHook and RT.aimLockPos and not ENV.checkcaller() then
				if ENV.getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
					local c = lp.Character
					if c and self:IsDescendantOf(c) then
						local a1 = select(1, ...)
						if typeof(a1) == "Vector3" then
							local rest = {...}
							rest[1] = RT.aimLockPos
							return old(self, unpackFn(rest))
						elseif typeof(a1) == "CFrame" then
							local rest = {...}
							rest[1] = CFrame.new(RT.aimLockPos) * (a1 - a1.Position)
							return old(self, unpackFn(rest))
						end
					end
				end
			end
			return old(self, ...)
		end))
	end)
	return ok
end

function Combat.toolCat(tool)
	if not tool then
		return ""
	end
	local ok, cat = pcall(function()
		return tostring(tool:GetAttribute("WeaponType") or tool.ToolTip or ""):lower()
	end)
	return ok and cat or ""
end

function Combat.isPhysicalFruitItem(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	if tool:FindFirstChild("EatRemote", true) then
		return true
	end
	local nl = tool.Name:lower()
	local ct = Combat.toolCat(tool)
	if nl:sub(-6) == " fruit" and not ct:find("blox fruit", 1, true) then
		return true
	end
	return false
end

function Combat.isMelee(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	if DB.Melee[tool.Name:lower()] then
		return true
	end
	local c = Combat.toolCat(tool)
	return c == "melee" or c == "fighting style"
end

function Combat.getM1Remote(tool)
	if not tool then
		return nil
	end
	local lcr = tool:FindFirstChild("LeftClickRemote")
	if lcr and lcr:IsA("RemoteEvent") then
		return lcr
	end
	for _, ch in ipairs(tool:GetDescendants()) do
		if ch:IsA("RemoteEvent") then
			local nl = ch.Name:lower()
			if nl == "leftclickremote" or nl:find("leftclick", 1, true) or nl == "clickremote" then
				return ch
			end
		end
	end
	return nil
end

function Combat.isSword(tool)
	if not tool or not tool:IsA("Tool") or Combat.isPhysicalFruitItem(tool) then
		return false
	end
	local ct = Combat.toolCat(tool)
	if ct == "sword" or ct:find("sword", 1, true) then
		return true
	end
	return DB.SwordSet[tool.Name:lower()] == true
end

function Combat.isGun(tool)
	if not tool or not tool:IsA("Tool") or Combat.isPhysicalFruitItem(tool) then
		return false
	end
	local ct = Combat.toolCat(tool)
	if ct == "gun" or ct:find("gun", 1, true) then
		return true
	end
	return DB.GunSet[tool.Name:lower()] == true
end

function Combat.isFruit(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	-- Never classify physical unstored fruits, melee, swords, guns, or utility items as combat fruits
	if Combat.isPhysicalFruitItem(tool) or Combat.isMelee(tool) or Combat.isSword(tool) or Combat.isGun(tool) then
		return false
	end
	local nl = tool.Name:lower()
	if nl:find("rod", 1, true) or nl:find("chip", 1, true) or nl:find("flower", 1, true)
		or nl:find("cup", 1, true) or nl:find("chalice", 1, true) or nl:find("key", 1, true)
		or nl:find("torch", 1, true) or nl:find("orb", 1, true) or nl:find("microchip", 1, true) then
		return false
	end
	local ct = Combat.toolCat(tool)
	if ct:find("blox fruit", 1, true) or ct == "demon fruit" or ct == "fruit" then
		return true
	end
	if DB.FruitSet[nl] then
		return true
	end
	-- Match "<Fruit>-<Fruit>" pattern safely
	local a, b = nl:match("^([%a%-]+)%-([%a%-]+)$")
	if a and a == b and DB.FruitSet[a] then
		return true
	end
	return false
end

function Combat.findToolForMode(mode)
	local m = mode or "بوكسات"
	local c, bag = Util.char(), Util.bag()
	local cur = c and c:FindFirstChildOfClass("Tool")
	if m == "بوكسات" and S.weapon ~= "auto" and S.weapon ~= "" then
		local t = Util.getTool(S.weapon)
		if t and not Combat.isPhysicalFruitItem(t) then
			return t
		end
	end
	local function check(t)
		if not t or not t:IsA("Tool") then
			return false
		end
		if m == "سيوف" then
			return Combat.isSword(t)
		elseif m == "جن" then
			return Combat.isGun(t)
		elseif m == "فاكهة" or m == "فاكهة كلك" or m == "فاكهة_إنهاء" then
			return Combat.isFruit(t)
		else
			return Combat.isMelee(t)
		end
	end
	if cur and check(cur) then
		return cur
	end
	if bag then
		for _, t in ipairs(bag:GetChildren()) do
			if check(t) then
				return t
			end
		end
	end
	return nil
end

function Combat.equipMode(mode, force)
	local c, h = Util.char(), Util.hum()
	if not c or not h or h.Health <= 0 then
		return nil, false
	end
	local normMode = (mode == "فاكهة_إنهاء" or mode == "فاكهة كلك") and "فاكهة" or (mode or "بوكسات")
	local want = Combat.findToolForMode(normMode)
	local cur = c:FindFirstChildOfClass("Tool")
	if not want then
		return cur, false
	end
	if cur == want then
		RT.equippedMode = normMode
		return cur, (os.clock() - (RT.lastEquipAt or 0)) >= 0.14
	end
	local now = os.clock()
	if not S.autoEquip and not force and normMode == "بوكسات" and cur ~= nil and not Combat.isPhysicalFruitItem(cur) then
		RT.equippedMode = normMode
		return cur, true
	end
	if not force and (now - (RT.lastEquipAt or 0) < 0.28) then
		return cur, false
	end
	pcall(function()
		h:EquipTool(want)
	end)
	RT.equippedMode = normMode
	RT.lastEquipAt = now
	return want, false
end

function Combat.buso()
	if not S.autoHaki then
		return
	end
	local c = Util.char()
	if c and not c:FindFirstChild("HasBuso") and os.clock() - (RT.lastBusoAt or 0) > 1.2 then
		RT.lastBusoAt = os.clock()
		Net.comm("Buso")
	end
end

function Combat.aim(pos)
	if not pos then
		return
	end
	RT.aimLockPos = pos
	pcall(function()
		local cam = Svc.WS.CurrentCamera
		if cam and (pos - cam.CFrame.Position).Magnitude > 1 then
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos)
		end
	end)
end

function Combat.fireSafeTap(targetPos)
	if Svc.UIS and Svc.UIS:GetFocusedTextBox() then
		return
	end
	local now = os.clock()
	if now - (RT.lastTapAt or 0) < 0.16 then
		return
	end
	RT.lastTapAt = now
	task.spawn(function()
		pcall(function()
			local cam = Svc.WS.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			local tx, ty = vp.X * 0.5, vp.Y * 0.42
			if cam and targetPos then
				local sp, onScr = cam:WorldToViewportPoint(targetPos)
				if onScr then
					tx = math.clamp(sp.X, vp.X * 0.25, vp.X * 0.72)
					ty = math.clamp(sp.Y, vp.Y * 0.18, vp.Y * 0.65)
				end
			end
			local sy = ty + (Svc.GS and Svc.GS:GetGuiInset().Y or 0)
			if Svc.VIM then
				Svc.VIM:SendMouseButtonEvent(tx, sy, 0, true, game, 1)
				task.wait(0.02)
				Svc.VIM:SendMouseButtonEvent(tx, sy, 0, false, game, 1)
			end
			if Svc.VU then
				Svc.VU:CaptureController()
				Svc.VU:ClickButton1(Vector2.new(tx, ty))
			end
		end)
	end)
end

function Combat.click()
	Combat.fireSafeTap(RT.aimLockPos)
end

function Combat.pressKey(kc)
	if not kc or (Svc.UIS and Svc.UIS:GetFocusedTextBox()) then
		return
	end
	task.spawn(function()
		pcall(function()
			if Svc.VIM then
				Svc.VIM:SendKeyEvent(true, kc, false, game)
				task.wait(0.03)
				Svc.VIM:SendKeyEvent(false, kc, false, game)
			end
		end)
	end)
end

function Combat.findSkillBtn(letter)
	local pg = lp:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local skills = (main and main:FindFirstChild("Skills")) or main
	if not skills then
		return nil
	end
	local low, tag = letter:lower(), "[" .. letter:lower() .. "]"
	for _, d in ipairs(skills:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible then
			if d.Name:lower() == low then
				return d
			end
			for _, sub in ipairs(d:GetDescendants()) do
				if sub:IsA("TextLabel") and sub.Visible then
					local tl = sub.Text:lower()
					if tl:find(tag, 1, true) or tl == low then
						return d
					end
				end
			end
		end
	end
	return nil
end

function Combat.tapBtn(btn)
	if not btn then
		return false
	end
	if ENV.firesignal then
		pcall(function()
			if btn.MouseButton1Down then pcall(ENV.firesignal, btn.MouseButton1Down) end
			if btn.MouseButton1Click then pcall(ENV.firesignal, btn.MouseButton1Click) end
			if btn.Activated then pcall(ENV.firesignal, btn.Activated) end
			if btn.MouseButton1Up then pcall(ENV.firesignal, btn.MouseButton1Up) end
		end)
	end
	task.spawn(function()
		pcall(function()
			if Svc.VIM and btn.AbsoluteSize.X > 0 and btn.AbsoluteSize.Y > 0 then
				local inset = Svc.GS and Svc.GS:GetGuiInset() or Vector2.zero
				local cx = btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5
				local cy = btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y
				Svc.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
				task.wait(0.025)
				Svc.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
			end
		end)
	end)
	return true
end

function Combat.skill(letter, aimPos)
	if Svc.UIS and Svc.UIS:GetFocusedTextBox() then
		return
	end
	if aimPos then
		Combat.aim(aimPos)
	end
	local btn = Combat.findSkillBtn(letter)
	if btn then
		Combat.tapBtn(btn)
	end
	local kc = Enum.KeyCode[letter]
	if kc then
		Combat.pressKey(kc)
	end
end

-- Round-robin skill caster: casts ONE enabled skill per skillDelay interval to prevent VIM cursor collisions
function Combat.castNextSkill(aimPos, allowedKeys)
	local now = os.clock()
	if now - (RT.lastSkillAt or 0) < math.max(0.18, S.skillDelay or 0.30) then
		return false
	end
	local pool = allowedKeys or {"Z", "X", "C", "V", "F"}
	local enabled = {}
	for _, k in ipairs(pool) do
		if (k == "Z" and S.masteryZ)
			or (k == "X" and S.masteryX)
			or (k == "C" and S.masteryC)
			or (k == "V" and S.masteryV)
			or (k == "F" and S.masteryF) then
			enabled[#enabled + 1] = k
		end
	end
	if #enabled == 0 then
		return false
	end
	RT.skillCycleIdx = (RT.skillCycleIdx % #enabled) + 1
	RT.lastSkillAt = now
	Combat.skill(enabled[RT.skillCycleIdx], aimPos)
	return true
end

function Combat.fireRegisterHit(folder, centerPos, radius, namePrefix, minHpFloorPct, preferHead)
	if S.safeMode then
		return false, false
	end
	local atk, hit = Net.resolve()
	if not (atk and hit) then
		return false, false
	end
	local r = Util.root()
	if not r or not folder then
		return false, false
	end
	local center, rad = centerPos or r.Position, radius or 95
	local hits, primary, closest = {}, nil, math.huge
	local lowPre = (not S.hitAllMobs and namePrefix and namePrefix ~= "") and namePrefix:lower() or nil

	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and (not lowPre or m.Name:lower():find(lowPre, 1, true)) then
			local h = m:FindFirstChildOfClass("Humanoid")
			local part = (preferHead and m:FindFirstChild("Head"))
				or m:FindFirstChild("HumanoidRootPart")
				or m:FindFirstChild("Head")
				or m:FindFirstChildWhichIsA("BasePart", true)
			if part and (not h or h.Health > 0) then
				local allow = not (minHpFloorPct and h and h.MaxHealth > 0 and (h.Health / h.MaxHealth * 100) <= minHpFloorPct)
				if allow then
					local d = (part.Position - center).Magnitude
					if d <= rad and (part.Position - r.Position).Magnitude <= 95 then
						if d < closest then
							closest = d
							primary = part
						end
						hits[#hits + 1] = {m, part}
						if #hits >= 60 then
							break
						end
					end
				end
			end
		end
	end

	if not primary or #hits == 0 then
		return false, false
	end
	local interval = math.max(0.01, S.fastDelay or 0.015)
	if os.clock() - (RT.lastHitAt or 0) < interval then
		return true, false
	end
	RT.lastHitAt = os.clock()
	local ok = pcall(function()
		atk:FireServer(0)
		hit:FireServer(primary, hits)
	end)
	return ok, ok
end

function Combat.hitEnemies(center, rad, pre, floorPct, preferHead)
	return Combat.fireRegisterHit(Util.enemies(), center, rad, pre, floorPct, preferHead)
end

function Combat.hitSea(center, rad)
	return Combat.fireRegisterHit(Util.seaBeasts(), center, rad, nil, nil, false)
end

function Combat.offset(mode, isGift)
	if isGift then
		return Vector3.new(0, 3.0, 2.0)
	end
	local h = S.farmHeight or 14
	if mode == "فاكهة كلك" or (mode == "فاكهة" and RT.modeFinishing) then
		return Vector3.new(0, math.max(13, math.min(h, 18)), 2)
	end
	if mode == "جن" then
		return Vector3.new(0, math.max(12, math.min(h, 16)), 8)
	end
	if S.farmMode == "تحت الوحش" then
		return Vector3.new(0, -h, 0)
	end
	if S.farmMode == "خلف الوحش" then
		return Vector3.new(0, 4, h)
	end
	return Vector3.new(0, h, 0)
end

-- High-speed single-owner Fruit M1 pipeline (does NOT switch tools inside stepAttack; relies on equipped fruit)
function Combat.fireFruitM1(aimPos, targetMob, giftInst, giftPart, allowEquip)
	local r, c = Util.root(), Util.char()
	if not r or not c then
		return false
	end
	local tool = c:FindFirstChildOfClass("Tool")
	if (not tool or not Combat.isFruit(tool)) and allowEquip then
		tool = select(1, Combat.equipMode("فاكهة"))
	end
	if not tool or not Combat.isFruit(tool) then
		RT.fruitLastPipe = "no_fruit"
		return false
	end
	if os.clock() - (RT.lastEquipAt or 0) < 0.14 then
		return true
	end

	local now = os.clock()
	local targetP = aimPos or RT.aimLockPos or (r.Position + r.CFrame.LookVector * 14)
	Combat.aim(targetP)
	local delta = targetP - r.Position
	local dir = (delta.Magnitude > 0.05) and delta.Unit or r.CFrame.LookVector

	if targetMob and targetMob.Parent then
		local mh = targetMob:FindFirstChildOfClass("Humanoid")
		if mh and mh.Health > 0 then
			if RT.fruitProbeMob ~= targetMob then
				RT.fruitProbeMob = targetMob
				RT.fruitProbeHP = mh.Health
				RT.fruitProbeSince = now
			elseif mh.Health < RT.fruitProbeHP - 0.1 then
				RT.fruitLastDmgDelta = RT.fruitProbeHP - mh.Health
				RT.fruitProbeHP = mh.Health
				RT.fruitProbeSince = now
				RT.fruitLastDmgAt = now
				RT.fruitNeedsTap = false
			elseif now - RT.fruitProbeSince >= 0.40 then
				RT.fruitNeedsTap = true
				RT.fruitUseHead = not RT.fruitUseHead
				RT.fruitProbeSince = now
			end
		end
	end

	local hitOk = false
	if not S.safeMode then
		if giftInst and giftPart then
			local atk, hit = Net.resolve()
			if atk and hit then
				local interval = math.max(0.015, S.fastDelay or 0.015)
				if now - (RT.lastHitAt or 0) >= interval then
					RT.lastHitAt = now
					hitOk = pcall(function()
						atk:FireServer(0)
						hit:FireServer(giftPart, {{giftInst, giftPart}})
					end)
				else
					hitOk = true
				end
			end
		else
			hitOk = select(1, Combat.hitEnemies(targetP, 95, RT.activeNameFilter, nil, RT.fruitUseHead))
		end
	end

	local lcr = Combat.getM1Remote(tool)
	if now - (RT.lastFruitM1At or 0) >= math.max(0.075, S.fastDelay or 0.015) then
		RT.lastFruitM1At = now
		RT.fruitCombo = (RT.fruitCombo % 4) + 1
		if lcr then
			pcall(function()
				lcr:FireServer(dir, RT.fruitCombo)
			end)
			RT.fruitLastPipe = RT.fruitNeedsTap and "LCR+RH+TAP" or ("LCR+" .. (RT.fruitUseHead and "HEAD" or "HRP"))
		else
			RT.fruitLastPipe = RT.fruitNeedsTap and "RH+TAP" or ("RH+" .. (RT.fruitUseHead and "HEAD" or "HRP"))
		end
		pcall(function()
			tool:Activate()
		end)
	end

	if ENV.firesignal and now - (RT.lastFruitActAt or 0) >= 0.10 then
		RT.lastFruitActAt = now
		pcall(function()
			if tool.Activated then
				ENV.firesignal(tool.Activated)
			end
		end)
	end

	if RT.fruitNeedsTap or (not lcr and not hitOk) or (giftInst ~= nil) then
		Combat.fireSafeTap(targetP)
	end
	return true
end

function Combat.fireGunM1(aimPos)
	local r, c = Util.root(), Util.char()
	if not r or not c then
		return false
	end
	local tool = c:FindFirstChildOfClass("Tool")
	if not tool or not Combat.isGun(tool) then
		return false
	end
	if os.clock() - (RT.lastEquipAt or 0) < 0.14 then
		return true
	end
	local targetP = aimPos or RT.aimLockPos or (r.Position + r.CFrame.LookVector * 20)
	Combat.aim(targetP)
	local delta = targetP - r.Position
	local dir = (delta.Magnitude > 0.05) and delta.Unit or r.CFrame.LookVector
	local lcr = Combat.getM1Remote(tool)
	local now = os.clock()
	if lcr and now - (RT.lastFruitM1At or 0) >= math.max(0.08, S.fastDelay or 0.015) then
		RT.lastFruitM1At = now
		RT.fruitCombo = (RT.fruitCombo % 4) + 1
		pcall(function()
			lcr:FireServer(dir, RT.fruitCombo)
		end)
	end
	pcall(function()
		tool:Activate()
	end)
	if ENV.firesignal and now - (RT.lastFruitActAt or 0) >= 0.12 then
		RT.lastFruitActAt = now
		pcall(function()
			if tool.Activated then
				ENV.firesignal(tool.Activated)
			end
		end)
	end
	Combat.fireSafeTap(targetP)
	return true
end

function Combat.setActive(mode, targetInst, aimPos, nameFilter, isGift, giftPart, floorPct)
	RT.activeMode = mode or "بوكسات"
	RT.activeTarget = targetInst
	RT.activeAimPos = aimPos
	RT.activeNameFilter = nameFilter
	RT.activeIsGift = isGift and true or false
	RT.activeGiftPart = giftPart
	RT.activeFloorPct = floorPct
	RT.activeContextAt = os.clock()
end

function Combat.clearActive()
	RT.activeTarget = nil
	RT.activeAimPos = nil
	RT.activeNameFilter = nil
	RT.activeIsGift = false
	RT.activeGiftPart = nil
	RT.activeFloorPct = nil
	RT.modeFinishing = false
	RT.masteryFinishing = false
	RT.aimLockPos = nil
end

-- Fast attack worker: NEVER calls EquipTool!
function Combat.stepAttack()
	if not Util.alive() then
		return
	end
	local r, c = Util.root(), Util.char()
	if not r or not c then
		return
	end
	local activeFresh = (os.clock() - (RT.activeContextAt or 0)) < 0.85

	if S.killAura then
		local mode = RT.activeMode or S.farmWeaponMode or "بوكسات"
		if mode == "جن" then
			if activeFresh then
				Combat.buso()
				Combat.fireGunM1(RT.activeAimPos)
			end
			return
		end
		if mode == "فاكهة كلك" then
			Combat.buso()
			Combat.fireFruitM1(
				RT.activeAimPos or (r.Position + r.CFrame.LookVector * 14),
				RT.activeTarget,
				RT.activeIsGift and RT.activeTarget or nil,
				RT.activeGiftPart,
				false
			)
			return
		end
		if RT.masteryFinishing or RT.modeFinishing then
			return
		end
		local center = r.Position + (S.auraPrediction and (r.CFrame.LookVector * (S.auraRadius * 0.35)) or Vector3.zero)
		Combat.buso()
		if not Combat.hitEnemies(center, S.auraRadius, nil, RT.activeFloorPct) then
			local curTool = c:FindFirstChildOfClass("Tool")
			if curTool then
				pcall(function()
					curTool:Activate()
				end)
			end
			Combat.click()
		end
		return
	end

	if not S.fastAttack or not activeFresh then
		return
	end
	local mode = RT.activeMode or "بوكسات"

	if RT.activeIsGift and RT.activeTarget and RT.activeGiftPart then
		Combat.buso()
		if mode == "فاكهة كلك" or mode == "فاكهة" then
			Combat.fireFruitM1(RT.activeAimPos, nil, RT.activeTarget, RT.activeGiftPart, false)
		elseif mode == "جن" then
			Combat.fireGunM1(RT.activeAimPos)
		else
			if not S.safeMode then
				local atk, hit = Net.resolve()
				if atk and hit and os.clock() - (RT.lastHitAt or 0) >= math.max(0.015, S.fastDelay or 0.015) then
					RT.lastHitAt = os.clock()
					pcall(function()
						atk:FireServer(0)
						hit:FireServer(RT.activeGiftPart, {{RT.activeTarget, RT.activeGiftPart}})
					end)
				end
			end
			local curTool = c:FindFirstChildOfClass("Tool")
			if curTool then
				pcall(function()
					curTool:Activate()
				end)
			end
			Combat.fireSafeTap(RT.activeAimPos)
		end
		return
	end

	if mode == "فاكهة كلك" then
		Combat.buso()
		Combat.fireFruitM1(RT.activeAimPos, RT.activeTarget, nil, nil, false)
	elseif mode == "جن" then
		Combat.buso()
		Combat.fireGunM1(RT.activeAimPos)
	elseif mode == "فاكهة" then
		Combat.buso()
		if RT.modeFinishing then
			Combat.fireFruitM1(RT.activeAimPos, RT.activeTarget, nil, nil, false)
		else
			if not Combat.hitEnemies(RT.activeAimPos or r.Position, 95, RT.activeNameFilter, S.masteryHealthPct or 22) then
				Combat.fireSafeTap(RT.activeAimPos)
			end
		end
	else
		Combat.buso()
		if not Combat.hitEnemies(RT.activeAimPos or r.Position, 95, RT.activeNameFilter, RT.activeFloorPct) then
			local curTool = c:FindFirstChildOfClass("Tool")
			if curTool then
				pcall(function()
					curTool:Activate()
				end)
			end
			Combat.fireSafeTap(RT.activeAimPos)
		end
	end
end

function Combat.isBoss(m)
	if not m or not m:IsA("Model") then
		return false
	end
	if DB.Bosses[m.Name] or m.Name:find("Boss", 1, true) then
		return true
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.MaxHealth >= 15000
end

function Combat.exactMob(instName, target)
	if not instName or not target or target == "" then
		return false
	end
	local nl, tl = instName:lower(), target:lower()
	if nl == tl then
		return true
	end
	if nl:sub(1, #tl) == tl then
		local nxt = nl:sub(#tl + 1, #tl + 1)
		return nxt == "" or nxt == " " or nxt == "["
	end
	return false
end

function Combat.findMob(name, refPos, maxDist, strict)
	if not name or name == "" then
		return nil
	end
	local ef = Util.enemies()
	if not ef then
		return nil
	end
	local origin = refPos or (Util.root() and Util.root().Position)
	local low, be, de, ba, da = name:lower(), nil, math.huge, nil, math.huge
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 then
				local d = origin and (hrp.Position - origin).Magnitude or 0
				if not maxDist or d <= maxDist then
					if Combat.exactMob(m.Name, name) then
						if d < de then
							de = d
							be = m
						end
					elseif not strict and m.Name:lower():find(low, 1, true) then
						if d < da then
							da = d
							ba = m
						end
					end
				end
			end
		end
	end
	return be or (not strict and ba or nil)
end

function Combat.nearestEnemy(refPos, maxDist)
	local ef = Util.enemies()
	if not ef then
		return nil
	end
	local origin = refPos or (Util.root() and Util.root().Position)
	local best, bd = nil, maxDist or math.huge
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 then
				local d = origin and (hrp.Position - origin).Magnitude or 0
				if d < bd then
					bd = d
					best = m
				end
			end
		end
	end
	return best
end

function Combat.bring(targetPos, filter, radius)
	if not S.bringMobs or S.safeMode or not targetPos then
		return
	end
	local r = Util.root()
	if not r then
		return
	end
	local pDist = (r.Position - targetPos).Magnitude
	if pDist > 165 then
		return
	end
	local ef = Util.enemies()
	if not ef then
		return
	end
	local rad = math.min(350, radius or S.bringRadius or 280)
	local lowF = filter and filter:lower() or nil
	if ENV.sethiddenproperty then
		pcall(function()
			ENV.sethiddenproperty(lp, "SimulationRadius", math.huge)
			pcall(ENV.sethiddenproperty, lp, "MaxSimulationRadius", math.huge)
		end)
	end
	local count = 0
	for _, m in ipairs(ef:GetChildren()) do
		if count >= 50 then
			break
		end
		if m:IsA("Model") and not Combat.isBoss(m) and (not lowF or m.Name:lower():find(lowF, 1, true)) then
			local hrp, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 then
				local d = (hrp.Position - targetPos).Magnitude
				if d <= rad and d > 2.5 then
					local owned = true
					if S.verifiedBring and ENV.isnetworkowner and pDist > 120 then
						local okO, resO = pcall(ENV.isnetworkowner, hrp)
						if okO and resO == false then
							owned = false
						end
					end
					if owned then
						count = count + 1
						pcall(function()
							hrp.CanCollide = false
							hrp.CFrame = CFrame.new(targetPos) * (hrp.CFrame - hrp.CFrame.Position)
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							if h.WalkSpeed ~= 0 then
								h.WalkSpeed = 0
							end
							if h.JumpPower ~= 0 then
								h.JumpPower = 0
							end
						end)
					end
				end
			end
		end
	end
end

local function clearTable(t)
	for k in pairs(t) do
		t[k] = nil
	end
end

function Combat.attackMob(mob, customY, stopCheck, modeOverride, castSkills)
	if not mob or not mob.Parent then
		return
	end
	local hrp, h = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
	local r = Util.root()
	if not hrp or not h or h.Health <= 0 or not r then
		return
	end
	local mode = modeOverride or S.farmWeaponMode or "بوكسات"
	local off = customY and Vector3.new(0, customY, 0) or Combat.offset(mode, false)
	local tPos = hrp.Position + off
	if (r.Position - tPos).Magnitude > 28 then
		RT.isHover = false
		Nav.goTo(tPos, S.tweenSpeed, function()
			if stopCheck and stopCheck() then
				return true
			end
			local ch, chrp = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
			if not mob.Parent or not ch or ch.Health <= 0 or not chrp then
				return true
			end
			local nr = Util.root()
			return nr and (nr.Position - (chrp.Position + off)).Magnitude <= 22
		end)
		if stopCheck and stopCheck() then
			Nav.stopHover()
			Combat.clearActive()
			return
		end
		if not mob.Parent or h.Health <= 0 then
			return
		end
	end
	local cHrp, ch = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
	if not cHrp or not ch or ch.Health <= 0 then
		return
	end
	local pct = ch.MaxHealth > 0 and (ch.Health / ch.MaxHealth * 100) or 100
	local nf = if S.hitAllMobs then nil else mob.Name

	if mode == "فاكهة" then
		RT.modeFinishing = (pct <= (S.masteryHealthPct or 22))
	else
		RT.modeFinishing = false
	end

	off = customY and Vector3.new(0, customY, 0) or Combat.offset(mode, false)
	RT.hoverPos = cHrp.Position + off
	RT.lookTarget = cHrp.Position
	RT.aimLockPos = cHrp.Position
	RT.isHover = true

	if mode == "فاكهة" then
		if not RT.modeFinishing then
			Combat.setActive("فاكهة", mob, cHrp.Position, nf, false, nil, S.masteryHealthPct or 22)
			Combat.equipMode("بوكسات")
			Combat.buso()
			Combat.hitEnemies(cHrp.Position, 95, nf, S.masteryHealthPct or 22)
		else
			Combat.setActive("فاكهة", mob, cHrp.Position, nf, false, nil, nil)
			local _, settled = Combat.equipMode("فاكهة")
			Combat.buso()
			if settled then
				Combat.castNextSkill(cHrp.Position, {"Z", "X", "C", "V", "F"})
				Combat.fireFruitM1(cHrp.Position, mob, nil, nil, false)
			end
		end
	elseif mode == "فاكهة كلك" then
		Combat.setActive("فاكهة كلك", mob, cHrp.Position, nf, false, nil, nil)
		local _, settled = Combat.equipMode("فاكهة")
		Combat.buso()
		if settled then
			Combat.fireFruitM1(cHrp.Position, mob, nil, nil, false)
		end
	elseif mode == "جن" then
		Combat.setActive("جن", mob, cHrp.Position, nf, false, nil, nil)
		local _, settled = Combat.equipMode("جن")
		Combat.buso()
		if settled then
			Combat.fireGunM1(cHrp.Position)
			if castSkills then
				Combat.castNextSkill(cHrp.Position, {"Z", "X"})
			end
		end
	else
		local floorPct = if RT.masteryFinishing then nil else RT.activeFloorPct
		Combat.setActive(mode, mob, cHrp.Position, nf, false, nil, floorPct)
		local _, settled = Combat.equipMode(mode)
		Combat.buso()
		if settled and castSkills then
			Combat.castNextSkill(cHrp.Position, {"Z", "X"})
		end
		if not Combat.hitEnemies(cHrp.Position, 95, nf, floorPct) then
			Combat.fireSafeTap(cHrp.Position)
		end
	end
end

function Combat.attackGiftTarget(giftInst, giftPart, stopCheck)
	if not giftInst or not giftInst.Parent or not giftPart or not giftPart.Parent then
		return false
	end
	local r = Util.root()
	if not r then
		return false
	end
	local mode = S.farmWeaponMode or "بوكسات"
	if mode == "فاكهة" then
		mode = "فاكهة كلك"
	end
	local off = Combat.offset(mode, true)
	local tPos = giftPart.Position + off
	if (r.Position - tPos).Magnitude > 12 then
		RT.isHover = false
		Nav.goTo(tPos, S.tweenSpeed, function()
			if stopCheck and stopCheck() then
				return true
			end
			if not giftInst.Parent or not giftPart.Parent then
				return true
			end
			local nr = Util.root()
			return nr and (nr.Position - tPos).Magnitude <= 9
		end)
		if stopCheck and stopCheck() then
			Nav.stopHover()
			Combat.clearActive()
			return false
		end
		if not giftInst.Parent or not giftPart.Parent then
			return false
		end
	end
	RT.hoverPos = tPos
	RT.lookTarget = giftPart.Position
	RT.aimLockPos = giftPart.Position
	RT.isHover = true
	Combat.setActive(mode, giftInst, giftPart.Position, nil, true, giftPart, nil)
	Combat.buso()
	if mode == "فاكهة كلك" then
		local _, settled = Combat.equipMode("فاكهة")
		if settled then
			Combat.fireFruitM1(giftPart.Position, nil, giftInst, giftPart, false)
		end
	elseif mode == "جن" then
		local _, settled = Combat.equipMode("جن")
		if settled then
			Combat.fireGunM1(giftPart.Position)
		end
	else
		Combat.equipMode(mode)
		if not S.safeMode then
			local atk, hit = Net.resolve()
			if atk and hit and os.clock() - (RT.lastHitAt or 0) >= math.max(0.015, S.fastDelay or 0.015) then
				RT.lastHitAt = os.clock()
				pcall(function()
					atk:FireServer(0)
					hit:FireServer(giftPart, {{giftInst, giftPart}})
				end)
			end
		end
		Combat.fireSafeTap(giftPart.Position)
	end
	if giftInst:FindFirstChildWhichIsA("TouchTransmitter", true) then
		Nav.touch(giftPart, true)
	end
	local pr = giftInst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if pr and pr.Enabled then
		Nav.prompt(pr)
	end
	if giftInst:FindFirstChildWhichIsA("ClickDetector", true) then
		Nav.clicks(giftInst)
	end
	return true
end

function Combat.diagFruit()
	local ft = Combat.findToolForMode("فاكهة")
	local atk, hit = Net.resolve()
	local lines = {
		string.format(
			"Mode=%s Equip=%s Pipe=%s Tap=%s Head=%s dHP=%.1f",
			tostring(RT.activeMode),
			tostring(RT.equippedMode),
			tostring(RT.fruitLastPipe),
			tostring(RT.fruitNeedsTap),
			tostring(RT.fruitUseHead),
			RT.fruitLastDmgDelta or 0
		),
		string.format("NetAtk=%s NetHit=%s Safe=%s", atk and atk.Name or "nil", hit and hit.Name or "nil", tostring(S.safeMode)),
	}
	if ft then
		local rems = {}
		for _, d in ipairs(ft:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				rems[#rems + 1] = d.Name
			end
		end
		local lcr = Combat.getM1Remote(ft)
		lines[#lines + 1] = string.format("Fruit=%s Cat=%s LCR=%s Remotes=[%s]", ft.Name, Combat.toolCat(ft), lcr and lcr.Name or "none", table.concat(rems, ","))
	else
		lines[#lines + 1] = "Fruit=NOT_FOUND"
	end
	local txt = table.concat(lines, "\n")
	if ENV.setclipboard then
		pcall(ENV.setclipboard, txt)
	end
	return txt
end

-- ===================== 9) Quest & Wave Engine (v31.0.2) =====================
local Quest = {}

function Quest.forLevel(lv)
	local list = DB.Quests[SEA]
	if not list then
		return nil
	end
	for _, q in ipairs(list) do
		if lv >= q.min and lv <= q.max then
			return q
		end
	end
	return list[#list]
end

local function isGuiChainVisible(obj)
	local cur = obj
	while cur and cur ~= lp do
		if cur:IsA("ScreenGui") then
			return cur.Enabled
		end
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return false
end

local function isIgnoredGui(obj, pg)
	local cur = obj
	while cur and cur.Parent and cur.Parent ~= pg do
		cur = cur.Parent
	end
	if not cur then
		return false
	end
	local n = cur.Name
	return n == "BFLegendUI" or n == "BFLWhiteScreen" or n == "Chat" or n == "BubbleChat" or n == "Freecam"
end

function Quest.detect()
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then
		return false, ""
	end
	local ref = RT.questLabelRef
	if ref and ref.Parent and ref:IsDescendantOf(pg) and isGuiChainVisible(ref) then
		local t = tostring(ref.Text or "")
		local tl = t:lower()
		if t:match("%(%d+%s*/%s*%d+%)") or tl:find("defeat", 1, true) or tl:find("kill", 1, true) then
			return true, t
		end
	end
	RT.questLabelRef = nil
	local main = pg:FindFirstChild("Main")
	local leg = main and main:FindFirstChild("Quest")
	if leg and leg:IsA("GuiObject") and leg.Visible and isGuiChainVisible(leg) then
		local best = ""
		for _, d in ipairs(leg:GetDescendants()) do
			if d:IsA("TextLabel") and d.Visible and #tostring(d.Text) > 3 then
				local t = tostring(d.Text)
				if t:match("%(%d+%s*/%s*%d+%)") or t:lower():find("defeat", 1, true) then
					RT.questLabelRef = d
					return true, t
				end
				if best == "" then
					best = t
				end
			end
		end
		return true, best
	end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and not isIgnoredGui(d, pg) then
			local t = tostring(d.Text or "")
			if #t >= 8 and #t <= 140 then
				local tl = t:lower()
				if (tl:find("defeat", 1, true) or tl:find("kill", 1, true) or tl:find("slay", 1, true))
					and (t:match("%(%d+%s*/%s*%d+%)") or t:match("%d+%s*/%s*%d+"))
					and isGuiChainVisible(d) then
					RT.questLabelRef = d
					return true, t
				end
			end
		end
	end
	return false, ""
end

function Quest.visible()
	local v = Quest.detect()
	return v
end

function Quest.matches(mobName)
	local vis, txt = Quest.detect()
	if not vis or not mobName or mobName == "" then
		return false
	end
	local clean = mobName:gsub("%s*%[.-%]%s*", ""):lower()
	local stem = clean:gsub("s$", "")
	local low = txt:lower()
	return low:find(clean, 1, true) ~= nil or (#stem >= 4 and low:find(stem, 1, true) ~= nil)
end

function Quest.reset()
	RT.qs.id = nil
	RT.qs.index = nil
	RT.qs.mob = nil
	RT.qs.acceptedAt = 0
	RT.qs.goneSince = nil
	RT.qs.wrongSince = nil
end

function Quest.findNpcPos(q)
	local mobP = Util.vec(q.mobPos or q.npcPos)
	local nf = Svc.WS:FindFirstChild("NPCs")
	if nf and mobP then
		local best, bd = nil, 2400
		for _, n in ipairs(nf:GetChildren()) do
			if n:IsA("Model") and n.Name:lower():find("quest", 1, true) then
				local p = n:FindFirstChild("HumanoidRootPart") or n:FindFirstChildWhichIsA("BasePart", true)
				if p then
					local d = (p.Position - mobP).Magnitude
					if d < bd then
						bd = d
						best = p.Position + Vector3.new(0, 4, 0)
					end
				end
			end
		end
		if best then
			return best
		end
	end
	return Util.vec(q.npcPos or q.mobPos)
end

function Quest.ensure(q, isRunning)
	local now = os.clock()
	local vis = Quest.detect()
	local bracketChanged = (RT.qs.id ~= nil and (RT.qs.id ~= q.id or RT.qs.index ~= q.index))

	if vis then
		RT.qs.goneSince = nil
		if Quest.matches(q.mob) then
			RT.qs.id = q.id
			RT.qs.index = q.index
			RT.qs.mob = q.mob
			if (RT.qs.acceptedAt or 0) == 0 then
				RT.qs.acceptedAt = now
			end
			RT.qs.wrongSince = nil
			return false
		end
		-- Active quest does not match required mob: debounce 1.3s then abandon cleanly
		if RT.qs.id == nil then
			if not RT.qs.wrongSince then
				RT.qs.wrongSince = now
				return true
			end
			if now - RT.qs.wrongSince < 1.3 then
				return true
			end
		elseif not bracketChanged and (now - (RT.qs.acceptedAt or 0) < 2.5) then
			return false
		end
		pcall(function()
			Net.comm("AbandonQuest")
		end)
		Quest.reset()
		task.wait(0.25)
	elseif RT.qs.id ~= nil then
		if not RT.qs.goneSince then
			RT.qs.goneSince = now
			return false
		end
		if now - RT.qs.goneSince < 0.85 then
			return false
		end
		Quest.reset()
	end

	if now < (RT.qs.bypassUntil or 0) then
		return false
	end
	if now - (RT.qs.lastAttempt or 0) < 1.2 then
		return true
	end
	RT.qs.lastAttempt = now

	local npcP = Quest.findNpcPos(q)
	local r = Util.root()
	if npcP and r and (r.Position - npcP).Magnitude > 22 then
		Nav.stopHover()
		Nav.goTo(npcP + Vector3.new(0, 3, 0), S.tweenSpeed, function()
			return not isRunning() or Quest.matches(q.mob)
		end)
		if not isRunning() then
			return true
		end
	end

	Net.comm("StartQuest", q.id, q.index)
	local t0 = os.clock()
	while os.clock() - t0 < 0.9 do
		if not isRunning() then
			return true
		end
		if Quest.visible() then
			RT.qs.id = q.id
			RT.qs.index = q.index
			RT.qs.mob = q.mob
			RT.qs.acceptedAt = os.clock()
			RT.qs.goneSince = nil
			RT.qs.wrongSince = nil
			RT.qs.failCount = 0
			return false
		end
		task.wait(0.1)
	end
	RT.qs.failCount = (RT.qs.failCount or 0) + 1
	if RT.qs.failCount >= 3 then
		RT.qs.failCount = 0
		RT.qs.bypassUntil = os.clock() + 15
		return false
	end
	return true
end

function Quest.spawns(mobName, refPos, maxDist)
	local list, low = {}, mobName:lower()
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local es = wo and wo:FindFirstChild("EnemySpawns")
	if es then
		for _, sp in ipairs(es:GetChildren()) do
			if sp:IsA("BasePart") and sp.Name:lower():find(low, 1, true)
				and (not refPos or (sp.Position - refPos).Magnitude <= (maxDist or 3000)) then
				list[#list + 1] = sp.Position
			end
		end
	end
	return list
end

function Quest.nextSpawnPoint(mobName, fallbackAnchor)
	local sp = Quest.spawns(mobName, fallbackAnchor, 3000)
	if #sp > 0 then
		local now = os.clock()
		if now - (RT.lastSpawnStepAt or 0) >= 2.2 then
			RT.lastSpawnStepAt = now
			RT.spawnPatrolIdx = (RT.spawnPatrolIdx % #sp) + 1
		end
		local idx = math.clamp(RT.spawnPatrolIdx, 1, #sp)
		return sp[idx]
	end
	return RT.lastKilledPos or RT.lastMobPos or fallbackAnchor
end

function Quest.aliveMobs(mobName, refPos, maxDist)
	local list, ef = {}, Util.enemies()
	if not ef or not mobName then
		return list
	end
	local low, md = mobName:lower(), maxDist or 4500
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") and (Combat.exactMob(m.Name, mobName) or m.Name:lower():find(low, 1, true)) then
			local hrp, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 and (not refPos or (hrp.Position - refPos).Magnitude <= md) then
				list[#list + 1] = {m = m, hrp = hrp, h = h}
			end
		end
	end
	return list
end

function Quest.lockedWaveMob(mobName, questAnchor)
	local r = Util.root()
	if not r then
		return nil
	end
	local prefer = RT.lastKilledPos or RT.lastMobPos or questAnchor or r.Position
	local cur = RT.currentMob
	if cur and cur.Parent then
		local h, hrp = cur:FindFirstChildOfClass("Humanoid"), cur:FindFirstChild("HumanoidRootPart")
		if h and hrp and h.Health > 0 and (Combat.exactMob(cur.Name, mobName) or cur.Name:lower():find(mobName:lower(), 1, true)) then
			return cur
		end
		if hrp then
			RT.lastKilledPos = hrp.Position
		end
		RT.currentMob = nil
		RT.waveSet[cur] = nil
	end
	local bw, bwd = nil, math.huge
	for m in pairs(RT.waveSet) do
		if m and m.Parent then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 and (Combat.exactMob(m.Name, mobName) or m.Name:lower():find(mobName:lower(), 1, true)) then
				local d = (hrp.Position - prefer).Magnitude
				if d < bwd then
					bwd = d
					bw = m
				end
			else
				RT.waveSet[m] = nil
			end
		else
			RT.waveSet[m] = nil
		end
	end
	if bw then
		RT.currentMob = bw
		return bw
	end
	local alive = Quest.aliveMobs(mobName, questAnchor, 4500)
	if #alive == 0 then
		return nil
	end
	clearTable(RT.waveSet)
	local bn, bnd = nil, math.huge
	for _, e in ipairs(alive) do
		RT.waveSet[e.m] = true
		local d = (e.hrp.Position - prefer).Magnitude
		if d < bnd then
			bnd = d
			bn = e.m
		end
	end
	RT.currentMob = bn
	return bn
end

-- ===================== 10) World, Transparency-Safe Gifts & Candy (Sea 1/2/3) =====================
local World = {}

function World.nearestFruit(filter)
	local r = Util.root()
	if not r then
		return nil, nil
	end
	local lowF = (filter and filter ~= "") and filter:lower() or nil
	local bf, bh, bd = nil, nil, math.huge
	for _, v in ipairs(Svc.WS:GetChildren()) do
		if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit", 1, true)
			and (not lowF or v.Name:lower():find(lowF, 1, true)) then
			local h = v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart", true)
			if h and h.Position.Y > -500 then
				local d = (h.Position - r.Position).Magnitude
				if d < bd then
					bd = d
					bf = v
					bh = h
				end
			end
		end
	end
	return bf, bh
end

function World.storeFruit(tool)
	if not tool then
		return false
	end
	local orig = nil
	pcall(function()
		orig = tool:GetAttribute("OriginalName")
	end)
	local clean = tool.Name:gsub(" Fruit", "")
	local cands = {}
	if orig and orig ~= "" then
		cands[#cands + 1] = tostring(orig)
	end
	cands[#cands + 1] = clean .. "-" .. clean
	cands[#cands + 1] = clean
	cands[#cands + 1] = tool.Name
	for _, id in ipairs(cands) do
		if Net.comm("StoreFruit", id, tool) then
			return true
		end
	end
	return false
end

function World.nearestChest(maxDist)
	local r = Util.root()
	if not r then
		return nil
	end
	local best, bd = nil, maxDist or 6500
	local function okC(p)
		if not p or not p:IsA("BasePart") or not p.Parent or p.Transparency >= 1 then
			return false
		end
		local u = RT.visitedChests[p]
		return not u or os.clock() >= u
	end
	local cm = Svc.WS:FindFirstChild("ChestModels")
	if cm then
		for _, d in ipairs(cm:GetDescendants()) do
			if okC(d) then
				local dist = (d.Position - r.Position).Magnitude
				if dist < bd then
					bd = dist
					best = d
				end
			end
		end
	end
	if not best then
		local mp = Svc.WS:FindFirstChild("Map")
		if mp then
			for _, d in ipairs(mp:GetDescendants()) do
				if d:IsA("BasePart") and d.Name:lower():find("chest", 1, true) and okC(d) then
					local dist = (d.Position - r.Position).Magnitude
					if dist < bd then
						bd = dist
						best = d
					end
				end
			end
		end
	end
	return best
end

function World.findVisiblePart(inst)
	if not inst or not inst.Parent then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Transparency < 0.95 and inst or nil
	end
	local best, bestVol = nil, -1
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local nm = d.Name:lower()
			if nm ~= "humanoidrootpart" and nm ~= "hitbox" then
				local v = d.Size.X * d.Size.Y * d.Size.Z
				if v > bestVol then
					bestVol = v
					best = d
				end
			elseif not best then
				best = d
			end
		end
	end
	return best
end

local function isGiftInactiveState(inst)
	for _, attr in ipairs({"Opened", "Claimed", "Collected", "Disabled", "IsOpened", "IsClaimed"}) do
		local ok, val = pcall(function()
			return inst:GetAttribute(attr)
		end)
		if ok and val == true then
			return true
		end
	end
	for _, attr in ipairs({"Active", "Enabled", "Available"}) do
		local ok, val = pcall(function()
			return inst:GetAttribute(attr)
		end)
		if ok and val == false then
			return true
		end
	end
	for _, nm in ipairs({"Opened", "Claimed", "Collected", "Disabled"}) do
		local bv = inst:FindFirstChild(nm)
		if bv and bv:IsA("BoolValue") and bv.Value == true then
			return true
		end
	end
	for _, nm in ipairs({"Active", "Enabled"}) do
		local bv = inst:FindFirstChild(nm)
		if bv and bv:IsA("BoolValue") and bv.Value == false then
			return true
		end
	end
	return false
end

local function isGiftEventMobName(name)
	local nl = name:lower()
	return nl:find("present thief", 1, true)
		or nl:find("boxed snowman", 1, true)
		or nl:find("evil elf", 1, true)
		or nl:find("present goon", 1, true)
		or nl:find("runaway elf", 1, true)
		or nl:find("holiday", 1, true)
		or nl:find("christmas", 1, true)
		or nl:find("xmas", 1, true)
		or nl:find("krampus", 1, true)
		or nl:find("nutcracker", 1, true)
		or nl:find("gingerbread", 1, true)
		or nl:find("grinch", 1, true)
		or (nl:find("elf", 1, true) and not nl:find("tree elf", 1, true))
end

local function isGiftName(name)
	local nl = name:lower()
	if nl:find("tree", 1, true) or nl:find("decor", 1, true) or nl:find("sign", 1, true)
		or nl:find("npc", 1, true) or nl:find("shop", 1, true) or nl:find("stand", 1, true)
		or nl:find("folder", 1, true) or nl:find("island", 1, true) or nl:find("zone", 1, true)
		or nl:find("area", 1, true) or nl:find("thief", 1, true) or nl:find("goon", 1, true)
		or nl:find("snowman", 1, true) or nl:find("elf", 1, true) or nl:find("spawns", 1, true)
		or nl:find("locations", 1, true) then
		return false
	end
	return nl:find("gift", 1, true) or nl:find("present", 1, true)
		or nl:find("xmas", 1, true) or nl:find("christmas", 1, true)
		or nl:find("holiday", 1, true) or nl:find("wrapped", 1, true)
		or nl:find("candybox", 1, true) or nl:find("candy box", 1, true)
		or nl:find("ornament", 1, true) or nl:find("stocking", 1, true)
		or nl:find("rewardbox", 1, true) or nl:find("reward box", 1, true)
		or nl:find("santabox", 1, true) or nl:find("elfbox", 1, true)
end

local function isGenericBoxName(name)
	local nl = name:lower()
	if nl:find("hitbox", 1, true) or nl:find("skybox", 1, true) or nl:find("dialog", 1, true)
		or nl:find("textbox", 1, true) or nl:find("checkbox", 1, true) or nl:find("wall", 1, true)
		or nl:find("floor", 1, true) or nl:find("roof", 1, true) or nl:find("door", 1, true)
		or nl:find("shop", 1, true) or nl:find("quest", 1, true) or nl:find("ammo", 1, true)
		or nl:find("sign", 1, true) or nl:find("decor", 1, true) or nl:find("tree", 1, true) then
		return false
	end
	return nl == "box" or nl == "package" or nl == "drop" or nl:find("giftbox", 1, true)
		or nl:find("lootbox", 1, true) or nl:find("mysterybox", 1, true) or nl:find("crate", 1, true)
end

local function isGiftSizeValid(inst, part)
	if not part or not part:IsA("BasePart") then
		return false
	end
	if inst:IsA("Model") then
		local ok, _, sz = pcall(function()
			return inst:GetBoundingBox()
		end)
		if ok and sz then
			local md = math.max(sz.X, sz.Y, sz.Z)
			if md < 0.8 or md > 22 then
				return false
			end
		end
	else
		local sz = part.Size
		local md = math.max(sz.X, sz.Y, sz.Z)
		if md < 0.8 or md > 20 then
			return false
		end
	end
	return true
end

local function isGiftContainer(inst)
	if inst:IsA("Folder") then
		return true
	end
	local nl = inst.Name:lower()
	if nl == "gifts" or nl == "presents" or nl == "giftboxes" or nl == "presentboxes"
		or nl == "giftdrop" or nl == "presentdrop" or nl == "holidayboxes" or nl == "christmasgifts" then
		return true
	end
	local m = 0
	for _, ch in ipairs(inst:GetChildren()) do
		if ch:IsA("Model") and (isGiftName(ch.Name) or isGenericBoxName(ch.Name)) then
			m = m + 1
			if m >= 2 then
				return true
			end
		end
	end
	return false
end

function World.hasActiveGiftSignal(inst)
	if not inst or not inst.Parent or isGiftInactiveState(inst) then
		return false, nil
	end
	local visP = World.findVisiblePart(inst)
	if not visP then
		return false, nil
	end
	local h = inst:FindFirstChildOfClass("Humanoid")
	if h then
		return h.Health > 0, visP
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if (d:IsA("ParticleEmitter") or d:IsA("Sparkles") or d:IsA("Fire") or d:IsA("Beam")
			or d:IsA("Highlight") or d:IsA("Trail") or d:IsA("BillboardGui")) and d.Enabled then
			return true, visP
		elseif d:IsA("SelectionBox") and d.Visible then
			return true, visP
		elseif (d:IsA("PointLight") or d:IsA("SurfaceLight") or d:IsA("SpotLight")) and d.Enabled and d.Brightness > 0 then
			return true, visP
		elseif d:IsA("ProximityPrompt") and d.Enabled and d.MaxActivationDistance > 0 then
			return true, visP
		elseif d:IsA("ClickDetector") and d.MaxActivationDistance > 0 then
			return true, visP
		elseif d:IsA("TouchTransmitter") then
			return true, visP
		end
	end
	return false, nil
end

local function isCandyName(name)
	local nl = name:lower()
	if nl:find("cane", 1, true) or nl:find("tree", 1, true) or nl:find("decor", 1, true)
		or nl:find("sign", 1, true) or nl:find("npc", 1, true) or nl:find("shop", 1, true)
		or nl:find("island", 1, true) or nl:find("land", 1, true) or nl:find("pirate", 1, true)
		or nl:find("rebel", 1, true) or nl:find("pole", 1, true) then
		return false
	end
	return nl:find("candy", 1, true) ~= nil
end

local DIRECT_GIFT_FOLDERS = {
	"PresentSpawnLocations", "PresentSpawns", "PresentDrop", "Presents", "Gifts",
	"GiftBoxes", "ChristmasGifts", "HolidayGifts", "HolidayBoxes",
	"EventObjects", "WorldEvents", "SpawnedGifts", "Ornaments", "Stockings",
}
local GIFT_TAGS = {
	"Gift", "Present", "GiftBox", "ChristmasGift", "HolidayGift",
	"CandyGift", "CandyBox", "EventGift", "XmasGift", "HolidayBox",
	"SparkleGift", "BreakableGift", "WrappedGift",
}
local DIRECT_CANDY_FOLDERS = {"ObtainableCandy", "Candy", "CandyDrops", "Candies"}
local DIRECT_EVENT_ISLANDS = {"North Pole", "Christmas Island", "Winter Island", "Santa Island"}

local function evalGift(ch, out, seen)
	if not ch or not ch.Parent or seen[ch] then
		return false
	end
	local nm = ch.Name
	if not isGiftName(nm) and not isGenericBoxName(nm) then
		return false
	end
	if isGiftContainer(ch) then
		return false
	end
	if ch:IsA("BasePart") and ch.Parent and ch.Parent:IsA("Model")
		and (isGiftName(ch.Parent.Name) or isGenericBoxName(ch.Parent.Name))
		and not isGiftContainer(ch.Parent) then
		return false
	end
	local active, visP = World.hasActiveGiftSignal(ch)
	if not active or not visP then
		return false
	end
	if not ch:FindFirstChildOfClass("Humanoid") and not isGiftSizeValid(ch, visP) then
		return false
	end
	seen[ch] = true
	out[#out + 1] = {inst = ch, part = visP, isMob = (ch:FindFirstChildOfClass("Humanoid") ~= nil)}
	return true
end

local function evalCandy(ch, out, seen)
	if not ch or not ch.Parent or seen[ch] or ch:IsA("Folder") or ch:IsA("Tool") then
		return false
	end
	local p = World.findVisiblePart(ch)
	if not p then
		return false
	end
	local hasPickup = ch:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
		or ch:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
		or ch:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
	if not hasPickup then
		return false
	end
	seen[ch] = true
	out[#out + 1] = {inst = ch, part = p}
	return true
end

local function scanShallow(root, maxDepth, gOut, cOut, sG, sC)
	if not root then
		return
	end
	local q, head, cnt = {{node = root, depth = 0}}, 1, 0
	while head <= #q and cnt < 500 do
		local it = q[head]
		head = head + 1
		cnt = cnt + 1
		for _, ch in ipairs(it.node:GetChildren()) do
			if ch:IsA("Model") or ch:IsA("BasePart") then
				if isGiftName(ch.Name) or isGenericBoxName(ch.Name) then
					evalGift(ch, gOut, sG)
				elseif isCandyName(ch.Name) then
					evalCandy(ch, cOut, sC)
				end
			end
			if it.depth < maxDepth and (ch:IsA("Folder") or ch:IsA("Model")) and ch.Name ~= "Characters" and ch.Name ~= "BFL_ESP" then
				q[#q + 1] = {node = ch, depth = it.depth + 1}
			end
		end
	end
end

local _fastGiftAt, _fastG, _fastC = 0, {}, {}
function World.scanFastGiftSources(ignoreCache)
	if not ignoreCache and os.clock() - _fastGiftAt < 0.25 then
		return _fastG, _fastC
	end
	local g, c, sG, sC = {}, {}, {}, {}
	local ef = Util.enemies()
	if ef then
		for _, m in ipairs(ef:GetChildren()) do
			if m:IsA("Model") and isGiftName(m.Name) then
				evalGift(m, g, sG)
			end
		end
	end
	if Svc.CS then
		for _, tag in ipairs(GIFT_TAGS) do
			local okT, list = pcall(function()
				return Svc.CS:GetTagged(tag)
			end)
			if okT and type(list) == "table" then
				for _, inst in ipairs(list) do
					if inst and inst:IsDescendantOf(Svc.WS) and not sG[inst] then
						local act, vp = World.hasActiveGiftSignal(inst)
						if act and vp then
							sG[inst] = true
							g[#g + 1] = {inst = inst, part = vp, isMob = (inst:FindFirstChildOfClass("Humanoid") ~= nil)}
						end
					end
				end
			end
		end
	end
	for _, fn in ipairs(DIRECT_GIFT_FOLDERS) do
		local f = Svc.WS:FindFirstChild(fn)
		if f then
			scanShallow(f, 2, g, c, sG, sC)
		end
	end
	for _, fn in ipairs(DIRECT_CANDY_FOLDERS) do
		local f = Svc.WS:FindFirstChild(fn)
		if f then
			for _, ch in ipairs(f:GetChildren()) do
				evalCandy(ch, c, sC)
			end
		end
	end
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	if wo then
		for _, ch in ipairs(wo:GetChildren()) do
			local cn = ch.Name
			if cn ~= "Locations" and cn ~= "PlayerSpawns" and cn ~= "Foam" then
				if isGiftName(cn) or isGenericBoxName(cn) then
					evalGift(ch, g, sG)
				elseif ch:IsA("Folder") and (cn:lower():find("gift", 1, true) or cn:lower():find("present", 1, true)
					or cn:lower():find("xmas", 1, true) or cn:lower():find("holiday", 1, true)) then
					scanShallow(ch, 2, g, c, sG, sC)
				end
			end
		end
	end
	for _, ch in ipairs(Svc.WS:GetChildren()) do
		if ch:IsA("Model") or ch:IsA("BasePart") then
			if isGiftName(ch.Name) or isGenericBoxName(ch.Name) then
				evalGift(ch, g, sG)
			elseif isCandyName(ch.Name) then
				evalCandy(ch, c, sC)
			end
		end
	end
	local mp = Svc.WS:FindFirstChild("Map")
	if mp then
		for _, isl in ipairs(DIRECT_EVENT_ISLANDS) do
			local f = mp:FindFirstChild(isl)
			if f then
				scanShallow(f, 3, g, c, sG, sC)
			end
		end
	end
	_fastGiftAt, _fastG, _fastC = os.clock(), g, c
	return g, c
end

function World.findGiftEventMob(maxDist)
	local ef, r = Util.enemies(), Util.root()
	if not ef or not r then
		return nil
	end
	local best, bd = nil, maxDist or 12000
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") and isGiftEventMobName(m.Name) then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and h.Health > 0 and hrp then
				local d = (hrp.Position - r.Position).Magnitude
				if d < bd then
					bd = d
					best = m
				end
			end
		end
	end
	return best
end

-- Strictly finds gift-event guard mobs (never gets trapped farming regular island NPCs!)
function World.findGiftGuardMob(centerPos, radius)
	if not centerPos then
		return nil
	end
	local ef = Util.enemies()
	if not ef then
		return nil
	end
	local best, bd = nil, radius or 240
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") and isGiftEventMobName(m.Name) then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and h.Health > 0 and hrp then
				local d = (hrp.Position - centerPos).Magnitude
				if d <= bd then
					bd = d
					best = m
				end
			end
		end
	end
	return best
end

function World.startGiftScan(force)
	if RT.giftScanRunning then
		return
	end
	if not force and os.clock() - (RT.lastGiftScan or 0) < 3.0 then
		return
	end
	RT.giftScanRunning = true
	RT.lastGiftScan = os.clock()
	task.spawn(function()
		local ok, err = pcall(function()
			local g, c = World.scanFastGiftSources(true)
			local sG, sC = {}, {}
			for _, it in ipairs(g) do
				sG[it.inst] = true
			end
			for _, it in ipairs(c) do
				sC[it.inst] = true
			end

			local ef, cam, myChar, r = Util.enemies(), Svc.WS.CurrentCamera, Util.char(), Util.root()
			local mp = Svc.WS:FindFirstChild("Map")
			local wo = Svc.WS:FindFirstChild("_WorldOrigin")
			local roots = {}
			if mp and r then
				local isls = {}
				for _, ch in ipairs(mp:GetChildren()) do
					local p = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true)
					isls[#isls + 1] = {inst = ch, d = p and (p.Position - r.Position).Magnitude or 1e9}
				end
				table.sort(isls, function(a, b)
					return a.d < b.d
				end)
				for _, it in ipairs(isls) do
					roots[#roots + 1] = it.inst
				end
			elseif mp then
				roots[#roots + 1] = mp
			end
			if wo then
				roots[#roots + 1] = wo
			end
			roots[#roots + 1] = Svc.WS

			local scanned, aborted = 0, false
			for _, rf in ipairs(roots) do
				if aborted or RT.stopped or (not force and not (S.autoGiftBoxes or S.autoChristmas or S.espGifts)) then
					break
				end
				local q, head = {rf}, 1
				while head <= #q and scanned < 90000 and not aborted do
					if RT.stopped then
						aborted = true
						break
					end
					local cur = q[head]
					head = head + 1
					for _, ch in ipairs(cur:GetChildren()) do
						scanned = scanned + 1
						if scanned % 300 == 0 then
							task.wait()
							if RT.stopped or (not force and not (S.autoGiftBoxes or S.autoChristmas or S.espGifts)) then
								aborted = true
								break
							end
						end
						local nm = ch.Name
						local nl = nm:lower()
						local skip = (ch == ef) or (ch == cam) or (ch == myChar)
							or (nm == "Characters") or (nm == "BFL_ESP") or (nm == "Terrain")
							or (nm == "Boats") or (nm == "NPCs") or (nm == "Locations")
							or (nm == "PlayerSpawns") or (nm == "Foam") or (nm == "Debris")
							or (nl == "trees") or (nl == "rocks") or (nl == "grass") or (nl == "roads")
							or ch:IsA("Tool")
							or (rf == Svc.WS and ((mp and ch == mp) or (wo and ch == wo)))
						if not skip then
							if ch:IsA("Model") or ch:IsA("BasePart") then
								if isGiftName(nm) or isGenericBoxName(nm) then
									evalGift(ch, g, sG)
								elseif isCandyName(nm) then
									evalCandy(ch, c, sC)
								end
							end
							if ch:IsA("Folder") or ch:IsA("Model") then
								q[#q + 1] = ch
							end
						end
					end
				end
			end
			RT.giftCandidates = g
			RT.candyCandidates = c
			RT.scanDoneAt = os.clock()
		end)
		if not ok then
			warn("BFLegend [GiftScan]:", err)
		end
		RT.giftScanRunning = false
	end)
end

function World.findActiveGift(maxDist)
	local r = Util.root()
	if not r then
		return nil, nil, false
	end
	local bestI, bestP, bestM, bestD = nil, nil, false, maxDist or 12000
	local now = os.clock()
	local fastG = World.scanFastGiftSources()
	for _, it in ipairs(fastG) do
		local ch, p = it.inst, it.part
		if ch and ch.Parent and p and p.Parent then
			local u = RT.visitedGifts[ch]
			if not u or now >= u then
				local d = (p.Position - r.Position).Magnitude
				if d < bestD then
					bestD, bestI, bestP, bestM = d, ch, p, it.isMob
				end
			end
		end
	end
	if bestI then
		return bestI, bestP, bestM
	end
	for _, it in ipairs(RT.giftCandidates) do
		local ch, p = it.inst, it.part
		if ch and ch.Parent and p and p.Parent then
			local u = RT.visitedGifts[ch]
			if not u or now >= u then
				local act, vp = World.hasActiveGiftSignal(ch)
				if act and vp then
					local d = (vp.Position - r.Position).Magnitude
					if d < bestD then
						bestD, bestI, bestP, bestM = d, ch, vp, (ch:FindFirstChildOfClass("Humanoid") ~= nil)
					end
				end
			end
		end
	end
	if not bestI then
		World.startGiftScan(false)
	end
	return bestI, bestP, bestM
end

function World.findCandyDrop(maxDist)
	local r = Util.root()
	if not r then
		return nil, nil
	end
	local bestI, bestP, bestD, now = nil, nil, maxDist or 12000, os.clock()
	local _, fastC = World.scanFastGiftSources()
	for _, list in ipairs({fastC, RT.candyCandidates}) do
		for _, it in ipairs(list) do
			local ch, p = it.inst, it.part
			if ch and ch.Parent and p and p.Parent and p.Transparency < 0.95 then
				local u = RT.visitedGifts[ch]
				if not u or now >= u then
					local d = (p.Position - r.Position).Magnitude
					if d < bestD then
						bestD, bestI, bestP = d, ch, p
					end
				end
			end
		end
		if bestI then
			break
		end
	end
	return bestI, bestP
end

function World.dumpGiftDiagnostics()
	local r = Util.root()
	local out = {
		string.format(
			"SEA=%d PlaceId=%d Pos=%s",
			SEA,
			game.PlaceId,
			r and string.format("%.0f,%.0f,%.0f", r.Position.X, r.Position.Y, r.Position.Z) or "?"
		),
	}
	local ef, mobHits = Util.enemies(), {}
	if ef then
		for _, m in ipairs(ef:GetChildren()) do
			if m:IsA("Model") and (isGiftEventMobName(m.Name) or isGiftName(m.Name)) then
				mobHits[#mobHits + 1] = m.Name
			end
		end
	end
	out[#out + 1] = "EventMobs(" .. #mobHits .. "): " .. table.concat(mobHits, ", ")
	local fg, fc = World.scanFastGiftSources(true)
	out[#out + 1] = string.format(
		"FastGifts=%d CachedGifts=%d Candies=%d ScanDone=%.1fs",
		#fg,
		#RT.giftCandidates,
		math.max(#fc, #RT.candyCandidates),
		os.clock() - (RT.scanDoneAt or 0)
	)
	if r then
		local near, checked = {}, 0
		for _, d in ipairs(Svc.WS:GetDescendants()) do
			checked = checked + 1
			if checked > 30000 or #near >= 12 then
				break
			end
			if (d:IsA("Sparkles") or d:IsA("ParticleEmitter") or d:IsA("Highlight")) and d.Enabled then
				local par = d.Parent
				if par and par:IsA("BasePart") and (par.Position - r.Position).Magnitude <= 350 then
					local mdl = (par.Parent and par.Parent:IsA("Model") and par.Parent ~= Svc.WS and par.Parent.Name ~= "Map") and par.Parent or par
					local hrp = mdl:IsA("Model") and mdl:FindFirstChild("HumanoidRootPart")
					local trRoot = (hrp and hrp.Transparency >= 0.95) and "T1" or "T0"
					if math.max(par.Size.X, par.Size.Y, par.Size.Z) <= 20 and mdl.Name ~= lp.Name then
						near[#near + 1] = string.format("%s/%s(%s %s %s)", mdl.Parent and mdl.Parent.Name or "?", mdl.Name, mdl.ClassName, d.ClassName, trRoot)
					end
				end
			end
		end
		out[#out + 1] = "NearSparkle(" .. #near .. "): " .. table.concat(near, " | ")
	end
	local txt = table.concat(out, "\n")
	if ENV.setclipboard then
		pcall(ENV.setclipboard, txt)
	end
	return txt, #fg + #RT.giftCandidates, math.max(#fc, #RT.candyCandidates), #mobHits
end

function World.huntBoss(bossName, stopCheck)
	if not bossName or bossName == "" then
		return false
	end
	local mode = S.bossWeaponMode or "بوكسات"
	local mob = Combat.findMob(bossName)
	if mob then
		Combat.attackMob(mob, nil, stopCheck, mode)
		return true
	end
	local low = bossName:lower()
	for _, m in ipairs(Svc.RS:GetChildren()) do
		if m:IsA("Model") and (Combat.exactMob(m.Name, bossName) or m.Name:lower():find(low, 1, true)) then
			local hrp = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
			local r = Util.root()
			if hrp and r and (r.Position - hrp.Position).Magnitude > 140 then
				Nav.stopHover()
				Nav.goTo(hrp.Position + Vector3.new(0, 20, 0), S.tweenSpeed, stopCheck)
				return true
			end
		end
	end
	local known = DB.Bosses[bossName]
	if typeof(known) == "Vector3" and known.Magnitude > 10 and os.clock() - (RT.bossSpotCheck[bossName] or 0) > 25 then
		RT.bossSpotCheck[bossName] = os.clock()
		local r = Util.root()
		if r and (r.Position - known).Magnitude > 220 then
			Nav.stopHover()
			Nav.goTo(known + Vector3.new(0, 20, 0), S.tweenSpeed, stopCheck)
			return true
		end
	end
	return false
end

function World.nextRaidIsland(fromPos)
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations")
	if not loc then
		return nil
	end
	local best, bn, bd = nil, nil, math.huge
	for _, v in ipairs(loc:GetChildren()) do
		if v:IsA("BasePart") and v.Name:find("Island", 1, true) and not RT.visitedRaidIslands[v.Name] then
			local d = (v.Position - fromPos).Magnitude
			if d > 150 and d < bd then
				bd = d
				best = v.Position + Vector3.new(0, 75, 0)
				bn = v.Name
			end
		end
	end
	if bn then
		RT.visitedRaidIslands[bn] = true
	end
	return best
end

function World.anyHoverActive()
	return S.autoLevel or S.smartMastery or S.autoMasteryFruit or S.autoMasterySword or S.autoMasteryGun
		or S.autoMaterial or S.autoFactory or S.autoPirateRaid or S.autoCakePrince or S.autoBones
		or S.autoBoss or S.autoAllBoss or S.autoElite or S.autoRaid or S.autoNearest
		or S.autoFarmMob or S.autoFarmIsland or S.autoKillIndra or S.doughKingHop or S.autoTyrant
		or S.autoCDK or S.autoTTK or S.autoRengoku or S.autoAccessory or S.autoGun
		or S.autoTrialV4 or S.autoKillLaw or S.autoDungeon or S.autoKrampus or S.autoChristmas
		or S.autoGiftBoxes or S.autoSeaLairs or S.autoSantaDelivery or S.autoChefIngredients
		or S.autoCollectRelics or S.autoMagnetEvent or S.volcano or S.kitsune or S.sukuna
		or S.yinyang or S.mirage
end

function World.stopFarmState()
	Nav.cancelMove()
	Combat.clearActive()
	RT.currentMob = nil
	RT.lastKilledPos = nil
	RT.lockedGift = nil
	RT.lockedGiftPart = nil
	RT.lockedGiftPos = nil
	RT.lockedGiftSince = 0
	RT.lockedGiftGraceUntil = 0
	RT.giftPatrolArrivedAt = 0
	RT.giftPatrolMaxWait = 0
	clearTable(RT.waveSet)
	if not World.anyHoverActive() then
		Nav.stopHover()
	end
end

-- ===================== 11) X Blue UI (Dark-Navy X Icon + Bright Light-Blue Menu) =====================
local UI, UIx = {sync = {}}, {}
do
	local COL = {
		bg = Color3.fromRGB(224, 240, 255),
		side = Color3.fromRGB(198, 226, 255),
		header = Color3.fromRGB(12, 42, 98),
		card = Color3.fromRGB(246, 251, 255),
		card2 = Color3.fromRGB(218, 236, 255),
		accent = Color3.fromRGB(21, 101, 216),
		accent2 = Color3.fromRGB(11, 31, 68),
		border = Color3.fromRGB(140, 186, 240),
		text = Color3.fromRGB(10, 29, 58),
		muted = Color3.fromRGB(52, 84, 128),
		white = Color3.fromRGB(255, 255, 255),
		green = Color3.fromRGB(16, 163, 106),
		off = Color3.fromRGB(166, 196, 230),
		red = Color3.fromRGB(214, 58, 68),
	}
	UI.COL = COL

	local function mk(cls, props, parent)
		local o = Instance.new(cls)
		for k, v in pairs(props) do
			o[k] = v
		end
		if parent then
			o.Parent = parent
		end
		return o
	end

	local function rnr(p, r)
		return mk("UICorner", {CornerRadius = UDim.new(0, r or 9)}, p)
	end

	local function stk(p, col, th, tr)
		return mk("UIStroke", {Color = col or COL.border, Thickness = th or 1, Transparency = tr or 0.15}, p)
	end

	local function regSync(k, fn)
		if not k then
			return
		end
		if not UI.sync[k] then
			UI.sync[k] = {}
		end
		table.insert(UI.sync[k], fn)
	end

	function UI.syncKey(k, v)
		local l = UI.sync[k]
		if l then
			for _, fn in ipairs(l) do
				pcall(fn, v)
			end
		end
	end

	function UI.refreshAll()
		for k, l in pairs(UI.sync) do
			for _, fn in ipairs(l) do
				pcall(fn, S[k])
			end
		end
	end

	local parentGui = Util.getGuiParent()
	pcall(function()
		local old = parentGui and parentGui:FindFirstChild("BFLegendUI")
		if old then
			old:Destroy()
		end
	end)

	local sg = mk("ScreenGui", {
		Name = "BFLegendUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
	})
	if ENV.protectgui then
		pcall(ENV.protectgui, sg)
	end
	sg.Parent = parentGui
	RT.uiRoot = sg

	local rootF = mk("Frame", {
		Size = UDim2.fromOffset(610, 412),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COL.bg,
		BorderSizePixel = 0,
		Active = true,
	}, sg)
	rnr(rootF, 14)
	stk(rootF, COL.accent, 1.8, 0.2)
	local sc = mk("UIScale", {Scale = 1}, rootF)

	local fab = mk("TextButton", {
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(0, 18, 0.26, 0),
		BackgroundColor3 = COL.accent2,
		BorderSizePixel = 0,
		Text = "X",
		Font = Enum.Font.GothamBlack,
		TextSize = 27,
		TextColor3 = COL.white,
		Visible = false,
		Active = true,
		AutoButtonColor = false,
	}, sg)
	rnr(fab, 16)
	stk(fab, Color3.fromRGB(76, 158, 255), 2.4, 0.05)

	function UI.fit()
		local cam = Svc.WS.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local k = math.min((vp.X - 18) / 610, (vp.Y - 18) / 412)
		sc.Scale = math.clamp(math.min(k, 1.1) * S.uiScale, 0.5, 1.35)
	end
	UI.fit()
	if Svc.WS.CurrentCamera then
		Util.connect(Svc.WS.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), UI.fit)
	end

	local function makeDrag(handle, target)
		local drag, stP, stPos, di = false, nil, nil, nil
		handle.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				drag, stP, stPos, di = true, inp.Position, target.Position, inp
			end
		end)
		Util.connect(Svc.UIS.InputChanged, function(inp)
			if drag and inp == di then
				local d = inp.Position - stP
				target.Position = UDim2.new(stPos.X.Scale, stPos.X.Offset + d.X, stPos.Y.Scale, stPos.Y.Offset + d.Y)
			end
		end)
		Util.connect(Svc.UIS.InputEnded, function(inp)
			if drag and inp == di then
				drag, di = false, nil
			end
		end)
	end

	makeDrag(fab, fab)
	function UI.setVisible(v)
		rootF.Visible = v
		fab.Visible = not v
	end
	fab.MouseButton1Click:Connect(function()
		UI.setVisible(true)
	end)
	Util.connect(Svc.UIS.InputBegan, function(inp, gp)
		if not gp and inp.KeyCode == Enum.KeyCode.RightShift then
			UI.setVisible(not rootF.Visible)
		end
	end)

	local head = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = COL.header,
		BorderSizePixel = 0,
	}, rootF)
	rnr(head, 14)
	mk("Frame", {
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 1, -14),
		BackgroundColor3 = COL.header,
		BorderSizePixel = 0,
	}, head)
	makeDrag(head, rootF)

	local badge = mk("TextLabel", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -38, 0.5, -14),
		BackgroundColor3 = COL.accent,
		Text = "X",
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextColor3 = COL.white,
		BorderSizePixel = 0,
	}, head)
	rnr(badge, 8)

	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 88, 0, 2),
		Size = UDim2.new(1, -134, 0, 23),
		Text = "BF LEGEND ULTRA v14.0  •  X BLUE",
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = COL.white,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, head)

	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 88, 0, 24),
		Size = UDim2.new(1, -134, 0, 16),
		Text = string.format("%s  •  %d/15 قدرة  •  البحر %d  •  v31.0.2", ENV.executorKind, ENV.capCount, SEA),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(172, 212, 255),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, head)

	local function hbtn(txt, x, col, fn)
		local b = mk("TextButton", {
			Size = UDim2.fromOffset(28, 28),
			Position = UDim2.new(0, x, 0.5, -14),
			BackgroundColor3 = col,
			BorderSizePixel = 0,
			Text = txt,
			Font = Enum.Font.GothamBlack,
			TextSize = 14,
			TextColor3 = COL.white,
			AutoButtonColor = false,
		}, head)
		rnr(b, 8)
		b.MouseButton1Click:Connect(fn)
		return b
	end
	hbtn("X", 10, COL.accent2, function() UI.setVisible(false) end)
	hbtn("—", 44, Color3.fromRGB(30, 84, 168), function() UI.setVisible(false) end)

	local side = mk("ScrollingFrame", {
		Position = UDim2.new(1, -152, 0, 48),
		Size = UDim2.new(0, 146, 1, -54),
		BackgroundColor3 = COL.side,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COL.accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, rootF)
	rnr(side, 10)
	stk(side, COL.border, 1, 0.25)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
	}, side)
	mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, side)

	local host = mk("Frame", {
		Position = UDim2.new(0, 8, 0, 48),
		Size = UDim2.new(1, -166, 1, -54),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, rootF)

	local tabs, activeTab, picker = {}, nil, nil
	local function nxt(t)
		t.n = t.n + 1
		return t.n
	end

	function UI.tab(name, icon)
		local n = #tabs + 1
		local btn = mk("TextButton", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			Text = (icon and (icon .. "  ") or "") .. name,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = COL.text,
			TextXAlignment = Enum.TextXAlignment.Right,
			AutoButtonColor = false,
			LayoutOrder = n,
		}, side)
		rnr(btn, 8)
		stk(btn, COL.border, 1, 0.5)
		mk("UIPadding", {PaddingRight = UDim.new(0, 8)}, btn)

		local page = mk("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = COL.accent,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
		}, host)
		mk("UIPadding", {
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 6),
		}, page)
		mk("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, page)

		local t = {btn = btn, page = page, n = 0}
		tabs[n] = t
		local function sel()
			if picker then
				picker.Visible = false
			end
			if activeTab then
				activeTab.page.Visible = false
				activeTab.btn.BackgroundColor3 = COL.card
				activeTab.btn.TextColor3 = COL.text
			end
			activeTab = t
			page.Visible = true
			btn.BackgroundColor3 = COL.accent
			btn.TextColor3 = COL.white
		end
		btn.MouseButton1Click:Connect(sel)
		if n == 1 then
			sel()
		end
		return t
	end

	function UI.section(t, text)
		return mk("TextLabel", {
			Size = UDim2.new(1, -4, 0, 24),
			BackgroundTransparency = 1,
			Text = "▎ " .. text,
			Font = Enum.Font.GothamBlack,
			TextSize = 13,
			TextColor3 = COL.header,
			TextXAlignment = Enum.TextXAlignment.Right,
			LayoutOrder = nxt(t),
		}, t.page)
	end

	function UI.cardLabel(t, text, col)
		local r = mk("Frame", {
			Size = UDim2.new(1, -4, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(r, 8)
		stk(r, COL.border, 1, 0.35)
		mk("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}, r)
		return mk("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = col or COL.text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, r)
	end

	UI.label = UI.cardLabel

	function UI.toggle(t, text, state, cb, key)
		local row = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, 38),
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(row, 9)
		stk(row, COL.border, 1, 0.35)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 58, 0, 0),
			Size = UDim2.new(1, -68, 1, 0),
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 12.5,
			TextColor3 = COL.text,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, row)
		local sw = mk("Frame", {
			Position = UDim2.new(0, 10, 0.5, -11),
			Size = UDim2.fromOffset(42, 22),
			BackgroundColor3 = COL.off,
			BorderSizePixel = 0,
		}, row)
		rnr(sw, 11)
		local knob = mk("Frame", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.new(0, 3, 0.5, -8),
			BackgroundColor3 = COL.white,
			BorderSizePixel = 0,
		}, sw)
		rnr(knob, 8)
		local on = state and true or false
		local function paint(inst)
			local ti = TweenInfo.new(inst and 0 or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Svc.Tween:Create(sw, ti, {BackgroundColor3 = on and COL.green or COL.off}):Play()
			Svc.Tween:Create(knob, ti, {Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)}):Play()
		end
		paint(true)
		regSync(key, function(v)
			on = v and true or false
			paint(false)
		end)
		row.MouseButton1Click:Connect(function()
			on = not on
			if key and type(S[key]) == "boolean" then
				S[key] = on
			end
			paint(false)
			if key then
				UI.syncKey(key, on)
			end
			if cb then
				task.spawn(function()
					local ok, err = pcall(cb, on)
					if not ok then
						warn("BFLegend:", err)
					end
				end)
			end
		end)
	end

	function UI.button(t, text, cb)
		local b = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, 35),
			BackgroundColor3 = COL.accent,
			BorderSizePixel = 0,
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 12.5,
			TextColor3 = COL.white,
			AutoButtonColor = false,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(b, 9)
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = COL.header
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = COL.accent
		end)
		b.MouseButton1Click:Connect(function()
			task.spawn(function()
				local ok, err = pcall(cb)
				if not ok then
					warn("BFLegend:", err)
				end
			end)
		end)
		return b
	end

	function UI.slider(t, text, minV, maxV, def, cb, key, scaleF)
		local row = mk("Frame", {
			Size = UDim2.new(1, -4, 0, 50),
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(row, 9)
		stk(row, COL.border, 1, 0.35)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 54, 0, 4),
			Size = UDim2.new(1, -64, 0, 18),
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = COL.text,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, row)
		local vl = mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 10, 0, 4),
			Size = UDim2.fromOffset(48, 18),
			Text = tostring(def),
			Font = Enum.Font.GothamBlack,
			TextSize = 12,
			TextColor3 = COL.accent,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		local bar = mk("Frame", {
			Position = UDim2.new(0, 12, 1, -17),
			Size = UDim2.new(1, -24, 0, 9),
			BackgroundColor3 = COL.off,
			BorderSizePixel = 0,
		}, row)
		rnr(bar, 5)
		local span = maxV - minV
		local fill = mk("Frame", {
			Size = UDim2.new(span > 0 and math.clamp((def - minV) / span, 0, 1) or 0, 0, 1, 0),
			BackgroundColor3 = COL.accent,
			BorderSizePixel = 0,
		}, bar)
		rnr(fill, 5)
		regSync(key, function(val)
			local d = scaleF and math.floor(val * scaleF + 0.5) or val
			fill.Size = UDim2.new(span > 0 and math.clamp((d - minV) / span, 0, 1) or 0, 0, 1, 0)
			vl.Text = tostring(d)
		end)
		local function setX(x)
			local aw = bar.AbsoluteSize.X
			if aw <= 0 then
				return
			end
			local p = math.clamp((x - bar.AbsolutePosition.X) / aw, 0, 1)
			local step = (span < 2 and 0.005) or (span < 20 and 0.05) or 1
			local v = math.clamp(math.floor((minV + p * span) / step + 0.5) * step, minV, maxV)
			v = (step < 1) and tonumber(string.format("%.3f", v)) or math.floor(v + 0.5)
			local snappedP = span > 0 and math.clamp((v - minV) / span, 0, 1) or 0
			fill.Size = UDim2.new(snappedP, 0, 1, 0)
			vl.Text = tostring(v)
			if cb then
				pcall(cb, v)
			end
			if key then
				UI.syncKey(key, scaleF and (v / scaleF) or v)
			end
		end
		local drag, di = false, nil
		bar.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				drag, di = true, inp
				t.page.ScrollingEnabled = false
				setX(inp.Position.X)
			end
		end)
		Util.connect(Svc.UIS.InputChanged, function(inp)
			if drag and inp == di then
				setX(inp.Position.X)
			end
		end)
		Util.connect(Svc.UIS.InputEnded, function(inp)
			if drag and inp == di then
				drag, di = false, nil
				t.page.ScrollingEnabled = true
			end
		end)
	end

	picker = mk("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = COL.side,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 60,
	}, host)
	rnr(picker, 10)
	stk(picker, COL.accent, 1.4, 0.25)

	local pTitle = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
		Text = "اختر",
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		TextColor3 = COL.header,
		ZIndex = 61,
	}, picker)

	local pBack = mk("TextButton", {
		Position = UDim2.new(0, 8, 0, 5),
		Size = UDim2.fromOffset(54, 24),
		BackgroundColor3 = COL.accent2,
		BorderSizePixel = 0,
		Text = "رجوع",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = COL.white,
		AutoButtonColor = false,
		ZIndex = 61,
	}, picker)
	rnr(pBack, 6)

	local pSearch = mk("TextBox", {
		Position = UDim2.new(0, 8, 0, 38),
		Size = UDim2.new(1, -16, 0, 32),
		BackgroundColor3 = COL.card,
		BorderSizePixel = 0,
		PlaceholderText = "🔍 ابحث...",
		Font = Enum.Font.GothamMedium,
		TextSize = 12.5,
		TextColor3 = COL.text,
		PlaceholderColor3 = COL.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		ClearTextOnFocus = false,
		ZIndex = 61,
	}, picker)
	rnr(pSearch, 7)
	stk(pSearch, COL.border, 1, 0.2)

	local pScroll = mk("ScrollingFrame", {
		Position = UDim2.new(0, 8, 0, 76),
		Size = UDim2.new(1, -16, 1, -84),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = COL.accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 61,
	}, picker)
	mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, pScroll)

	local pOpts, pCur, pCb = {}, "", nil
	local function renderP(flt)
		for _, ch in ipairs(pScroll:GetChildren()) do
			if ch:IsA("TextButton") or ch:IsA("TextLabel") then
				ch:Destroy()
			end
		end
		local q, i = (flt or ""):lower(), 0
		for _, opt in ipairs(pOpts) do
			local st = tostring(opt)
			if q == "" or st:lower():find(q, 1, true) then
				i = i + 1
				local isC = (st == tostring(pCur))
				local ob = mk("TextButton", {
					Size = UDim2.new(1, 0, 0, 34),
					BackgroundColor3 = isC and COL.accent or COL.card,
					BorderSizePixel = 0,
					Text = st,
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextColor3 = isC and COL.white or COL.text,
					AutoButtonColor = false,
					LayoutOrder = i,
					ZIndex = 62,
				}, pScroll)
				rnr(ob, 7)
				stk(ob, COL.border, 1, isC and 1 or 0.4)
				ob.MouseButton1Click:Connect(function()
					picker.Visible = false
					if pCb then
						pcall(pCb, opt)
					end
				end)
			end
		end
		if i == 0 then
			mk("TextLabel", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Text = "لا توجد خيارات",
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = COL.muted,
				ZIndex = 62,
			}, pScroll)
		end
	end
	pSearch:GetPropertyChangedSignal("Text"):Connect(function()
		if picker.Visible then
			renderP(pSearch.Text)
		end
	end)
	pBack.MouseButton1Click:Connect(function()
		picker.Visible = false
	end)

	function UI.dropdown(t, text, opts, cur, cb, key)
		local row = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, 38),
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(row, 9)
		stk(row, COL.border, 1, 0.35)
		local lbl = mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 10, 0, 0),
			Size = UDim2.new(1, -20, 1, 0),
			Text = text .. ": " .. tostring(cur ~= "" and cur or "—"),
			Font = Enum.Font.GothamBold,
			TextSize = 12.5,
			TextColor3 = COL.text,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, row)
		local chs, list = cur, opts
		local function setV(v)
			chs = v
			lbl.Text = text .. ": " .. tostring(v ~= "" and v or "—")
		end
		regSync(key, setV)
		row.MouseButton1Click:Connect(function()
			pTitle.Text, pOpts, pCur, pSearch.Text = text, list, chs, ""
			pCb = function(v)
				setV(v)
				if key and S[key] ~= nil then
					S[key] = v
				end
				if cb then
					pcall(cb, v)
				end
				if key then
					UI.syncKey(key, v)
				end
			end
			renderP("")
			picker.Visible = true
		end)
		return {
			set = setV,
			setOptions = function(l)
				list = l
			end,
		}
	end

	function UI.textbox(t, ph, cb)
		local row = mk("Frame", {
			Size = UDim2.new(1, -4, 0, 38),
			BackgroundColor3 = COL.card,
			BorderSizePixel = 0,
			LayoutOrder = nxt(t),
		}, t.page)
		rnr(row, 9)
		stk(row, COL.border, 1, 0.35)
		local box = mk("TextBox", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 58, 0, 0),
			Size = UDim2.new(1, -68, 1, 0),
			PlaceholderText = ph,
			Font = Enum.Font.GothamMedium,
			TextSize = 12.5,
			TextColor3 = COL.text,
			PlaceholderColor3 = COL.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "",
			ClearTextOnFocus = false,
		}, row)
		local go = mk("TextButton", {
			Position = UDim2.new(0, 7, 0, 5),
			Size = UDim2.fromOffset(46, 28),
			BackgroundColor3 = COL.accent,
			BorderSizePixel = 0,
			Text = "نفّذ",
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = COL.white,
			AutoButtonColor = false,
		}, row)
		rnr(go, 7)
		local function sub()
			local v = box.Text
			box.Text = ""
			if cb and v ~= "" then
				task.spawn(function()
					pcall(cb, v)
				end)
			end
		end
		go.MouseButton1Click:Connect(sub)
		box.FocusLost:Connect(function(e)
			if e then
				sub()
			end
		end)
	end
end

local function applyWhite(v)
	S.whiteScreen = v and true or false
	local parent = Util.getGuiParent()
	if not parent or typeof(parent) ~= "Instance" then
		return
	end
	local old = parent:FindFirstChild("BFLWhiteScreen")
	if S.whiteScreen and not old then
		local sg = Instance.new("ScreenGui")
		sg.Name = "BFLWhiteScreen"
		sg.DisplayOrder = 10
		sg.IgnoreGuiInset = true
		if ENV.protectgui then
			pcall(ENV.protectgui, sg)
		end
		sg.Parent = parent
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, 0, 1, 0)
		f.BackgroundColor3 = Color3.fromRGB(224, 240, 255)
		f.BorderSizePixel = 0
		f.Parent = sg
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -40, 0, 60)
		l.Position = UDim2.new(0, 20, 0.5, -30)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextSize = 18
		l.TextColor3 = Color3.fromRGB(12, 42, 98)
		l.Text = "AFK Mode Active..."
		l.Parent = f
		RT.whiteGui, RT.whiteLbl = sg, l
	elseif not S.whiteScreen then
		if RT.whiteGui then
			pcall(function()
				RT.whiteGui:Destroy()
			end)
		end
		if old then
			pcall(function()
				old:Destroy()
			end)
		end
		RT.whiteGui, RT.whiteLbl = nil, nil
	end
end

-- ===================== 12) Tabs Builder =====================
local function buildIslandOptions()
	local l, seen = {}, {}
	for n in pairs(DB.Islands[SEA] or {}) do
		if not seen[n] then
			seen[n] = true
			l[#l + 1] = n
		end
	end
	for _, n in ipairs(DB.ExtraIslands[SEA] or {}) do
		if not seen[n] then
			seen[n] = true
			l[#l + 1] = n
		end
	end
	table.sort(l)
	return l
end

local function buildMobOptions()
	local l, seen = {}, {}
	local ef = Util.enemies()
	if ef then
		for _, m in ipairs(ef:GetChildren()) do
			if m:IsA("Model") and not seen[m.Name] then
				seen[m.Name] = true
				l[#l + 1] = m.Name
			end
		end
	end
	for _, q in ipairs(DB.Quests[SEA] or {}) do
		if not seen[q.mob] then
			seen[q.mob] = true
			l[#l + 1] = q.mob
		end
	end
	table.sort(l)
	return l
end

local function buildBossOptions()
	local l, seen = {}, {}
	local function add(n)
		if n and not seen[n] then
			seen[n] = true
			l[#l + 1] = n
		end
	end
	for k in pairs(DB.Bosses) do
		add(k)
	end
	local ef = Util.enemies()
	if ef then
		for _, m in ipairs(ef:GetChildren()) do
			if Combat.isBoss(m) then
				add(m.Name)
			end
		end
	end
	for _, m in ipairs(Svc.RS:GetChildren()) do
		if Combat.isBoss(m) then
			add(m.Name)
		end
	end
	table.sort(l)
	return l
end

local function buildHomeTab()
	local t = UI.tab("الرئيسية", "🏠")
	UI.section(t, "حالة اللاعب والعالم")
	UIx.status = UI.cardLabel(t, "جارٍ التحميل...", UI.COL.header)
	UIx.world = UI.cardLabel(t, "—", UI.COL.accent)
	UIx.events = UI.cardLabel(t, "—", UI.COL.text)
	UIx.execLbl = UI.cardLabel(t, string.format("المنفّذ: %s | قدرات: %d/15 | الثيم: X Blue", ENV.executorKind, ENV.capCount), UI.COL.muted)
	UI.section(t, "أوامر سريعة")
	UI.toggle(t, "التلفيل الذكي السريع (Auto Level)", S.autoLevel, function(v)
		S.autoLevel = v
		if v then Quest.reset() else World.stopFarmState() end
	end, "autoLevel")
	UI.toggle(t, "تجميع الوحوش (Bring Mobs)", S.bringMobs, function(v) S.bringMobs = v end, "bringMobs")
	UI.toggle(t, "جمع الهدايا الشغّالة (الكاندي — بحر 1/2/3)", S.autoGiftBoxes, function(v)
		S.autoGiftBoxes = v
		if v then
			RT.giftPatrolIdx, RT.giftPatrolArrivedAt, RT.giftPatrolMaxWait = 0, 0, 0
			World.startGiftScan(true)
		else
			World.stopFarmState()
		end
	end, "autoGiftBoxes")
	UI.button(t, "استرداد جميع الأكواد", function()
		local rd = Net.Remotes and Net.Remotes:FindFirstChild("Redeem")
		if rd then
			for _, c in ipairs(DB.Codes) do
				pcall(function() rd:InvokeServer(c) end)
				task.wait(0.05)
			end
			Util.toast("الأكواد", "تم إرسال جميع الأكواد")
		end
	end)
	UI.button(t, "تبديل السيرفر (Server Hop)", function() Nav.serverHop(false) end)
	UI.button(t, "سيرفر قليل اللاعبين", function() Nav.serverHop(true) end)
	UI.button(t, "إعادة الدخول (Rejoin)", function() Svc.TP:Teleport(game.PlaceId, lp) end)
	UI.button(t, "نسخ معرف السيرفر (JobId)", function()
		if ENV.setclipboard then
			pcall(ENV.setclipboard, tostring(game.JobId))
			Util.toast("تم", "نُسخ JobId")
		end
	end)
end

local function buildFarmTab()
	local t = UI.tab("التلفيل", "⚔️")
	UI.section(t, "التلفيل الذكي (Lv 1–3000)")
	UI.toggle(t, "تفعيل التلفيل التلقائي (Auto Level)", S.autoLevel, function(v)
		S.autoLevel = v
		if v then Quest.reset() else World.stopFarmState() end
	end, "autoLevel")
	UIx.questLbl = UI.cardLabel(t, "المهمة الحالية: —", UI.COL.accent)
	UI.dropdown(t, "وضعية الوقوف", {"فوق الوحش", "تحت الوحش", "خلف الوحش"}, S.farmMode, function(v) S.farmMode = v end, "farmMode")
	UI.slider(t, "ارتفاع التثبيت الآمن", 8, 28, S.farmHeight, function(v) S.farmHeight = v end, "farmHeight")
	UI.toggle(t, "تجميع الوحوش (ON=جمع | OFF=واحد واحد)", S.bringMobs, function(v) S.bringMobs = v end, "bringMobs")
	UI.toggle(t, "تحقق ملكية الشبكة للتجميع", S.verifiedBring, function(v) S.verifiedBring = v end, "verifiedBring")
	UI.slider(t, "مدى التجميع", 100, 350, S.bringRadius, function(v) S.bringRadius = v end, "bringRadius")

	UI.section(t, "الضرب السريع والهالة")
	UI.toggle(t, "ضرب خارق فائق السرعة (Fast Attack)", S.fastAttack, function(v) S.fastAttack = v end, "fastAttack")
	UI.toggle(t, "ضرب جميع البوتات (Multi-Hit All)", S.hitAllMobs, function(v) S.hitAllMobs = v end, "hitAllMobs")
	UI.slider(t, "سرعة الضرب (ثانية)", 0.01, 0.5, S.fastDelay, function(v) S.fastDelay = v end, "fastDelay")
	UI.toggle(t, "هالة القتل (Kill Aura)", S.killAura, function(v) S.killAura = v end, "killAura")
	UI.slider(t, "مدى الهالة", 10, 95, S.auraRadius, function(v) S.auraRadius = v end, "auraRadius")
	UI.toggle(t, "توقع الهالة", S.auraPrediction, function(v) S.auraPrediction = v end, "auraPrediction")

	UI.section(t, "سلاح القتل والهاكي (موحد ومستقر)")
	UI.dropdown(t, "سلاح قتل الفارم والتلفيل", DB.CombatModes, S.farmWeaponMode, function(v)
		S.farmWeaponMode = v
		RT.modeFinishing = false
		RT.equippedMode = ""
		RT.fruitProbeMob = nil
		RT.fruitNeedsTap = false
	end, "farmWeaponMode")
	UI.slider(t, "دم البوت للتحويل للفاكهة (وضع فاكهة) %", 5, 70, S.masteryHealthPct, function(v) S.masteryHealthPct = v end, "masteryHealthPct")
	UI.button(t, "تشخيص القتال والفاكهة كلك + نسخ", function()
		Util.toast("تشخيص القتال (نُسخ)", Combat.diagFruit())
	end)
	UI.toggle(t, "تجهيز تلقائي", S.autoEquip, function(v) S.autoEquip = v end, "autoEquip")
	UIx.weaponDrop = UI.dropdown(t, "سلاح مخصص (مع بوكسات)", {"auto"}, S.weapon, function(v)
		S.weapon = v
		RT.equippedMode = ""
	end, "weapon")
	UI.toggle(t, "هاكي التسلح (Buso)", S.autoHaki, function(v) S.autoHaki = v end, "autoHaki")
	UI.toggle(t, "هاكي الملاحظة (Ken)", S.autoKen, function(v) S.autoKen = v end, "autoKen")
	UI.toggle(t, "قدرة العرق V3", S.autoRaceV3, function(v) S.autoRaceV3 = v end, "autoRaceV3")
	UI.toggle(t, "تحول العرق V4", S.autoRaceV4, function(v) S.autoRaceV4 = v end, "autoRaceV4")

	UI.section(t, "فارم متقدم وموارد")
	UI.toggle(t, "أقرب وحش تلقائياً", S.autoNearest, function(v)
		S.autoNearest = v
		if not v then World.stopFarmState() end
	end, "autoNearest")
	UIx.mobDrop = UI.dropdown(t, "وحش محدد", buildMobOptions(), S.farmMob, function(v) S.farmMob = v end, "farmMob")
	UI.toggle(t, "فارم الوحش المحدد", S.autoFarmMob, function(v)
		S.autoFarmMob = v
		if not v then World.stopFarmState() end
	end, "autoFarmMob")
	UI.button(t, "تحديث قائمة الوحوش", function() UIx.mobDrop.setOptions(buildMobOptions()) end)
	UI.dropdown(t, "جزيرة الفارم", buildIslandOptions(), S.farmIsland, function(v) S.farmIsland = v end, "farmIsland")
	UI.toggle(t, "فارم الجزيرة المحددة", S.autoFarmIsland, function(v)
		S.autoFarmIsland = v
		if not v then World.stopFarmState() end
	end, "autoFarmIsland")
	local matOpts = {}
	for _, m in ipairs(DB.Materials[SEA] or {}) do
		matOpts[#matOpts + 1] = m.name
	end
	S.material = matOpts[1] or ""
	UIx.matDrop = UI.dropdown(t, "المادة", matOpts, S.material, function(v) S.material = v end, "material")
	UI.toggle(t, "فارم المادة المحددة", S.autoMaterial, function(v)
		S.autoMaterial = v
		if not v then World.stopFarmState() end
	end, "autoMaterial")
	UI.toggle(t, "جمع الصناديق (طيران)", S.autoChest, function(v)
		S.autoChest = v
		if not v then Nav.cancelMove() end
	end, "autoChest")
	UI.toggle(t, "جمع الصناديق (ذكي مباشر)", S.autoChestTP, function(v) S.autoChestTP = v end, "autoChestTP")
	UI.toggle(t, "جمع التوت (Auto Berry)", S.autoBerry, function(v)
		S.autoBerry = v
		if not v then Nav.cancelMove() end
	end, "autoBerry")
	UI.toggle(t, "جمع التوت + تبديل سيرفر", S.berryHop, function(v) S.berryHop = v end, "berryHop")
	if SEA == 2 then
		UI.toggle(t, "فارم المصنع (Factory)", S.autoFactory, function(v)
			S.autoFactory = v
			if not v then World.stopFarmState() end
		end, "autoFactory")
	end
	if SEA == 3 then
		UI.toggle(t, "غارة القراصنة (Pirate Raid)", S.autoPirateRaid, function(v)
			S.autoPirateRaid = v
			if not v then World.stopFarmState() end
		end, "autoPirateRaid")
		UI.toggle(t, "كيك برنس (Cake Prince)", S.autoCakePrince, function(v)
			S.autoCakePrince = v
			if not v then World.stopFarmState() end
		end, "autoCakePrince")
		UI.toggle(t, "فارم العظام (Haunted Bones)", S.autoBones, function(v)
			S.autoBones = v
			if not v then World.stopFarmState() end
		end, "autoBones")
	end
end

local function buildMasteryTab()
	local t = UI.tab("الماستري", "📈")
	UI.section(t, "دمج بالبوكس ثم القتل بالسلاح المحدد")
	UI.toggle(t, "تفعيل الماستري الذكي", S.smartMastery, function(v)
		S.smartMastery = v
		if not v then World.stopFarmState() end
	end, "smartMastery")
	UI.dropdown(t, "القتل النهائي بـ", {"الفاكهة (سكلات)", "السيف (ضرب + سكلات)", "السيف (ضرب فقط)", "السلاح الناري"}, S.masteryFinisher, function(v) S.masteryFinisher = v end, "masteryFinisher")
	UI.dropdown(t, "مصدر الوحوش", {"وحش المهمة (Auto Quest)", "أقرب وحش", "الوحش المحدد"}, S.masterySource, function(v) S.masterySource = v end, "masterySource")
	UI.slider(t, "نسبة الدم للتوقف عن البوكس %", 5, 70, S.masteryHealthPct, function(v) S.masteryHealthPct = v end, "masteryHealthPct")
	UI.slider(t, "فاصل المهارات (ثانية)", 0.18, 1.50, S.skillDelay, function(v) S.skillDelay = v end, "skillDelay")
	UI.section(t, "سكلات الإنهاء")
	UI.toggle(t, "مهارة Z", S.masteryZ, function(v) S.masteryZ = v end, "masteryZ")
	UI.toggle(t, "مهارة X", S.masteryX, function(v) S.masteryX = v end, "masteryX")
	UI.toggle(t, "مهارة C", S.masteryC, function(v) S.masteryC = v end, "masteryC")
	UI.toggle(t, "مهارة V", S.masteryV, function(v) S.masteryV = v end, "masteryV")
	UI.toggle(t, "مهارة F", S.masteryF, function(v) S.masteryF = v end, "masteryF")
	UI.toggle(t, "ماستري الفاكهة تلقائياً", S.autoMasteryFruit, function(v)
		S.autoMasteryFruit = v
		if v then
			S.autoMasterySword, S.autoMasteryGun, S.masteryFinisher = false, false, "الفاكهة (سكلات)"
			UI.syncKey("autoMasterySword", false)
			UI.syncKey("autoMasteryGun", false)
			UI.syncKey("masteryFinisher", S.masteryFinisher)
		else
			World.stopFarmState()
		end
	end, "autoMasteryFruit")
	UI.toggle(t, "ماستري السيوف تلقائياً", S.autoMasterySword, function(v)
		S.autoMasterySword = v
		if v then
			S.autoMasteryFruit, S.autoMasteryGun, S.masteryFinisher = false, false, "السيف (ضرب + سكلات)"
			UI.syncKey("autoMasteryFruit", false)
			UI.syncKey("autoMasteryGun", false)
			UI.syncKey("masteryFinisher", S.masteryFinisher)
		else
			World.stopFarmState()
		end
	end, "autoMasterySword")
	UI.toggle(t, "ماستري السلاح الناري تلقائياً", S.autoMasteryGun, function(v)
		S.autoMasteryGun = v
		if v then
			S.autoMasteryFruit, S.autoMasterySword, S.masteryFinisher = false, false, "السلاح الناري"
			UI.syncKey("autoMasteryFruit", false)
			UI.syncKey("autoMasterySword", false)
			UI.syncKey("masteryFinisher", S.masteryFinisher)
		else
			World.stopFarmState()
		end
	end, "autoMasteryGun")
end

local function buildBossTab()
	local t = UI.tab("البوسات", "👹")
	UI.section(t, "سلاح قتل البوسات")
	UI.dropdown(t, "سلاح قتل البوسات", DB.CombatModes, S.bossWeaponMode, function(v)
		S.bossWeaponMode = v
		RT.modeFinishing = false
		RT.equippedMode = ""
		RT.fruitProbeMob = nil
		RT.fruitNeedsTap = false
	end, "bossWeaponMode")
	UIx.bossDrop = UI.dropdown(t, "اختر البوس", buildBossOptions(), S.boss, function(v) S.boss = v end, "boss")
	UI.button(t, "تحديث قائمة البوسات", function() UIx.bossDrop.setOptions(buildBossOptions()) end)
	UI.toggle(t, "فارم البوس المحدد", S.autoBoss, function(v)
		S.autoBoss = v
		if not v then World.stopFarmState() end
	end, "autoBoss")
	UI.toggle(t, "فارم كل البوسات", S.autoAllBoss, function(v)
		S.autoAllBoss = v
		if not v then World.stopFarmState() end
	end, "autoAllBoss")
	UI.toggle(t, "صائد النخبة (Elite Hunter)", S.autoElite, function(v)
		S.autoElite = v
		if not v then World.stopFarmState() end
	end, "autoElite")
	UI.toggle(t, "Elite Hunter + تبديل سيرفر", S.eliteHop, function(v) S.eliteHop = v end, "eliteHop")
	UI.button(t, "فحص تقدم Elite Hunter", function()
		Util.toast("Elite", tostring(Net.comm("EliteHunter", "Progress")))
	end)
	UI.section(t, "بوسات خاصة")
	UI.toggle(t, "استدعاء ريب إندرا", S.autoIndra, function(v) S.autoIndra = v end, "autoIndra")
	UI.toggle(t, "قتل ريب إندرا", S.autoKillIndra, function(v)
		S.autoKillIndra = v
		if not v then World.stopFarmState() end
	end, "autoKillIndra")
	UI.toggle(t, "استدعاء كيك برنس", S.autoSummonCakePrince, function(v) S.autoSummonCakePrince = v end, "autoSummonCakePrince")
	UI.toggle(t, "دوو كينج + تبديل سيرفر", S.doughKingHop, function(v) S.doughKingHop = v end, "doughKingHop")
	UI.toggle(t, "استدعاء طاغية السماوات", S.autoSummonTyrant, function(v) S.autoSummonTyrant = v end, "autoSummonTyrant")
	UI.toggle(t, "قتل طاغية السماوات", S.autoTyrant, function(v)
		S.autoTyrant = v
		if not v then World.stopFarmState() end
	end, "autoTyrant")
	UI.toggle(t, "قبول مهمة العظام", S.acceptBoneQuest, function(v) S.acceptBoneQuest = v end, "acceptBoneQuest")
	UI.toggle(t, "تدوير العظام عشوائياً", S.autoRandomBone, function(v) S.autoRandomBone = v end, "autoRandomBone")
	UI.toggle(t, "قبول مهمة البوس", S.bossAcceptQuest, function(v) S.bossAcceptQuest = v end, "bossAcceptQuest")
end

local function buildFruitTab()
	local t = UI.tab("الفواكه", "🍇")
	UI.toggle(t, "جامع الفواكه (انتقال ذكي)", S.autoFruitTP, function(v)
		S.autoFruitTP = v
		if v then S.autoFruitFly = false; UI.syncKey("autoFruitFly", false) end
	end, "autoFruitTP")
	UI.toggle(t, "جامع الفواكه (طيران)", S.autoFruitFly, function(v)
		S.autoFruitFly = v
		if v then S.autoFruitTP = false; UI.syncKey("autoFruitTP", false) else Nav.cancelMove() end
	end, "autoFruitFly")
	UI.button(t, "التقاط أقرب فاكهة الآن", function()
		local f, h = World.nearestFruit()
		if f and h then
			if Nav.goTo(h.Position + Vector3.new(0, 3, 0), S.tweenSpeed) then
				Nav.touch(h, true)
			end
		else
			Util.toast("الفواكه", "لا توجد فواكه حالياً")
		end
	end)
	UI.toggle(t, "تخزين الفواكه تلقائياً", S.autoStoreFruit, function(v) S.autoStoreFruit = v end, "autoStoreFruit")
	UI.button(t, "شراء فاكهة عشوائية", function()
		Util.toast("Gacha", tostring(Net.comm("Cousin", "Buy") or "تم"))
	end)
	UI.toggle(t, "شراء عشوائي تلقائي", S.autoRandomFruit, function(v) S.autoRandomFruit = v end, "autoRandomFruit")
	UI.dropdown(t, "اختر الفاكهة", DB.Fruits, S.fruitTarget, function(v) S.fruitTarget = v end, "fruitTarget")
	UI.toggle(t, "صائد الفاكهة (طيران)", S.fruitSniper, function(v)
		S.fruitSniper = v
		if v then S.fruitSniperTP = false; UI.syncKey("fruitSniperTP", false) end
	end, "fruitSniper")
	UI.toggle(t, "صائد الفاكهة (ذكي مباشر)", S.fruitSniperTP, function(v)
		S.fruitSniperTP = v
		if v then S.fruitSniper = false; UI.syncKey("fruitSniper", false) end
	end, "fruitSniperTP")
end

local function buildEventTab()
	local t = UI.tab("الأحداث", "🎁")
	UI.section(t, "جمع الكاندي والهدايا الشغّالة (بحر 1/2/3)")
	UI.toggle(t, "جمع الهدايا الشغّالة فقط (لمعان + بوتاتها)", S.autoGiftBoxes, function(v)
		S.autoGiftBoxes = v
		if v then
			RT.giftPatrolIdx, RT.giftPatrolArrivedAt, RT.giftPatrolMaxWait = 0, 0, 0
			World.startGiftScan(true)
		else
			World.stopFarmState()
		end
	end, "autoGiftBoxes")
	UI.toggle(t, "تنقّل ذكي بين جزر البحر الحالي", S.giftIslandPatrol, function(v) S.giftIslandPatrol = v end, "giftIslandPatrol")
	UI.toggle(t, "فارم الكريسماس (أعداء + هدايا + Krampus)", S.autoChristmas, function(v)
		S.autoChristmas = v
		if not v then World.stopFarmState() end
	end, "autoChristmas")
	UI.button(t, "فحص الهدايا/الكاندي حولي + نسخ", function()
		World.startGiftScan(true)
		local _, gc, cc, mc = World.dumpGiftDiagnostics()
		Util.toast("فحص الهدايا (نُسخ)", string.format("هدايا:%d | بوتات:%d | كاندي:%d | بحر %d", gc, mc, cc, SEA))
	end)
	UI.toggle(t, "توصيل هدايا سانتا", S.autoSantaDelivery, function(v) S.autoSantaDelivery = v end, "autoSantaDelivery")
	UI.toggle(t, "بوس كرامبوس (Krampus)", S.autoKrampus, function(v)
		S.autoKrampus = v
		if not v then World.stopFarmState() end
	end, "autoKrampus")
	UI.toggle(t, "دائرة الهدايا المجانية (North Pole)", S.autoPresentDrop, function(v) S.autoPresentDrop = v end, "autoPresentDrop")
	UI.toggle(t, "تدوير Winter Gacha", S.autoWinterGacha, function(v) S.autoWinterGacha = v end, "autoWinterGacha")
	UI.section(t, "أحداث أخرى")
	UI.toggle(t, "فارم Sea Lairs", S.autoSeaLairs, function(v)
		S.autoSeaLairs = v
		if not v then World.stopFarmState() end
	end, "autoSeaLairs")
	UI.toggle(t, "جمع Relics و Fruit Shards", S.autoCollectRelics, function(v) S.autoCollectRelics = v end, "autoCollectRelics")
	UI.toggle(t, "جمع مكونات الشيف", S.autoChefIngredients, function(v) S.autoChefIngredients = v end, "autoChefIngredients")
	UI.toggle(t, "حدث المغناطيس ([Magnetized])", S.autoMagnetEvent, function(v)
		S.autoMagnetEvent = v
		if not v then World.stopFarmState() end
	end, "autoMagnetEvent")
	UI.toggle(t, "هجوم البركان", S.volcano, function(v)
		S.volcano = v
		if not v then World.stopFarmState() end
	end, "volcano")
	UI.toggle(t, "جمع عظام الديناصور", S.dinoBones, function(v) S.dinoBones = v end, "dinoBones")
	UI.toggle(t, "جمع بيض التنين", S.dragonEggs, function(v) S.dragonEggs = v end, "dragonEggs")
	UI.toggle(t, "كيتسوني (Kitsune)", S.kitsune, function(v)
		S.kitsune = v
		if not v then World.stopFarmState() end
	end, "kitsune")
	UI.toggle(t, "سوكونا (Sukuna)", S.sukuna, function(v)
		S.sukuna = v
		if not v then World.stopFarmState() end
	end, "sukuna")
	UI.toggle(t, "يين يانغ (YinYang)", S.yinyang, function(v)
		S.yinyang = v
		if not v then World.stopFarmState() end
	end, "yinyang")
	UI.toggle(t, "جزيرة السراب (Mirage)", S.mirage, function(v)
		S.mirage = v
		if not v then World.stopFarmState() end
	end, "mirage")
end

local function buildSeaAndRaidsTab()
	local t = UI.tab("البحر والغارات", "🌊")
	UI.toggle(t, "هجوم وحوش البحر", S.seaAttack, function(v) S.seaAttack = v end, "seaAttack")
	UI.toggle(t, "هجوم القرش", S.autoShark, function(v) S.autoShark = v end, "autoShark")
	UI.toggle(t, "ركوب أقرب قارب تلقائياً", S.pressF, function(v) S.pressF = v end, "pressF")
	UI.toggle(t, "ضغط W تلقائي", S.autoPressW, function(v) S.autoPressW = v end, "autoPressW")
	UI.toggle(t, "إبحار تلقائي", S.autoSail, function(v) S.autoSail = v end, "autoSail")
	UI.slider(t, "سرعة القارب", 100, 450, S.shipSpeed, function(v) S.shipSpeed = v end, "shipSpeed")
	UI.toggle(t, "No Clip للقارب", S.shipNoclip, function(v) S.shipNoclip = v end, "shipNoclip")
	UI.dropdown(t, "منطقة البحر", DB.SeaZones, S.seaZone, function(v) S.seaZone = v end, "seaZone")
	UI.toggle(t, "شراء قارب تلقائياً", S.autoBuyBoat, function(v) S.autoBuyBoat = v end, "autoBuyBoat")
	UI.section(t, "الغارات (Raids) & Law")
	UI.dropdown(t, "شريحة الغارة", DB.RaidChips, S.raidChip, function(v) S.raidChip = v end, "raidChip")
	UI.toggle(t, "شراء شريحة", S.autoBuyChip, function(v) S.autoBuyChip = v end, "autoBuyChip")
	UI.toggle(t, "بدء الغارة", S.autoStartRaid, function(v) S.autoStartRaid = v end, "autoStartRaid")
	UI.toggle(t, "أخذ فاكهة الغارة", S.raidGetFruit, function(v) S.raidGetFruit = v end, "raidGetFruit")
	UI.toggle(t, "إكمال الغارة تلقائياً", S.autoRaid, function(v)
		S.autoRaid = v
		if not v then World.stopFarmState() end
	end, "autoRaid")
	UI.toggle(t, "الجزيرة التالية تلقائياً", S.autoNextIsland, function(v) S.autoNextIsland = v end, "autoNextIsland")
	UI.toggle(t, "إيقاظ الفاكهة تلقائياً", S.autoAwaken, function(v) S.autoAwaken = v end, "autoAwaken")
	UI.toggle(t, "شراء شريحة Law", S.autoStartLaw, function(v) S.autoStartLaw = v end, "autoStartLaw")
	UI.toggle(t, "قتل Law تلقائياً", S.autoKillLaw, function(v)
		S.autoKillLaw = v
		if not v then World.stopFarmState() end
	end, "autoKillLaw")
	UI.toggle(t, "إكمال الدانجون تلقائياً", S.autoDungeon, function(v)
		S.autoDungeon = v
		if not v then World.stopFarmState() end
	end, "autoDungeon")
end

local function buildItemsTab()
	local t = UI.tab("الأغراض", "🎒")
	UI.toggle(t, "سيف رينجوكو", S.autoRengoku, function(v) S.autoRengoku = v; if not v then World.stopFarmState() end end, "autoRengoku")
	UI.toggle(t, "سيف CDK", S.autoCDK, function(v) S.autoCDK = v; if not v then World.stopFarmState() end end, "autoCDK")
	UI.toggle(t, "سيف TTK", S.autoTTK, function(v) S.autoTTK = v; if not v then World.stopFarmState() end end, "autoTTK")
	UI.dropdown(t, "إكسسوار", DB.Accessories, S.accessory, function(v) S.accessory = v end, "accessory")
	UI.toggle(t, "فارم الإكسسوار", S.autoAccessory, function(v) S.autoAccessory = v; if not v then World.stopFarmState() end end, "autoAccessory")
	UI.dropdown(t, "سلاح ناري", DB.Guns, S.gun, function(v) S.gun = v end, "gun")
	UI.toggle(t, "فارم السلاح الناري", S.autoGun, function(v) S.autoGun = v; if not v then World.stopFarmState() end end, "autoGun")
	UI.section(t, "العرق والنقاط")
	UI.toggle(t, "إكمال Race V2", S.autoRaceV2, function(v) S.autoRaceV2 = v end, "autoRaceV2")
	UI.toggle(t, "إكمال Trial V4", S.autoTrialV4, function(v) S.autoTrialV4 = v; if not v then World.stopFarmState() end end, "autoTrialV4")
	UI.toggle(t, "سحب الرافعة", S.autoPullLever, function(v) S.autoPullLever = v end, "autoPullLever")
	UI.dropdown(t, "النقاط (Stats)", DB.Stats, S.statName, function(v) S.statName = v end, "statName")
	UI.slider(t, "الكمية", 1, 100, S.statAmount, function(v) S.statAmount = v end, "statAmount")
	UI.toggle(t, "توزيع النقاط تلقائياً", S.autoStats, function(v) S.autoStats = v end, "autoStats")
	UI.section(t, "الصيد (Fishing)")
	UI.dropdown(t, "صنارة الصيد", DB.Rods, S.fishRod, function(v) S.fishRod = v end, "fishRod")
	UI.dropdown(t, "الطُعم", DB.Baits, S.fishBait, function(v) S.fishBait = v end, "fishBait")
	UI.toggle(t, "شراء صنارة الصيد المحددة", S.autoBuyRod, function(v) S.autoBuyRod = v end, "autoBuyRod")
	UI.toggle(t, "صيد تلقائي", S.autoFishing, function(v) S.autoFishing = v end, "autoFishing")
	UI.toggle(t, "سحب السمكة", S.autoCatch, function(v) S.autoCatch = v end, "autoCatch")
	UI.toggle(t, "بيع السمك", S.autoSellFish, function(v) S.autoSellFish = v end, "autoSellFish")
	UI.toggle(t, "تسليم مهام الصيد تلقائياً", S.autoCompleteFishQuest, function(v) S.autoCompleteFishQuest = v end, "autoCompleteFishQuest")
end

local function buildTeleportTab()
	local t = UI.tab("الانتقال", "🗺️")
	UI.section(t, "الجزر والـ NPCs")
	UIx.islDrop = UI.dropdown(t, "اختر الجزيرة", buildIslandOptions(), S.tpIsland, function(v) S.tpIsland = v end, "tpIsland")
	UI.button(t, "انتقال إلى الجزيرة", function()
		local p = Nav.islandPos(S.tpIsland)
		if p then Nav.goTo(p, S.tweenSpeed) else Util.toast("الانتقال", "اختر جزيرة") end
	end)
	local function npcList()
		local l, seen = {}, {}
		for k in pairs(DB.NPCs[SEA] or {}) do
			if not seen[k] then seen[k] = true; l[#l + 1] = k end
		end
		local nf = Svc.WS:FindFirstChild("NPCs")
		if nf then
			for _, m in ipairs(nf:GetChildren()) do
				if m:IsA("Model") and not seen[m.Name] then
					seen[m.Name] = true
					l[#l + 1] = m.Name
				end
			end
		end
		table.sort(l)
		return l
	end
	UIx.npcDrop = UI.dropdown(t, "اختر NPC", npcList(), S.tpNpc, function(v) S.tpNpc = v end, "tpNpc")
	UI.button(t, "انتقال إلى NPC", function()
		local p = Nav.npcPos(S.tpNpc)
		if p then Nav.goTo(p, S.tweenSpeed) else Util.toast("الانتقال", "اختر NPC") end
	end)
	UI.button(t, "البحر الأول (Sea 1)", function() Net.comm("TravelMain") end)
	UI.button(t, "البحر الثاني (Sea 2)", function() Net.comm("TravelDressrosa") end)
	UI.button(t, "البحر الثالث (Sea 3)", function() Net.comm("TravelZou") end)
	UI.section(t, "الحركة واللاعب")
	UI.slider(t, "سرعة الانتقال الآمن", 100, 350, S.tweenSpeed, function(v) S.tweenSpeed = v end, "tweenSpeed")
	UI.toggle(t, "استخدام البوابات تلقائياً", S.usePortals, function(v) S.usePortals = v end, "usePortals")
	UI.slider(t, "سرعة المشي", 16, 120, S.walkSpeed, function(v) S.walkSpeed = v end, "walkSpeed")
	UI.slider(t, "قوة القفز", 50, 200, S.jumpPower, function(v) S.jumpPower = v end, "jumpPower")
	UI.toggle(t, "طيران حر (Fly)", S.fly, function(v) S.fly = v; if not v then Nav.stopFly() end end, "fly")
	UI.slider(t, "سرعة الطيران", 40, 250, S.flySpeed, function(v) S.flySpeed = v end, "flySpeed")
	UI.toggle(t, "Noclip", S.noclip, function(v)
		S.noclip = v
		if not v and not World.anyHoverActive() then Nav.restoreCollisions() end
	end, "noclip")
	UI.toggle(t, "قفز لا نهائي", S.infJump, function(v) S.infJump = v end, "infJump")
	UI.toggle(t, "المشي على الماء", S.walkOnWater, function(v) S.walkOnWater = v end, "walkOnWater")
	local function plList()
		local l = {}
		for _, p in ipairs(Svc.Players:GetPlayers()) do
			if p ~= lp then l[#l + 1] = p.Name end
		end
		table.sort(l)
		return l
	end
	UIx.pDrop = UI.dropdown(t, "لاعب", plList(), S.tpPlayer, function(v) S.tpPlayer = v end, "tpPlayer")
	UI.button(t, "انتقال إلى اللاعب المحدد", function()
		local p = S.tpPlayer ~= "" and Svc.Players:FindFirstChild(S.tpPlayer) or nil
		local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then Nav.goTo(hrp.Position + Vector3.new(0, 5, 0), S.tweenSpeed) else Util.toast("الانتقال", "اختر لاعباً متواجداً") end
	end)
	UI.button(t, "تحديث اللاعبين", function() UIx.pDrop.setOptions(plList()) end)
	UI.toggle(t, "مهاجمة اللاعب المحدد", S.attackPlayer, function(v) S.attackPlayer = v end, "attackPlayer")
end

local function buildEspTab()
	local t = UI.tab("الإسب", "👁️")
	UI.slider(t, "مدى ESP", 200, 5000, S.espRange, function(v) S.espRange = v end, "espRange")
	UI.toggle(t, "اللاعبون", S.espPlayers, function(v) S.espPlayers = v end, "espPlayers")
	UI.toggle(t, "الوحوش", S.espEnemies, function(v) S.espEnemies = v end, "espEnemies")
	UI.toggle(t, "البوسات", S.espBoss, function(v) S.espBoss = v end, "espBoss")
	UI.toggle(t, "الفواكه", S.espFruits, function(v) S.espFruits = v end, "espFruits")
	UI.toggle(t, "الصناديق", S.espChest, function(v) S.espChest = v end, "espChest")
	UI.toggle(t, "هدايا الكاندي الشغّالة", S.espGifts, function(v) S.espGifts = v end, "espGifts")
	UI.toggle(t, "التوت (Berries)", S.espBerries, function(v) S.espBerries = v end, "espBerries")
	UI.toggle(t, "الزهور (Race V2 Flowers)", S.espFlowers, function(v) S.espFlowers = v end, "espFlowers")
	UI.toggle(t, "جزيرة السراب والترس الأزرق (Mirage & Gear)", S.espMirage, function(v) S.espMirage = v; S.espGear = v; UI.syncKey("espGear", v) end, "espMirage")
	UI.toggle(t, "الترس الأزرق فقط (Blue Gear)", S.espGear, function(v) S.espGear = v end, "espGear")
	UI.toggle(t, "Sea Lairs", S.espSeaLairs, function(v) S.espSeaLairs = v end, "espSeaLairs")
	UI.toggle(t, "بائعو السيوف والفواكه (Dealers)", S.espDealer, function(v) S.espDealer = v end, "espDealer")
	UI.toggle(t, "NPCs", S.espNpcs, function(v) S.espNpcs = v end, "espNpcs")
	UI.toggle(t, "الجزر", S.espIsland, function(v) S.espIsland = v end, "espIsland")
	UI.toggle(t, "وحوش البحر", S.espSea, function(v) S.espSea = v end, "espSea")
end

local function buildSettingsTab()
	local t = UI.tab("الإعدادات", "⚙️")
	UI.slider(t, "حجم الواجهة %", 60, 125, math.floor(S.uiScale * 100), function(v)
		S.uiScale = v / 100
		UI.fit()
	end, "uiScale", 100)
	UI.slider(t, "حد الفريمات (FPS)", 15, 240, S.fpsCap, function(v)
		S.fpsCap = v
		if ENV.setfpscap then pcall(ENV.setfpscap, v) end
	end, "fpsCap")
	UI.toggle(t, "Codex Aim Hook", S.codexAimHook, function(v)
		S.codexAimHook = v
		if v then Combat.installCodexAimHook() end
	end, "codexAimHook")
	UI.toggle(t, "إخفاء الواجهة المحمية (gethui)", S.useHiddenUI, function(v)
		S.useHiddenUI = v
		local p = Util.getGuiParent()
		if p and RT.uiRoot then pcall(function() RT.uiRoot.Parent = p end) end
	end, "useHiddenUI")
	UI.toggle(t, "إزالة المؤثرات لتسريع الفريمات", S.removeVFX, function(v)
		S.removeVFX = v
		Util.applyRemoveVFX(v)
	end, "removeVFX")
	UI.toggle(t, "حفظ الإعدادات تلقائياً", S.autoSaveCfg, function(v) S.autoSaveCfg = v end, "autoSaveCfg")
	UI.toggle(t, "شاشة AFK", S.whiteScreen, function(v) applyWhite(v) end, "whiteScreen")
	UI.toggle(t, "Anti-AFK", S.antiAfk, function(v)
		S.antiAfk = v
		Util.applyAntiAfk(v)
	end, "antiAfk")
	UI.toggle(t, "تبديل سيرفر دوري تلقائياً", S.autoHop, function(v) S.autoHop = v end, "autoHop")
	UI.slider(t, "مهلة تبديل السيرفر (ثانية)", 20, 600, S.hopDelay, function(v) S.hopDelay = v end, "hopDelay")
	UI.toggle(t, "إعادة دخول تلقائية عند الانقطاع", S.autoRejoinKick, function(v) S.autoRejoinKick = v end, "autoRejoinKick")
	UI.toggle(t, "الوضع الآمن (إيقاف FastHit)", S.safeMode, function(v) S.safeMode = v end, "safeMode")
	UI.toggle(t, "إخفاء الإشعارات", S.disableNotify, function(v) S.disableNotify = v end, "disableNotify")
	UI.button(t, "حفظ الإعدادات الآن", function()
		Util.toast("الإعدادات", Util.saveConfig() and "تم الحفظ ✅" or "غير مدعوم في المنفّذ")
	end)
	UI.button(t, "إيقاف وحذف السكربت", function()
		if type(ENV.genv.__BFLegend_Cleanup) == "function" then
			ENV.genv.__BFLegend_Cleanup()
		end
	end)
end

buildHomeTab()
buildFarmTab()
buildMasteryTab()
buildBossTab()
buildFruitTab()
buildEventTab()
buildSeaAndRaidsTab()
buildItemsTab()
buildTeleportTab()
buildEspTab()
buildSettingsTab()

-- ===================== 13) Cleanup & Physics =====================
ENV.genv.__BFLegend_Cleanup = function()
	RT.stopped = true
	Nav.cancelMove()
	Nav.stopHover()
	Nav.stopFly()
	Combat.clearActive()
	Nav.restoreCollisions()
	if RT.holdingW and Svc.VIM then
		RT.holdingW = false
		pcall(function()
			Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game)
		end)
	end
	if RT.waterPart then
		pcall(function() RT.waterPart:Destroy() end)
		RT.waterPart = nil
	end
	local r, h = Util.root(), Util.hum()
	if r then
		for _, nm in ipairs({"BFLHover", "BFLFly", "BFLFlyG"}) do
			local inst = r:FindFirstChild(nm)
			if inst then pcall(function() inst:Destroy() end) end
		end
	end
	if h then
		pcall(function()
			h.PlatformStand = false
			if Svc.WS.CurrentCamera then
				Svc.WS.CurrentCamera.CameraSubject = h
			end
		end)
	end
	for _, c in ipairs(RT.conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(RT.conns)
	RT.vfxConn = nil
	if RT.uiRoot then
		pcall(function() RT.uiRoot:Destroy() end)
		RT.uiRoot = nil
	end
	if RT.whiteGui then
		pcall(function() RT.whiteGui:Destroy() end)
		RT.whiteGui = nil
	end
	pcall(function()
		for _, d in ipairs(Svc.WS:GetDescendants()) do
			if d.Name == "BFL_ESP" or d.Name == "BFL_ESPHL" or d.Name == "BFLWaterWalk" then
				d:Destroy()
			end
		end
	end)
end

Util.connect(lp.CharacterAdded, function(nc)
	Nav.cancelMove()
	Nav.stopHover()
	Nav.stopFly()
	Combat.clearActive()
	RT.noclipActive = false
	RT.currentMob, RT.lastKilledPos, RT.equippedMode = nil, nil, ""
	RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil = nil, nil, nil, 0, 0
	RT.giftCandidates, RT.candyCandidates, RT.giftStatusText = {}, {}, ""
	clearTable(RT.waveSet)
	task.spawn(function()
		local h = nc:WaitForChild("Humanoid", 10)
		nc:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.3)
		if RT.stopped or not h then
			return
		end
		if S.walkSpeed ~= 16 then
			h.WalkSpeed = S.walkSpeed
		end
		if S.jumpPower ~= 50 then
			h.UseJumpPower = true
			h.JumpPower = S.jumpPower
		end
	end)
end)

if Svc.GS then
	Util.connect(Svc.GS.ErrorMessageChanged, function(msg)
		if S.autoRejoinKick and msg and msg ~= "" then
			task.delay(2, function()
				pcall(function()
					Svc.TP:Teleport(game.PlaceId, lp)
				end)
			end)
		end
	end)
end

Util.connect(Svc.Run.Stepped, function()
	local shouldNoclip = not S.safeMode and (S.noclip or RT.isMoving or RT.isHover or World.anyHoverActive() or S.autoFruitFly or S.fruitSniper)
	if shouldNoclip and lp.Character then
		RT.noclipActive = true
		for _, p in ipairs(lp.Character:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then
				p.CanCollide = false
			end
		end
	elseif RT.noclipActive then
		Nav.restoreCollisions()
	end
end)

Util.connect(Svc.Run.Heartbeat, function()
	if RT.stopped then
		return
	end
	if RT.isHover and not World.anyHoverActive() then
		Nav.stopHover()
		Combat.clearActive()
	end
	local r, h = Util.root(), Util.hum()
	if not r or not h or h.Health <= 0 then
		return
	end
	if RT.isHover and RT.hoverPos and not RT.isMoving then
		if not RT.farmBV or RT.farmBV.Parent ~= r then
			if RT.farmBV then
				pcall(function() RT.farmBV:Destroy() end)
			end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "BFLHover"
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.Velocity = Vector3.zero
			bv.Parent = r
			RT.farmBV = bv
		end
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
		if RT.lookTarget then
			local fl = Vector3.new(RT.lookTarget.X, RT.hoverPos.Y, RT.lookTarget.Z)
			r.CFrame = ((fl - RT.hoverPos).Magnitude > 0.1)
				and CFrame.lookAt(RT.hoverPos, fl)
				or (CFrame.new(RT.hoverPos) * (r.CFrame - r.CFrame.Position))
		else
			r.CFrame = CFrame.new(RT.hoverPos) * (r.CFrame - r.CFrame.Position)
		end
		if not h.PlatformStand then
			pcall(function() h.PlatformStand = true end)
		end
	elseif RT.farmBV then
		pcall(function() RT.farmBV:Destroy() end)
		RT.farmBV = nil
		if not RT.isMoving and not S.fly then
			pcall(function() h.PlatformStand = false end)
		end
	end
end)

-- ===================== 14) Single Priority Task Dispatcher =====================
local lastFN, lastEH, lastDH, lastBH, lastTTK = 0, 0, 0, 0, 0

local ACCESSORY_BOSS_MAP = {
	["Pale Scarf"] = "Cake Prince",
	["Dark Coat"] = "Darkbeard",
	["Swan Glasses"] = "Don Swan",
	["Valkyrie Helmet"] = "rip_indra True Form",
	["Krampus Antlers Crown"] = "Krampus",
	["Lei"] = "Stone",
	["Pretty Helmet"] = "Island Empress",
	["Bandanna"] = "Vice Admiral",
	["Black Cape"] = "Vice Admiral",
	["Swordsman Hat"] = "Saber Expert",
	["Tomoe Ring"] = "Thunder God",
}

local GUN_BOSS_MAP = {
	["Bazooka"] = "Wysper",
	["Serpent Bow"] = "Island Empress",
	["Bizarre Rifle"] = "Cursed Captain",
	["Refined Musket"] = "Magma Admiral",
	["Refined Flintlock"] = "Diamond",
	["Refined Slingshot"] = "The Gorilla King",
	["Acidum Rifle"] = "Core",
}

local TASKS = {
	{
		name = "صائد الفاكهة",
		fn = function()
			if (S.fruitSniper or S.fruitSniperTP) and S.fruitTarget ~= "" then
				local f, hn = World.nearestFruit(S.fruitTarget)
				if f and hn then
					if os.clock() - lastFN > 8 then
						lastFN = os.clock()
						Util.toast("فاكهة مستهدفة", f.Name)
					end
					if S.fruitSniperTP then
						Nav.smartTP(hn.Position + Vector3.new(0, 2, 0))
						Nav.touch(hn)
					elseif Nav.goTo(hn.Position + Vector3.new(0, 3, 0), S.tweenSpeed, function() return not S.fruitSniper end) then
						Nav.touch(hn, true)
					end
					return true
				end
			end
			if S.autoFruitTP or S.autoFruitFly then
				local f, hn = World.nearestFruit()
				if f and hn then
					if os.clock() - lastFN > 5 then
						lastFN = os.clock()
						Util.toast("فاكهة", f.Name)
					end
					if S.autoFruitTP then
						Nav.smartTP(hn.Position + Vector3.new(0, 2, 0))
						Nav.touch(hn)
					elseif Nav.goTo(hn.Position + Vector3.new(0, 3, 0), S.tweenSpeed, function() return not S.autoFruitFly end) then
						Nav.touch(hn, true)
					end
					return true
				end
			end
			return false
		end,
	},
	{
		name = "الغارة / الدانجون",
		fn = function()
			if S.autoRaid then
				local r = Util.root()
				if not r then
					return false
				end
				local m = Combat.nearestEnemy(r.Position, 1800)
				if m then
					local hrp = m:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, nil, S.bringRadius)
					end
					Combat.attackMob(m, nil, function() return not S.autoRaid end)
					return true
				end
				if S.autoNextIsland then
					local np = World.nextRaidIsland(r.Position)
					if np then
						Nav.stopHover()
						Nav.goTo(np, S.tweenSpeed, function() return not S.autoRaid end)
						return true
					end
				end
			else
				table.clear(RT.visitedRaidIslands)
			end
			if S.autoKillLaw then
				if World.huntBoss("Order", function() return not S.autoKillLaw end) then
					return true
				end
				local m = Combat.findMob("Law")
				if m then
					Combat.attackMob(m, nil, function() return not S.autoKillLaw end, S.bossWeaponMode)
					return true
				end
			end
			if S.autoDungeon then
				local m = Combat.nearestEnemy(nil, 2500)
				if m then
					Combat.attackMob(m, nil, function() return not S.autoDungeon end)
					return true
				end
				local rel = Nav.findByName({"relic", "up", "stair", "portal"}, 1800, Svc.WS)
				if rel then
					Nav.goTo(rel.Position + Vector3.new(0, 4, 0), S.tweenSpeed, function() return not S.autoDungeon end)
					Nav.touch(rel, true)
					return true
				end
			end
			return false
		end,
	},
	{
		name = "هدايا الكاندي والأحداث",
		fn = function()
			if S.autoKrampus and World.huntBoss("Krampus", function() return not S.autoKrampus end) then
				return true
			end
			if S.autoChristmas then
				local b = Combat.findMob("Krampus")
				if b then
					Combat.attackMob(b, nil, function() return not S.autoChristmas end, S.bossWeaponMode)
					return true
				end
			end
			if S.autoGiftBoxes or S.autoChristmas then
				local stopFn = function()
					return not (S.autoGiftBoxes or S.autoChristmas)
				end
				if RT.lockedGiftPos then
					local guard = World.findGiftGuardMob(RT.lockedGiftPos, 240)
					if guard then
						RT.lockedGiftSince = os.clock()
						RT.lockedGiftGraceUntil = 0
						RT.giftStatusText = "قتل بوت الهدية: " .. guard.Name
						local ghrp = guard:FindFirstChild("HumanoidRootPart")
						if ghrp then
							Combat.bring(ghrp.Position, nil, S.bringRadius)
						end
						Combat.attackMob(guard, nil, stopFn, S.farmWeaponMode)
						return true
					end
					local g = RT.lockedGift
					if g and g.Parent and (os.clock() - RT.lockedGiftSince < 25) then
						local act, vp = World.hasActiveGiftSignal(g)
						if act and vp then
							RT.lockedGiftPart = vp
							RT.lockedGiftPos = vp.Position
							RT.lockedGiftGraceUntil = 0
							RT.giftStatusText = "كسر الهدية: " .. g.Name
							local gh = g:FindFirstChildOfClass("Humanoid")
							if gh and gh.Health > 0 then
								Combat.attackMob(g, nil, stopFn, S.farmWeaponMode)
							else
								Combat.attackGiftTarget(g, vp, stopFn)
							end
							return true
						end
					end
					if RT.lockedGiftGraceUntil == 0 then
						RT.lockedGiftGraceUntil = os.clock() + 2.5
						RT.giftStatusText = "انتظار بوتات الهدية..."
						Combat.clearActive()
						return true
					elseif os.clock() < RT.lockedGiftGraceUntil then
						return true
					end
					if g then
						RT.visitedGifts[g] = os.clock() + 12
					end
					RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil = nil, nil, nil, 0, 0
				end

				local em = World.findGiftEventMob(12000)
				if em then
					local ehrp = em:FindFirstChild("HumanoidRootPart")
					if ehrp then
						RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil = nil, nil, ehrp.Position, os.clock(), 0
						RT.giftStatusText = "مطاردة: " .. em.Name
						Combat.bring(ehrp.Position, nil, S.bringRadius)
						Combat.attackMob(em, nil, stopFn, S.farmWeaponMode)
						return true
					end
				end

				local gi, gp, isMob = World.findActiveGift(12000)
				if gi and gp then
					RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil = gi, gp, gp.Position, os.clock(), 0
					RT.giftStatusText = "هدية شغّالة: " .. gi.Name
					if isMob then
						Combat.attackMob(gi, nil, stopFn, S.farmWeaponMode)
					else
						Combat.attackGiftTarget(gi, gp, stopFn)
					end
					return true
				end

				local ci, cp = World.findCandyDrop(12000)
				if ci and cp then
					RT.giftStatusText = "جمع كاندي: " .. ci.Name
					Nav.goTo(cp.Position + Vector3.new(0, 3, 0), S.tweenSpeed, stopFn)
					if cp.Parent then
						Nav.touch(cp, true)
					end
					local pr = ci:FindFirstChildWhichIsA("ProximityPrompt", true)
					if pr and pr.Enabled then
						Nav.prompt(pr)
					end
					RT.visitedGifts[ci] = os.clock() + 8
					return true
				end

				local patrol = S.giftIslandPatrol and DB.GiftPatrol[SEA]
				if patrol and #patrol > 0 then
					World.startGiftScan(false)
					local now = os.clock()
					if RT.giftPatrolArrivedAt > 0 then
						local waited = now - RT.giftPatrolArrivedAt
						local scanFinished = (RT.scanDoneAt >= RT.giftPatrolArrivedAt)
						if (waited < 1.8) or (not scanFinished and now < RT.giftPatrolMaxWait) then
							return true
						end
					end
					RT.giftPatrolIdx = (RT.giftPatrolIdx % #patrol) + 1
					local stopPt = patrol[RT.giftPatrolIdx]
					local targetPos = stopPt.pos or (stopPt.island and Nav.islandPos(stopPt.island))
					if targetPos then
						RT.giftStatusText = string.format("بحث (بحر %d): %s", SEA, stopPt.name)
						Nav.goTo(targetPos, S.tweenSpeed, function()
							return stopFn() or World.findGiftEventMob(12000) ~= nil or World.findActiveGift(12000) ~= nil
						end)
						RT.giftPatrolArrivedAt = os.clock()
						RT.giftPatrolMaxWait = RT.giftPatrolArrivedAt + 6.0
						World.startGiftScan(true)
						return true
					end
				end
				RT.giftStatusText = RT.giftScanRunning and "فحص الجزيرة..." or ("بانتظار هدية (بحر " .. SEA .. ")")
			end
			if S.autoPresentDrop then
				local xp, r = Nav.islandPos("North Pole") or Nav.islandPos("Christmas Island"), Util.root()
				if xp and r and (r.Position - xp).Magnitude > 40 then
					Nav.goTo(xp, S.tweenSpeed)
					return true
				end
			end
			if S.autoSantaDelivery then
				local ch = Nav.findByName({"chimney", "santa", "delivery"}, 7000, Svc.WS:FindFirstChild("Map") or Svc.WS)
				if ch then
					Nav.goTo(ch.Position + Vector3.new(0, 5, 0), S.tweenSpeed)
					Nav.touch(ch, true)
					Nav.prompt(ch:FindFirstChildWhichIsA("ProximityPrompt", true))
					Nav.clicks(ch.Parent or ch)
					return true
				end
			end
			if S.autoMagnetEvent then
				local m = Combat.findMob("Magnetized") or Combat.findMob("Magnet")
				if m then
					local hrp = m:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, "magnet", S.bringRadius)
					end
					Combat.attackMob(m, nil, function() return not S.autoMagnetEvent end)
					return true
				end
			end
			return false
		end,
	},
	{
		name = "البوسات",
		fn = function()
			if S.autoFactory and SEA == 2 then
				local c = Combat.findMob("Core")
				if c then
					Combat.attackMob(c, 10, function() return not S.autoFactory end, S.bossWeaponMode)
					return true
				end
				local r = Util.root()
				if r and (r.Position - Vector3.new(436, 211, -432)).Magnitude > 140 then
					Nav.goTo(Vector3.new(436, 211, -432), S.tweenSpeed)
					return true
				end
			end
			if S.autoKillIndra and World.huntBoss("rip_indra True Form", function() return not S.autoKillIndra end) then
				return true
			end
			if S.autoTyrant and World.huntBoss("Tyrant of the Skies", function() return not S.autoTyrant end) then
				return true
			end
			if S.autoBoss and S.boss ~= "" and World.huntBoss(S.boss, function() return not S.autoBoss end) then
				return true
			end
			if S.autoAllBoss then
				local ef = Util.enemies()
				if ef then
					for _, m in ipairs(ef:GetChildren()) do
						if Combat.isBoss(m) then
							local h = m:FindFirstChildOfClass("Humanoid")
							if h and h.Health > 0 then
								Combat.attackMob(m, nil, function() return not S.autoAllBoss end, S.bossWeaponMode)
								return true
							end
						end
					end
				end
				for _, m in ipairs(Svc.RS:GetChildren()) do
					if Combat.isBoss(m) then
						local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
						if p then
							Nav.goTo(p.Position + Vector3.new(0, 20, 0), S.tweenSpeed)
							return true
						end
					end
				end
			end
			if S.autoElite or S.eliteHop then
				local ef = Util.enemies()
				if ef then
					for _, m in ipairs(ef:GetChildren()) do
						local nl = m.Name:lower()
						if nl:find("diablo", 1, true) or nl:find("deandre", 1, true) or nl:find("urban", 1, true) then
							local h = m:FindFirstChildOfClass("Humanoid")
							if h and h.Health > 0 then
								if not Quest.visible() then
									Net.comm("EliteHunter")
								end
								Combat.attackMob(m, nil, function() return not (S.autoElite or S.eliteHop) end, S.bossWeaponMode)
								return true
							end
						end
					end
				end
				if S.autoElite and not Quest.visible() and SEA == 3 and os.clock() - lastEH > 15 then
					lastEH = os.clock()
					local np, r = Vector3.new(-5419, 314, -2823), Util.root()
					if r and (r.Position - np).Magnitude > 40 then
						Nav.goTo(np, S.tweenSpeed)
					end
					Net.comm("EliteHunter")
				elseif S.eliteHop and os.clock() - lastEH > S.hopDelay then
					lastEH = os.clock()
					Net.comm("EliteHunter")
					Nav.serverHop(true)
				end
			end
			return false
		end,
	},
	{
		name = "الأحداث والبحر",
		fn = function()
			if S.autoPirateRaid and SEA == 3 then
				local cp, r = Vector3.new(-5540, 314, -2980), Util.root()
				if r and (r.Position - cp).Magnitude > 900 then
					Nav.goTo(cp, S.tweenSpeed)
					return true
				end
				local m = Combat.nearestEnemy(cp, 1200)
				if m then
					local hrp = m:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, nil, S.bringRadius)
					end
					Combat.attackMob(m, nil, function() return not S.autoPirateRaid end)
					return true
				end
			end
			if (S.autoCakePrince or S.doughKingHop) and SEA == 3 then
				local b = Combat.findMob("Dough King") or Combat.findMob("Cake Prince")
				if b then
					Combat.attackMob(b, nil, nil, S.bossWeaponMode)
					return true
				elseif S.doughKingHop and os.clock() - lastDH > S.hopDelay then
					lastDH = os.clock()
					Nav.serverHop(true)
					return true
				elseif S.autoCakePrince then
					local m = Combat.findMob("Cookie Crafter") or Combat.findMob("Cake Guard") or Combat.findMob("Baking Staff") or Combat.findMob("Head Baker")
					if m then
						local hrp = m:FindFirstChild("HumanoidRootPart")
						if hrp then
							Combat.bring(hrp.Position, nil, S.bringRadius)
						end
						Combat.attackMob(m)
						return true
					else
						Nav.goTo(Vector3.new(-2077, 70, -12165), S.tweenSpeed)
						return true
					end
				end
			end
			if S.autoBones and SEA == 3 then
				local m = Combat.findMob("Reborn Skeleton") or Combat.findMob("Living Zombie") or Combat.findMob("Demonic Soul") or Combat.findMob("Posessed Mummy")
				if m then
					local hrp = m:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, nil, S.bringRadius)
					end
					Combat.attackMob(m)
					return true
				else
					Nav.goTo(Vector3.new(-9505, 172, 6158), S.tweenSpeed)
					return true
				end
			end
			if S.volcano or S.kitsune or S.sukuna or S.yinyang or S.mirage then
				local keys = {}
				if S.volcano then
					for _, k in ipairs({"volcano", "prehistoric", "dino", "tyrant", "lava", "stone", "hideous"}) do
						keys[#keys + 1] = k
					end
				end
				if S.kitsune then keys[#keys + 1] = "kitsune" end
				if S.sukuna then keys[#keys + 1] = "sukuna" end
				if S.yinyang then keys[#keys + 1] = "yin"; keys[#keys + 1] = "yang" end
				if S.mirage then keys[#keys + 1] = "mirage" end
				local ef = Util.enemies()
				if ef then
					for _, m in ipairs(ef:GetChildren()) do
						local h = m:FindFirstChildOfClass("Humanoid")
						if h and h.Health > 0 then
							local nl = m.Name:lower()
							for _, k in ipairs(keys) do
								if nl:find(k, 1, true) then
									Combat.attackMob(m)
									return true
								end
							end
						end
					end
				end
			end
			if S.seaAttack or S.autoShark then
				if S.autoShark then
					local sh = Combat.findMob("Terror Shark") or Combat.findMob("Shark") or Combat.findMob("Piranha")
					if sh then
						Combat.attackMob(sh, nil, function() return not (S.seaAttack or S.autoShark) end, S.bossWeaponMode)
						return true
					end
				end
				local sf = Util.seaBeasts()
				if sf then
					for _, m in ipairs(sf:GetChildren()) do
						local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
						local h = m:FindFirstChildOfClass("Humanoid")
						if p and (not h or h.Health > 0) then
							Nav.goTo(p.Position + Vector3.new(0, 26, 0), 340)
							Combat.setActive(S.bossWeaponMode, m, p.Position, nil, false, nil, nil)
							Combat.equipMode(S.bossWeaponMode)
							Combat.buso()
							if not Combat.hitSea(p.Position, 160) then
								Combat.fireSafeTap(p.Position)
							end
							return true
						end
					end
				end
			end
			return false
		end,
	},
	{
		name = "فارم مخصص",
		fn = function()
			if S.autoMaterial and S.material ~= "" then
				for _, m in ipairs(DB.Materials[SEA] or {}) do
					if m.name == S.material then
						local mob = Combat.findMob(m.mob)
						if mob then
							local hrp = mob:FindFirstChild("HumanoidRootPart")
							if hrp then
								Combat.bring(hrp.Position, m.mob, S.bringRadius)
							end
							Combat.attackMob(mob)
						else
							Nav.stopHover()
							Nav.goTo(m.pos, S.tweenSpeed)
						end
						return true
					end
				end
			end
			if S.autoFarmMob and S.farmMob ~= "" then
				local mob = Combat.findMob(S.farmMob)
				if mob then
					local hrp = mob:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, S.farmMob, S.bringRadius)
					end
					Combat.attackMob(mob)
					return true
				end
				for _, q in ipairs(DB.Quests[SEA] or {}) do
					if Combat.exactMob(q.mob, S.farmMob) then
						Nav.goTo(q.mobPos, S.tweenSpeed)
						return true
					end
				end
			end
			if S.autoFarmIsland and S.farmIsland ~= "" then
				local pos, r = Nav.islandPos(S.farmIsland), Util.root()
				if pos then
					local m = Combat.nearestEnemy(pos, 4000)
					if m then
						local hrp = m:FindFirstChild("HumanoidRootPart")
						if hrp then
							Combat.bring(hrp.Position, nil, S.bringRadius)
						end
						Combat.attackMob(m)
						return true
					elseif r and (r.Position - pos).Magnitude > 120 then
						Nav.goTo(pos + Vector3.new(0, 20, 0), S.tweenSpeed)
						return true
					end
				end
			end
			if S.autoNearest then
				local m = Combat.nearestEnemy()
				if m then
					local hrp = m:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, nil, S.bringRadius)
					end
					Combat.attackMob(m)
					return true
				end
			end
			if S.autoRengoku and not Util.getTool("Rengoku") then
				if Util.getTool("Hidden Key") then
					Util.equipTool("Hidden Key")
					Nav.goTo(Vector3.new(6571, 299, -6967), S.tweenSpeed)
					return true
				end
				if World.huntBoss("Awakened Ice Admiral", function() return not S.autoRengoku end) then
					return true
				end
				local m = Combat.findMob("Arctic Warrior") or Combat.findMob("Snow Lurker")
				if m then
					Combat.attackMob(m, nil, function() return not S.autoRengoku end)
					return true
				elseif SEA == 2 then
					Nav.goTo(Vector3.new(6148, 295, -6741), S.tweenSpeed)
					return true
				end
			end
			if S.autoCDK and not Util.getTool("Cursed Dual Katana") then
				if World.huntBoss("Soul Reaper", function() return not S.autoCDK end) then
					return true
				end
				if World.huntBoss("rip_indra True Form", function() return not S.autoCDK end) then
					return true
				end
				local m = Combat.nearestEnemy()
				if m then
					Combat.attackMob(m, nil, function() return not S.autoCDK end)
					return true
				end
			end
			if S.autoTTK and not Util.getTool("True Triple Katana") then
				if os.clock() - lastTTK > 10 then
					lastTTK = os.clock()
					Net.comm("LegendarySwordDealer", "1")
					Net.comm("LegendarySwordDealer", "2")
					Net.comm("LegendarySwordDealer", "3")
				end
				local m = Combat.nearestEnemy()
				if m then
					Combat.attackMob(m, nil, function() return not S.autoTTK end)
					return true
				end
			end
			if S.autoAccessory and S.accessory ~= "" and not Util.getTool(S.accessory) then
				local wb = ACCESSORY_BOSS_MAP[S.accessory]
				if wb and World.huntBoss(wb, function() return not S.autoAccessory end) then
					return true
				end
				local m = Combat.nearestEnemy()
				if m then
					Combat.attackMob(m, nil, function() return not S.autoAccessory end)
					return true
				end
			end
			if S.autoGun and S.gun ~= "" and not Util.getTool(S.gun) then
				local wb = GUN_BOSS_MAP[S.gun]
				if wb == "Core" and SEA == 2 then
					local core = Combat.findMob("Core")
					if core then
						Combat.attackMob(core, 10, function() return not S.autoGun end, S.bossWeaponMode)
						return true
					end
				elseif wb and World.huntBoss(wb, function() return not S.autoGun end) then
					return true
				end
				if S.gun == "Kabucha" and SEA == 2 then
					Net.comm("BlackbeardReward", "Slingshot", "2")
				end
				local m = Combat.nearestEnemy()
				if m then
					Combat.attackMob(m, nil, function() return not S.autoGun end)
					return true
				end
			end
			if S.autoTrialV4 then
				local m = Combat.nearestEnemy(nil, 1800)
				if m then
					Combat.attackMob(m, nil, function() return not S.autoTrialV4 end)
					return true
				end
			end
			if S.autoSeaLairs then
				local lb = Combat.findMob("Abyss Walker") or Combat.findMob("Ashen Tyrant") or Combat.findMob("Terror of the Skies") or Combat.findMob("Frost Warden")
				if lb then
					Combat.attackMob(lb, nil, function() return not S.autoSeaLairs end, S.bossWeaponMode)
					return true
				end
				local lt = Nav.findByName({"fruit shard", "relic", "lair key", "key"}, 2500, Svc.WS)
				if lt then
					Nav.goTo(lt.Position + Vector3.new(0, 4, 0), S.tweenSpeed)
					Nav.touch(lt, true)
					Nav.prompt(lt:FindFirstChildWhichIsA("ProximityPrompt", true))
					return true
				end
				local lm = Nav.findModelByName({"sea lair", "lair", "sea dungeon"}, 12000, Svc.WS:FindFirstChild("Map") or Svc.WS)
				if lm then
					local p, r = lm:FindFirstChildWhichIsA("BasePart", true), Util.root()
					if p and r and (r.Position - p.Position).Magnitude > 140 then
						Nav.goTo(p.Position + Vector3.new(0, 20, 0), S.tweenSpeed)
						return true
					end
					local m = Combat.nearestEnemy(p and p.Position, 1200)
					if m then
						Combat.attackMob(m, nil, function() return not S.autoSeaLairs end)
						return true
					end
				end
			end
			if S.autoPullLever then
				local lv = Nav.findByName({"lever"}, 3500, Svc.WS)
				if lv then
					Nav.goTo(lv.Position + Vector3.new(0, 3, 0), S.tweenSpeed)
					Nav.clicks(lv.Parent or lv)
					Nav.prompt(lv:FindFirstChildWhichIsA("ProximityPrompt", true))
					return true
				end
			end
			if S.autoRaceV2 and SEA == 2 then
				if not Util.getTool("Flower 1") and not Util.getTool("Flower 2") and not Util.getTool("Flower 3") then
					Net.comm("Alchemist", "1")
					Net.comm("Alchemist", "2")
				end
				for _, fn in ipairs({"Flower1", "Flower2"}) do
					local fl = Svc.WS:FindFirstChild(fn)
					if fl then
						local p = World.findVisiblePart(fl)
						if p then
							Nav.goTo(p.Position + Vector3.new(0, 3, 0), S.tweenSpeed)
							Nav.touch(p, true)
							return true
						end
					end
				end
				local sw = Combat.findMob("Swan Pirate")
				if sw and not Util.getTool("Flower 3") then
					local hrp = sw:FindFirstChild("HumanoidRootPart")
					if hrp then
						Combat.bring(hrp.Position, "Swan Pirate", S.bringRadius)
					end
					Combat.attackMob(sw)
					return true
				end
			end
			return false
		end,
	},
	{
		name = "الماستري",
		fn = function()
			if not (S.smartMastery or S.autoMasteryFruit or S.autoMasterySword or S.autoMasteryGun) then
				RT.masteryFinishing = false
				return false
			end
			local function active()
				return S.smartMastery or S.autoMasteryFruit or S.autoMasterySword or S.autoMasteryGun
			end
			local r = Util.root()
			if not r then
				Nav.stopHover()
				Combat.clearActive()
				return false
			end
			local mob, qA, mFilt = nil, nil, nil
			if S.smartMastery and S.masterySource == "وحش المهمة (Auto Quest)" then
				local q = Quest.forLevel(Util.lvl())
				if q then
					if Quest.ensure(q, active) then
						RT.masteryFinishing = false
						Combat.clearActive()
						return true
					end
					qA, mFilt = Util.vec(q.mobPos or q.npcPos), q.mob
					mob = Quest.lockedWaveMob(q.mob, qA)
				end
			elseif S.smartMastery and S.masterySource == "الوحش المحدد" and S.farmMob ~= "" then
				mFilt = S.farmMob
				mob = Combat.findMob(S.farmMob)
			else
				mob = (RT.currentMob and RT.currentMob.Parent and RT.currentMob:FindFirstChildOfClass("Humanoid") and RT.currentMob:FindFirstChildOfClass("Humanoid").Health > 0)
					and RT.currentMob
					or Combat.nearestEnemy(RT.lastKilledPos or r.Position)
				RT.currentMob = mob
			end
			if not mob then
				RT.masteryFinishing = false
				Combat.clearActive()
				if qA then
					local wa = Quest.nextSpawnPoint(mFilt, qA)
					if wa then
						local wh = wa + Vector3.new(0, math.max(12, S.farmHeight), 0)
						if (r.Position - wh).Magnitude > 22 then
							RT.isHover = false
							Nav.goTo(wh, S.tweenSpeed, function()
								return not active() or #Quest.aliveMobs(mFilt, wa, 4500) > 0
							end)
						end
						if active() then
							RT.hoverPos, RT.lookTarget, RT.isHover = wh, wa, true
							Combat.equipMode("بوكسات")
							Combat.buso()
						end
					end
					return true
				end
				return false
			end
			local mh, mhrp = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
			if not mh or not mhrp or mh.Health <= 0 then
				RT.masteryFinishing = false
				return true
			end
			RT.lastMobPos = mhrp.Position
			if S.bringMobs then
				Combat.bring(mhrp.Position, mFilt, S.bringRadius)
			end
			local fin = S.smartMastery and S.masteryFinisher
				or ((S.autoMasteryFruit and "الفاكهة (سكلات)") or (S.autoMasterySword and "السيف (ضرب + سكلات)") or "السلاح الناري")
			local pct = mh.MaxHealth > 0 and (mh.Health / mh.MaxHealth * 100) or 100
			if pct > S.masteryHealthPct then
				RT.masteryFinishing = false
				RT.activeFloorPct = S.masteryHealthPct
				Combat.attackMob(mob, nil, function() return not active() end, "بوكسات", false)
			else
				RT.masteryFinishing = true
				RT.activeFloorPct = nil
				if fin:find("الفاكهة", 1, true) then
					Combat.attackMob(mob, nil, function() return not active() end, "فاكهة", true)
				elseif fin:find("السيف", 1, true) then
					local useSkills = fin:find("سكلات", 1, true) ~= nil
					Combat.attackMob(mob, nil, function() return not active() end, "سيوف", useSkills)
				else
					Combat.attackMob(mob, nil, function() return not active() end, "جن", true)
				end
			end
			return true
		end,
	},
	{
		name = "التلفيل الذكي",
		fn = function()
			if not S.autoLevel then
				return false
			end
			local r = Util.root()
			if not r then
				Nav.stopHover()
				Combat.clearActive()
				return false
			end
			local q = Quest.forLevel(Util.lvl())
			if not q then
				return false
			end
			if Quest.ensure(q, function() return S.autoLevel end) then
				Combat.clearActive()
				return true
			end
			local qA = Util.vec(q.mobPos or q.npcPos)
			local mob = Quest.lockedWaveMob(q.mob, qA)
			if mob then
				local hrp, h = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
				if hrp and h and h.Health > 0 then
					RT.lastMobPos = hrp.Position
					if S.bringMobs then
						Combat.bring(hrp.Position, q.mob, S.bringRadius)
					end
					Combat.attackMob(mob, nil, function() return not S.autoLevel end, S.farmWeaponMode, false)
					return true
				end
			end
			Combat.clearActive()
			local wa = Quest.nextSpawnPoint(q.mob, qA)
			if wa then
				local off = Combat.offset(S.farmWeaponMode, false)
				local wh = wa + off
				if (r.Position - wh).Magnitude > 22 then
					RT.isHover = false
					Nav.goTo(wh, S.tweenSpeed, function()
						return not S.autoLevel or #Quest.aliveMobs(q.mob, wa, 4500) > 0
					end)
				end
				if S.autoLevel then
					RT.hoverPos, RT.lookTarget, RT.isHover = wh, wa, true
					Combat.equipMode(S.farmWeaponMode)
					Combat.buso()
				end
			end
			return true
		end,
	},
	{
		name = "PvP",
		fn = function()
			if S.attackPlayer and S.tpPlayer ~= "" then
				local p = Svc.Players:FindFirstChild(S.tpPlayer)
				local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hrp and h and h.Health > 0 then
					Nav.goTo(hrp.Position + Vector3.new(0, 7, 0), 340)
					Combat.setActive(S.farmWeaponMode, p.Character, hrp.Position, nil, false, nil, nil)
					Combat.equipMode(S.farmWeaponMode)
					Combat.buso()
					Combat.aim(hrp.Position)
					Combat.fireSafeTap(hrp.Position)
					return true
				end
			end
			return false
		end,
	},
	{
		name = "جمع الموارد",
		fn = function()
			if S.autoChest or S.autoChestTP then
				local p = World.nearestChest(6500)
				if p then
					if S.autoChestTP then
						Nav.smartTP(p.Position + Vector3.new(0, 2, 0))
					else
						Nav.goTo(p.Position + Vector3.new(0, 2, 0), S.tweenSpeed, function() return not S.autoChest end)
					end
					Nav.touch(p, not S.autoChestTP)
					Nav.prompt(p:FindFirstChildWhichIsA("ProximityPrompt", true))
					RT.visitedChests[p] = os.clock() + 12
					return true
				end
			end
			if S.autoBerry or S.berryHop then
				local b = Nav.findByName({"berry"}, 6000, Svc.WS:FindFirstChild("Map") or Svc.WS)
				if b then
					Nav.goTo(b.Position + Vector3.new(0, 3, 0), S.tweenSpeed)
					Nav.touch(b, true)
					Nav.prompt(b:FindFirstChildWhichIsA("ProximityPrompt", true))
					return true
				elseif S.berryHop and os.clock() - lastBH > S.hopDelay then
					lastBH = os.clock()
					Nav.serverHop(true)
					return true
				end
			end
			if S.dinoBones or S.dragonEggs or S.autoCollectRelics or S.autoChefIngredients then
				local keys = {}
				if S.dinoBones then keys[#keys + 1] = "dino bone"; keys[#keys + 1] = "stony" end
				if S.dragonEggs then keys[#keys + 1] = "dragon egg"; keys[#keys + 1] = "ember" end
				if S.autoCollectRelics then keys[#keys + 1] = "relic"; keys[#keys + 1] = "fruit shard" end
				if S.autoChefIngredients then
					keys[#keys + 1] = "mystery meat"
					keys[#keys + 1] = "chili"
					keys[#keys + 1] = "coconut"
					keys[#keys + 1] = "honey"
				end
				local p = Nav.findByName(keys, 7000, Svc.WS)
				if p then
					Nav.goTo(p.Position + Vector3.new(0, 4, 0), S.tweenSpeed)
					Nav.touch(p, true)
					Nav.prompt(p:FindFirstChildWhichIsA("ProximityPrompt", true))
					return true
				end
			end
			return false
		end,
	},
}

task.spawn(function()
	while not RT.stopped do
		task.wait(0.025)
		if Util.alive() then
			local ran = false
			for _, e in ipairs(TASKS) do
				local ok, did = pcall(e.fn)
				if not ok then
					warn("BFLegend [" .. e.name .. "]:", did)
				elseif did then
					RT.currentTask = e.name
					ran = true
					break
				end
			end
			if not ran then
				RT.currentTask = "خامل"
				Combat.clearActive()
				if RT.isHover then
					Nav.stopHover()
				end
			end
		else
			RT.currentTask = "بانتظار الشخصية"
			Combat.clearActive()
			Nav.stopHover()
		end
	end
end)

-- Single fast-attack loop (never switches tools)
task.spawn(function()
	while not RT.stopped do
		task.wait(math.max(0.015, S.fastDelay or 0.015))
		pcall(Combat.stepAttack)
	end
end)

-- Support services loop
task.spawn(function()
	local tick, lastKen, lastHop = 0, 0, os.clock()
	while not RT.stopped do
		task.wait(0.45)
		tick = tick + 1
		if Util.alive() then
			if S.autoStoreFruit then
				pcall(function()
					for _, box in ipairs({Util.bag(), Util.char()}) do
						if box then
							for _, t in ipairs(box:GetChildren()) do
								if t:IsA("Tool") and Combat.isPhysicalFruitItem(t) then
									World.storeFruit(t)
								end
							end
						end
					end
				end)
			end
			if S.autoStats then
				pcall(function()
					Net.comm("AddPoint", S.statName, S.statAmount)
				end)
			end
			if tick % 3 == 0 then
				pcall(function()
					if S.autoKen and os.clock() - lastKen > 4 then
						Net.resolve()
						lastKen = os.clock()
						if Net.commE and Net.commE:IsA("RemoteEvent") then
							pcall(function() Net.commE:FireServer("Ken", true) end)
						else
							Combat.pressKey(Enum.KeyCode.E)
						end
					end
					if S.autoRaceV3 then Net.comm("ActivateAbility") end
					if S.autoRaceV4 then
						local c = Util.char()
						local rt = c and c:FindFirstChild("RaceTransformed")
						if rt and rt:IsA("BoolValue") and not rt.Value then
							Combat.pressKey(Enum.KeyCode.Y)
						end
					end
					if S.acceptBoneQuest and not Quest.visible() then Net.comm("StartQuest", "HauntedQuest1", 1) end
					if S.autoRandomBone then Net.comm("Bones", "Buy", 1, 1) end
					if S.autoSummonCakePrince then Net.comm("CakePrinceSpawner") end
					if S.autoRandomFruit then Net.comm("Cousin", "Buy") end
					if S.autoWinterGacha then
						local n = Nav.findNPC("Winter") or Nav.findNPC("Zioles")
						if n then Nav.prompt(n:FindFirstChildWhichIsA("ProximityPrompt", true)) end
						Net.comm("Cousin", "Buy")
					end
					if S.raidGetFruit and S.autoRaid then Net.comm("Raid", "GetFruit") end
					if S.autoStartLaw then Net.comm("BlackbeardReward", "Microchip", "2") end
					if S.bossAcceptQuest and not Quest.visible() then Net.comm("StartQuest", "BossQuest", 1) end
					if S.autoIndra then Net.comm("Rip_indra", "Spawn") end
					if S.autoSummonTyrant then Net.comm("Tyrant of the Skies", "Spawn") end
					if S.autoBuyChip then Net.comm("RaidsNpc", "Select", S.raidChip) end
					if S.autoStartRaid then Net.comm("RaidsNpc", "Start") end
					if S.autoAwaken then Net.comm("Awakener", "Awaken") end
					if S.autoBuyRod then Net.comm("Fishing", "BuyRod", S.fishRod) end
					if S.autoCompleteFishQuest then Net.comm("Fishing", "CompleteQuest") end
				end)
			end
			if tick % 8 == 0 then
				pcall(function()
					if S.autoHop and os.clock() - lastHop > S.hopDelay then
						lastHop = os.clock()
						Nav.serverHop(false)
					end
				end)
			end
		end
	end
end)

-- Movement, Boat & Idle-Safe Fishing loop
task.spawn(function()
	while not RT.stopped do
		task.wait(0.3)
		if Util.alive() then
			pcall(function()
				local h, boat = Util.hum(), Util.boat()
				if h then
					if S.walkSpeed ~= 16 and not boat then
						h.WalkSpeed = S.walkSpeed
					end
					if S.jumpPower ~= 50 then
						h.UseJumpPower = true
						h.JumpPower = S.jumpPower
					end
				end
				if S.pressF and not boat and RT.currentTask == "خامل" then
					Nav.boardNearestBoat()
					boat = Util.boat()
				end
				if boat then
					if h and h.SeatPart and h.SeatPart:IsA("VehicleSeat") then
						h.SeatPart.MaxSpeed = S.shipSpeed
					end
					if S.shipNoclip then
						for _, p in ipairs(boat:GetDescendants()) do
							if p:IsA("BasePart") then
								p.CanCollide = false
							end
						end
					end
					if S.autoPressW and not (Svc.UIS and Svc.UIS:GetFocusedTextBox()) then
						if not RT.holdingW and Svc.VIM then
							RT.holdingW = true
							Svc.VIM:SendKeyEvent(true, Enum.KeyCode.W, false, game)
						end
					elseif RT.holdingW and Svc.VIM then
						RT.holdingW = false
						Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game)
					end
					if S.autoSail and RT.currentTask == "خامل" then
						local z = tonumber(S.seaZone:match("%d+")) or 1
						local br = (h and h.SeatPart) or boat:FindFirstChild("HumanoidRootPart") or boat:FindFirstChildWhichIsA("BasePart", true)
						if br then
							local step = math.min(75, S.shipSpeed * 0.25)
							if SEA == 3 then
								local goalX = -19500 - z * 4000
								if br.Position.X > goalX then
									boat:PivotTo(boat:GetPivot() + Vector3.new(-step, 0, 0))
								end
							else
								local goalZ = -16000 - z * 3500
								if br.Position.Z > goalZ then
									boat:PivotTo(boat:GetPivot() + Vector3.new(0, 0, -step))
								end
							end
						end
					end
				else
					if RT.holdingW and Svc.VIM then
						RT.holdingW = false
						Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game)
					end
					if S.autoBuyBoat then
						Net.comm("BuyBoat", "Miracle")
					end
				end
				-- Respect single-owner weapon policy: only equip fishing rod when combat tasks are idle
				if S.autoFishing and RT.currentTask == "خامل" then
					Util.equipTool(S.fishRod)
					Net.comm("Fishing", "Cast", S.fishBait)
				end
				if S.autoCatch then
					Net.comm("Fishing", "Catch")
				end
				if S.autoSellFish then
					Net.comm("Fishing", "Sell")
				end
			end)
		end
	end
end)

if Svc.UIS then
	Util.connect(Svc.UIS.JumpRequest, function()
		if S.infJump then
			local h = Util.hum()
			if h then
				pcall(function()
					h:ChangeState(Enum.HumanoidStateType.Jumping)
				end)
			end
		end
	end)
end

task.spawn(function()
	while not RT.stopped do
		task.wait(50)
		if S.antiAfk and not RT.afkDisabled and Svc.VU then
			pcall(function()
				Svc.VU:CaptureController()
				Svc.VU:ClickButton1(Vector2.new(100, 100))
			end)
		end
	end
end)

task.spawn(function()
	while not RT.stopped do
		task.wait(0.1)
		if S.walkOnWater and not S.fly and not World.anyHoverActive() and Util.alive() then
			local r = Util.root()
			if r then
				if not RT.waterPart or not RT.waterPart.Parent then
					local wp = Instance.new("Part")
					wp.Name = "BFLWaterWalk"
					wp.Size = Vector3.new(24, 1, 24)
					wp.Anchored = true
					wp.Transparency = 1
					wp.CanCollide = true
					wp.Parent = Svc.WS
					RT.waterPart = wp
				end
				RT.waterPart.CFrame = (r.Position.Y <= 5) and CFrame.new(r.Position.X, -0.5, r.Position.Z) or CFrame.new(0, -500, 0)
			end
		elseif RT.waterPart then
			pcall(function() RT.waterPart:Destroy() end)
			RT.waterPart = nil
		end
	end
end)

Util.connect(Svc.Run.RenderStepped, function()
	if S.fly and Util.alive() then
		local r = Util.root()
		if not r then
			return
		end
		if not RT.flyBV or RT.flyBV.Parent ~= r then
			Nav.stopFly()
			pcall(function()
				local bv = Instance.new("BodyVelocity")
				bv.Name = "BFLFly"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = Vector3.zero
				bv.Parent = r
				RT.flyBV = bv
				local bg = Instance.new("BodyGyro")
				bg.Name = "BFLFlyG"
				bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
				bg.P = 1e4
				bg.Parent = r
				RT.flyBG = bg
			end)
		end
		if RT.flyBV and RT.flyBG then
			local cam, h = Svc.WS.CurrentCamera, Util.hum()
			local dir = h and (h.MoveDirection * S.flySpeed) or Vector3.zero
			if cam and h and h.MoveDirection.Magnitude > 0.1 then
				dir = dir + Vector3.new(0, cam.CFrame.LookVector.Y * h.MoveDirection.Magnitude * S.flySpeed, 0)
			end
			if Svc.UIS and not Svc.UIS:GetFocusedTextBox() then
				if Svc.UIS:IsKeyDown(Enum.KeyCode.Space) then
					dir = dir + Vector3.new(0, S.flySpeed, 0)
				end
				if Svc.UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
					dir = dir - Vector3.new(0, S.flySpeed, 0)
				end
			end
			RT.flyBV.Velocity = dir
			if cam then
				RT.flyBG.CFrame = cam.CFrame
			end
		end
	elseif RT.flyBV or RT.flyBG then
		Nav.stopFly()
	end
end)

-- ===================== 15) Lightweight Cached ESP =====================
do
	local tracked, lc, lg, lx, cc, gc, xc = {}, 0, 0, 0, {}, {}, {}

	local function drop(k)
		local it = tracked[k]
		if it then
			pcall(function()
				if it.bb then it.bb:Destroy() end
				if it.hl then it.hl:Destroy() end
			end)
			tracked[k] = nil
		end
	end

	local function hlCount()
		local n = 0
		for _, it in pairs(tracked) do
			if it.hl and it.hl.Parent then
				n = n + 1
			end
		end
		return n
	end

	local function ensure(part, text, col, noHL)
		local it = tracked[part]
		if not it then
			local bb = Instance.new("BillboardGui")
			bb.Name = "BFL_ESP"
			bb.Size = UDim2.fromOffset(180, 28)
			bb.StudsOffset = Vector3.new(0, 3.5, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = part
			bb.Parent = part
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, 0, 1, 0)
			l.BackgroundTransparency = 1
			l.Text = text
			l.Font = Enum.Font.GothamBlack
			l.TextSize = 12
			l.TextColor3 = col
			l.TextStrokeTransparency = 0.2
			l.Parent = bb
			local hl = nil
			if not noHL and hlCount() < 25 then
				pcall(function()
					hl = Instance.new("Highlight")
					hl.Name = "BFL_ESPHL"
					hl.Adornee = (part.Parent and part.Parent:IsA("Model") and part.Parent ~= Svc.WS and part.Parent.Name ~= "Map") and part.Parent or part
					hl.FillColor = col
					hl.OutlineColor = col
					hl.FillTransparency = 0.65
					hl.Parent = part
				end)
			end
			it = {bb = bb, l = l, hl = hl}
			tracked[part] = it
		end
		it.l.Text = text
	end

	local function anyEspEnabled()
		return S.espPlayers or S.espEnemies or S.espBoss or S.espFruits or S.espChest
			or S.espGifts or S.espNpcs or S.espIsland or S.espSea or S.espBerries
			or S.espFlowers or S.espMirage or S.espGear or S.espDealer or S.espSeaLairs
	end

	local function tickESP()
		local r = Util.root()
		if not r then
			return
		end
		local rp, md, used = r.Position, S.espRange, {}
		local function mark(inst, pos, txt, col, noHL)
			local d = (pos - rp).Magnitude
			if d <= md then
				used[inst] = true
				ensure(inst, txt .. " [" .. math.floor(d) .. "]", col, noHL)
			end
		end

		if S.espFruits then
			for _, v in ipairs(Svc.WS:GetChildren()) do
				if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit", 1, true) then
					local h = v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart", true)
					if h then
						mark(h, h.Position, "🍇 " .. v.Name, Color3.fromRGB(255, 95, 220), false)
					end
				end
			end
		end
		if S.espPlayers then
			for _, p in ipairs(Svc.Players:GetPlayers()) do
				if p ~= lp and p.Character then
					local hrp = p.Character:FindFirstChild("HumanoidRootPart")
					local ph = p.Character:FindFirstChildOfClass("Humanoid")
					if hrp and ph and ph.Health > 0 then
						mark(hrp, hrp.Position, p.Name, Color3.fromRGB(56, 189, 248), false)
					end
				end
			end
		end
		if S.espEnemies or S.espBoss then
			local ef = Util.enemies()
			if ef then
				for _, m in ipairs(ef:GetChildren()) do
					local hrp = m:FindFirstChild("HumanoidRootPart")
					local mh = m:FindFirstChildOfClass("Humanoid")
					if hrp and mh and mh.Health > 0 then
						local ib = Combat.isBoss(m)
						if (ib and S.espBoss) or (not ib and S.espEnemies) then
							mark(hrp, hrp.Position, m.Name, ib and Color3.fromRGB(255, 85, 85) or Color3.fromRGB(255, 195, 65), not ib)
						end
					end
				end
			end
		end
		if S.espGifts then
			World.startGiftScan(false)
			if os.clock() - lg > 1.5 then
				lg, gc = os.clock(), {}
				local fg, fc = World.scanFastGiftSources()
				local seenE = {}
				for _, it in ipairs(fg) do
					if it.part and not seenE[it.part] then
						seenE[it.part] = true
						gc[#gc + 1] = {p = it.part, t = "🎁 هدية"}
					end
				end
				for _, it in ipairs(RT.giftCandidates) do
					if it.part and not seenE[it.part] then
						seenE[it.part] = true
						gc[#gc + 1] = {p = it.part, t = "🎁 هدية"}
					end
				end
				for _, it in ipairs(fc) do
					if it.part and not seenE[it.part] then
						seenE[it.part] = true
						gc[#gc + 1] = {p = it.part, t = "🍬 كاندي"}
					end
				end
			end
			for _, it in ipairs(gc) do
				if it.p and it.p.Parent then
					mark(it.p, it.p.Position, it.t, Color3.fromRGB(59, 130, 246), false)
				end
			end
		end
		if S.espChest then
			if os.clock() - lc > 4 then
				lc, cc = os.clock(), {}
				local cm = Svc.WS:FindFirstChild("ChestModels")
				if cm then
					for _, d in ipairs(cm:GetDescendants()) do
						if d:IsA("BasePart") and d.Transparency < 1 then
							cc[#cc + 1] = d
						end
					end
				end
			end
			for _, d in ipairs(cc) do
				if d.Parent and d.Transparency < 1 then
					mark(d, d.Position, "صندوق", Color3.fromRGB(255, 215, 80), true)
				end
			end
		end
		if S.espFlowers then
			for _, fn in ipairs({"Flower1", "Flower2"}) do
				local fl = Svc.WS:FindFirstChild(fn)
				local p = fl and World.findVisiblePart(fl)
				if p then
					mark(p, p.Position, "🌸 " .. fn, Color3.fromRGB(255, 120, 180), false)
				end
			end
		end
		if S.espBerries or S.espMirage or S.espGear or S.espSeaLairs then
			if os.clock() - lx > 4 then
				lx, xc = os.clock(), {}
				local mp = Svc.WS:FindFirstChild("Map")
				if mp then
					if S.espMirage then
						local mi = mp:FindFirstChild("MysticIsland")
						local mpP = mi and (mi:IsA("BasePart") and mi or mi:FindFirstChildWhichIsA("BasePart", true))
						if mpP then
							xc[#xc + 1] = {p = mpP, t = "🏝️ Mirage Island", c = Color3.fromRGB(168, 85, 247), nh = false}
						end
					end
					if S.espGear then
						local mi = mp:FindFirstChild("MysticIsland")
						if mi then
							for _, d in ipairs(mi:GetDescendants()) do
								if d:IsA("BasePart") and d.Name:lower():find("gear", 1, true) and d.Transparency < 1 then
									xc[#xc + 1] = {p = d, t = "⚙️ Blue Gear", c = Color3.fromRGB(56, 189, 248), nh = false}
								end
							end
						end
					end
					if S.espBerries or S.espSeaLairs then
						local checked = 0
						for _, d in ipairs(mp:GetDescendants()) do
							checked = checked + 1
							if checked > 25000 then break end
							if d:IsA("BasePart") or d:IsA("Model") then
								local nl = d.Name:lower()
								if S.espBerries and nl:find("berry", 1, true) then
									local p = World.findVisiblePart(d)
									if p then xc[#xc + 1] = {p = p, t = "🍓 Berry", c = Color3.fromRGB(244, 63, 94), nh = true} end
								elseif S.espSeaLairs and (nl:find("sea lair", 1, true) or nl:find("seadungeon", 1, true)) then
									local p = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
									if p then xc[#xc + 1] = {p = p, t = "🏛️ " .. d.Name, c = Color3.fromRGB(45, 212, 191), nh = false} end
								end
							end
						end
					end
				end
			end
			for _, it in ipairs(xc) do
				if it.p and it.p.Parent then
					mark(it.p, it.p.Position, it.t, it.c, it.nh)
				end
			end
		end
		if S.espNpcs or S.espDealer then
			local nf = Svc.WS:FindFirstChild("NPCs")
			if nf then
				for _, m in ipairs(nf:GetChildren()) do
					local p = m:FindFirstChild("HumanoidRootPart")
					if p then
						local nl = m.Name:lower()
						local isD = nl:find("dealer", 1, true) or nl:find("gacha", 1, true) or nl:find("cousin", 1, true) or nl:find("legendary", 1, true)
						if (isD and S.espDealer) or S.espNpcs then
							mark(p, p.Position, m.Name, isD and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(100, 240, 150), not isD)
						end
					end
				end
			end
		end
		if S.espIsland then
			local mp = Svc.WS:FindFirstChild("Map")
			if mp then
				for _, ch in ipairs(mp:GetChildren()) do
					local p = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true)
					if p then
						mark(p, p.Position, ch.Name, Color3.fromRGB(120, 210, 255), true)
					end
				end
			end
		end
		if S.espSea then
			local sf = Util.seaBeasts()
			if sf then
				for _, m in ipairs(sf:GetChildren()) do
					local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
					if p then
						mark(p, p.Position, m.Name, Color3.fromRGB(80, 180, 255), false)
					end
				end
			end
		end
		local rm = {}
		for k in pairs(tracked) do
			if not used[k] then
				rm[#rm + 1] = k
			end
		end
		for _, k in ipairs(rm) do
			drop(k)
		end
	end

	task.spawn(function()
		while not RT.stopped do
			task.wait(0.7)
			local any = anyEspEnabled()
			if any and Util.alive() then
				pcall(tickESP)
			elseif not any and next(tracked) ~= nil then
				local ks = {}
				for k in pairs(tracked) do
					ks[#ks + 1] = k
				end
				for _, k in ipairs(ks) do
					drop(k)
				end
			end
		end
	end)
end

-- ===================== 16) Live Status & Config Persistence =====================
do
	local d = Util.loadConfig()
	if d then
		for k, v in pairs(d) do
			if S[k] ~= nil and type(S[k]) == type(v) then
				S[k] = v
			end
		end
	end
	-- Validate sea-specific material selection after loading config
	local validMat, firstMat = false, ""
	for i, m in ipairs(DB.Materials[SEA] or {}) do
		if i == 1 then firstMat = m.name end
		if m.name == S.material then validMat = true end
	end
	if not validMat then
		S.material = firstMat
	end

	UI.refreshAll()
	UI.fit()
	applyWhite(S.whiteScreen)
	Util.applyAntiAfk(S.antiAfk)
	Util.applyRemoveVFX(S.removeVFX)
	if S.codexAimHook and ENV.canHookAim then
		Combat.installCodexAimHook()
	end
	if ENV.setfpscap and S.fpsCap then
		pcall(ENV.setfpscap, S.fpsCap)
	end
	if S.autoGiftBoxes or S.autoChristmas or S.espGifts then
		World.startGiftScan(true)
	end
	local h = Util.hum()
	if h then
		if not Util.boat() then
			h.WalkSpeed = S.walkSpeed
		end
		h.UseJumpPower = true
		h.JumpPower = S.jumpPower
	end
end

task.spawn(function()
	local lastW, lastWorld, flags = 0, 0, {mir = false, kit = false, xmas = false}
	while not RT.stopped do
		task.wait(0.6)
		pcall(function()
			local lv, exp, beli, frag = Util.lvl(), "?", 0, 0
			pcall(function()
				exp = tostring(lp.Data.Exp.Value)
				beli = lp.Data.Money.Value
				frag = lp.Data.Fragments and lp.Data.Fragments.Value or 0
			end)
			UIx.status.Text = string.format("Lv.%d/3000  |  $%s  |  f%s  |  EXP %s", lv, tostring(beli), tostring(frag), exp)
			UIx.world.Text = string.format(
				"البحر %d  |  لاعبون: %d  |  %s%s",
				SEA,
				#Svc.Players:GetPlayers(),
				RT.currentTask,
				(S.autoGiftBoxes and RT.giftStatusText ~= "") and (" • " .. RT.giftStatusText) or ""
			)
			if RT.whiteLbl then
				RT.whiteLbl.Text = string.format("AFK • Lv.%d | $%s | %s", lv, tostring(beli), RT.currentTask)
			end
			local f = World.nearestFruit()
			if os.clock() - lastWorld > 4 then
				lastWorld = os.clock()
				local mp = Svc.WS:FindFirstChild("Map")
				flags.mir = mp and mp:FindFirstChild("MysticIsland") ~= nil or false
				flags.kit = mp and mp:FindFirstChild("KitsuneIsland") ~= nil or false
				flags.xmas = mp and (mp:FindFirstChild("North Pole") ~= nil or mp:FindFirstChild("Christmas Island") ~= nil) or false
			end
			UIx.events.Text = string.format(
				"فاكهة: %s  |  Mirage: %s  |  Kitsune: %s  |  Xmas: %s",
				f and f.Name or "لا",
				flags.mir and "نعم" or "لا",
				flags.kit and "نعم" or "لا",
				flags.xmas and "نعم" or "لا"
			)
			local qv, qt = Quest.detect()
			if qv and qt ~= "" then
				UIx.questLbl.Text = "المهمة النشطة: " .. qt
			else
				local q = Quest.forLevel(lv)
				UIx.questLbl.Text = q and ("المهمة التالية: " .. q.mob .. " (Lv." .. q.min .. ")") or "—"
			end
		end)
		if os.clock() - lastW > 4 then
			lastW = os.clock()
			pcall(function()
				local l, seen = {"auto"}, {auto = true}
				for _, box in ipairs({Util.char(), Util.bag()}) do
					if box then
						for _, t in ipairs(box:GetChildren()) do
							if t:IsA("Tool") and not Combat.isPhysicalFruitItem(t) and not seen[t.Name] then
								seen[t.Name] = true
								l[#l + 1] = t.Name
							end
						end
					end
				end
				UIx.weaponDrop.setOptions(l)
			end)
		end
	end
end)

task.spawn(function()
	local last = ""
	while not RT.stopped do
		task.wait(4)
		if S.autoSaveCfg and ENV.writefile and Svc.HTTP then
			pcall(function()
				local enc = Svc.HTTP:JSONEncode(S)
				if enc ~= last then
					last = enc
					Util.saveConfig()
				end
			end)
		end
	end
end)

Util.toast("BF Legend Ultra 14.0", string.format("X Blue Ready (%s • %d/15 قدرة)", ENV.executorKind, ENV.capCount))

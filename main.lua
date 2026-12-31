--[[
	BF LEGEND ULTRA v14.0 — Shield X Blue Edition (Codex & Delta)
	Clean From-Scratch Single-Owner Luau Rebuild for Blox Fruits v31.0.2+ (Sea 1/2/3, Lv. 1–3000)

	Core Architecture & Guarantees:
	  1. Custom Transparent Shield Emblem:
	     • Embeds & caches the custom blue shield PNG (writefile + getcustomasset) for the floating
	       draggable toggle icon and window header badge, with clean fallback if getcustomasset is absent.
	  2. Zero Floating Mobile Cursor:
	     • Enforces MouseIconEnabled = false on touch devices and removes SendMouseMoveEvent /
	       SendMouseButtonEvent / VirtualUser:ClickButton1 on mobile, using GUI-guarded SendTouchEvent.
	  3. Unified Single-Owner Combat & Click Engine (v31.0.2+):
	     • TASKS owns weapon switching & target locking; stepAttack never calls EquipTool.
	     • RE/RegisterAttack + RE/RegisterHit with dynamic attackId, <=72 stud server-safe range,
	       and automatic Head <-> HumanoidRootPart HP-drop probing across Melee, Sword, and Fruit.
	     • Fruit M1 (فاكهة كلك) aims character & camera downward at the target, fires LeftClickRemote
	       (RemoteEvent & RemoteFunction), activates tool, and supports fixed Codex __namecall aim hook.
	     • Manual Fast Attack (Tool.Activated hook) and standalone Kill Aura work even when Auto Level is off.
	  4. Complete Quests, Events & UI Stability:
	     • Full Lv. 1–3000 quest brackets, wrong-quest auto-abandon, throttled spawn patrol,
	       strict gift-event mob guard filtering, ^Island%d+ raid tracking, Boss Quests, Race V2/V4,
	       Mirage & Kitsune automation, nil-safe TASKS, and drag-guarded Shield UI.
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
	ENV.getcustomasset = fn(getcustomasset) or fn(getsynasset)
	ENV.base64decode = (type(crypt) == "table" and fn(crypt.base64decode))
		or (type(syn) == "table" and type(syn.crypt) == "table" and type(syn.crypt.base64) == "table" and fn(syn.crypt.base64.decode))
		or fn(base64_decode)
		or fn(base64decode)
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

-- ===================== 2) Services & Core Utilities =====================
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
	closeClick = true,
	clickDistance = 4,
	farmHeight = 5,
	bringMobs = true,
	bringRadius = 280,
	verifiedBring = true,
	fastAttack = true,
	hitAllMobs = true,
	fastDelay = 0.02,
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
	patrolAllIslands = true,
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
	-- Items, Races & Fishing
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
	-- Single-owner combat state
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
	lastManualAt = 0,
	lastBusoAt = 0,
	lastSkillAt = 0,
	skillCycleIdx = 0,
	lastFruitM1At = 0,
	lastFruitActAt = 0,
	lastToolActAt = 0,
	lastMeleeM1At = 0,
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
	meleeUseHead = true,
	meleeProbeMob = nil,
	meleeProbeHP = 0,
	meleeProbeSince = 0,
	meleeNeedsActivate = false,
	internalActivate = false,
	hookedTools = setmetatable({}, {__mode = "k"}),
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
	lockedGiftBroken = false,
	giftPatrolIdx = 0,
	giftPatrolArrivedAt = 0,
	giftPatrolMaxWait = 0,
	visitedPatrolIslands = {},
	lastPatrolKey = "",
	-- Navigation & UI state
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
	uiMain = nil,
	uiFab = nil,
	whiteGui = nil,
	whiteLbl = nil,
	afkDisabled = false,
	idledHooked = false,
	aimHookInstalled = false,
	vfxConn = nil,
	shieldAsset = nil,
}

local Util = {}

function Util.char() return lp.Character end
function Util.root() local c = lp.Character; return c and c:FindFirstChild("HumanoidRootPart") end
function Util.hum() local c = lp.Character; return c and c:FindFirstChildOfClass("Humanoid") end
function Util.bag() return lp:FindFirstChild("Backpack") end
function Util.enemies() return Svc.WS and Svc.WS:FindFirstChild("Enemies") end
function Util.seaBeasts() return Svc.WS and Svc.WS:FindFirstChild("SeaBeasts") end
function Util.alive() local h = Util.hum(); return h ~= nil and h.Health > 0 and Util.root() ~= nil end

function Util.lvl()
	local d = lp:FindFirstChild("Data")
	local l = d and d:FindFirstChild("Level")
	return l and tonumber(l.Value) or 1
end

function Util.vec(v)
	if typeof(v) == "Vector3" then return v end
	if typeof(v) == "CFrame" then return v.Position end
	if type(v) == "table" and v[1] and v[2] and v[3] then return Vector3.new(v[1], v[2], v[3]) end
	return nil
end

function Util.boat()
	local h = Util.hum()
	local seat = h and h.SeatPart
	return seat and seat:FindFirstAncestorOfClass("Model") or nil
end

function Util.getTool(name)
	if not name or name == "" then return nil end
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
	local t, h, c = Util.getTool(name), Util.hum(), Util.char()
	if t and h and c and h.Health > 0 then
		if c:FindFirstChildOfClass("Tool") ~= t then
			pcall(function() h:EquipTool(t) end)
			RT.lastEquipAt = os.clock()
		end
		return t
	end
	return nil
end

function Util.toast(title, text)
	if S.disableNotify or not Svc.SG then return end
	pcall(function()
		Svc.SG:SetCore("SendNotification", {
			Title = tostring(title or "BF Legend"),
			Text = tostring(text or ""),
			Duration = 4,
		})
	end)
end

function Util.connect(sig, fn)
	if not sig then return nil end
	local c = sig:Connect(fn)
	RT.conns[#RT.conns + 1] = c
	return c
end

function Util.isMobile()
	return Svc.UIS ~= nil and Svc.UIS.TouchEnabled == true
end

function Util.hideMobileCursor()
	if Svc.UIS and Util.isMobile() then
		pcall(function() Svc.UIS.MouseIconEnabled = false end)
	end
end

Util.hideMobileCursor()
if Svc.UIS and Util.isMobile() then
	Util.connect(Svc.UIS:GetPropertyChangedSignal("MouseIconEnabled"), function()
		if not RT.stopped and Svc.UIS.MouseIconEnabled then
			Util.hideMobileCursor()
		end
	end)
end

function Util.getGuiParent()
	if S.useHiddenUI and ENV.gethui then
		local ok, h = pcall(ENV.gethui)
		if ok and typeof(h) == "Instance" then return h end
	end
	if Svc.CoreGui then
		local ok = pcall(function() return Svc.CoreGui.Name end)
		if ok then return Svc.CoreGui end
	end
	return lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 10)
end

function Util.applyAntiAfk(enable)
	if enable and ENV.getconnections and not RT.afkDisabled then
		pcall(function()
			for _, conn in ipairs(ENV.getconnections(lp.Idled)) do
				if conn.Disable then conn:Disable(); RT.afkDisabled = true
				elseif conn.Disconnect then conn:Disconnect(); RT.afkDisabled = true end
			end
		end)
	end
	if enable and not RT.idledHooked then
		RT.idledHooked = true
		Util.connect(lp.Idled, function()
			if RT.stopped or not S.antiAfk or RT.afkDisabled then return end
			pcall(function()
				if Util.isMobile() and Svc.VIM then
					Svc.VIM:SendKeyEvent(true, Enum.KeyCode.Unknown, false, game)
					task.wait(0.02)
					Svc.VIM:SendKeyEvent(false, Enum.KeyCode.Unknown, false, game)
				elseif Svc.VU then
					local cam = Svc.WS and Svc.WS.CurrentCamera
					Svc.VU:CaptureController()
					if cam then
						Svc.VU:Button2Down(Vector2.zero, cam.CFrame)
						task.wait(0.08)
						Svc.VU:Button2Up(Vector2.zero, cam.CFrame)
					end
				end
			end)
		end)
	end
end

function Util.applyRemoveVFX(enable)
	if not enable then
		if RT.vfxConn then pcall(function() RT.vfxConn:Disconnect() end); RT.vfxConn = nil end
		return
	end
	pcall(function()
		if Svc.Light then Svc.Light.GlobalShadows = false; Svc.Light.FogEnd = 1e6 end
		local function muteVfx(v)
			if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") then
				v.Enabled = false
			end
		end
		for _, v in ipairs(Svc.WS:GetDescendants()) do muteVfx(v) end
		if not RT.vfxConn then
			RT.vfxConn = Util.connect(Svc.WS.DescendantAdded, function(v)
				if S.removeVFX then pcall(muteVfx, v) end
			end)
		end
	end)
end

local CFG_DIR = "BFLegendUltra"
local CFG_PATH = CFG_DIR .. "/config_v14.json"
local CFG_FALLBACK = "BFLegend_Config_v14.json"

function Util.saveConfig()
	if not (ENV.writefile and Svc.HTTP) then return false end
	return pcall(function()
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
end

function Util.loadConfig()
	if not (ENV.readfile and ENV.isfile and Svc.HTTP) then return nil end
	local path = (ENV.isfile(CFG_PATH) and CFG_PATH) or (ENV.isfile(CFG_FALLBACK) and CFG_FALLBACK)
	if not path then return nil end
	local ok, data = pcall(function() return Svc.HTTP:JSONDecode(ENV.readfile(path)) end)
	return (ok and type(data) == "table") and data or nil
end

-- ===================== 4) Custom Embedded Shield Icon Asset =====================
local Assets = {}
Assets.SHIELD_B64 = [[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]]

local function pureBase64Decode(data)
	local b = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local clean = data:gsub("[^" .. b .. "=]", "")
	return (clean:gsub(".", function(x)
		if x == "=" then return "" end
		local r, f = "", (b:find(x, 1, true) - 1)
		for i = 6, 1, -1 do
			r = r .. (f % 2 ^ i - f % 2 ^ (i - 1) > 0 and "1" or "0")
		end
		return r
	end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(x)
		if #x ~= 8 then return "" end
		local c = 0
		for i = 1, 8 do
			c = c + (x:sub(i, i) == "1" and 2 ^ (8 - i) or 0)
		end
		return string.char(c)
	end))
end

function Assets.resolveShieldIcon()
	if RT.shieldAsset then return RT.shieldAsset end
	if not ENV.getcustomasset then return nil end

	local chosenPath = nil
	if ENV.isfile then
		for _, p in ipairs({
			CFG_DIR .. "/shield_icon_v2.png",
			"shield_icon.png",
			"BFLegend_Ultra_v14_XBlue/shield_icon.png",
		}) do
			local okE, exists = pcall(ENV.isfile, p)
			if okE and exists then
				if ENV.readfile then
					local okR, raw = pcall(ENV.readfile, p)
					if okR and type(raw) == "string" and #raw > 1000 and raw:sub(1, 4) == "\137PNG" then
						chosenPath = p
						break
					end
				else
					chosenPath = p
					break
				end
			end
		end
	end

	if not chosenPath and ENV.writefile then
		local cleanB64 = Assets.SHIELD_B64:gsub("%s+", "")
		if #cleanB64 > 100 then
			local okD, bytes = false, nil
			if ENV.base64decode then
				okD, bytes = pcall(ENV.base64decode, cleanB64)
			end
			if not okD or type(bytes) ~= "string" or #bytes < 1000 then
				okD, bytes = pcall(pureBase64Decode, cleanB64)
			end
			if okD and type(bytes) == "string" and #bytes > 1000 then
				if ENV.isfolder and ENV.makefolder and not ENV.isfolder(CFG_DIR) then
					pcall(ENV.makefolder, CFG_DIR)
				end
				local target = (ENV.isfolder and ENV.isfolder(CFG_DIR)) and (CFG_DIR .. "/shield_icon_v2.png") or "BFLegend_ShieldIcon_v2.png"
				local okW = pcall(ENV.writefile, target, bytes)
				if okW then chosenPath = target end
			end
		end
	end

	if chosenPath then
		local okA, asset = pcall(ENV.getcustomasset, chosenPath)
		if okA and type(asset) == "string" and asset ~= "" then
			RT.shieldAsset = asset
			return asset
		end
	end
	return nil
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
	local ok, res = pcall(function() return Net.CommF:InvokeServer(unpackFn(args)) end)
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
							if not Net.atk and nl:find("registerattack", 1, true) then Net.atk = ch end
							if not Net.hit and nl:find("registerhit", 1, true) then Net.hit = ch end
						end
					end
				end
			end
		end
		if Net.Remotes then Net.commE = Net.Remotes:FindFirstChild("CommE") end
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

DB.BossQuests = {
	["The Gorilla King"] = {"JungleQuest", 3},
	["Bobby"] = {"BuggyQuest1", 3},
	["Yeti"] = {"SnowQuest", 3},
	["Vice Admiral"] = {"MarineQuest2", 2},
	["Warden"] = {"ImpelQuest", 1},
	["Chief Warden"] = {"ImpelQuest", 2},
	["Swan"] = {"ImpelQuest", 3},
	["Magma Admiral"] = {"MagmaQuest", 3},
	["Magma General"] = {"MagmaQuest", 3},
	["Fishman Lord"] = {"FishmanQuest", 3},
	["Wysper"] = {"SkyExp1Quest", 3},
	["Sky Warlord"] = {"SkyExp1Quest", 3},
	["Thunder God"] = {"SkyExp2Quest", 3},
	["Lightning God"] = {"SkyExp2Quest", 3},
	["Cyborg"] = {"FountainQuest", 3},
	["Diamond"] = {"Area1Quest", 3},
	["Jeremy"] = {"Area2Quest", 3},
	["Fajita"] = {"MarineQuest3", 3},
	["Smoke Admiral"] = {"IceSideQuest", 3},
	["Awakened Ice Admiral"] = {"FrostQuest", 3},
	["Tide Keeper"] = {"ForgottenQuest", 3},
	["Stone"] = {"PiratePortQuest", 3},
	["Island Empress"] = {"AmazonQuest2", 3},
	["Kilo Admiral"] = {"MarineTreeIsland", 3},
	["Captain Elephant"] = {"DeepForestIsland", 3},
	["Beautiful Pirate"] = {"DeepForestIsland2", 3},
	["Cake Queen"] = {"IceCreamIslandQuest", 3},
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

DB.SwordSet, DB.GunSet, DB.FruitSet = {}, {}, {}
for _, n in ipairs(DB.Swords) do DB.SwordSet[n:lower()] = true end
for _, n in ipairs(DB.Guns) do DB.GunSet[n:lower()] = true end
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
	if not S.usePortals or S.autoRaid or S.autoDungeon then return false end
	local now = os.clock()
	if now - Nav.lastPortal < 1.2 then return false end
	local r = Util.root()
	if not r then return false end
	local cur = r.Position

	if SEA == 1 and cur.X > 40000 and destPos.X < 40000 then
		Nav.lastPortal = now; Net.comm("requestEntrance", Vector3.new(3864.68, 6.73, -1926.21)); task.wait(0.35); return true
	end
	if SEA == 2 and cur.Z > 25000 and destPos.Z < 25000 then
		Nav.lastPortal = now; Net.comm("requestEntrance", Vector3.new(-6508.55, 89.03, -132.83)); task.wait(0.35); return true
	end

	local list = DB.Portals[SEA]
	if not list then return false end
	for _, p in ipairs(list) do
		if p.zone and p.zone(destPos) and not p.zone(cur) then
			Nav.lastPortal = now; Net.comm("requestEntrance", p.pos); task.wait(0.35)
			local nr = Util.root()
			if nr and (nr.Position - p.pos).Magnitude < 2500 then return true end
		end
	end

	if now < (RT.portalCooldownUntil or 0) or destPos.Y < -500 or cur.Y < -500 then return false end
	local curDist = (destPos - cur).Magnitude
	if curDist < 3200 then return false end

	local bp, bd = nil, curDist - 1200
	for _, p in ipairs(list) do
		if not p.zone then
			local d = (destPos - p.pos).Magnitude
			if d < bd then bd = d; bp = p.pos end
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
	if not RT.noclipActive then return end
	RT.noclipActive = false
	local c, h = Util.char(), Util.hum()
	if c then
		for _, name in ipairs({"HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso"}) do
			local p = c:FindFirstChild(name)
			if p and p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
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
	RT.isHover = false; RT.hoverPos = nil; RT.lookTarget = nil
	if RT.farmBV then pcall(function() RT.farmBV:Destroy() end); RT.farmBV = nil end
	local h = Util.hum()
	if h and not RT.isMoving and not S.fly then pcall(function() h.PlatformStand = false end) end
end

function Nav.cancelMove()
	if RT.activeTween then pcall(function() RT.activeTween:Cancel() end); RT.activeTween = nil end
	RT.isMoving = false
	local h = Util.hum()
	if h and not RT.isHover and not S.fly then pcall(function() h.PlatformStand = false end) end
end

function Nav.stopFly()
	if RT.flyBV then pcall(function() RT.flyBV:Destroy() end); RT.flyBV = nil end
	if RT.flyBG then pcall(function() RT.flyBG:Destroy() end); RT.flyBG = nil end
end

function Nav.goTo(target, speed, stopCheck)
	if RT.stopped then return false end
	local r = Util.root()
	local pos = Util.vec(target)
	if not r or not pos then return false end
	local h = Util.hum()
	if h and h.Sit and not S.autoSail and not S.pressF then pcall(function() h.Sit = false end) end

	Nav.tryPortal(pos)
	r = Util.root(); if not r then return false end
	local d = (pos - r.Position).Magnitude
	if d <= 10 then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
		return true
	end

	local function seg(segPos, ovSpd, retried)
		local cr, ch = Util.root(), Util.hum()
		if not cr then return false end
		local dist = (segPos - cr.Position).Magnitude
		if dist <= 10 then
			cr.AssemblyLinearVelocity = Vector3.zero
			cr.CFrame = CFrame.new(segPos) * (cr.CFrame - cr.CFrame.Position)
			return true
		end
		Nav.cancelMove()
		RT.isMoving = true
		if ch then pcall(function() ch.PlatformStand = true end) end
		local spd = math.clamp(ovSpd or speed or S.tweenSpeed or 300, 80, 350)
		local dur = math.max(0.03, dist / spd)
		local tw = Svc.Tween:Create(cr, TweenInfo.new(dur, Enum.EasingStyle.Linear), {
			CFrame = CFrame.new(segPos) * (cr.CFrame - cr.CFrame.Position),
		})
		RT.activeTween = tw
		local done = false
		local conn = tw.Completed:Connect(function() done = true end)
		tw:Play()
		local t0, bestD, rebounced = os.clock(), dist, false
		while not done do
			if RT.stopped or not Util.alive() or (stopCheck and stopCheck()) or (os.clock() - t0 > dur + 3.5) then
				pcall(function() tw:Cancel() end)
				if conn then conn:Disconnect() end
				if RT.activeTween == tw then RT.activeTween = nil end
				RT.isMoving = false
				local nh = Util.hum()
				if nh and not RT.isHover and not S.fly then pcall(function() nh.PlatformStand = false end) end
				return false
			end
			local nr = Util.root()
			if nr then
				local cd = (segPos - nr.Position).Magnitude
				if cd < bestD then bestD = cd
				elseif cd > bestD + 140 then rebounced = true; pcall(function() tw:Cancel() end); break end
				nr.AssemblyLinearVelocity = Vector3.zero
				nr.AssemblyAngularVelocity = Vector3.zero
			end
			Svc.Run.Heartbeat:Wait()
		end
		if conn then conn:Disconnect() end
		if RT.activeTween == tw then RT.activeTween = nil end
		RT.isMoving = false
		if rebounced and not retried and not RT.stopped and Util.alive() and (not stopCheck or not stopCheck()) then
			task.wait(0.15)
			return seg(segPos, math.max(180, math.min(250, spd * 0.8)), true)
		end
		local nh = Util.hum()
		if nh and not RT.isHover and not S.fly then pcall(function() nh.PlatformStand = false end) end
		return not rebounced
	end

	if d > 350 and pos.Y > -150 and r.Position.Y > -150 then
		local minCruise = (d > 900) and 125 or 55
		local cruiseY = math.max(pos.Y + 14, r.Position.Y, minCruise)
		if r.Position.Y < minCruise - 15 then
			if not seg(Vector3.new(r.Position.X, cruiseY, r.Position.Z)) then return false end
		end
		if math.abs(cruiseY - pos.Y) > 18 then
			if not seg(Vector3.new(pos.X, cruiseY, pos.Z)) then return false end
		end
	end
	return seg(pos)
end

function Nav.smartTP(target)
	Nav.cancelMove()
	local r, pos = Util.root(), Util.vec(target)
	if not r or not pos then return end
	Nav.tryPortal(pos)
	r = Util.root(); if not r then return end
	if (pos - r.Position).Magnitude <= 320 then
		pcall(function() r.AssemblyLinearVelocity = Vector3.zero; r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position) end)
	else
		Nav.goTo(pos, math.clamp(S.tweenSpeed or 300, 250, 320))
	end
end

function Nav.touch(part, useTweenFallback)
	if not part or not part.Parent then return end
	local r = Util.root(); if not r then return end
	local ok = false
	if ENV.firetouchinterest then
		ok = pcall(function() ENV.firetouchinterest(r, part, 0); task.wait(0.04); ENV.firetouchinterest(r, part, 1) end)
	end
	if (r.Position - part.Position).Magnitude <= 35 then
		pcall(function() r.AssemblyLinearVelocity = Vector3.zero; r.CFrame = part.CFrame end)
		task.wait(0.06)
	elseif not ok then
		if useTweenFallback then Nav.goTo(part.Position) else Nav.smartTP(part.Position) end
	end
end

function Nav.prompt(pr)
	if not pr or not pr:IsA("ProximityPrompt") then return end
	pcall(function()
		if ENV.fireproximityprompt then ENV.fireproximityprompt(pr)
		else pr:InputHoldBegin(); task.wait(pr.HoldDuration or 0.1); pr:InputHoldEnd() end
	end)
end

function Nav.clicks(parent)
	if not parent or not ENV.fireclickdetector then return end
	for _, d in ipairs(parent:GetDescendants()) do
		if d:IsA("ClickDetector") then pcall(ENV.fireclickdetector, d) end
	end
end

function Nav.islandPos(name)
	if not name or name == "" then return nil end
	local base = DB.Islands[SEA]
	if base and base[name] then return Util.vec(base[name]) end
	local map = Svc.WS:FindFirstChild("Map")
	local mdl = map and (map:FindFirstChild(name) or map:FindFirstChild(name, true))
	if mdl then
		if mdl:IsA("Model") then
			local ok, cf = pcall(function() return mdl:GetBoundingBox() end)
			if ok and cf then return cf.Position + Vector3.new(0, 14, 0) end
		elseif mdl:IsA("BasePart") then
			return mdl.Position + Vector3.new(0, 14, 0)
		end
	end
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations")
	local n = loc and loc:FindFirstChild(name)
	if n and n:IsA("BasePart") then return n.Position + Vector3.new(0, 14, 0) end
	return nil
end

function Nav.findNPC(name)
	if not name or name == "" then return nil end
	local nf = Svc.WS:FindFirstChild("NPCs"); if not nf then return nil end
	local low = name:lower()
	for _, m in ipairs(nf:GetChildren()) do
		if m:IsA("Model") and m.Name:lower():find(low, 1, true) then return m end
	end
	return nil
end

function Nav.npcPos(name)
	local m = Nav.findNPC(name)
	if m then
		local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
		if p then return p.Position + Vector3.new(0, 4, 0) end
	end
	local tbl = DB.NPCs[SEA]
	return (tbl and tbl[name]) or nil
end

function Nav.findByName(names, maxDist, rootFolder, requireVis)
	local r = Util.root()
	if not r or not names or #names == 0 then return nil end
	local best, bd, lows = nil, maxDist or math.huge, {}
	for i, k in ipairs(names) do lows[i] = k:lower() end
	local function hit(n) local nl = n:lower(); for i = 1, #lows do if nl:find(lows[i], 1, true) then return true end end; return false end
	local q, head, seen = {rootFolder or Svc.WS}, 1, 0
	while head <= #q and seen < 40000 do
		local cur = q[head]; head = head + 1; seen = seen + 1
		if seen % 1500 == 0 then task.wait() end
		for _, ch in ipairs(cur:GetChildren()) do
			if ch:IsA("BasePart") or ch:IsA("Model") or ch:IsA("Folder") then
				if (ch:IsA("BasePart") or ch:IsA("Model")) and hit(ch.Name) then
					local p = ch:IsA("BasePart") and ch or (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildWhichIsA("BasePart", true))
					if p and p:IsA("BasePart") and (not requireVis or p.Transparency < 1) then
						local d = (p.Position - r.Position).Magnitude
						if d < bd then bd = d; best = p end
					end
				end
				if (ch:IsA("Model") or ch:IsA("Folder")) and ch.Name ~= "BFL_ESP" then q[#q + 1] = ch end
			end
		end
	end
	return best
end

function Nav.findModelByName(names, maxDist, rootFolder)
	local r = Util.root()
	if not r or not names or #names == 0 then return nil end
	local best, bd, lows = nil, maxDist or math.huge, {}
	for i, k in ipairs(names) do lows[i] = k:lower() end
	local function hit(n) local nl = n:lower(); for i = 1, #lows do if nl:find(lows[i], 1, true) then return true end end; return false end
	local q, head, seen = {rootFolder or Svc.WS}, 1, 0
	while head <= #q and seen < 40000 do
		local cur = q[head]; head = head + 1; seen = seen + 1
		if seen % 1500 == 0 then task.wait() end
		for _, ch in ipairs(cur:GetChildren()) do
			if ch:IsA("Model") then
				if hit(ch.Name) then
					local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildWhichIsA("BasePart", true)
					if hrp then local d = (hrp.Position - r.Position).Magnitude; if d < bd then bd = d; best = ch end end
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
	if Util.boat() then return true end
	local r, h = Util.root(), Util.hum()
	if not r or not h or h.Health <= 0 then return false end
	local boats = Svc.WS:FindFirstChild("Boats")
	local bestSeat, bestD = nil, 450
	for _, container in ipairs({boats, Svc.WS}) do
		if container then
			for _, m in ipairs(container:GetChildren()) do
				if m:IsA("Model") then
					local vs = m:FindFirstChildWhichIsA("VehicleSeat", true)
					if vs and not vs.Occupant then
						local d = (vs.Position - r.Position).Magnitude
						if d < bestD then bestD = d; bestSeat = vs end
					end
				end
			end
			if bestSeat then break end
		end
	end
	if bestSeat then
		if bestD > 18 then Nav.smartTP(bestSeat.Position + Vector3.new(0, 3, 0)) end
		pcall(function() bestSeat:Sit(h) end)
		local pr = bestSeat:FindFirstChildWhichIsA("ProximityPrompt", true) or (bestSeat.Parent and bestSeat.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
		if pr then Nav.prompt(pr) end
		return Util.boat() ~= nil
	end
	return false
end

function Nav.httpGet(url)
	if type(game.HttpGet) == "function" then return game:HttpGet(url) end
	if ENV.request then local res = ENV.request({Url = url, Method = "GET"}); return res and res.Body end
	error("HTTP غير متاح في هذا المنفّذ")
end

function Nav.serverHop(lowPlayers)
	local ok, err = pcall(function()
		local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=" .. (lowPlayers and "Asc" or "Desc") .. "&limit=100"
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
	if not ok then Util.toast("BF Legend Ultra 14.0", "تعذر التبديل: " .. tostring(err)) end
end

-- ===================== 8) Single-Owner Combat & Click Engine =====================
local Combat = {}

function Combat.installCodexAimHook()
	if RT.aimHookInstalled or not ENV.canHookAim then return false end
	RT.aimHookInstalled = true
	local ok = pcall(function()
		local old
		old = ENV.hookmetamethod(game, "__namecall", ENV.newcclosure(function(self, ...)
			if not RT.stopped and S.codexAimHook and RT.aimLockPos and not ENV.checkcaller() then
				if ENV.getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
					local c = lp.Character
					if c and self:IsDescendantOf(c) then
						local rest = {...}
						local r = c:FindFirstChild("HumanoidRootPart")
						local patched = false
						for idx = 1, math.min(2, #rest) do
							local v = rest[idx]
							if typeof(v) == "Vector3" then
								if v.Magnitude <= 1.08 and r then
									local d = RT.aimLockPos - r.Position
									if d.Magnitude > 0.05 then rest[idx] = d.Unit; patched = true end
								else
									rest[idx] = RT.aimLockPos; patched = true
								end
								break
							elseif typeof(v) == "CFrame" then
								rest[idx] = CFrame.new(RT.aimLockPos) * (v - v.Position); patched = true; break
							end
						end
						if patched then return old(self, unpackFn(rest)) end
					end
				end
			end
			return old(self, ...)
		end))
	end)
	return ok
end

function Combat.toolCat(tool)
	if not tool then return "" end
	local ok, cat = pcall(function() return tostring(tool:GetAttribute("WeaponType") or tool.ToolTip or ""):lower() end)
	return ok and cat or ""
end

function Combat.isPhysicalFruitItem(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if tool:FindFirstChild("EatRemote", true) then return true end
	local nl, ct = tool.Name:lower(), Combat.toolCat(tool)
	return nl:sub(-6) == " fruit" and not ct:find("blox fruit", 1, true)
end

function Combat.isMelee(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if DB.Melee[tool.Name:lower()] then return true end
	local c = Combat.toolCat(tool)
	return c == "melee" or c == "fighting style" or c:find("melee", 1, true) ~= nil
end

function Combat.getM1Remote(tool)
	if not tool then return nil end
	local function isM1Name(nl)
		if nl:find("eat", 1, true) or nl:find("skill", 1, true) or nl:find("equip", 1, true)
			or nl:find("transform", 1, true) or nl:find("reload", 1, true) then
			return false
		end
		return nl == "leftclickremote" or nl:find("leftclick", 1, true) or nl == "clickremote"
			or nl == "m1remote" or nl == "m1"
	end
	local function findIn(root)
		if not root then return nil end
		local lcr = root:FindFirstChild("LeftClickRemote")
		if lcr and (lcr:IsA("RemoteEvent") or lcr:IsA("RemoteFunction")) then return lcr end
		for _, ch in ipairs(root:GetDescendants()) do
			if (ch:IsA("RemoteEvent") or ch:IsA("RemoteFunction")) and isM1Name(ch.Name:lower()) then
				return ch
			end
		end
		return nil
	end
	return findIn(tool) or findIn(Util.char())
end

function Combat.isSword(tool)
	if not tool or not tool:IsA("Tool") or Combat.isPhysicalFruitItem(tool) then return false end
	local ct = Combat.toolCat(tool)
	if ct == "sword" or ct:find("sword", 1, true) then return true end
	return DB.SwordSet[tool.Name:lower()] == true
end

function Combat.isGun(tool)
	if not tool or not tool:IsA("Tool") or Combat.isPhysicalFruitItem(tool) then return false end
	local ct = Combat.toolCat(tool)
	if ct == "gun" or ct:find("gun", 1, true) then return true end
	return DB.GunSet[tool.Name:lower()] == true
end

function Combat.isFruit(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if Combat.isPhysicalFruitItem(tool) or Combat.isMelee(tool) or Combat.isSword(tool) or Combat.isGun(tool) then return false end
	local nl = tool.Name:lower()
	if nl:find("rod", 1, true) or nl:find("chip", 1, true) or nl:find("flower", 1, true)
		or nl:find("cup", 1, true) or nl:find("chalice", 1, true) or nl:find("key", 1, true)
		or nl:find("torch", 1, true) or nl:find("orb", 1, true) or nl:find("microchip", 1, true) then
		return false
	end
	local ct = Combat.toolCat(tool)
	if ct:find("blox fruit", 1, true) or ct == "demon fruit" or ct == "fruit" then return true end
	if DB.FruitSet[nl] then return true end
	local a, b = nl:match("^([%a%-]+)%-([%a%-]+)$")
	if a and a == b and DB.FruitSet[a] then return true end
	return tool:FindFirstChild("LeftClickRemote", true) ~= nil
end

function Combat.findToolForMode(mode)
	local m, c, bag = mode or "بوكسات", Util.char(), Util.bag()
	local cur = c and c:FindFirstChildOfClass("Tool")
	if m == "بوكسات" and S.weapon ~= "auto" and S.weapon ~= "" then
		local t = Util.getTool(S.weapon)
		if t and not Combat.isPhysicalFruitItem(t) then return t end
	end
	local function check(t)
		if not t or not t:IsA("Tool") then return false end
		if m == "سيوف" then return Combat.isSword(t)
		elseif m == "جن" then return Combat.isGun(t)
		elseif m == "فاكهة" or m == "فاكهة كلك" or m == "فاكهة_إنهاء" then return Combat.isFruit(t)
		else return Combat.isMelee(t) end
	end
	if cur and check(cur) then return cur end
	if bag then for _, t in ipairs(bag:GetChildren()) do if check(t) then return t end end end
	return nil
end

function Combat.equipMode(mode, force)
	local c, h = Util.char(), Util.hum()
	if not c or not h or h.Health <= 0 then return nil, false end
	local normMode = (mode == "فاكهة_إنهاء" or mode == "فاكهة كلك") and "فاكهة" or (mode or "بوكسات")
	local want = Combat.findToolForMode(normMode)
	local cur = c:FindFirstChildOfClass("Tool")
	if not want then return cur, false end
	if cur == want then
		RT.equippedMode = normMode
		return cur, (os.clock() - (RT.lastEquipAt or 0)) >= 0.14
	end
	local now = os.clock()
	if not S.autoEquip and not force and normMode == "بوكسات" and cur ~= nil and not Combat.isPhysicalFruitItem(cur) then
		RT.equippedMode = normMode
		return cur, true
	end
	if not force and (now - (RT.lastEquipAt or 0) < 0.28) then return cur, false end
	pcall(function() h:EquipTool(want) end)
	RT.equippedMode = normMode
	RT.lastEquipAt = now
	return want, false
end

function Combat.buso()
	if not S.autoHaki then return end
	local c = Util.char()
	if c and not c:FindFirstChild("HasBuso") and os.clock() - (RT.lastBusoAt or 0) > 1.2 then
		RT.lastBusoAt = os.clock()
		Net.comm("Buso")
	end
end

function Combat.aim(pos)
	if not pos then return end
	RT.aimLockPos = pos
	pcall(function()
		local cam = Svc.WS.CurrentCamera
		if cam and (pos - cam.CFrame.Position).Magnitude > 1 then
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos)
		end
	end)
end

function Combat.activateTool(tool)
	if not tool or Combat.isPhysicalFruitItem(tool) then return end
	local now = os.clock()
	if now - (RT.lastToolActAt or 0) < 0.08 then return end
	RT.lastToolActAt = now
	RT.internalActivate = true
	pcall(function() tool:Activate() end)
	if ENV.firesignal and tool.Activated then
		pcall(ENV.firesignal, tool.Activated)
	end
	RT.internalActivate = false
	task.delay(0.03, function()
		if tool and tool.Parent and not RT.stopped then
			RT.internalActivate = true
			pcall(function() tool:Deactivate() end)
			RT.internalActivate = false
		end
	end)
end

function Combat.fireM1Remote(rem, dir, combo)
	if not rem then return false end
	if rem:IsA("RemoteEvent") then
		return pcall(function() rem:FireServer(dir, combo) end)
	elseif rem:IsA("RemoteFunction") then
		task.spawn(function() pcall(function() rem:InvokeServer(dir, combo) end) end)
		return true
	end
	return false
end

local function isGuiChainVisible(g)
	local cur = g
	while cur and cur ~= game do
		if cur:IsA("ScreenGui") then
			if not cur.Enabled then return false end
			return true
		elseif cur:IsA("GuiObject") then
			if not cur.Visible then return false end
		end
		cur = cur.Parent
	end
	return true
end

local function isRealHudButton(g, vp)
	if not g or not g:IsA("GuiButton") or not g.Visible then return false end
	local as = g.AbsoluteSize
	if as.X <= 2 or as.Y <= 2 then return false end
	if as.X >= vp.X * 0.48 and as.Y >= vp.Y * 0.48 then return false end
	if not isGuiChainVisible(g) then return false end
	local visBg = (g.BackgroundTransparency or 1) < 0.98
	local visImg = g:IsA("ImageButton") and g.Image ~= "" and (g.ImageTransparency or 0) < 0.98
	local visTxt = g:IsA("TextButton") and g.Text ~= "" and (g.TextTransparency or 0) < 0.98
	return visBg or visImg or visTxt
end

local function isScreenPointGuiBlocked(vx, vy, vp, insetY)
	if vx < vp.X * 0.25 or vx > vp.X * 0.94 or vy < vp.Y * 0.16 or vy > vp.Y * 0.64 then return true end
	local sy = vy + insetY
	for _, uiObj in ipairs({RT.uiMain, RT.uiFab}) do
		if uiObj and uiObj.Parent and uiObj.Visible then
			local mp, ms = uiObj.AbsolutePosition, uiObj.AbsoluteSize
			if vx >= mp.X - 10 and vx <= mp.X + ms.X + 10 and sy >= mp.Y - 10 and sy <= mp.Y + ms.Y + 10 then
				return true
			end
		end
	end
	local pg = lp:FindFirstChild("PlayerGui")
	if pg then
		local ok, objs = pcall(pg.GetGuiObjectsAtPosition, pg, vx, vy)
		if ok and type(objs) == "table" then
			for _, g in ipairs(objs) do
				if isRealHudButton(g, vp) then return true end
			end
		end
	end
	return false
end

function Combat.fireSafeTap(targetPos, allowScreenTap)
	if S.safeMode or (Svc.UIS and Svc.UIS:GetFocusedTextBox()) then return end
	local c = Util.char()
	local curTool = c and c:FindFirstChildOfClass("Tool")
	if curTool then Combat.activateTool(curTool) end
	if allowScreenTap == false then return end
	local now = os.clock()
	if now - (RT.lastTapAt or 0) < 0.09 then return end
	RT.lastTapAt = now
	task.spawn(function()
		pcall(function()
			local cam = Svc.WS and Svc.WS.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			local insetY = Svc.GS and Svc.GS:GetGuiInset().Y or 0
			local tx, ty = vp.X * 0.56, vp.Y * 0.34
			if cam and targetPos then
				local sp, onScr = cam:WorldToViewportPoint(targetPos)
				if onScr then
					tx = math.clamp(sp.X, vp.X * 0.27, vp.X * 0.86)
					ty = math.clamp(sp.Y, vp.Y * 0.18, vp.Y * 0.60)
				end
			end
			if isScreenPointGuiBlocked(tx, ty, vp, insetY) then
				local found = false
				for _, pt in ipairs({
					{vp.X * 0.60, vp.Y * 0.28},
					{vp.X * 0.50, vp.Y * 0.34},
					{vp.X * 0.74, vp.Y * 0.24},
					{vp.X * 0.89, vp.Y * 0.32},
					{vp.X * 0.34, vp.Y * 0.24},
				}) do
					if not isScreenPointGuiBlocked(pt[1], pt[2], vp, insetY) then
						tx, ty, found = pt[1], pt[2], true; break
					end
				end
				if not found then return end
			end
			local sy = ty + insetY
			if Util.isMobile() then
				Util.hideMobileCursor()
				if Svc.VIM then Svc.VIM:SendTouchEvent(7, 0, tx, sy); task.wait(0.022); Svc.VIM:SendTouchEvent(7, 2, tx, sy) end
			elseif Svc.VIM then
				Svc.VIM:SendMouseButtonEvent(tx, sy, 0, true, game, 1); task.wait(0.022); Svc.VIM:SendMouseButtonEvent(tx, sy, 0, false, game, 1)
			end
		end)
	end)
end

function Combat.click() Combat.fireSafeTap(RT.aimLockPos, true) end

function Combat.pressKey(kc)
	if not kc or (Svc.UIS and Svc.UIS:GetFocusedTextBox()) then return end
	task.spawn(function()
		pcall(function()
			if Svc.VIM then Svc.VIM:SendKeyEvent(true, kc, false, game); task.wait(0.03); Svc.VIM:SendKeyEvent(false, kc, false, game) end
		end)
	end)
end

function Combat.findSkillBtn(letter)
	local pg = lp:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local skills = (main and main:FindFirstChild("Skills")) or main
	if not skills then return nil end
	local low, tag = letter:lower(), "[" .. letter:lower() .. "]"
	for _, d in ipairs(skills:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible then
			if d.Name:lower() == low then return d end
			for _, sub in ipairs(d:GetDescendants()) do
				if sub:IsA("TextLabel") and sub.Visible then
					local tl = sub.Text:lower()
					if tl:find(tag, 1, true) or tl == low then return d end
				end
			end
		end
	end
	return nil
end

function Combat.tapBtn(btn)
	if not btn then return false end
	local fired = false
	if ENV.firesignal then
		local hasConn = true
		if ENV.getconnections then
			local ok1, c1 = pcall(ENV.getconnections, btn.Activated)
			local ok2, c2 = pcall(ENV.getconnections, btn.MouseButton1Click)
			if ok1 and ok2 and #c1 == 0 and #c2 == 0 then hasConn = false end
		end
		pcall(function()
			if btn.MouseButton1Down then pcall(ENV.firesignal, btn.MouseButton1Down) end
			if btn.MouseButton1Click then pcall(ENV.firesignal, btn.MouseButton1Click) end
			if btn.Activated then pcall(ENV.firesignal, btn.Activated) end
			if btn.MouseButton1Up then pcall(ENV.firesignal, btn.MouseButton1Up) end
		end)
		fired = hasConn
	end
	if not fired then
		task.spawn(function()
			pcall(function()
				if Svc.VIM and btn.AbsoluteSize.X > 0 and btn.AbsoluteSize.Y > 0 then
					local inset = Svc.GS and Svc.GS:GetGuiInset() or Vector2.zero
					local cx = btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5
					local cy = btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y
					if Util.isMobile() then
						Util.hideMobileCursor()
						Svc.VIM:SendTouchEvent(8, 0, cx, cy); task.wait(0.025); Svc.VIM:SendTouchEvent(8, 2, cx, cy)
					else
						Svc.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1); task.wait(0.025); Svc.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
					end
				end
			end)
		end)
	end
	return true
end

function Combat.skill(letter, aimPos)
	if Svc.UIS and Svc.UIS:GetFocusedTextBox() then return end
	if aimPos then Combat.aim(aimPos) end
	local btn = Combat.findSkillBtn(letter)
	if btn then Combat.tapBtn(btn) end
	local kc = Enum.KeyCode[letter]
	if kc then Combat.pressKey(kc) end
end

function Combat.castNextSkill(aimPos, allowedKeys)
	local now = os.clock()
	if now - (RT.lastSkillAt or 0) < math.max(0.18, S.skillDelay or 0.30) then return false end
	local enabled = {}
	for _, k in ipairs(allowedKeys or {"Z", "X", "C", "V", "F"}) do
		if (k == "Z" and S.masteryZ) or (k == "X" and S.masteryX) or (k == "C" and S.masteryC)
			or (k == "V" and S.masteryV) or (k == "F" and S.masteryF) then
			enabled[#enabled + 1] = k
		end
	end
	if #enabled == 0 then return false end
	RT.skillCycleIdx = (RT.skillCycleIdx % #enabled) + 1
	RT.lastSkillAt = now
	Combat.skill(enabled[RT.skillCycleIdx], aimPos)
	return true
end

function Combat.makeAttackId()
	local uid = tostring(lp.UserId or 123456)
	local uidPart = uid:sub(2, 4); if #uidPart == 0 then uidPart = uid end
	local th = tostring(coroutine.running())
	local thPart = th:sub(11, 15)
	if #thPart == 0 then thPart = th:gsub("%W", ""):sub(-5) end
	if #thPart == 0 then thPart = "a1b2c" end
	return uidPart .. thPart
end

function Combat.sendRawHit(primaryPart, hitsTable)
	if S.safeMode or not primaryPart or not hitsTable or #hitsTable == 0 then return false end
	local atk, hit = Net.resolve()
	if not (atk and hit) then return false end
	local attackId = Combat.makeAttackId()
	return pcall(function()
		atk:FireServer(0)
		hit:FireServer(primaryPart, hitsTable, attackId)
	end)
end

function Combat.fireRegisterHit(folder, centerPos, radius, namePrefix, minHpFloorPct, preferHead, maxPlayerDist)
	if S.safeMode then return false, false end
	local atk, hit = Net.resolve(); if not (atk and hit) then return false, false end
	local r = Util.root(); if not r or not folder then return false, false end
	local center, rad = centerPos or r.Position, radius or 75
	local playerMaxD = maxPlayerDist or 72
	local useHead = (preferHead == nil) and RT.meleeUseHead or preferHead
	local cand = {}
	local lowPre = (not S.hitAllMobs and namePrefix and namePrefix ~= "") and namePrefix:lower() or nil

	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and (not lowPre or m.Name:lower():find(lowPre, 1, true)) then
			local h = m:FindFirstChildOfClass("Humanoid")
			local part = (useHead and m:FindFirstChild("Head"))
				or m:FindFirstChild("HumanoidRootPart")
				or m:FindFirstChild("Head")
				or m:FindFirstChildWhichIsA("BasePart", true)
			if part and (not h or h.Health > 0) then
				local allow = not (minHpFloorPct and h and h.MaxHealth > 0 and (h.Health / h.MaxHealth * 100) <= minHpFloorPct)
				if allow then
					local d = (part.Position - center).Magnitude
					if d <= rad and (part.Position - r.Position).Magnitude <= playerMaxD then
						cand[#cand + 1] = {m = m, part = part, h = h, d = d}
					end
				end
			end
		end
	end

	if #cand == 0 then return false, false end
	if #cand > 1 then table.sort(cand, function(a, b) return a.d < b.d end) end
	local primaryEntry = cand[1]
	local hits = {}
	for i = 1, math.min(20, #cand) do hits[i] = {cand[i].m, cand[i].part} end

	if preferHead == nil and primaryEntry.h and primaryEntry.h.Health > 0 then
		local now, pm = os.clock(), primaryEntry.m
		if RT.meleeProbeMob ~= pm then
			RT.meleeProbeMob, RT.meleeProbeHP, RT.meleeProbeSince = pm, primaryEntry.h.Health, now
		elseif primaryEntry.h.Health < RT.meleeProbeHP - 0.1 then
			RT.meleeProbeHP, RT.meleeProbeSince, RT.meleeNeedsActivate = primaryEntry.h.Health, now, false
		elseif now - RT.meleeProbeSince >= 0.35 then
			RT.meleeUseHead = not RT.meleeUseHead
			RT.meleeNeedsActivate = true
			RT.meleeProbeSince = now
		end
	end

	local interval = math.max(0.025, S.fastDelay or 0.03)
	if os.clock() - (RT.lastHitAt or 0) < interval then return true, false end
	RT.lastHitAt = os.clock()
	local ok = Combat.sendRawHit(primaryEntry.part, hits)
	return ok, ok
end

function Combat.hitEnemies(center, rad, pre, floorPct, preferHead)
	return Combat.fireRegisterHit(Util.enemies(), center, rad, pre, floorPct, preferHead, 72)
end

function Combat.hitSea(center, rad)
	return Combat.fireRegisterHit(Util.seaBeasts(), center, rad, nil, nil, false, 165)
end

function Combat.offset(mode, isGift)
	if isGift then return Vector3.new(0, 1.3, 2.9) end
	if S.closeClick ~= false then
		local cd = math.clamp(S.clickDistance or 4, 2, 12)
		if mode == "جن" then
			return Vector3.new(0, math.clamp(cd * 0.65, 2.0, 6.5), math.clamp(cd + 1.5, 4.5, 10.5))
		end
		if S.farmMode == "تحت الوحش" then return Vector3.new(0, -math.clamp(cd, 2.6, 7.0), 1.8) end
		if S.farmMode == "خلف الوحش" then return Vector3.new(0, 1.5, math.clamp(cd, 2.4, 7.5)) end
		return Vector3.new(0, math.clamp(cd * 0.45, 1.2, 4.0), math.clamp(cd * 0.84, 2.2, 6.0))
	end
	local h = math.clamp(S.farmHeight or 5, 2, 24)
	if mode == "فاكهة كلك" or (mode == "فاكهة" and RT.modeFinishing) then
		return Vector3.new(0, math.clamp(h, 2.0, 10.0), 3.4)
	end
	if mode == "جن" then return Vector3.new(0, math.clamp(h, 3.5, 12.0), 6.5) end
	if S.farmMode == "تحت الوحش" then return Vector3.new(0, -h, 1.8) end
	if S.farmMode == "خلف الوحش" then return Vector3.new(0, 2.0, h) end
	return Vector3.new(0, h, 3.2)
end

function Combat.driveWeaponM1(tool, aimPos, targetMob, floorPct)
	local r = Util.root()
	if not r then return false end
	if floorPct and targetMob and targetMob.Parent then
		local mh = targetMob:FindFirstChildOfClass("Humanoid")
		if mh and mh.MaxHealth > 0 and (mh.Health / mh.MaxHealth * 100) <= floorPct then
			return false
		end
	end
	local targetP = aimPos or RT.aimLockPos or (r.Position + r.CFrame.LookVector * 8)
	Combat.aim(targetP)
	local now = os.clock()
	if tool and not Combat.isPhysicalFruitItem(tool) then
		local lcr = Combat.getM1Remote(tool)
		if lcr and now - (RT.lastMeleeM1At or 0) >= math.max(0.075, S.fastDelay or 0.03) then
			RT.lastMeleeM1At = now
			RT.fruitCombo = (RT.fruitCombo % 4) + 1
			local d = targetP - r.Position
			Combat.fireM1Remote(lcr, (d.Magnitude > 0.05) and d.Unit or r.CFrame.LookVector, RT.fruitCombo)
		end
		Combat.activateTool(tool)
	end
	Combat.fireSafeTap(targetP, true)
	return true
end

function Combat.fireFruitM1(aimPos, targetMob, giftInst, giftPart, allowEquip)
	local r, c = Util.root(), Util.char()
	if not r or not c then return false end
	local tool = c:FindFirstChildOfClass("Tool")
	if (not tool or not Combat.isFruit(tool)) and allowEquip then tool = select(1, Combat.equipMode("فاكهة")) end
	if not tool or not Combat.isFruit(tool) then RT.fruitLastPipe = "no_fruit"; return false end
	if os.clock() - (RT.lastEquipAt or 0) < 0.14 then return true end

	local now = os.clock()
	local targetP = aimPos or RT.aimLockPos or (r.Position + r.CFrame.LookVector * 14)
	Combat.aim(targetP)
	local delta = targetP - r.Position
	local dir = (delta.Magnitude > 0.05) and delta.Unit or r.CFrame.LookVector

	if targetMob and targetMob.Parent then
		local mh = targetMob:FindFirstChildOfClass("Humanoid")
		if mh and mh.Health > 0 then
			if RT.fruitProbeMob ~= targetMob then
				RT.fruitProbeMob, RT.fruitProbeHP, RT.fruitProbeSince = targetMob, mh.Health, now
			elseif mh.Health < RT.fruitProbeHP - 0.1 then
				RT.fruitLastDmgDelta = RT.fruitProbeHP - mh.Health
				RT.fruitProbeHP, RT.fruitProbeSince, RT.fruitLastDmgAt, RT.fruitNeedsTap = mh.Health, now, now, false
			elseif now - RT.fruitProbeSince >= 0.38 then
				RT.fruitNeedsTap = true; RT.fruitUseHead = not RT.fruitUseHead; RT.fruitProbeSince = now
			end
		end
	end

	local hitOk = false
	if not S.safeMode then
		if giftInst and giftPart then
			if now - (RT.lastHitAt or 0) >= math.max(0.025, S.fastDelay or 0.03) then
				RT.lastHitAt = now
				hitOk = Combat.sendRawHit(giftPart, {{giftInst, giftPart}})
			else
				hitOk = true
			end
		else
			hitOk = select(1, Combat.hitEnemies(targetP, 75, RT.activeNameFilter, nil, RT.fruitUseHead))
		end
	end

	local lcr = Combat.getM1Remote(tool)
	if now - (RT.lastFruitM1At or 0) >= math.max(0.075, S.fastDelay or 0.03) then
		RT.lastFruitM1At = now
		RT.fruitCombo = (RT.fruitCombo % 4) + 1
		if lcr then
			Combat.fireM1Remote(lcr, dir, RT.fruitCombo)
			RT.fruitLastPipe = RT.fruitNeedsTap and "LCR+RH+TAP" or ("LCR+" .. (RT.fruitUseHead and "HEAD" or "HRP"))
		else
			RT.fruitLastPipe = RT.fruitNeedsTap and "RH+TAP" or ("RH+" .. (RT.fruitUseHead and "HEAD" or "HRP"))
		end
	end
	Combat.activateTool(tool)
	Combat.fireSafeTap(targetP, true)
	return true
end

function Combat.fireGunM1(aimPos)
	local r, c = Util.root(), Util.char()
	if not r or not c then return false end
	local tool = c:FindFirstChildOfClass("Tool")
	if not tool or not Combat.isGun(tool) then return false end
	if os.clock() - (RT.lastEquipAt or 0) < 0.14 then return true end
	local targetP = aimPos or RT.aimLockPos or (r.Position + r.CFrame.LookVector * 20)
	Combat.aim(targetP)
	local delta = targetP - r.Position
	local dir = (delta.Magnitude > 0.05) and delta.Unit or r.CFrame.LookVector
	local lcr = Combat.getM1Remote(tool)
	local now = os.clock()
	if lcr and now - (RT.lastFruitM1At or 0) >= math.max(0.08, S.fastDelay or 0.03) then
		RT.lastFruitM1At = now; RT.fruitCombo = (RT.fruitCombo % 4) + 1
		Combat.fireM1Remote(lcr, dir, RT.fruitCombo)
	end
	Combat.activateTool(tool)
	Combat.fireSafeTap(targetP, true)
	return true
end

function Combat.fireManualFastAttack(tool)
	if not S.fastAttack or S.safeMode or RT.stopped or not Util.alive() then return end
	if not tool or Combat.isPhysicalFruitItem(tool) then return end
	local now = os.clock()
	if now - (RT.lastManualAt or 0) < math.max(0.03, S.fastDelay or 0.035) then return end
	RT.lastManualAt = now
	local r = Util.root(); if not r then return end
	local nearM = Combat.nearestEnemy(r.Position, Combat.isGun(tool) and 160 or 85)
	local lcr = Combat.getM1Remote(tool)

	if Combat.isFruit(tool) then
		local targetP = r.Position + r.CFrame.LookVector * 14
		if nearM then
			local p = (RT.fruitUseHead and nearM:FindFirstChild("Head")) or nearM:FindFirstChild("HumanoidRootPart") or nearM:FindFirstChild("Head")
			if p then targetP = p.Position end
		end
		if lcr then
			local d = targetP - r.Position
			RT.fruitCombo = (RT.fruitCombo % 4) + 1
			Combat.fireM1Remote(lcr, (d.Magnitude > 0.05) and d.Unit or r.CFrame.LookVector, RT.fruitCombo)
		end
		Combat.hitEnemies(r.Position, 75, nil, nil, RT.fruitUseHead)
	elseif Combat.isGun(tool) then
		if nearM and lcr then
			local p = nearM:FindFirstChild("Head") or nearM:FindFirstChild("HumanoidRootPart")
			if p and (p.Position - r.Position).Magnitude > 0.05 then
				RT.fruitCombo = (RT.fruitCombo % 4) + 1
				Combat.fireM1Remote(lcr, (p.Position - r.Position).Unit, RT.fruitCombo)
			end
		end
	elseif Combat.isMelee(tool) or Combat.isSword(tool) then
		if lcr then
			local dir = r.CFrame.LookVector
			if nearM then
				local p = nearM:FindFirstChild("HumanoidRootPart") or nearM:FindFirstChild("Head")
				if p and (p.Position - r.Position).Magnitude > 0.05 then dir = (p.Position - r.Position).Unit end
			end
			RT.fruitCombo = (RT.fruitCombo % 4) + 1
			Combat.fireM1Remote(lcr, dir, RT.fruitCombo)
		end
		Combat.hitEnemies(r.Position, 75, nil, nil, nil)
	end
end

function Combat.bindTool(tool)
	if not tool or not tool:IsA("Tool") or RT.hookedTools[tool] or Combat.isPhysicalFruitItem(tool) then return end
	RT.hookedTools[tool] = true
	Util.connect(tool.Activated, function()
		if RT.internalActivate or RT.stopped or S.safeMode or not S.fastAttack then return end
		if RT.currentTask == "خامل" then Combat.fireManualFastAttack(tool) end
	end)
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
	RT.activeTarget, RT.activeAimPos, RT.activeNameFilter = nil, nil, nil
	RT.activeIsGift, RT.activeGiftPart, RT.activeFloorPct = false, nil, nil
	RT.modeFinishing, RT.masteryFinishing, RT.aimLockPos = false, false, nil
end

function Combat.stepAttack()
	if S.safeMode or not Util.alive() then return end
	local r, c = Util.root(), Util.char()
	if not r or not c then return end
	local curTool = c:FindFirstChildOfClass("Tool")
	if curTool then Combat.bindTool(curTool) end
	local activeFresh = (os.clock() - (RT.activeContextAt or 0)) < 0.85

	if S.killAura then
		local mode, aimP, targetM = RT.activeMode, RT.activeAimPos, RT.activeTarget
		if not activeFresh then
			if curTool and Combat.isFruit(curTool) then mode = "فاكهة كلك"
			elseif curTool and Combat.isGun(curTool) then mode = "جن"
			elseif curTool and Combat.isSword(curTool) then mode = "سيوف"
			else mode = "بوكسات" end
			local nearM = Combat.nearestEnemy(r.Position, (mode == "جن") and 140 or math.max(S.auraRadius, 75))
			if not nearM then return end
			local part = nearM:FindFirstChild("Head") or nearM:FindFirstChild("HumanoidRootPart")
			if part then targetM = nearM; aimP = part.Position end
		end
		if mode == "جن" then Combat.buso(); Combat.fireGunM1(aimP); return end
		if mode == "فاكهة كلك" then
			Combat.buso()
			Combat.fireFruitM1(aimP or (r.Position + r.CFrame.LookVector * 14), targetM, RT.activeIsGift and RT.activeTarget or nil, RT.activeGiftPart, false)
			return
		end
		if RT.masteryFinishing or RT.modeFinishing then return end
		local center = r.Position + (S.auraPrediction and (r.CFrame.LookVector * (S.auraRadius * 0.35)) or Vector3.zero)
		Combat.buso()
		Combat.hitEnemies(center, S.auraRadius, nil, RT.activeFloorPct)
		Combat.driveWeaponM1(curTool, aimP or (r.Position + r.CFrame.LookVector * 6), targetM, RT.activeFloorPct)
		return
	end

	if not S.fastAttack or not activeFresh then return end
	local mode = RT.activeMode or "بوكسات"

	if RT.activeIsGift and RT.activeTarget and RT.activeGiftPart then
		Combat.buso()
		if mode == "فاكهة كلك" or mode == "فاكهة" then
			Combat.fireFruitM1(RT.activeAimPos, nil, RT.activeTarget, RT.activeGiftPart, false)
		elseif mode == "جن" then
			Combat.fireGunM1(RT.activeAimPos)
		else
			if os.clock() - (RT.lastHitAt or 0) >= math.max(0.025, S.fastDelay or 0.03) then
				RT.lastHitAt = os.clock()
				Combat.sendRawHit(RT.activeGiftPart, {{RT.activeTarget, RT.activeGiftPart}})
			end
			Combat.driveWeaponM1(curTool, RT.activeAimPos, nil, nil)
		end
		return
	end

	if mode == "فاكهة كلك" then
		Combat.buso(); Combat.fireFruitM1(RT.activeAimPos, RT.activeTarget, nil, nil, false)
	elseif mode == "جن" then
		Combat.buso(); Combat.fireGunM1(RT.activeAimPos)
	elseif mode == "فاكهة" then
		Combat.buso()
		if RT.modeFinishing then
			Combat.fireFruitM1(RT.activeAimPos, RT.activeTarget, nil, nil, false)
		else
			local fl = S.masteryHealthPct or 22
			Combat.hitEnemies(RT.activeAimPos or r.Position, 75, RT.activeNameFilter, fl)
			Combat.driveWeaponM1(curTool, RT.activeAimPos, RT.activeTarget, fl)
		end
	else
		Combat.buso()
		Combat.hitEnemies(RT.activeAimPos or r.Position, 75, RT.activeNameFilter, RT.activeFloorPct)
		Combat.driveWeaponM1(curTool, RT.activeAimPos, RT.activeTarget, RT.activeFloorPct)
	end
end

function Combat.isBoss(m)
	if not m or not m:IsA("Model") then return false end
	if DB.Bosses[m.Name] or m.Name:find("Boss", 1, true) then return true end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.MaxHealth >= 15000
end

function Combat.exactMob(instName, target)
	if not instName or not target or target == "" then return false end
	local nl, tl = instName:lower(), target:lower()
	if nl == tl then return true end
	if nl:sub(1, #tl) == tl then
		local nxt = nl:sub(#tl + 1, #tl + 1)
		return nxt == "" or nxt == " " or nxt == "["
	end
	return false
end

function Combat.findMob(name, refPos, maxDist, strict)
	if not name or name == "" then return nil end
	local ef = Util.enemies(); if not ef then return nil end
	local origin = refPos or (Util.root() and Util.root().Position)
	local low, be, de, ba, da = name:lower(), nil, math.huge, nil, math.huge
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 then
				local d = origin and (hrp.Position - origin).Magnitude or 0
				if not maxDist or d <= maxDist then
					if Combat.exactMob(m.Name, name) then if d < de then de = d; be = m end
					elseif not strict and m.Name:lower():find(low, 1, true) then if d < da then da = d; ba = m end end
				end
			end
		end
	end
	return be or (not strict and ba or nil)
end

function Combat.nearestEnemy(refPos, maxDist)
	local ef = Util.enemies(); if not ef then return nil end
	local origin = refPos or (Util.root() and Util.root().Position)
	local best, bd = nil, maxDist or math.huge
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 then
				local d = origin and (hrp.Position - origin).Magnitude or 0
				if d < bd then bd = d; best = m end
			end
		end
	end
	return best
end

function Combat.bring(targetPos, filter, radius)
	if not S.bringMobs or S.safeMode or not targetPos then return end
	local r = Util.root(); if not r then return end
	local pDist = (r.Position - targetPos).Magnitude
	if pDist > 165 then return end
	local ef = Util.enemies(); if not ef then return end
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
		if count >= 50 then break end
		if m:IsA("Model") and not Combat.isBoss(m) and (not lowF or m.Name:lower():find(lowF, 1, true)) then
			local hrp, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 then
				local d = (hrp.Position - targetPos).Magnitude
				if d <= rad and d > 1.4 then
					local owned = true
					if S.verifiedBring and ENV.isnetworkowner and pDist > 120 then
						local okO, resO = pcall(ENV.isnetworkowner, hrp)
						if okO and resO == false then owned = false end
					end
					if owned then
						count = count + 1
						pcall(function()
							hrp.CanCollide = false
							hrp.CFrame = CFrame.new(targetPos) * (hrp.CFrame - hrp.CFrame.Position)
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							if h.WalkSpeed ~= 0 then h.WalkSpeed = 0 end
							if h.JumpPower ~= 0 then h.JumpPower = 0 end
						end)
					end
				end
			end
		end
	end
end

local function clearTable(t)
	for k in pairs(t) do t[k] = nil end
end

function Combat.attackMob(mob, customY, stopCheck, modeOverride, castSkills)
	if not mob or not mob.Parent then return end
	local hrp, h = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
	local r = Util.root()
	if not hrp or not h or h.Health <= 0 or not r then return end
	local mode = modeOverride or S.farmWeaponMode or "بوكسات"
	local off = customY and Vector3.new(0, customY, 3.0) or Combat.offset(mode, false)
	local tPos = hrp.Position + off
	if (r.Position - tPos).Magnitude > 11 then
		RT.isHover = false
		Nav.goTo(tPos, S.tweenSpeed, function()
			if stopCheck and stopCheck() then return true end
			local ch, chrp = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
			if not mob.Parent or not ch or ch.Health <= 0 or not chrp then return true end
			local nr = Util.root()
			return nr and (nr.Position - (chrp.Position + off)).Magnitude <= 6.5
		end)
		if stopCheck and stopCheck() then Nav.stopHover(); Combat.clearActive(); return end
		if not mob.Parent or h.Health <= 0 then return end
	end
	local cHrp, ch = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
	if not cHrp or not ch or ch.Health <= 0 then return end
	local pct = ch.MaxHealth > 0 and (ch.Health / ch.MaxHealth * 100) or 100
	local nf = nil
	if not S.hitAllMobs then nf = mob.Name end

	RT.modeFinishing = (mode == "فاكهة" and pct <= (S.masteryHealthPct or 22))
	off = customY and Vector3.new(0, customY, 3.0) or Combat.offset(mode, false)
	RT.hoverPos, RT.lookTarget, RT.aimLockPos, RT.isHover = cHrp.Position + off, cHrp.Position, cHrp.Position, true

	if mode == "فاكهة" then
		if not RT.modeFinishing then
			local fl = S.masteryHealthPct or 22
			Combat.setActive("فاكهة", mob, cHrp.Position, nf, false, nil, fl)
			local eqTool = select(1, Combat.equipMode("بوكسات"))
			Combat.buso()
			Combat.hitEnemies(cHrp.Position, 75, nf, fl)
			Combat.driveWeaponM1(eqTool, cHrp.Position, mob, fl)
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
		if settled then Combat.fireFruitM1(cHrp.Position, mob, nil, nil, false) end
	elseif mode == "جن" then
		Combat.setActive("جن", mob, cHrp.Position, nf, false, nil, nil)
		local _, settled = Combat.equipMode("جن")
		Combat.buso()
		if settled then
			Combat.fireGunM1(cHrp.Position)
			if castSkills then Combat.castNextSkill(cHrp.Position, {"Z", "X"}) end
		end
	else
		local floorPct = RT.activeFloorPct
		if RT.masteryFinishing then floorPct = nil end
		Combat.setActive(mode, mob, cHrp.Position, nf, false, nil, floorPct)
		local eqTool, settled = Combat.equipMode(mode)
		Combat.buso()
		if settled and castSkills then Combat.castNextSkill(cHrp.Position, {"Z", "X"}) end
		Combat.hitEnemies(cHrp.Position, 75, nf, floorPct)
		Combat.driveWeaponM1(eqTool, cHrp.Position, mob, floorPct)
	end
end

function Combat.attackGiftTarget(giftInst, giftPart, stopCheck)
	if not giftInst or not giftInst.Parent or not giftPart or not giftPart.Parent then return false end
	local r = Util.root(); if not r then return false end
	local mode = S.farmWeaponMode or "بوكسات"
	if mode == "فاكهة" then mode = "فاكهة كلك" end
	local off = Combat.offset(mode, true)
	local tPos = giftPart.Position + off
	if (r.Position - tPos).Magnitude > 9 then
		RT.isHover = false
		Nav.goTo(tPos, S.tweenSpeed, function()
			if stopCheck and stopCheck() then return true end
			if not giftInst.Parent or not giftPart.Parent then return true end
			local nr = Util.root()
			return nr and (nr.Position - tPos).Magnitude <= 5.5
		end)
		if stopCheck and stopCheck() then Nav.stopHover(); Combat.clearActive(); return false end
		if not giftInst.Parent or not giftPart.Parent then return false end
	end
	RT.hoverPos, RT.lookTarget, RT.aimLockPos, RT.isHover = tPos, giftPart.Position, giftPart.Position, true
	Combat.setActive(mode, giftInst, giftPart.Position, nil, true, giftPart, nil)
	Combat.buso()
	if mode == "فاكهة كلك" then
		local _, settled = Combat.equipMode("فاكهة")
		if settled then Combat.fireFruitM1(giftPart.Position, nil, giftInst, giftPart, false) end
	elseif mode == "جن" then
		local _, settled = Combat.equipMode("جن")
		if settled then Combat.fireGunM1(giftPart.Position) end
	else
		local eqTool = select(1, Combat.equipMode(mode))
		if not S.safeMode and os.clock() - (RT.lastHitAt or 0) >= math.max(0.025, S.fastDelay or 0.03) then
			RT.lastHitAt = os.clock()
			Combat.sendRawHit(giftPart, {{giftInst, giftPart}})
		end
		Combat.driveWeaponM1(eqTool, giftPart.Position, nil, nil)
	end
	if giftInst:FindFirstChildWhichIsA("TouchTransmitter", true) then Nav.touch(giftPart, true) end
	local pr = giftInst:FindFirstChildWhichIsA("ProximityPrompt", true); if pr and pr.Enabled then Nav.prompt(pr) end
	if giftInst:FindFirstChildWhichIsA("ClickDetector", true) then Nav.clicks(giftInst) end
	return true
end

function Combat.diagFruit()
	local ft = Combat.findToolForMode("فاكهة")
	local atk, hit = Net.resolve()
	local lines = {
		string.format("Mode=%s Equip=%s Pipe=%s Tap=%s Head=%s dHP=%.1f", tostring(RT.activeMode), tostring(RT.equippedMode), tostring(RT.fruitLastPipe), tostring(RT.fruitNeedsTap), tostring(RT.fruitUseHead), RT.fruitLastDmgDelta or 0),
		string.format("NetAtk=%s NetHit=%s Safe=%s Mobile=%s", atk and atk.Name or "nil", hit and hit.Name or "nil", tostring(S.safeMode), tostring(Util.isMobile())),
	}
	if ft then
		local rems = {}
		for _, d in ipairs(ft:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then rems[#rems + 1] = d.Name end
		end
		local lcr = Combat.getM1Remote(ft)
		lines[#lines + 1] = string.format("Fruit=%s Cat=%s LCR=%s Remotes=[%s]", ft.Name, Combat.toolCat(ft), lcr and lcr.Name or "none", table.concat(rems, ","))
	else
		lines[#lines + 1] = "Fruit=NOT_FOUND"
	end
	local txt = table.concat(lines, "\n")
	if ENV.setclipboard then pcall(ENV.setclipboard, txt) end
	return txt
end

-- ===================== 9) Quest & Wave Engine (v31.0.2) =====================
local Quest = {}

function Quest.forLevel(lv)
	local list = DB.Quests[SEA]
	if not list then return nil end
	for _, q in ipairs(list) do
		if lv >= q.min and lv <= q.max then return q end
	end
	return list[#list]
end

local function isGuiChainVisible(obj)
	local cur = obj
	while cur and cur ~= lp do
		if cur:IsA("ScreenGui") then return cur.Enabled end
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		cur = cur.Parent
	end
	return false
end

local function isIgnoredGui(obj, pg)
	local cur = obj
	while cur and cur.Parent and cur.Parent ~= pg do cur = cur.Parent end
	if not cur then return false end
	local n = cur.Name
	return n == "BFLegendUI" or n == "BFLWhiteScreen" or n == "Chat" or n == "BubbleChat" or n == "Freecam" or n == "Notifications" or n == "Notification"
end

function Quest.detect()
	local pg = lp:FindFirstChild("PlayerGui"); if not pg then return false, "" end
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
				if best == "" then best = t end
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

function Quest.visible() local v = Quest.detect(); return v end

function Quest.matches(mobName)
	local vis, txt = Quest.detect()
	if not vis or not mobName or mobName == "" then return false end
	local clean = mobName:gsub("%s*%[.-%]%s*", ""):lower()
	local stem = clean:gsub("s$", "")
	local low = txt:lower()
	return low:find(clean, 1, true) ~= nil or (#stem >= 4 and low:find(stem, 1, true) ~= nil)
end

function Quest.reset()
	RT.qs.id, RT.qs.index, RT.qs.mob, RT.qs.acceptedAt, RT.qs.goneSince, RT.qs.wrongSince = nil, nil, nil, 0, nil, nil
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
					if d < bd then bd = d; best = p.Position + Vector3.new(0, 4, 0) end
				end
			end
		end
		if best then return best end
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
			RT.qs.id, RT.qs.index, RT.qs.mob = q.id, q.index, q.mob
			if (RT.qs.acceptedAt or 0) == 0 then RT.qs.acceptedAt = now end
			RT.qs.wrongSince = nil
			return false
		end
		if RT.qs.id == nil then
			if not RT.qs.wrongSince then RT.qs.wrongSince = now; return true end
			if now - RT.qs.wrongSince < 1.3 then return true end
		elseif not bracketChanged and (now - (RT.qs.acceptedAt or 0) < 2.5) then
			return false
		end
		pcall(function() Net.comm("AbandonQuest") end)
		Quest.reset()
		task.wait(0.25)
	elseif RT.qs.id ~= nil then
		if not RT.qs.goneSince then RT.qs.goneSince = now; return false end
		if now - RT.qs.goneSince < 0.85 then return false end
		Quest.reset()
	end

	if now < (RT.qs.bypassUntil or 0) then return false end
	if now - (RT.qs.lastAttempt or 0) < 1.2 then return true end
	RT.qs.lastAttempt = now

	local npcP, r = Quest.findNpcPos(q), Util.root()
	if npcP and r and (r.Position - npcP).Magnitude > 22 then
		Nav.stopHover()
		Nav.goTo(npcP + Vector3.new(0, 3, 0), S.tweenSpeed, function() return not isRunning() or Quest.matches(q.mob) end)
		if not isRunning() then return true end
	end

	Net.comm("StartQuest", q.id, q.index)
	local t0 = os.clock()
	while os.clock() - t0 < 0.9 do
		if not isRunning() then return true end
		if Quest.visible() then
			RT.qs.id, RT.qs.index, RT.qs.mob, RT.qs.acceptedAt, RT.qs.goneSince, RT.qs.wrongSince, RT.qs.failCount =
				q.id, q.index, q.mob, os.clock(), nil, nil, 0
			return false
		end
		task.wait(0.1)
	end
	RT.qs.failCount = (RT.qs.failCount or 0) + 1
	if RT.qs.failCount >= 3 then RT.qs.failCount = 0; RT.qs.bypassUntil = os.clock() + 15; return false end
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
		return sp[math.clamp(RT.spawnPatrolIdx, 1, #sp)]
	end
	return RT.lastKilledPos or RT.lastMobPos or fallbackAnchor
end

function Quest.aliveMobs(mobName, refPos, maxDist)
	local list, ef = {}, Util.enemies()
	if not ef or not mobName then return list end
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
	local r = Util.root(); if not r then return nil end
	local prefer = RT.lastKilledPos or RT.lastMobPos or questAnchor or r.Position
	local cur = RT.currentMob
	if cur and cur.Parent then
		local h, hrp = cur:FindFirstChildOfClass("Humanoid"), cur:FindFirstChild("HumanoidRootPart")
		if h and hrp and h.Health > 0 and (Combat.exactMob(cur.Name, mobName) or cur.Name:lower():find(mobName:lower(), 1, true)) then
			return cur
		end
		if hrp then RT.lastKilledPos = hrp.Position end
		RT.currentMob = nil; RT.waveSet[cur] = nil
	end
	local bw, bwd = nil, math.huge
	for m in pairs(RT.waveSet) do
		if m and m.Parent then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and hrp and h.Health > 0 and (Combat.exactMob(m.Name, mobName) or m.Name:lower():find(mobName:lower(), 1, true)) then
				local d = (hrp.Position - prefer).Magnitude
				if d < bwd then bwd = d; bw = m end
			else RT.waveSet[m] = nil end
		else RT.waveSet[m] = nil end
	end
	if bw then RT.currentMob = bw; return bw end
	local alive = Quest.aliveMobs(mobName, questAnchor, 4500)
	if #alive == 0 then return nil end
	clearTable(RT.waveSet)
	local bn, bnd = nil, math.huge
	for _, e in ipairs(alive) do
		RT.waveSet[e.m] = true
		local d = (e.hrp.Position - prefer).Magnitude
		if d < bnd then bnd = d; bn = e.m end
	end
	RT.currentMob = bn
	return bn
end

-- ===================== 10) World, Transparency-Safe Gifts & Candy (Sea 1/2/3) =====================
local World = {}

function World.nearestFruit(filter)
	local r = Util.root(); if not r then return nil, nil end
	local lowF = (filter and filter ~= "") and filter:lower() or nil
	local bf, bh, bd = nil, nil, math.huge
	for _, v in ipairs(Svc.WS:GetChildren()) do
		if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit", 1, true)
			and (not lowF or v.Name:lower():find(lowF, 1, true)) then
			local h = v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart", true)
			if h and h.Position.Y > -500 then
				local d = (h.Position - r.Position).Magnitude
				if d < bd then bd = d; bf = v; bh = h end
			end
		end
	end
	return bf, bh
end

function World.storeFruit(tool)
	if not tool then return false end
	local orig = nil; pcall(function() orig = tool:GetAttribute("OriginalName") end)
	local clean = tool.Name:gsub(" Fruit", "")
	local cands = {}
	if orig and orig ~= "" then cands[#cands + 1] = tostring(orig) end
	cands[#cands + 1] = clean .. "-" .. clean; cands[#cands + 1] = clean; cands[#cands + 1] = tool.Name
	for _, id in ipairs(cands) do if Net.comm("StoreFruit", id, tool) then return true end end
	return false
end

function World.nearestChest(maxDist)
	local r = Util.root(); if not r then return nil end
	local best, bd = nil, maxDist or 6500
	local function okC(p)
		if not p or not p:IsA("BasePart") or not p.Parent or p.Transparency >= 1 then return false end
		local u = RT.visitedChests[p]; return not u or os.clock() >= u
	end
	local cm = Svc.WS:FindFirstChild("ChestModels")
	if cm then for _, d in ipairs(cm:GetDescendants()) do if okC(d) then local dist = (d.Position - r.Position).Magnitude; if dist < bd then bd = dist; best = d end end end end
	if not best then
		local mp = Svc.WS:FindFirstChild("Map")
		if mp then for _, d in ipairs(mp:GetDescendants()) do if d:IsA("BasePart") and d.Name:lower():find("chest", 1, true) and okC(d) then local dist = (d.Position - r.Position).Magnitude; if dist < bd then bd = dist; best = d end end end end
	end
	return best
end

function World.findVisiblePart(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then return inst.Transparency < 0.95 and inst or nil end
	local best, bestVol = nil, -1
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local nm = d.Name:lower()
			if nm ~= "humanoidrootpart" and nm ~= "hitbox" then
				local v = d.Size.X * d.Size.Y * d.Size.Z
				if v > bestVol then bestVol = v; best = d end
			elseif not best then best = d end
		end
	end
	return best
end

local function isGiftInactiveState(inst)
	for _, attr in ipairs({"Opened", "Claimed", "Collected", "Disabled", "IsOpened", "IsClaimed"}) do
		local ok, val = pcall(function() return inst:GetAttribute(attr) end)
		if ok and val == true then return true end
	end
	for _, attr in ipairs({"Active", "Enabled", "Available"}) do
		local ok, val = pcall(function() return inst:GetAttribute(attr) end)
		if ok and val == false then return true end
	end
	for _, nm in ipairs({"Opened", "Claimed", "Collected", "Disabled"}) do
		local bv = inst:FindFirstChild(nm); if bv and bv:IsA("BoolValue") and bv.Value == true then return true end
	end
	for _, nm in ipairs({"Active", "Enabled"}) do
		local bv = inst:FindFirstChild(nm); if bv and bv:IsA("BoolValue") and bv.Value == false then return true end
	end
	return false
end

local function isGiftEventMobName(name)
	local nl = name:lower()
	return nl:find("present thief", 1, true) or nl:find("boxed snowman", 1, true)
		or nl:find("evil elf", 1, true) or nl:find("present goon", 1, true)
		or nl:find("runaway elf", 1, true) or nl:find("holiday", 1, true)
		or nl:find("christmas", 1, true) or nl:find("xmas", 1, true)
		or nl:find("krampus", 1, true) or nl:find("nutcracker", 1, true)
		or nl:find("gingerbread", 1, true) or nl:find("grinch", 1, true)
		or (nl:find("elf", 1, true) and not nl:find("tree elf", 1, true))
end

local function isGiftName(name)
	local nl = name:lower()
	if nl:find("tree", 1, true) or nl:find("decor", 1, true) or nl:find("sign", 1, true)
		or nl:find("npc", 1, true) or nl:find("shop", 1, true) or nl:find("stand", 1, true)
		or nl:find("folder", 1, true) or nl:find("island", 1, true) or nl:find("zone", 1, true)
		or nl:find("area", 1, true) or nl:find("thief", 1, true) or nl:find("goon", 1, true)
		or nl:find("snowman", 1, true) or nl:find("elf", 1, true) or nl:find("spawns", 1, true)
		or nl:find("locations", 1, true) then return false end
	return nl:find("gift", 1, true) or nl:find("present", 1, true) or nl:find("xmas", 1, true)
		or nl:find("christmas", 1, true) or nl:find("holiday", 1, true) or nl:find("wrapped", 1, true)
		or nl:find("candybox", 1, true) or nl:find("candy box", 1, true)
		or nl:find("rewardbox", 1, true) or nl:find("reward box", 1, true)
		or nl:find("santabox", 1, true) or nl:find("elfbox", 1, true)
end

local function isGenericBoxName(name)
	local nl = name:lower()
	if nl:find("hitbox", 1, true) or nl:find("skybox", 1, true) or nl:find("dialog", 1, true)
		or nl:find("textbox", 1, true) or nl:find("checkbox", 1, true) or nl:find("wall", 1, true)
		or nl:find("floor", 1, true) or nl:find("roof", 1, true) or nl:find("door", 1, true)
		or nl:find("shop", 1, true) or nl:find("quest", 1, true) or nl:find("ammo", 1, true)
		or nl:find("sign", 1, true) or nl:find("decor", 1, true) or nl:find("tree", 1, true)
		or nl:find("crate", 1, true) then return false end
	return nl:find("giftbox", 1, true) or nl:find("lootbox", 1, true)
		or nl:find("mysterybox", 1, true) or nl:find("presentbox", 1, true)
		or nl:find("holidaybox", 1, true) or nl:find("xmasbox", 1, true)
		or nl == "package" or nl == "drop"
end

local function isGiftSizeValid(inst, part)
	if not part or not part:IsA("BasePart") then return false end
	if inst:IsA("Model") then
		local ok, _, sz = pcall(function() return inst:GetBoundingBox() end)
		if ok and sz then local md = math.max(sz.X, sz.Y, sz.Z); if md < 0.8 or md > 22 then return false end end
	else
		local sz = part.Size; local md = math.max(sz.X, sz.Y, sz.Z); if md < 0.8 or md > 20 then return false end
	end
	return true
end

local function isGiftContainer(inst)
	if inst:IsA("Folder") then return true end
	local nl = inst.Name:lower()
	if nl == "gifts" or nl == "presents" or nl == "giftboxes" or nl == "presentboxes"
		or nl == "giftdrop" or nl == "presentdrop" or nl == "holidayboxes" or nl == "christmasgifts" then return true end
	local m = 0
	for _, ch in ipairs(inst:GetChildren()) do
		if ch:IsA("Model") and (isGiftName(ch.Name) or isGenericBoxName(ch.Name)) then
			m = m + 1; if m >= 2 then return true end
		end
	end
	return false
end

function World.hasActiveGiftSignal(inst, strictGeneric)
	if not inst or not inst.Parent or isGiftInactiveState(inst) then return false, nil end
	local visP = World.findVisiblePart(inst); if not visP then return false, nil end
	local h = inst:FindFirstChildOfClass("Humanoid")
	if h then return h.Health > 0, visP end
	for _, d in ipairs(inst:GetDescendants()) do
		if (d:IsA("ParticleEmitter") or d:IsA("Sparkles") or d:IsA("Highlight") or d:IsA("Beam")) and d.Enabled then
			return true, visP
		elseif d:IsA("SelectionBox") and d.Visible then return true, visP
		elseif d:IsA("ProximityPrompt") and d.Enabled and d.MaxActivationDistance > 0 then return true, visP
		elseif d:IsA("ClickDetector") and d.MaxActivationDistance > 0 then return true, visP
		elseif not strictGeneric then
			if (d:IsA("Fire") or d:IsA("Trail") or d:IsA("BillboardGui")) and d.Enabled then
				return true, visP
			elseif (d:IsA("PointLight") or d:IsA("SurfaceLight") or d:IsA("SpotLight")) and d.Enabled and d.Brightness > 0 then
				return true, visP
			elseif d:IsA("TouchTransmitter") then
				return true, visP
			end
		end
	end
	return false, nil
end

local function isCandyName(name)
	local nl = name:lower()
	if nl:find("cane", 1, true) or nl:find("tree", 1, true) or nl:find("decor", 1, true)
		or nl:find("sign", 1, true) or nl:find("npc", 1, true) or nl:find("shop", 1, true)
		or nl:find("island", 1, true) or nl:find("land", 1, true) or nl:find("pirate", 1, true)
		or nl:find("rebel", 1, true) or nl:find("pole", 1, true) then return false end
	return nl:find("candy", 1, true) ~= nil
end

local DIRECT_GIFT_FOLDERS = {"PresentSpawnLocations", "PresentSpawns", "PresentDrop", "Presents", "Gifts", "GiftBoxes", "ChristmasGifts", "HolidayGifts", "HolidayBoxes", "EventObjects", "WorldEvents", "SpawnedGifts", "Ornaments", "Stockings"}
local GIFT_TAGS = {"Gift", "Present", "GiftBox", "ChristmasGift", "HolidayGift", "CandyGift", "CandyBox", "EventGift", "XmasGift", "HolidayBox", "SparkleGift", "BreakableGift", "WrappedGift"}
local DIRECT_CANDY_FOLDERS = {"ObtainableCandy", "Candy", "CandyDrops", "Candies"}
local DIRECT_EVENT_ISLANDS = {"North Pole", "Christmas Island", "Winter Island", "Santa Island"}

local function evalGift(ch, out, seen)
	if not ch or not ch.Parent or seen[ch] then return false end
	local nm = ch.Name
	local explicitGift = isGiftName(nm)
	local genericBox = (not explicitGift) and isGenericBoxName(nm)
	if not explicitGift and not genericBox then return false end
	if isGiftContainer(ch) then return false end
	if ch:IsA("BasePart") and ch.Parent and ch.Parent:IsA("Model") and (isGiftName(ch.Parent.Name) or isGenericBoxName(ch.Parent.Name)) and not isGiftContainer(ch.Parent) then return false end
	local active, visP = World.hasActiveGiftSignal(ch, genericBox); if not active or not visP then return false end
	if not ch:FindFirstChildOfClass("Humanoid") and not isGiftSizeValid(ch, visP) then return false end
	seen[ch] = true; out[#out + 1] = {inst = ch, part = visP, isMob = (ch:FindFirstChildOfClass("Humanoid") ~= nil)}; return true
end

local function evalCandy(ch, out, seen)
	if not ch or not ch.Parent or seen[ch] or ch:IsA("Folder") or ch:IsA("Tool") then return false end
	local p = World.findVisiblePart(ch); if not p then return false end
	local hasPickup = ch:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil or ch:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil or ch:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
	if not hasPickup then return false end
	seen[ch] = true; out[#out + 1] = {inst = ch, part = p}; return true
end

local function scanShallow(root, maxDepth, gOut, cOut, sG, sC)
	if not root then return end
	local q, head, cnt = {{node = root, depth = 0}}, 1, 0
	while head <= #q and cnt < 500 do
		local it = q[head]; head = head + 1; cnt = cnt + 1
		for _, ch in ipairs(it.node:GetChildren()) do
			if ch:IsA("Model") or ch:IsA("BasePart") then
				if isGiftName(ch.Name) or isGenericBoxName(ch.Name) then evalGift(ch, gOut, sG)
				elseif isCandyName(ch.Name) then evalCandy(ch, cOut, sC) end
			end
			if it.depth < maxDepth and (ch:IsA("Folder") or ch:IsA("Model")) and ch.Name ~= "Characters" and ch.Name ~= "BFL_ESP" then
				q[#q + 1] = {node = ch, depth = it.depth + 1}
			end
		end
	end
end

local _fastGiftAt, _fastG, _fastC = 0, {}, {}
function World.scanFastGiftSources(ignoreCache)
	if not ignoreCache and os.clock() - _fastGiftAt < 0.25 then return _fastG, _fastC end
	local g, c, sG, sC = {}, {}, {}, {}
	local ef = Util.enemies()
	if ef then for _, m in ipairs(ef:GetChildren()) do if m:IsA("Model") and isGiftName(m.Name) then evalGift(m, g, sG) end end end
	if Svc.CS then
		for _, tag in ipairs(GIFT_TAGS) do
			local okT, list = pcall(function() return Svc.CS:GetTagged(tag) end)
			if okT and type(list) == "table" then
				for _, inst in ipairs(list) do
					if inst and inst:IsDescendantOf(Svc.WS) and not sG[inst] then
						local act, vp = World.hasActiveGiftSignal(inst)
						if act and vp then sG[inst] = true; g[#g + 1] = {inst = inst, part = vp, isMob = (inst:FindFirstChildOfClass("Humanoid") ~= nil)} end
					end
				end
			end
		end
	end
	for _, fn in ipairs(DIRECT_GIFT_FOLDERS) do local f = Svc.WS:FindFirstChild(fn); if f then scanShallow(f, 2, g, c, sG, sC) end end
	for _, fn in ipairs(DIRECT_CANDY_FOLDERS) do local f = Svc.WS:FindFirstChild(fn); if f then for _, ch in ipairs(f:GetChildren()) do evalCandy(ch, c, sC) end end end
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	if wo then
		for _, ch in ipairs(wo:GetChildren()) do
			local cn = ch.Name
			if cn ~= "Locations" and cn ~= "PlayerSpawns" and cn ~= "Foam" then
				if isGiftName(cn) or isGenericBoxName(cn) then evalGift(ch, g, sG)
				elseif ch:IsA("Folder") and (cn:lower():find("gift", 1, true) or cn:lower():find("present", 1, true) or cn:lower():find("xmas", 1, true) or cn:lower():find("holiday", 1, true)) then
					scanShallow(ch, 2, g, c, sG, sC)
				end
			end
		end
	end
	for _, ch in ipairs(Svc.WS:GetChildren()) do
		if ch:IsA("Model") or ch:IsA("BasePart") then
			if isGiftName(ch.Name) or isGenericBoxName(ch.Name) then evalGift(ch, g, sG)
			elseif isCandyName(ch.Name) then evalCandy(ch, c, sC) end
		end
	end
	local mp = Svc.WS:FindFirstChild("Map")
	if mp then for _, isl in ipairs(DIRECT_EVENT_ISLANDS) do local f = mp:FindFirstChild(isl); if f then scanShallow(f, 3, g, c, sG, sC) end end end
	_fastGiftAt, _fastG, _fastC = os.clock(), g, c
	return g, c
end

function World.findGiftEventMob(maxDist)
	local ef, r = Util.enemies(), Util.root()
	if not ef or not r then return nil end
	local best, bd = nil, maxDist or 12000
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") and isGiftEventMobName(m.Name) then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and h.Health > 0 and hrp then
				local d = (hrp.Position - r.Position).Magnitude; if d < bd then bd = d; best = m end
			end
		end
	end
	return best
end

function World.findGiftGuardMob(centerPos, radius)
	if not centerPos then return nil end
	local ef = Util.enemies(); if not ef then return nil end
	local best, bd = nil, radius or 240
	for _, m in ipairs(ef:GetChildren()) do
		if m:IsA("Model") and isGiftEventMobName(m.Name) then
			local h, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
			if h and h.Health > 0 and hrp then
				local d = (hrp.Position - centerPos).Magnitude; if d <= bd then bd = d; best = m end
			end
		end
	end
	return best
end

function World.startGiftScan(force)
	if RT.giftScanRunning then return end
	if not force and os.clock() - (RT.lastGiftScan or 0) < 3.0 then return end
	RT.giftScanRunning = true; RT.lastGiftScan = os.clock()
	task.spawn(function()
		local ok, err = pcall(function()
			local g, c = World.scanFastGiftSources(true)
			local sG, sC = {}, {}
			for _, it in ipairs(g) do sG[it.inst] = true end
			for _, it in ipairs(c) do sC[it.inst] = true end

			local ef, cam, myChar, r = Util.enemies(), Svc.WS.CurrentCamera, Util.char(), Util.root()
			local mp, wo = Svc.WS:FindFirstChild("Map"), Svc.WS:FindFirstChild("_WorldOrigin")
			local roots = {}
			if mp and r then
				local isls = {}
				for _, ch in ipairs(mp:GetChildren()) do
					local p = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true)
					isls[#isls + 1] = {inst = ch, d = p and (p.Position - r.Position).Magnitude or 1e9}
				end
				table.sort(isls, function(a, b) return a.d < b.d end)
				for _, it in ipairs(isls) do roots[#roots + 1] = it.inst end
			elseif mp then roots[#roots + 1] = mp end
			if wo then roots[#roots + 1] = wo end
			roots[#roots + 1] = Svc.WS

			local scanned, aborted = 0, false
			for _, rf in ipairs(roots) do
				if aborted or RT.stopped or (not force and not (S.autoGiftBoxes or S.autoChristmas or S.espGifts)) then break end
				local q, head = {rf}, 1
				while head <= #q and scanned < 90000 and not aborted do
					if RT.stopped then aborted = true; break end
					local cur = q[head]; head = head + 1
					for _, ch in ipairs(cur:GetChildren()) do
						scanned = scanned + 1
						if scanned % 300 == 0 then
							task.wait()
							if RT.stopped or (not force and not (S.autoGiftBoxes or S.autoChristmas or S.espGifts)) then aborted = true; break end
						end
						local nm = ch.Name; local nl = nm:lower()
						local skip = (ch == ef) or (ch == cam) or (ch == myChar) or (nm == "Characters") or (nm == "BFL_ESP")
							or (nm == "Terrain") or (nm == "Boats") or (nm == "NPCs") or (nm == "Locations")
							or (nm == "PlayerSpawns") or (nm == "Foam") or (nm == "Debris")
							or (nl == "trees") or (nl == "rocks") or (nl == "grass") or (nl == "roads") or ch:IsA("Tool")
							or (rf == Svc.WS and ((mp and ch == mp) or (wo and ch == wo)))
						if not skip then
							if ch:IsA("Model") or ch:IsA("BasePart") then
								if isGiftName(nm) or isGenericBoxName(nm) then evalGift(ch, g, sG)
								elseif isCandyName(nm) then evalCandy(ch, c, sC) end
							end
							if ch:IsA("Folder") or ch:IsA("Model") then q[#q + 1] = ch end
						end
					end
				end
			end
			RT.giftCandidates, RT.candyCandidates, RT.scanDoneAt = g, c, os.clock()
		end)
		if not ok then warn("BFLegend [GiftScan]:", err) end
		RT.giftScanRunning = false
	end)
end

function World.findActiveGift(maxDist)
	local r = Util.root(); if not r then return nil, nil, false end
	local bestI, bestP, bestM, bestD, now = nil, nil, false, maxDist or 12000, os.clock()
	local fastG = World.scanFastGiftSources()
	for _, it in ipairs(fastG) do
		local ch, p = it.inst, it.part
		if ch and ch.Parent and p and p.Parent then
			local u = RT.visitedGifts[ch]
			if not u or now >= u then
				local d = (p.Position - r.Position).Magnitude
				if d < bestD then bestD, bestI, bestP, bestM = d, ch, p, it.isMob end
			end
		end
	end
	if bestI then return bestI, bestP, bestM end
	for _, it in ipairs(RT.giftCandidates) do
		local ch, p = it.inst, it.part
		if ch and ch.Parent and p and p.Parent then
			local u = RT.visitedGifts[ch]
			if not u or now >= u then
				local act, vp = World.hasActiveGiftSignal(ch, not isGiftName(ch.Name))
				if act and vp then
					local d = (vp.Position - r.Position).Magnitude
					if d < bestD then bestD, bestI, bestP, bestM = d, ch, vp, (ch:FindFirstChildOfClass("Humanoid") ~= nil) end
				end
			end
		end
	end
	if not bestI then World.startGiftScan(false) end
	return bestI, bestP, bestM
end

function World.findCandyDrop(maxDist)
	local r = Util.root(); if not r then return nil, nil end
	local bestI, bestP, bestD, now = nil, nil, maxDist or 12000, os.clock()
	local _, fastC = World.scanFastGiftSources()
	for _, list in ipairs({fastC, RT.candyCandidates}) do
		for _, it in ipairs(list) do
			local ch, p = it.inst, it.part
			if ch and ch.Parent and p and p.Parent and p.Transparency < 0.95 then
				local u = RT.visitedGifts[ch]
				if not u or now >= u then
					local d = (p.Position - r.Position).Magnitude
					if d < bestD then bestD, bestI, bestP = d, ch, p end
				end
			end
		end
		if bestI then break end
	end
	return bestI, bestP
end

function World.scanLocalIslandQuick(refPos)
	local g, c = World.scanFastGiftSources(true)
	local sG, sC = {}, {}
	for _, it in ipairs(g) do sG[it.inst] = true end
	for _, it in ipairs(c) do sC[it.inst] = true end
	for _, it in ipairs(RT.giftCandidates) do
		if it.inst and it.inst.Parent and not sG[it.inst] then
			local act, vp = World.hasActiveGiftSignal(it.inst, not isGiftName(it.inst.Name))
			if act and vp then sG[it.inst] = true; g[#g + 1] = {inst = it.inst, part = vp, isMob = (it.inst:FindFirstChildOfClass("Humanoid") ~= nil)} end
		end
	end
	for _, it in ipairs(RT.candyCandidates) do
		if it.inst and it.inst.Parent and it.part and it.part.Parent and not sC[it.inst] then
			sC[it.inst] = true; c[#c + 1] = it
		end
	end
	local origin = refPos or (Util.root() and Util.root().Position)
	local mp = Svc.WS:FindFirstChild("Map")
	if mp and origin then
		local nearIsl = {}
		for _, ch in ipairs(mp:GetChildren()) do
			local p = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true)
			if p then
				local d = (p.Position - origin).Magnitude
				if d <= 2200 then nearIsl[#nearIsl + 1] = {inst = ch, d = d} end
			end
		end
		table.sort(nearIsl, function(a, b) return a.d < b.d end)
		local scanned = 0
		for idx = 1, math.min(2, #nearIsl) do
			local q, head = {nearIsl[idx].inst}, 1
			while head <= #q and scanned < 2400 do
				local cur = q[head]; head = head + 1
				for _, ch in ipairs(cur:GetChildren()) do
					scanned = scanned + 1
					if scanned > 2400 then break end
					local nm = ch.Name; local nl = nm:lower()
					if nl ~= "trees" and nl ~= "rocks" and nl ~= "grass" and nl ~= "roads" and nm ~= "BFL_ESP" then
						if ch:IsA("Model") or ch:IsA("BasePart") then
							if isGiftName(nm) or isGenericBoxName(nm) then evalGift(ch, g, sG)
							elseif isCandyName(nm) then evalCandy(ch, c, sC) end
						end
						if ch:IsA("Folder") or ch:IsA("Model") then q[#q + 1] = ch end
					end
				end
			end
		end
	end
	RT.giftCandidates, RT.candyCandidates, RT.scanDoneAt = g, c, os.clock()
	return g, c
end

function World.getAllSeaGiftIslands()
	local stops = {}
	local function addStop(name, pos)
		if not name or name == "" or not pos then return end
		local nl = name:lower()
		if nl:find("minisky", 1, true) or nl:find("mini sky", 1, true) or nl:find("temple of time", 1, true)
			or nl == "sea" or nl == "water" or nl == "ocean" or nl == "foam" or nl == "ice"
			or nl:find("raid", 1, true) or nl:find("boat", 1, true) or nl:find("teleport", 1, true) then
			return
		end
		if pos.Y > 9000 or pos.Y < -2600 then return end
		if math.abs(pos.X) > 75000 or math.abs(pos.Z) > 75000 then return end
		for _, ex in ipairs(stops) do
			if (ex.pos - pos).Magnitude < 280 then return end
		end
		stops[#stops + 1] = {name = name, key = string.format("%s@%.0f_%.0f", name, pos.X, pos.Z), pos = pos}
	end

	for _, pt in ipairs(DB.GiftPatrol[SEA] or {}) do
		local p = pt.pos or (pt.island and Nav.islandPos(pt.island))
		if p then addStop(pt.name or pt.island, p) end
	end
	for name, coords in pairs(DB.Islands[SEA] or {}) do
		local v = Util.vec(coords)
		if v then addStop(name, v + Vector3.new(0, 16, 0)) end
	end
	for _, name in ipairs(DB.ExtraIslands[SEA] or {}) do
		local p = Nav.islandPos(name)
		if p then addStop(name, p) end
	end
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations")
	if loc then
		for _, ch in ipairs(loc:GetChildren()) do
			if ch:IsA("BasePart") and not ch.Name:match("^Island%s*%d+") and not ch.Name:lower():find("sea", 1, true) then
				addStop(ch.Name, ch.Position + Vector3.new(0, 18, 0))
			end
		end
	end
	local mp = Svc.WS:FindFirstChild("Map")
	if mp then
		for _, ch in ipairs(mp:GetChildren()) do
			if ch:IsA("Model") or ch:IsA("Folder") then
				local p = Nav.islandPos(ch.Name)
				if p then addStop(ch.Name, p) end
			end
		end
	end
	return stops
end

function World.nextGiftPatrolStop()
	local stops = World.getAllSeaGiftIslands()
	local total = #stops
	if total == 0 then return nil, 0, 0 end
	local r = Util.root()
	local curPos = r and r.Position or Vector3.zero

	for _, st in ipairs(stops) do
		if (st.pos - curPos).Magnitude <= 250 then
			RT.visitedPatrolIslands[st.key] = true
		end
	end

	local best, bestD, visitedCnt = nil, math.huge, 0
	for _, st in ipairs(stops) do
		if RT.visitedPatrolIslands[st.key] then
			visitedCnt = visitedCnt + 1
		else
			local d = (st.pos - curPos).Magnitude
			if d < bestD then bestD, best = d, st end
		end
	end

	if not best then
		table.clear(RT.visitedPatrolIslands)
		visitedCnt = 0
		for _, st in ipairs(stops) do
			if (st.pos - curPos).Magnitude <= 250 or (total > 1 and st.key == RT.lastPatrolKey) then
				RT.visitedPatrolIslands[st.key] = true
				visitedCnt = visitedCnt + 1
			else
				local d = (st.pos - curPos).Magnitude
				if d < bestD then bestD, best = d, st end
			end
		end
		if not best then best = stops[1] end
	end

	if best then
		RT.visitedPatrolIslands[best.key] = true
		RT.lastPatrolKey = best.key
		visitedCnt = math.min(total, visitedCnt + 1)
	end
	return best, visitedCnt, total
end

function World.dumpGiftDiagnostics()
	local r = Util.root()
	local stops = World.getAllSeaGiftIslands()
	local out = {string.format("SEA=%d PlaceId=%d Islands=%d Pos=%s", SEA, game.PlaceId, #stops, r and string.format("%.0f,%.0f,%.0f", r.Position.X, r.Position.Y, r.Position.Z) or "?")}
	local ef, mobHits = Util.enemies(), {}
	if ef then for _, m in ipairs(ef:GetChildren()) do if m:IsA("Model") and (isGiftEventMobName(m.Name) or isGiftName(m.Name)) then mobHits[#mobHits + 1] = m.Name end end end
	out[#out + 1] = "EventMobs(" .. #mobHits .. "): " .. table.concat(mobHits, ", ")
	local fg, fc = World.scanFastGiftSources(true)
	out[#out + 1] = string.format("FastGifts=%d CachedGifts=%d Candies=%d ScanDone=%.1fs", #fg, #RT.giftCandidates, math.max(#fc, #RT.candyCandidates), os.clock() - (RT.scanDoneAt or 0))
	if r then
		local near, checked = {}, 0
		for _, d in ipairs(Svc.WS:GetDescendants()) do
			checked = checked + 1; if checked > 30000 or #near >= 12 then break end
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
	if ENV.setclipboard then pcall(ENV.setclipboard, txt) end
	return txt, #fg + #RT.giftCandidates, math.max(#fc, #RT.candyCandidates), #mobHits
end

function World.huntBoss(bossName, stopCheck)
	if not bossName or bossName == "" then return false end
	if S.bossAcceptQuest and not Quest.visible() and DB.BossQuests[bossName] then
		local bq = DB.BossQuests[bossName]
		pcall(function() Net.comm("StartQuest", bq[1], bq[2]) end)
	end
	local mode = S.bossWeaponMode or "بوكسات"
	local mob = Combat.findMob(bossName)
	if mob then Combat.attackMob(mob, nil, stopCheck, mode); return true end
	local low = bossName:lower()
	for _, m in ipairs(Svc.RS:GetChildren()) do
		if m:IsA("Model") and (Combat.exactMob(m.Name, bossName) or m.Name:lower():find(low, 1, true)) then
			local hrp = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
			local r = Util.root()
			if hrp and hrp.Position.Magnitude > 50 and r and (r.Position - hrp.Position).Magnitude > 140 then
				Nav.stopHover(); Nav.goTo(hrp.Position + Vector3.new(0, 20, 0), S.tweenSpeed, stopCheck); return true
			end
		end
	end
	local known = DB.Bosses[bossName]
	if typeof(known) == "Vector3" and known.Magnitude > 10 and os.clock() - (RT.bossSpotCheck[bossName] or 0) > 25 then
		RT.bossSpotCheck[bossName] = os.clock()
		local r = Util.root()
		if r and (r.Position - known).Magnitude > 220 then
			Nav.stopHover(); Nav.goTo(known + Vector3.new(0, 20, 0), S.tweenSpeed, stopCheck); return true
		end
	end
	return false
end

function World.nextRaidIsland(fromPos)
	local wo = Svc.WS:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations"); if not loc then return nil end
	local best, bn, bd = nil, nil, math.huge
	for _, v in ipairs(loc:GetChildren()) do
		if v:IsA("BasePart") and v.Name:match("^Island%s*%d+") and not RT.visitedRaidIslands[v.Name] then
			local d = (v.Position - fromPos).Magnitude
			if d > 150 and d < 4500 and d < bd then bd = d; best = v.Position + Vector3.new(0, 75, 0); bn = v.Name end
		end
	end
	if bn then RT.visitedRaidIslands[bn] = true end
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
	Nav.cancelMove(); Combat.clearActive()
	RT.currentMob, RT.lastKilledPos = nil, nil
	RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = nil, nil, nil, 0, 0, false
	RT.giftPatrolArrivedAt, RT.giftPatrolMaxWait = 0, 0
	clearTable(RT.waveSet)
	if not World.anyHoverActive() then Nav.stopHover() end
end

-- ===================== 11) Shield X Blue UI =====================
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
		for k, v in pairs(props) do o[k] = v end
		if parent then o.Parent = parent end
		return o
	end
	local function rnr(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r or 9)}, p) end
	local function stk(p, col, th, tr) return mk("UIStroke", {Color = col or COL.border, Thickness = th or 1, Transparency = tr or 0.15}, p) end
	local function regSync(k, fn)
		if not k then return end
		if not UI.sync[k] then UI.sync[k] = {} end
		table.insert(UI.sync[k], fn)
	end
	function UI.syncKey(k, v) local l = UI.sync[k]; if l then for _, fn in ipairs(l) do pcall(fn, v) end end end
	function UI.refreshAll() for k, l in pairs(UI.sync) do for _, fn in ipairs(l) do pcall(fn, S[k]) end end end

	local parentGui = Util.getGuiParent()
	pcall(function() local old = parentGui and parentGui:FindFirstChild("BFLegendUI"); if old then old:Destroy() end end)

	local sg = mk("ScreenGui", {
		Name = "BFLegendUI", ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, IgnoreGuiInset = true,
	})
	if ENV.protectgui then pcall(ENV.protectgui, sg) end
	sg.Parent = parentGui
	RT.uiRoot = sg

	local rootF = mk("Frame", {
		Size = UDim2.fromOffset(610, 412),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COL.bg, BorderSizePixel = 0, Active = true,
	}, sg)
	rnr(rootF, 14); stk(rootF, COL.accent, 1.8, 0.2)
	RT.uiMain = rootF
	local sc = mk("UIScale", {Scale = 1}, rootF)

	local shieldAsset = Assets.resolveShieldIcon()
	local fab
	if shieldAsset then
		fab = mk("ImageButton", {
			Size = UDim2.fromOffset(62, 62),
			Position = UDim2.new(0, 16, 0.25, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = shieldAsset,
			ScaleType = Enum.ScaleType.Fit,
			Visible = false,
			Active = true,
			AutoButtonColor = false,
		}, sg)
	else
		fab = mk("TextButton", {
			Size = UDim2.fromOffset(56, 56),
			Position = UDim2.new(0, 16, 0.25, 0),
			BackgroundColor3 = COL.accent2,
			BorderSizePixel = 0,
			Text = "🛡️",
			Font = Enum.Font.GothamBlack,
			TextSize = 26,
			TextColor3 = COL.white,
			Visible = false,
			Active = true,
			AutoButtonColor = false,
		}, sg)
		rnr(fab, 16); stk(fab, Color3.fromRGB(76, 158, 255), 2.4, 0.05)
	end
	RT.uiFab = fab

	function UI.fit()
		local cam = Svc.WS.CurrentCamera; if not cam then return end
		local vp = cam.ViewportSize; if vp.X < 100 or vp.Y < 100 then return end
		local k = math.min((vp.X - 18) / 610, (vp.Y - 18) / 412)
		sc.Scale = math.clamp(math.min(k, 1.1) * S.uiScale, 0.5, 1.35)
	end
	UI.fit()
	if Svc.WS.CurrentCamera then Util.connect(Svc.WS.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), UI.fit) end

	local fabMoved = false
	local function makeDrag(handle, target, onMoved)
		local drag, stP, stPos, di = false, nil, nil, nil
		handle.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				drag, stP, stPos, di = true, inp.Position, target.Position, inp
				if onMoved then onMoved(false) end
			end
		end)
		Util.connect(Svc.UIS.InputChanged, function(inp)
			if drag and inp == di then
				local d = inp.Position - stP
				if onMoved and d.Magnitude > 8 then onMoved(true) end
				target.Position = UDim2.new(stPos.X.Scale, stPos.X.Offset + d.X, stPos.Y.Scale, stPos.Y.Offset + d.Y)
			end
		end)
		Util.connect(Svc.UIS.InputEnded, function(inp)
			if drag and inp == di then drag, di = false, nil end
		end)
	end

	makeDrag(fab, fab, function(m) fabMoved = m end)
	function UI.setVisible(v) rootF.Visible = v; fab.Visible = not v end
	fab.MouseButton1Click:Connect(function()
		if fabMoved then fabMoved = false; return end
		UI.setVisible(true)
	end)
	Util.connect(Svc.UIS.InputBegan, function(inp, gp)
		if not gp and inp.KeyCode == Enum.KeyCode.RightShift then UI.setVisible(not rootF.Visible) end
	end)

	local head = mk("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = COL.header, BorderSizePixel = 0}, rootF)
	rnr(head, 14)
	mk("Frame", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14), BackgroundColor3 = COL.header, BorderSizePixel = 0}, head)
	makeDrag(head, rootF)

	if shieldAsset then
		mk("ImageLabel", {
			Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -40, 0.5, -16),
			BackgroundTransparency = 1, BorderSizePixel = 0,
			Image = shieldAsset, ScaleType = Enum.ScaleType.Fit,
		}, head)
	else
		local badge = mk("TextLabel", {
			Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -39, 0.5, -15),
			BackgroundColor3 = COL.accent, Text = "🛡️", Font = Enum.Font.GothamBlack,
			TextSize = 16, TextColor3 = COL.white, BorderSizePixel = 0,
		}, head); rnr(badge, 8)
	end

	mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 88, 0, 2), Size = UDim2.new(1, -136, 0, 23),
		Text = "BF LEGEND ULTRA v14.0  •  SHIELD BLUE",
		Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = COL.white, TextXAlignment = Enum.TextXAlignment.Right,
	}, head)
	mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 88, 0, 24), Size = UDim2.new(1, -136, 0, 16),
		Text = string.format("%s  •  %d/15 قدرة  •  البحر %d  •  v31.0.2", ENV.executorKind, ENV.capCount, SEA),
		Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(172, 212, 255), TextXAlignment = Enum.TextXAlignment.Right,
	}, head)

	local function hbtn(txt, x, col, fn)
		local b = mk("TextButton", {
			Size = UDim2.fromOffset(28, 28), Position = UDim2.new(0, x, 0.5, -14),
			BackgroundColor3 = col, BorderSizePixel = 0, Text = txt,
			Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = COL.white, AutoButtonColor = false,
		}, head); rnr(b, 8); b.MouseButton1Click:Connect(fn); return b
	end
	hbtn("✕", 10, COL.accent2, function() UI.setVisible(false) end)
	hbtn("—", 44, Color3.fromRGB(30, 84, 168), function() UI.setVisible(false) end)

	local side = mk("ScrollingFrame", {
		Position = UDim2.new(1, -152, 0, 48), Size = UDim2.new(0, 146, 1, -54),
		BackgroundColor3 = COL.side, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = COL.accent, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, rootF); rnr(side, 10); stk(side, COL.border, 1, 0.25)
	mk("UIPadding", {PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, side)
	mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, side)

	local host = mk("Frame", {Position = UDim2.new(0, 8, 0, 48), Size = UDim2.new(1, -166, 1, -54), BackgroundTransparency = 1, ClipsDescendants = true}, rootF)
	local tabs, activeTab, picker = {}, nil, nil
	local function nxt(t) t.n = t.n + 1; return t.n end

	function UI.tab(name, icon)
		local n = #tabs + 1
		local btn = mk("TextButton", {
			Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = COL.card, BorderSizePixel = 0,
			Text = (icon and (icon .. "  ") or "") .. name, Font = Enum.Font.GothamBold,
			TextSize = 12, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Right, AutoButtonColor = false, LayoutOrder = n,
		}, side); rnr(btn, 8); stk(btn, COL.border, 1, 0.5)
		mk("UIPadding", {PaddingRight = UDim.new(0, 8)}, btn)

		local page = mk("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 4, ScrollBarImageColor3 = COL.accent, CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, host)
		mk("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6)}, page)
		mk("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, page)

		local t = {btn = btn, page = page, n = 0}
		tabs[n] = t
		local function sel()
			if picker then picker.Visible = false end
			if activeTab then activeTab.page.Visible = false; activeTab.btn.BackgroundColor3 = COL.card; activeTab.btn.TextColor3 = COL.text end
			activeTab = t; page.Visible = true; btn.BackgroundColor3 = COL.accent; btn.TextColor3 = COL.white
		end
		btn.MouseButton1Click:Connect(sel)
		if n == 1 then sel() end
		return t
	end

	function UI.section(t, text)
		return mk("TextLabel", {
			Size = UDim2.new(1, -4, 0, 24), BackgroundTransparency = 1, Text = "▎ " .. text,
			Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = COL.header, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = nxt(t),
		}, t.page)
	end

	function UI.cardLabel(t, text, col)
		local r = mk("Frame", {Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = nxt(t)}, t.page)
		rnr(r, 8); stk(r, COL.border, 1, 0.35)
		mk("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, r)
		return mk("TextLabel", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = col or COL.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right}, r)
	end
	UI.label = UI.cardLabel

	function UI.toggle(t, text, state, cb, key)
		local row = mk("TextButton", {Size = UDim2.new(1, -4, 0, 38), BackgroundColor3 = COL.card, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = nxt(t)}, t.page)
		rnr(row, 9); stk(row, COL.border, 1, 0.35)
		mk("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 58, 0, 0), Size = UDim2.new(1, -68, 1, 0), Text = text, Font = Enum.Font.GothamBold, TextSize = 12.5, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Right}, row)
		local sw = mk("Frame", {Position = UDim2.new(0, 10, 0.5, -11), Size = UDim2.fromOffset(42, 22), BackgroundColor3 = COL.off, BorderSizePixel = 0}, row); rnr(sw, 11)
		local knob = mk("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = COL.white, BorderSizePixel = 0}, sw); rnr(knob, 8)
		local on = state and true or false
		local function paint(inst)
			if inst then
				sw.BackgroundColor3 = on and COL.green or COL.off
				knob.Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
				return
			end
			local ti = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Svc.Tween:Create(sw, ti, {BackgroundColor3 = on and COL.green or COL.off}):Play()
			Svc.Tween:Create(knob, ti, {Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)}):Play()
		end
		paint(true)
		regSync(key, function(v) on = v and true or false; paint(false) end)
		row.MouseButton1Click:Connect(function()
			on = not on
			if key and type(S[key]) == "boolean" then S[key] = on end
			paint(false)
			if key then UI.syncKey(key, on) end
			if cb then task.spawn(function() local ok, err = pcall(cb, on); if not ok then warn("BFLegend:", err) end end) end
		end)
	end

	function UI.button(t, text, cb)
		local b = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, 35), BackgroundColor3 = COL.accent, BorderSizePixel = 0,
			Text = text, Font = Enum.Font.GothamBold, TextSize = 12.5, TextColor3 = COL.white, AutoButtonColor = false, LayoutOrder = nxt(t),
		}, t.page); rnr(b, 9)
		b.MouseEnter:Connect(function() b.BackgroundColor3 = COL.header end)
		b.MouseLeave:Connect(function() b.BackgroundColor3 = COL.accent end)
		b.MouseButton1Click:Connect(function() task.spawn(function() local ok, err = pcall(cb); if not ok then warn("BFLegend:", err) end end) end)
		return b
	end

	function UI.slider(t, text, minV, maxV, def, cb, key, scaleF)
		local row = mk("Frame", {Size = UDim2.new(1, -4, 0, 50), BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = nxt(t)}, t.page)
		rnr(row, 9); stk(row, COL.border, 1, 0.35)
		mk("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 54, 0, 4), Size = UDim2.new(1, -64, 0, 18), Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Right}, row)
		local vl = mk("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 4), Size = UDim2.fromOffset(48, 18), Text = tostring(def), Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = COL.accent, TextXAlignment = Enum.TextXAlignment.Left}, row)
		local bar = mk("Frame", {Position = UDim2.new(0, 12, 1, -17), Size = UDim2.new(1, -24, 0, 9), BackgroundColor3 = COL.off, BorderSizePixel = 0}, row); rnr(bar, 5)
		local span = maxV - minV
		local fill = mk("Frame", {Size = UDim2.new(span > 0 and math.clamp((def - minV) / span, 0, 1) or 0, 0, 1, 0), BackgroundColor3 = COL.accent, BorderSizePixel = 0}, bar); rnr(fill, 5)
		regSync(key, function(val)
			local d = scaleF and math.floor(val * scaleF + 0.5) or val
			fill.Size = UDim2.new(span > 0 and math.clamp((d - minV) / span, 0, 1) or 0, 0, 1, 0)
			vl.Text = tostring(d)
		end)
		local function setX(x)
			local aw = bar.AbsoluteSize.X; if aw <= 0 then return end
			local p = math.clamp((x - bar.AbsolutePosition.X) / aw, 0, 1)
			local step = (span < 2 and 0.005) or (span < 20 and 0.05) or 1
			local v = math.clamp(math.floor((minV + p * span) / step + 0.5) * step, minV, maxV)
			v = (step < 1) and tonumber(string.format("%.3f", v)) or math.floor(v + 0.5)
			fill.Size = UDim2.new(span > 0 and math.clamp((v - minV) / span, 0, 1) or 0, 0, 1, 0)
			vl.Text = tostring(v)
			if cb then pcall(cb, v) end
			if key then UI.syncKey(key, scaleF and (v / scaleF) or v) end
		end
		local drag, di = false, nil
		bar.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				drag, di = true, inp; t.page.ScrollingEnabled = false; setX(inp.Position.X)
			end
		end)
		Util.connect(Svc.UIS.InputChanged, function(inp)
			if drag and (inp == di or inp.UserInputType == Enum.UserInputType.MouseMovement) then setX(inp.Position.X) end
		end)
		Util.connect(Svc.UIS.InputEnded, function(inp)
			if drag and (inp == di or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
				drag, di = false, nil; t.page.ScrollingEnabled = true
			end
		end)
	end

	picker = mk("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = COL.side, BorderSizePixel = 0, Visible = false, ZIndex = 60}, host)
	rnr(picker, 10); stk(picker, COL.accent, 1.4, 0.25)
	local pTitle = mk("TextLabel", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Text = "اختر", Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = COL.header, ZIndex = 61}, picker)
	local pBack = mk("TextButton", {Position = UDim2.new(0, 8, 0, 5), Size = UDim2.fromOffset(54, 24), BackgroundColor3 = COL.accent2, BorderSizePixel = 0, Text = "رجوع", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COL.white, AutoButtonColor = false, ZIndex = 61}, picker); rnr(pBack, 6)
	local pSearch = mk("TextBox", {Position = UDim2.new(0, 8, 0, 38), Size = UDim2.new(1, -16, 0, 32), BackgroundColor3 = COL.card, BorderSizePixel = 0, PlaceholderText = "🔍 ابحث...", Font = Enum.Font.GothamMedium, TextSize = 12.5, TextColor3 = COL.text, PlaceholderColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ClearTextOnFocus = false, ZIndex = 61}, picker); rnr(pSearch, 7); stk(pSearch, COL.border, 1, 0.2)
	local pScroll = mk("ScrollingFrame", {Position = UDim2.new(0, 8, 0, 76), Size = UDim2.new(1, -16, 1, -84), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = COL.accent, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 61}, picker)
	mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, pScroll)

	local pOpts, pCur, pCb = {}, "", nil
	local function renderP(flt)
		for _, ch in ipairs(pScroll:GetChildren()) do if ch:IsA("TextButton") or ch:IsA("TextLabel") then ch:Destroy() end end
		local q, i = (flt or ""):lower(), 0
		for _, opt in ipairs(pOpts) do
			local st = tostring(opt)
			if q == "" or st:lower():find(q, 1, true) then
				i = i + 1; local isC = (st == tostring(pCur))
				local ob = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = isC and COL.accent or COL.card, BorderSizePixel = 0, Text = st, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = isC and COL.white or COL.text, AutoButtonColor = false, LayoutOrder = i, ZIndex = 62}, pScroll); rnr(ob, 7); stk(ob, COL.border, 1, isC and 1 or 0.4)
				ob.MouseButton1Click:Connect(function() picker.Visible = false; if pCb then pcall(pCb, opt) end end)
			end
		end
		if i == 0 then mk("TextLabel", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "لا توجد خيارات", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = COL.muted, ZIndex = 62}, pScroll) end
	end
	pSearch:GetPropertyChangedSignal("Text"):Connect(function() if picker.Visible then renderP(pSearch.Text) end end)
	pBack.MouseButton1Click:Connect(function() picker.Visible = false end)

	function UI.dropdown(t, text, opts, cur, cb, key)
		local row = mk("TextButton", {Size = UDim2.new(1, -4, 0, 38), BackgroundColor3 = COL.card, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = nxt(t)}, t.page); rnr(row, 9); stk(row, COL.border, 1, 0.35)
		local lbl = mk("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 1, 0), Text = text .. ": " .. tostring(cur ~= "" and cur or "—"), Font = Enum.Font.GothamBold, TextSize = 12.5, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Right}, row)
		local chs, list = cur, opts
		local function setV(v) chs = v; lbl.Text = text .. ": " .. tostring(v ~= "" and v or "—") end
		regSync(key, setV)
		row.MouseButton1Click:Connect(function()
			pTitle.Text, pOpts, pCur, pSearch.Text = text, list, chs, ""
			pCb = function(v)
				setV(v); if key and S[key] ~= nil then S[key] = v end
				if cb then pcall(cb, v) end
				if key then UI.syncKey(key, v) end
			end
			renderP(""); picker.Visible = true
		end)
		return {set = setV, setOptions = function(l) list = l end}
	end
end

local function applyWhite(v)
	S.whiteScreen = v and true or false
	local parent = Util.getGuiParent()
	if not parent or typeof(parent) ~= "Instance" then return end
	local old = parent:FindFirstChild("BFLWhiteScreen")
	if S.whiteScreen and not old then
		local sg = Instance.new("ScreenGui"); sg.Name = "BFLWhiteScreen"; sg.DisplayOrder = 10; sg.IgnoreGuiInset = true
		if ENV.protectgui then pcall(ENV.protectgui, sg) end
		sg.Parent = parent
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 1, 0); f.BackgroundColor3 = Color3.fromRGB(224, 240, 255); f.BorderSizePixel = 0; f.Parent = sg
		local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -40, 0, 60); l.Position = UDim2.new(0, 20, 0.5, -30); l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack; l.TextSize = 18; l.TextColor3 = Color3.fromRGB(12, 42, 98); l.Text = "AFK Mode Active..."; l.Parent = f
		RT.whiteGui, RT.whiteLbl = sg, l
	elseif not S.whiteScreen then
		if RT.whiteGui then pcall(function() RT.whiteGui:Destroy() end) end
		if old then pcall(function() old:Destroy() end) end
		RT.whiteGui, RT.whiteLbl = nil, nil
	end
end

-- ===================== 12) Tabs Builder =====================
local function buildIslandOptions()
	local l, seen = {}, {}
	for n in pairs(DB.Islands[SEA] or {}) do if not seen[n] then seen[n] = true; l[#l + 1] = n end end
	for _, n in ipairs(DB.ExtraIslands[SEA] or {}) do if not seen[n] then seen[n] = true; l[#l + 1] = n end end
	table.sort(l); return l
end

local function buildMobOptions()
	local l, seen = {}, {}
	local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do if m:IsA("Model") and not seen[m.Name] then seen[m.Name] = true; l[#l + 1] = m.Name end end end
	for _, q in ipairs(DB.Quests[SEA] or {}) do if not seen[q.mob] then seen[q.mob] = true; l[#l + 1] = q.mob end end
	table.sort(l); return l
end

local function buildBossOptions()
	local l, seen = {}, {}
	local function add(n) if n and not seen[n] then seen[n] = true; l[#l + 1] = n end end
	for k in pairs(DB.Bosses) do add(k) end
	local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do if Combat.isBoss(m) then add(m.Name) end end end
	for _, m in ipairs(Svc.RS:GetChildren()) do if Combat.isBoss(m) then add(m.Name) end end
	table.sort(l); return l
end

local function buildHomeTab()
	local t = UI.tab("الرئيسية", "🏠")
	UI.section(t, "حالة اللاعب والعالم")
	UIx.status = UI.cardLabel(t, "جارٍ التحميل...", UI.COL.header)
	UIx.world = UI.cardLabel(t, "—", UI.COL.accent)
	UIx.events = UI.cardLabel(t, "—", UI.COL.text)
	UIx.execLbl = UI.cardLabel(t, string.format("المنفّذ: %s | قدرات: %d/15 | الأيقونة: Shield", ENV.executorKind, ENV.capCount), UI.COL.muted)
	UI.section(t, "أوامر سريعة")
	UI.toggle(t, "التلفيل الذكي السريع (Auto Level)", S.autoLevel, function(v) S.autoLevel = v; if v then Quest.reset() else World.stopFarmState() end end, "autoLevel")
	UI.toggle(t, "تجميع الوحوش (Bring Mobs)", S.bringMobs, function(v) S.bringMobs = v end, "bringMobs")
	UI.toggle(t, "جمع الكاندي والهدايا في كل الجزر (بدون مهمة)", S.autoGiftBoxes, function(v)
		S.autoGiftBoxes = v
		if v then
			World.stopFarmState()
			table.clear(RT.visitedPatrolIslands)
			RT.giftPatrolIdx, RT.giftPatrolArrivedAt, RT.giftPatrolMaxWait = 0, 0, 0
			World.scanLocalIslandQuick()
			World.startGiftScan(true)
		else
			World.stopFarmState()
		end
	end, "autoGiftBoxes")
	UI.button(t, "استرداد جميع الأكواد", function()
		local rd = Net.Remotes and Net.Remotes:FindFirstChild("Redeem")
		if rd then for _, c in ipairs(DB.Codes) do pcall(function() rd:InvokeServer(c) end); task.wait(0.05) end; Util.toast("الأكواد", "تم إرسال جميع الأكواد") end
	end)
	UI.button(t, "تبديل السيرفر (Server Hop)", function() Nav.serverHop(false) end)
	UI.button(t, "سيرفر قليل اللاعبين", function() Nav.serverHop(true) end)
	UI.button(t, "إعادة الدخول (Rejoin)", function() Svc.TP:Teleport(game.PlaceId, lp) end)
	UI.button(t, "نسخ معرف السيرفر (JobId)", function() if ENV.setclipboard then pcall(ENV.setclipboard, tostring(game.JobId)); Util.toast("تم", "نُسخ JobId") end end)
end

local function buildFarmTab()
	local t = UI.tab("التلفيل", "⚔️")
	UI.section(t, "التلفيل الذكي (Lv 1–3000)")
	UI.toggle(t, "تفعيل التلفيل التلقائي (Auto Level)", S.autoLevel, function(v) S.autoLevel = v; if v then Quest.reset() else World.stopFarmState() end end, "autoLevel")
	UIx.questLbl = UI.cardLabel(t, "المهمة الحالية: —", UI.COL.accent)
	UI.dropdown(t, "وضعية الوقوف", {"فوق الوحش", "تحت الوحش", "خلف الوحش"}, S.farmMode, function(v) S.farmMode = v end, "farmMode")
	UI.toggle(t, "التصاق قريب جداً للكلك المضمون (Close Click)", S.closeClick, function(v) S.closeClick = v end, "closeClick")
	UI.slider(t, "مسافة القرب للكلك (Studs)", 2, 12, S.clickDistance, function(v) S.clickDistance = v end, "clickDistance")
	UI.slider(t, "ارتفاع التثبيت اليدوي (عند إيقاف القرب)", 2, 24, S.farmHeight, function(v) S.farmHeight = v end, "farmHeight")
	UI.toggle(t, "تجميع الوحوش (ON=جمع | OFF=واحد واحد)", S.bringMobs, function(v) S.bringMobs = v end, "bringMobs")
	UI.toggle(t, "تحقق ملكية الشبكة للتجميع", S.verifiedBring, function(v) S.verifiedBring = v end, "verifiedBring")
	UI.slider(t, "مدى التجميع", 100, 350, S.bringRadius, function(v) S.bringRadius = v end, "bringRadius")

	UI.section(t, "الضرب السريع وضرب الكلك والهالة")
	UI.toggle(t, "ضرب خارق فائق السرعة (Fast Attack)", S.fastAttack, function(v) S.fastAttack = v end, "fastAttack")
	UI.toggle(t, "ضرب جميع البوتات (Multi-Hit All)", S.hitAllMobs, function(v) S.hitAllMobs = v end, "hitAllMobs")
	UI.slider(t, "سرعة الضرب (ثانية)", 0.01, 0.5, S.fastDelay, function(v) S.fastDelay = v end, "fastDelay")
	UI.toggle(t, "هالة القتل (Kill Aura)", S.killAura, function(v) S.killAura = v end, "killAura")
	UI.slider(t, "مدى الهالة", 10, 95, S.auraRadius, function(v) S.auraRadius = v end, "auraRadius")
	UI.toggle(t, "توقع الهالة", S.auraPrediction, function(v) S.auraPrediction = v end, "auraPrediction")

	UI.section(t, "سلاح القتل والهاكي (موحد ومستقر)")
	UI.dropdown(t, "سلاح قتل الفارم والتلفيل", DB.CombatModes, S.farmWeaponMode, function(v)
		S.farmWeaponMode = v; RT.modeFinishing = false; RT.equippedMode = ""; RT.fruitProbeMob = nil; RT.fruitNeedsTap = false
	end, "farmWeaponMode")
	UI.slider(t, "دم البوت للتحويل للفاكهة (وضع فاكهة) %", 5, 70, S.masteryHealthPct, function(v) S.masteryHealthPct = v end, "masteryHealthPct")
	UI.button(t, "تشخيص القتال والفاكهة كلك + نسخ", function() Util.toast("تشخيص القتال (نُسخ)", Combat.diagFruit()) end)
	UI.toggle(t, "تجهيز تلقائي", S.autoEquip, function(v) S.autoEquip = v end, "autoEquip")
	UIx.weaponDrop = UI.dropdown(t, "سلاح مخصص (مع بوكسات)", {"auto"}, S.weapon, function(v) S.weapon = v; RT.equippedMode = "" end, "weapon")
	UI.toggle(t, "هاكي التسلح (Buso)", S.autoHaki, function(v) S.autoHaki = v end, "autoHaki")
	UI.toggle(t, "هاكي الملاحظة (Ken)", S.autoKen, function(v) S.autoKen = v end, "autoKen")
	UI.toggle(t, "قدرة العرق V3", S.autoRaceV3, function(v) S.autoRaceV3 = v end, "autoRaceV3")
	UI.toggle(t, "تحول العرق V4", S.autoRaceV4, function(v) S.autoRaceV4 = v end, "autoRaceV4")

	UI.section(t, "فارم متقدم وموارد")
	UI.toggle(t, "أقرب وحش تلقائياً", S.autoNearest, function(v) S.autoNearest = v; if not v then World.stopFarmState() end end, "autoNearest")
	UIx.mobDrop = UI.dropdown(t, "وحش محدد", buildMobOptions(), S.farmMob, function(v) S.farmMob = v end, "farmMob")
	UI.toggle(t, "فارم الوحش المحدد", S.autoFarmMob, function(v) S.autoFarmMob = v; if not v then World.stopFarmState() end end, "autoFarmMob")
	UI.button(t, "تحديث قائمة الوحوش", function() UIx.mobDrop.setOptions(buildMobOptions()) end)
	UI.dropdown(t, "جزيرة الفارم", buildIslandOptions(), S.farmIsland, function(v) S.farmIsland = v end, "farmIsland")
	UI.toggle(t, "فارم الجزيرة المحددة", S.autoFarmIsland, function(v) S.autoFarmIsland = v; if not v then World.stopFarmState() end end, "autoFarmIsland")
	local matOpts = {}; for _, m in ipairs(DB.Materials[SEA] or {}) do matOpts[#matOpts + 1] = m.name end
	S.material = matOpts[1] or ""
	UIx.matDrop = UI.dropdown(t, "المادة", matOpts, S.material, function(v) S.material = v end, "material")
	UI.toggle(t, "فارم المادة المحددة", S.autoMaterial, function(v) S.autoMaterial = v; if not v then World.stopFarmState() end end, "autoMaterial")
	UI.toggle(t, "جمع الصناديق (طيران)", S.autoChest, function(v) S.autoChest = v; if not v then Nav.cancelMove() end end, "autoChest")
	UI.toggle(t, "جمع الصناديق (ذكي مباشر)", S.autoChestTP, function(v) S.autoChestTP = v end, "autoChestTP")
	UI.toggle(t, "جمع التوت (Auto Berry)", S.autoBerry, function(v) S.autoBerry = v; if not v then Nav.cancelMove() end end, "autoBerry")
	UI.toggle(t, "جمع التوت + تبديل سيرفر", S.berryHop, function(v) S.berryHop = v end, "berryHop")
	if SEA == 2 then UI.toggle(t, "فارم المصنع (Factory)", S.autoFactory, function(v) S.autoFactory = v; if not v then World.stopFarmState() end end, "autoFactory") end
	if SEA == 3 then
		UI.toggle(t, "غارة القراصنة (Pirate Raid)", S.autoPirateRaid, function(v) S.autoPirateRaid = v; if not v then World.stopFarmState() end end, "autoPirateRaid")
		UI.toggle(t, "كيك برنس (Cake Prince)", S.autoCakePrince, function(v) S.autoCakePrince = v; if not v then World.stopFarmState() end end, "autoCakePrince")
		UI.toggle(t, "فارم العظام (Haunted Bones)", S.autoBones, function(v) S.autoBones = v; if not v then World.stopFarmState() end end, "autoBones")
	end
end

local function buildMasteryTab()
	local t = UI.tab("الماستري", "📈")
	UI.section(t, "دمج بالبوكس ثم القتل بالسلاح المحدد")
	UI.toggle(t, "تفعيل الماستري الذكي", S.smartMastery, function(v) S.smartMastery = v; if not v then World.stopFarmState() end end, "smartMastery")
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
		if v then S.autoMasterySword, S.autoMasteryGun, S.masteryFinisher = false, false, "الفاكهة (سكلات)"; UI.syncKey("autoMasterySword", false); UI.syncKey("autoMasteryGun", false); UI.syncKey("masteryFinisher", S.masteryFinisher) else World.stopFarmState() end
	end, "autoMasteryFruit")
	UI.toggle(t, "ماستري السيوف تلقائياً", S.autoMasterySword, function(v)
		S.autoMasterySword = v
		if v then S.autoMasteryFruit, S.autoMasteryGun, S.masteryFinisher = false, false, "السيف (ضرب + سكلات)"; UI.syncKey("autoMasteryFruit", false); UI.syncKey("autoMasteryGun", false); UI.syncKey("masteryFinisher", S.masteryFinisher) else World.stopFarmState() end
	end, "autoMasterySword")
	UI.toggle(t, "ماستري السلاح الناري تلقائياً", S.autoMasteryGun, function(v)
		S.autoMasteryGun = v
		if v then S.autoMasteryFruit, S.autoMasterySword, S.masteryFinisher = false, false, "السلاح الناري"; UI.syncKey("autoMasteryFruit", false); UI.syncKey("autoMasterySword", false); UI.syncKey("masteryFinisher", S.masteryFinisher) else World.stopFarmState() end
	end, "autoMasteryGun")
end

local function buildBossTab()
	local t = UI.tab("البوسات", "👹")
	UI.section(t, "سلاح قتل البوسات")
	UI.dropdown(t, "سلاح قتل البوسات", DB.CombatModes, S.bossWeaponMode, function(v)
		S.bossWeaponMode = v; RT.modeFinishing = false; RT.equippedMode = ""; RT.fruitProbeMob = nil; RT.fruitNeedsTap = false
	end, "bossWeaponMode")
	UIx.bossDrop = UI.dropdown(t, "اختر البوس", buildBossOptions(), S.boss, function(v) S.boss = v end, "boss")
	UI.button(t, "تحديث قائمة البوسات", function() UIx.bossDrop.setOptions(buildBossOptions()) end)
	UI.toggle(t, "فارم البوس المحدد", S.autoBoss, function(v) S.autoBoss = v; if not v then World.stopFarmState() end end, "autoBoss")
	UI.toggle(t, "فارم كل البوسات", S.autoAllBoss, function(v) S.autoAllBoss = v; if not v then World.stopFarmState() end end, "autoAllBoss")
	UI.toggle(t, "صائد النخبة (Elite Hunter)", S.autoElite, function(v) S.autoElite = v; if not v then World.stopFarmState() end end, "autoElite")
	UI.toggle(t, "Elite Hunter + تبديل سيرفر", S.eliteHop, function(v) S.eliteHop = v end, "eliteHop")
	UI.button(t, "فحص تقدم Elite Hunter", function() Util.toast("Elite", tostring(Net.comm("EliteHunter", "Progress"))) end)
	UI.section(t, "بوسات خاصة")
	UI.toggle(t, "استدعاء ريب إندرا", S.autoIndra, function(v) S.autoIndra = v end, "autoIndra")
	UI.toggle(t, "قتل ريب إندرا", S.autoKillIndra, function(v) S.autoKillIndra = v; if not v then World.stopFarmState() end end, "autoKillIndra")
	UI.toggle(t, "استدعاء كيك برنس", S.autoSummonCakePrince, function(v) S.autoSummonCakePrince = v end, "autoSummonCakePrince")
	UI.toggle(t, "دوو كينج + تبديل سيرفر", S.doughKingHop, function(v) S.doughKingHop = v end, "doughKingHop")
	UI.toggle(t, "استدعاء طاغية السماوات", S.autoSummonTyrant, function(v) S.autoSummonTyrant = v end, "autoSummonTyrant")
	UI.toggle(t, "قتل طاغية السماوات", S.autoTyrant, function(v) S.autoTyrant = v; if not v then World.stopFarmState() end end, "autoTyrant")
	UI.toggle(t, "قبول مهمة العظام", S.acceptBoneQuest, function(v) S.acceptBoneQuest = v end, "acceptBoneQuest")
	UI.toggle(t, "تدوير العظام عشوائياً", S.autoRandomBone, function(v) S.autoRandomBone = v end, "autoRandomBone")
	UI.toggle(t, "قبول مهمة البوس", S.bossAcceptQuest, function(v) S.bossAcceptQuest = v end, "bossAcceptQuest")
end

local function buildFruitTab()
	local t = UI.tab("الفواكه", "🍇")
	UI.toggle(t, "جامع الفواكه (انتقال ذكي)", S.autoFruitTP, function(v) S.autoFruitTP = v; if v then S.autoFruitFly = false; UI.syncKey("autoFruitFly", false) end end, "autoFruitTP")
	UI.toggle(t, "جامع الفواكه (طيران)", S.autoFruitFly, function(v) S.autoFruitFly = v; if v then S.autoFruitTP = false; UI.syncKey("autoFruitTP", false) else Nav.cancelMove() end end, "autoFruitFly")
	UI.button(t, "التقاط أقرب فاكهة الآن", function()
		local f, h = World.nearestFruit()
		if f and h then if Nav.goTo(h.Position + Vector3.new(0, 3, 0), S.tweenSpeed) then Nav.touch(h, true) end
		else Util.toast("الفواكه", "لا توجد فواكه حالياً") end
	end)
	UI.toggle(t, "تخزين الفواكه تلقائياً", S.autoStoreFruit, function(v) S.autoStoreFruit = v end, "autoStoreFruit")
	UI.button(t, "شراء فاكهة عشوائية", function() Util.toast("Gacha", tostring(Net.comm("Cousin", "Buy") or "تم")) end)
	UI.toggle(t, "شراء عشوائي تلقائي", S.autoRandomFruit, function(v) S.autoRandomFruit = v end, "autoRandomFruit")
	UI.dropdown(t, "اختر الفاكهة", DB.Fruits, S.fruitTarget, function(v) S.fruitTarget = v end, "fruitTarget")
	UI.toggle(t, "صائد الفاكهة (طيران)", S.fruitSniper, function(v) S.fruitSniper = v; if v then S.fruitSniperTP = false; UI.syncKey("fruitSniperTP", false) end end, "fruitSniper")
	UI.toggle(t, "صائد الفاكهة (ذكي مباشر)", S.fruitSniperTP, function(v) S.fruitSniperTP = v; if v then S.fruitSniper = false; UI.syncKey("fruitSniper", false) end end, "fruitSniperTP")
end

local function buildEventTab()
	local t = UI.tab("الأحداث", "🎁")
	UI.section(t, "جمع الكاندي والهدايا بكل الجزر (بدون أي مهمة)")
	UI.toggle(t, "جمع الكاندي والهدايا الشغّالة بكل الجزر (بدون مهمة)", S.autoGiftBoxes, function(v)
		S.autoGiftBoxes = v
		if v then
			World.stopFarmState()
			table.clear(RT.visitedPatrolIslands)
			RT.giftPatrolIdx, RT.giftPatrolArrivedAt, RT.giftPatrolMaxWait = 0, 0, 0
			World.scanLocalIslandQuick()
			World.startGiftScan(true)
		else
			World.stopFarmState()
		end
	end, "autoGiftBoxes")
	UI.toggle(t, "دورية شاملة لكل جزر البحر (لا يلتزم بجزيرة واحدة)", S.patrolAllIslands, function(v)
		S.patrolAllIslands = v
		S.giftIslandPatrol = v
		if v then table.clear(RT.visitedPatrolIslands); RT.giftPatrolArrivedAt = 0 end
	end, "patrolAllIslands")
	UI.toggle(t, "فارم الكريسماس (أعداء + هدايا + Krampus — بدون مهمة)", S.autoChristmas, function(v)
		S.autoChristmas = v
		if v then
			World.stopFarmState()
			table.clear(RT.visitedPatrolIslands)
			RT.giftPatrolArrivedAt = 0
			World.scanLocalIslandQuick()
			World.startGiftScan(true)
		else
			World.stopFarmState()
		end
	end, "autoChristmas")
	UI.button(t, "فحص الهدايا/الكاندي حولي + نسخ", function()
		World.startGiftScan(true)
		local _, gc, cc, mc = World.dumpGiftDiagnostics()
		Util.toast("فحص الهدايا (نُسخ)", string.format("هدايا:%d | بوتات:%d | كاندي:%d | بحر %d", gc, mc, cc, SEA))
	end)
	UI.toggle(t, "توصيل هدايا سانتا", S.autoSantaDelivery, function(v) S.autoSantaDelivery = v end, "autoSantaDelivery")
	UI.toggle(t, "بوس كرامبوس (Krampus)", S.autoKrampus, function(v) S.autoKrampus = v; if not v then World.stopFarmState() end end, "autoKrampus")
	UI.toggle(t, "دائرة الهدايا المجانية (North Pole)", S.autoPresentDrop, function(v) S.autoPresentDrop = v end, "autoPresentDrop")
	UI.toggle(t, "تدوير Winter Gacha", S.autoWinterGacha, function(v) S.autoWinterGacha = v end, "autoWinterGacha")
	UI.section(t, "أحداث أخرى")
	UI.toggle(t, "فارم Sea Lairs", S.autoSeaLairs, function(v) S.autoSeaLairs = v; if not v then World.stopFarmState() end end, "autoSeaLairs")
	UI.toggle(t, "جمع Relics و Fruit Shards", S.autoCollectRelics, function(v) S.autoCollectRelics = v end, "autoCollectRelics")
	UI.toggle(t, "جمع مكونات الشيف", S.autoChefIngredients, function(v) S.autoChefIngredients = v end, "autoChefIngredients")
	UI.toggle(t, "حدث المغناطيس ([Magnetized])", S.autoMagnetEvent, function(v) S.autoMagnetEvent = v; if not v then World.stopFarmState() end end, "autoMagnetEvent")
	UI.toggle(t, "هجوم البركان", S.volcano, function(v) S.volcano = v; if not v then World.stopFarmState() end end, "volcano")
	UI.toggle(t, "جمع عظام الديناصور", S.dinoBones, function(v) S.dinoBones = v end, "dinoBones")
	UI.toggle(t, "جمع بيض التنين", S.dragonEggs, function(v) S.dragonEggs = v end, "dragonEggs")
	UI.toggle(t, "كيتسوني (Kitsune)", S.kitsune, function(v) S.kitsune = v; if not v then World.stopFarmState() end end, "kitsune")
	UI.toggle(t, "سوكونا (Sukuna)", S.sukuna, function(v) S.sukuna = v; if not v then World.stopFarmState() end end, "sukuna")
	UI.toggle(t, "يين يانغ (YinYang)", S.yinyang, function(v) S.yinyang = v; if not v then World.stopFarmState() end end, "yinyang")
	UI.toggle(t, "جزيرة السراب والترس الأزرق (Mirage)", S.mirage, function(v) S.mirage = v; if not v then World.stopFarmState() end end, "mirage")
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
	UI.toggle(t, "إكمال الغارة تلقائياً", S.autoRaid, function(v) S.autoRaid = v; if not v then World.stopFarmState() end end, "autoRaid")
	UI.toggle(t, "الجزيرة التالية تلقائياً", S.autoNextIsland, function(v) S.autoNextIsland = v end, "autoNextIsland")
	UI.toggle(t, "إيقاظ الفاكهة تلقائياً", S.autoAwaken, function(v) S.autoAwaken = v end, "autoAwaken")
	UI.toggle(t, "شراء شريحة Law", S.autoStartLaw, function(v) S.autoStartLaw = v end, "autoStartLaw")
	UI.toggle(t, "قتل Law تلقائياً", S.autoKillLaw, function(v) S.autoKillLaw = v; if not v then World.stopFarmState() end end, "autoKillLaw")
	UI.toggle(t, "إكمال الدانجون تلقائياً", S.autoDungeon, function(v) S.autoDungeon = v; if not v then World.stopFarmState() end end, "autoDungeon")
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
		for k in pairs(DB.NPCs[SEA] or {}) do if not seen[k] then seen[k] = true; l[#l + 1] = k end end
		local nf = Svc.WS:FindFirstChild("NPCs"); if nf then for _, m in ipairs(nf:GetChildren()) do if m:IsA("Model") and not seen[m.Name] then seen[m.Name] = true; l[#l + 1] = m.Name end end end
		table.sort(l); return l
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
	UI.toggle(t, "Noclip", S.noclip, function(v) S.noclip = v; if not v and not World.anyHoverActive() then Nav.restoreCollisions() end end, "noclip")
	UI.toggle(t, "قفز لا نهائي", S.infJump, function(v) S.infJump = v end, "infJump")
	UI.toggle(t, "المشي على الماء", S.walkOnWater, function(v) S.walkOnWater = v end, "walkOnWater")
	local function plList() local l = {}; for _, p in ipairs(Svc.Players:GetPlayers()) do if p ~= lp then l[#l + 1] = p.Name end end; table.sort(l); return l end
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
	UI.slider(t, "حجم الواجهة %", 60, 125, math.floor(S.uiScale * 100), function(v) S.uiScale = v / 100; UI.fit() end, "uiScale", 100)
	UI.slider(t, "حد الفريمات (FPS)", 15, 240, S.fpsCap, function(v) S.fpsCap = v; if ENV.setfpscap then pcall(ENV.setfpscap, v) end end, "fpsCap")
	UI.toggle(t, "Codex Aim Hook", S.codexAimHook, function(v) S.codexAimHook = v; if v then Combat.installCodexAimHook() end end, "codexAimHook")
	UI.toggle(t, "إخفاء الواجهة المحمية (gethui)", S.useHiddenUI, function(v)
		S.useHiddenUI = v; local p = Util.getGuiParent(); if p and RT.uiRoot then pcall(function() RT.uiRoot.Parent = p end) end
	end, "useHiddenUI")
	UI.toggle(t, "إزالة المؤثرات لتسريع الفريمات", S.removeVFX, function(v) S.removeVFX = v; Util.applyRemoveVFX(v) end, "removeVFX")
	UI.toggle(t, "حفظ الإعدادات تلقائياً", S.autoSaveCfg, function(v) S.autoSaveCfg = v end, "autoSaveCfg")
	UI.toggle(t, "شاشة AFK", S.whiteScreen, function(v) applyWhite(v) end, "whiteScreen")
	UI.toggle(t, "Anti-AFK", S.antiAfk, function(v) S.antiAfk = v; Util.applyAntiAfk(v) end, "antiAfk")
	UI.toggle(t, "تبديل سيرفر دوري تلقائياً", S.autoHop, function(v) S.autoHop = v end, "autoHop")
	UI.slider(t, "مهلة تبديل السيرفر (ثانية)", 20, 600, S.hopDelay, function(v) S.hopDelay = v end, "hopDelay")
	UI.toggle(t, "إعادة دخول تلقائية عند الانقطاع", S.autoRejoinKick, function(v) S.autoRejoinKick = v end, "autoRejoinKick")
	UI.toggle(t, "الوضع الآمن (إيقاف FastHit)", S.safeMode, function(v) S.safeMode = v end, "safeMode")
	UI.toggle(t, "إخفاء الإشعارات", S.disableNotify, function(v) S.disableNotify = v end, "disableNotify")
	UI.button(t, "حفظ الإعدادات الآن", function() Util.toast("الإعدادات", Util.saveConfig() and "تم الحفظ ✅" or "غير مدعوم في المنفّذ") end)
	UI.button(t, "إيقاف وحذف السكربت", function() if type(ENV.genv.__BFLegend_Cleanup) == "function" then ENV.genv.__BFLegend_Cleanup() end end)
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
	Nav.cancelMove(); Nav.stopHover(); Nav.stopFly(); Combat.clearActive(); Nav.restoreCollisions()
	if RT.holdingW and Svc.VIM then RT.holdingW = false; pcall(function() Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game) end) end
	if RT.waterPart then pcall(function() RT.waterPart:Destroy() end); RT.waterPart = nil end
	local r, h = Util.root(), Util.hum()
	if r then for _, nm in ipairs({"BFLHover", "BFLFly", "BFLFlyG"}) do local inst = r:FindFirstChild(nm); if inst then pcall(function() inst:Destroy() end) end end end
	if h then pcall(function() h.PlatformStand = false; if Svc.WS.CurrentCamera then Svc.WS.CurrentCamera.CameraSubject = h end end) end
	for _, c in ipairs(RT.conns) do pcall(function() c:Disconnect() end) end
	table.clear(RT.conns)
	RT.vfxConn, RT.uiMain, RT.uiFab = nil, nil, nil
	if RT.uiRoot then pcall(function() RT.uiRoot:Destroy() end); RT.uiRoot = nil end
	if RT.whiteGui then pcall(function() RT.whiteGui:Destroy() end); RT.whiteGui = nil end
	pcall(function()
		for _, d in ipairs(Svc.WS:GetDescendants()) do
			if d.Name == "BFL_ESP" or d.Name == "BFL_ESPHL" or d.Name == "BFLWaterWalk" then d:Destroy() end
		end
	end)
end

Util.connect(lp.CharacterAdded, function(nc)
	Util.hideMobileCursor()
	Nav.cancelMove(); Nav.stopHover(); Nav.stopFly(); Combat.clearActive()
	RT.noclipActive = false
	RT.currentMob, RT.lastKilledPos, RT.equippedMode = nil, nil, ""
	RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = nil, nil, nil, 0, 0, false
	RT.giftCandidates, RT.candyCandidates, RT.giftStatusText = {}, {}, ""
	clearTable(RT.waveSet)
	for _, ch in ipairs(nc:GetChildren()) do if ch:IsA("Tool") then Combat.bindTool(ch) end end
	Util.connect(nc.ChildAdded, function(ch) if ch:IsA("Tool") then Combat.bindTool(ch) end end)
	task.spawn(function()
		local h = nc:WaitForChild("Humanoid", 10); nc:WaitForChild("HumanoidRootPart", 10); task.wait(0.3)
		if RT.stopped or not h then return end
		if S.walkSpeed ~= 16 then h.WalkSpeed = S.walkSpeed end
		if S.jumpPower ~= 50 then h.UseJumpPower = true; h.JumpPower = S.jumpPower end
	end)
end)

if Svc.GS then
	Util.connect(Svc.GS.ErrorMessageChanged, function(msg)
		if S.autoRejoinKick and msg and msg ~= "" then task.delay(2, function() pcall(function() Svc.TP:Teleport(game.PlaceId, lp) end) end) end
	end)
end

Util.connect(Svc.Run.Stepped, function()
	local shouldNoclip = not S.safeMode and (S.noclip or RT.isMoving or RT.isHover or World.anyHoverActive() or S.autoFruitFly or S.fruitSniper)
	if shouldNoclip and lp.Character then
		RT.noclipActive = true
		for _, p in ipairs(lp.Character:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end
	elseif RT.noclipActive then
		Nav.restoreCollisions()
	end
end)

Util.connect(Svc.Run.Heartbeat, function()
	if RT.stopped then return end
	if RT.isHover and not World.anyHoverActive() then Nav.stopHover(); Combat.clearActive() end
	local r, h = Util.root(), Util.hum()
	if not r or not h or h.Health <= 0 then return end
	if RT.isHover and RT.hoverPos and not RT.isMoving then
		if not RT.farmBV or RT.farmBV.Parent ~= r then
			if RT.farmBV then pcall(function() RT.farmBV:Destroy() end) end
			local bv = Instance.new("BodyVelocity"); bv.Name = "BFLHover"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero; bv.Parent = r
			RT.farmBV = bv
		end
		r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		if RT.lookTarget then
			local dVec = RT.lookTarget - RT.hoverPos
			local flatMag = math.sqrt(dVec.X * dVec.X + dVec.Z * dVec.Z)
			if dVec.Magnitude > 0.35 and flatMag > 0.18 then
				r.CFrame = CFrame.lookAt(RT.hoverPos, RT.lookTarget)
			elseif flatMag > 0.05 then
				r.CFrame = CFrame.lookAt(RT.hoverPos, Vector3.new(RT.lookTarget.X, RT.hoverPos.Y, RT.lookTarget.Z))
			else
				r.CFrame = CFrame.new(RT.hoverPos) * (r.CFrame - r.CFrame.Position)
			end
		else
			r.CFrame = CFrame.new(RT.hoverPos) * (r.CFrame - r.CFrame.Position)
		end
		if not h.PlatformStand then pcall(function() h.PlatformStand = true end) end
	elseif RT.farmBV then
		pcall(function() RT.farmBV:Destroy() end); RT.farmBV = nil
		if not RT.isMoving and not S.fly then pcall(function() h.PlatformStand = false end) end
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
	["Skeleton Key"] = "Awakened Ice Admiral",
	["Elf Hat"] = "Krampus",
	["Santa Hat"] = "Krampus",
}

local GUN_BOSS_MAP = {
	["Bazooka"] = "Wysper",
	["Serpent Bow"] = "Island Empress",
	["Bizarre Rifle"] = "Cursed Captain",
	["Refined Musket"] = "Magma Admiral",
	["Refined Flintlock"] = "Diamond",
	["Refined Slingshot"] = "The Gorilla King",
	["Acidum Rifle"] = "Core",
	["Soul Guitar"] = "Soul Reaper",
	["Skull Guitar"] = "Soul Reaper",
}

local TASKS = {
	{name = "صائد الفاكهة", fn = function()
		if (S.fruitSniper or S.fruitSniperTP) and S.fruitTarget ~= "" then
			local f, hn = World.nearestFruit(S.fruitTarget)
			if f and hn then
				if os.clock() - lastFN > 8 then lastFN = os.clock(); Util.toast("فاكهة مستهدفة", f.Name) end
				if S.fruitSniperTP then Nav.smartTP(hn.Position + Vector3.new(0, 2, 0)); Nav.touch(hn)
				elseif Nav.goTo(hn.Position + Vector3.new(0, 3, 0), S.tweenSpeed, function() return not S.fruitSniper end) then Nav.touch(hn, true) end
				return true
			end
		end
		if S.autoFruitTP or S.autoFruitFly then
			local f, hn = World.nearestFruit()
			if f and hn then
				if os.clock() - lastFN > 5 then lastFN = os.clock(); Util.toast("فاكهة", f.Name) end
				if S.autoFruitTP then Nav.smartTP(hn.Position + Vector3.new(0, 2, 0)); Nav.touch(hn)
				elseif Nav.goTo(hn.Position + Vector3.new(0, 3, 0), S.tweenSpeed, function() return not S.autoFruitFly end) then Nav.touch(hn, true) end
				return true
			end
		end
		return false
	end},

	{name = "الغارة / الدانجون", fn = function()
		if S.autoRaid then
			local r = Util.root(); if not r then return false end
			local m = Combat.nearestEnemy(r.Position, 1800)
			if m then
				local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end
				Combat.attackMob(m, nil, function() return not S.autoRaid end); return true
			end
			if S.autoNextIsland then
				local np = World.nextRaidIsland(r.Position)
				if np then Nav.stopHover(); Nav.goTo(np, S.tweenSpeed, function() return not S.autoRaid end); return true end
			end
		else table.clear(RT.visitedRaidIslands) end
		if S.autoKillLaw then
			if World.huntBoss("Order", function() return not S.autoKillLaw end) then return true end
			local m = Combat.findMob("Law"); if m then Combat.attackMob(m, nil, function() return not S.autoKillLaw end, S.bossWeaponMode); return true end
		end
		if S.autoDungeon then
			local m = Combat.nearestEnemy(nil, 2500); if m then Combat.attackMob(m, nil, function() return not S.autoDungeon end); return true end
			local rel = Nav.findByName({"relic", "up", "stair", "portal"}, 1800, Svc.WS)
			if rel then Nav.goTo(rel.Position + Vector3.new(0, 4, 0), S.tweenSpeed, function() return not S.autoDungeon end); Nav.touch(rel, true); return true end
		end
		return false
	end},

	{name = "هدايا الكاندي والأحداث", fn = function()
		if S.autoKrampus and World.huntBoss("Krampus", function() return not S.autoKrampus end) then return true end
		if S.autoChristmas then
			local b = Combat.findMob("Krampus"); if b then Combat.attackMob(b, nil, function() return not S.autoChristmas end, S.bossWeaponMode); return true end
		end
		if S.autoGiftBoxes or S.autoChristmas then
			-- ملاحظة هامة: جمع الكاندي والهدايا لا يحتاج أي مهمة أبداً ولا يسقط لمهام التلفيل
			local stopFn = function() return not (S.autoGiftBoxes or S.autoChristmas) end
			if RT.lockedGiftPos then
				local guard = World.findGiftGuardMob(RT.lockedGiftPos, 240)
				if guard then
					RT.lockedGiftSince = os.clock(); RT.lockedGiftGraceUntil = 0; RT.lockedGiftBroken = true
					RT.giftStatusText = "قتل بوت الهدية: " .. guard.Name
					local ghrp = guard:FindFirstChild("HumanoidRootPart"); if ghrp then Combat.bring(ghrp.Position, nil, S.bringRadius) end
					Combat.attackMob(guard, nil, stopFn, S.farmWeaponMode); return true
				end
				local g = RT.lockedGift
				if g and g.Parent then
					local gh = g:FindFirstChildOfClass("Humanoid")
					local isHumMob = (gh ~= nil and gh.Health > 0)
					local maxLockTime = isHumMob and 20.0 or 5.5
					local act, vp = World.hasActiveGiftSignal(g, not isGiftName(g.Name))
					if act and vp and (os.clock() - RT.lockedGiftSince < maxLockTime) then
						RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftGraceUntil = vp, vp.Position, 0
						RT.giftStatusText = "كسر الهدية: " .. g.Name
						if isHumMob then Combat.attackMob(g, nil, stopFn, S.farmWeaponMode)
						else Combat.attackGiftTarget(g, vp, stopFn) end
						return true
					end
					if act and vp then
						-- كائن ثابت غير قابل للكسر في الخريطة: تخطاه لمدة طويلة فوراً حتى لا نعلق في جزيرة واحدة
						RT.visitedGifts[g] = os.clock() + 900
						RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = nil, nil, nil, 0, 0, false
						Combat.clearActive(); Nav.stopHover()
					else
						RT.lockedGiftBroken = true
					end
				else
					RT.lockedGiftBroken = true
				end

				if RT.lockedGiftBroken then
					if RT.lockedGiftGraceUntil == 0 then
						RT.lockedGiftGraceUntil = os.clock() + 1.5
						RT.giftStatusText = "التقاط الكاندي وبوتات الهدية..."
						Combat.clearActive()
						World.scanLocalIslandQuick(RT.lockedGiftPos)
						return true
					elseif os.clock() < RT.lockedGiftGraceUntil then
						local nearC, nearCP = World.findCandyDrop(300)
						if nearC and nearCP then
							Nav.goTo(nearCP.Position + Vector3.new(0, 2.5, 0), S.tweenSpeed, stopFn)
							if nearCP.Parent then Nav.touch(nearCP, true) end
							local pr = nearC:FindFirstChildWhichIsA("ProximityPrompt", true); if pr and pr.Enabled then Nav.prompt(pr) end
							RT.visitedGifts[nearC] = os.clock() + 10
						end
						return true
					end
					if g then RT.visitedGifts[g] = os.clock() + 30 end
					RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = nil, nil, nil, 0, 0, false
				end
			end

			local em = World.findGiftEventMob(12000)
			if em then
				local ehrp = em:FindFirstChild("HumanoidRootPart")
				if ehrp then
					RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = nil, nil, ehrp.Position, os.clock(), 0, true
					RT.giftStatusText = "مطاردة بوت كاندي: " .. em.Name
					Combat.bring(ehrp.Position, nil, S.bringRadius); Combat.attackMob(em, nil, stopFn, S.farmWeaponMode); return true
				end
			end

			local gi, gp, isMob = World.findActiveGift(12000)
			if gi and gp then
				RT.lockedGift, RT.lockedGiftPart, RT.lockedGiftPos, RT.lockedGiftSince, RT.lockedGiftGraceUntil, RT.lockedGiftBroken = gi, gp, gp.Position, os.clock(), 0, false
				RT.giftStatusText = "هدية شغّالة: " .. gi.Name
				if isMob then Combat.attackMob(gi, nil, stopFn, S.farmWeaponMode) else Combat.attackGiftTarget(gi, gp, stopFn) end
				return true
			end

			local ci, cp = World.findCandyDrop(12000)
			if ci and cp then
				RT.giftStatusText = "جمع كاندي: " .. ci.Name
				Nav.goTo(cp.Position + Vector3.new(0, 2.5, 0), S.tweenSpeed, stopFn)
				if cp.Parent then Nav.touch(cp, true) end
				local pr = ci:FindFirstChildWhichIsA("ProximityPrompt", true); if pr and pr.Enabled then Nav.prompt(pr) end
				RT.visitedGifts[ci] = os.clock() + 10; return true
			end

			if S.patrolAllIslands ~= false then
				local now = os.clock()
				if RT.giftPatrolArrivedAt > 0 then
					local waited = now - RT.giftPatrolArrivedAt
					if waited < 1.05 then return true end
					World.scanLocalIslandQuick()
					if World.findGiftEventMob(12000) or select(1, World.findActiveGift(12000)) or select(1, World.findCandyDrop(12000)) then
						RT.giftPatrolArrivedAt = 0
						return true
					end
				end
				local nextStop, visIdx, totalIsl = World.nextGiftPatrolStop()
				if nextStop and nextStop.pos then
					Nav.stopHover(); Combat.clearActive()
					RT.giftStatusText = string.format("دورية الجزر (%d/%d): %s", visIdx, totalIsl, nextStop.name)
					Nav.goTo(nextStop.pos, S.tweenSpeed, function()
						return stopFn()
							or World.findGiftEventMob(12000) ~= nil
							or select(1, World.findActiveGift(12000)) ~= nil
							or select(1, World.findCandyDrop(12000)) ~= nil
					end)
					if not stopFn() then
						RT.giftPatrolArrivedAt = os.clock()
						RT.giftPatrolMaxWait = RT.giftPatrolArrivedAt + 1.5
						World.scanLocalIslandQuick()
						World.startGiftScan(false)
					end
					return true
				end
			end

			World.startGiftScan(false)
			RT.giftStatusText = RT.giftScanRunning and "فحص الكاندي والهدايا..." or ("بانتظار هدية (بحر " .. SEA .. ")")
			return true
		end
		if S.autoPresentDrop then
			local xp, r = Nav.islandPos("North Pole") or Nav.islandPos("Christmas Island"), Util.root()
			if xp and r and (r.Position - xp).Magnitude > 40 then Nav.goTo(xp, S.tweenSpeed); return true end
		end
		if S.autoSantaDelivery then
			local ch = Nav.findByName({"chimney", "santa", "delivery"}, 7000, Svc.WS:FindFirstChild("Map") or Svc.WS)
			if ch then Nav.goTo(ch.Position + Vector3.new(0, 5, 0), S.tweenSpeed); Nav.touch(ch, true); Nav.prompt(ch:FindFirstChildWhichIsA("ProximityPrompt", true)); Nav.clicks(ch.Parent or ch); return true end
		end
		if S.autoMagnetEvent then
			local m = Combat.findMob("Magnetized") or Combat.findMob("Magnet")
			if m then
				local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, "magnet", S.bringRadius) end
				Combat.attackMob(m, nil, function() return not S.autoMagnetEvent end); return true
			end
		end
		return false
	end},

	{name = "البوسات", fn = function()
		if S.autoFactory and SEA == 2 then
			local c = Combat.findMob("Core"); if c then Combat.attackMob(c, 10, function() return not S.autoFactory end, S.bossWeaponMode); return true end
			local r = Util.root(); if r and (r.Position - Vector3.new(436, 211, -432)).Magnitude > 140 then Nav.goTo(Vector3.new(436, 211, -432), S.tweenSpeed); return true end
		end
		if S.autoKillIndra and World.huntBoss("rip_indra True Form", function() return not S.autoKillIndra end) then return true end
		if S.autoTyrant and World.huntBoss("Tyrant of the Skies", function() return not S.autoTyrant end) then return true end
		if S.autoBoss and S.boss ~= "" and World.huntBoss(S.boss, function() return not S.autoBoss end) then return true end
		if S.autoAllBoss then
			local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do if Combat.isBoss(m) then local h = m:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then Combat.attackMob(m, nil, function() return not S.autoAllBoss end, S.bossWeaponMode); return true end end end end
			for _, m in ipairs(Svc.RS:GetChildren()) do if Combat.isBoss(m) then local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true); if p and p.Position.Magnitude > 50 then Nav.goTo(p.Position + Vector3.new(0, 20, 0), S.tweenSpeed); return true end end end
		end
		if S.autoElite or S.eliteHop then
			local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do local nl = m.Name:lower(); if nl:find("diablo", 1, true) or nl:find("deandre", 1, true) or nl:find("urban", 1, true) then local h = m:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then if not Quest.visible() then Net.comm("EliteHunter") end; Combat.attackMob(m, nil, function() return not (S.autoElite or S.eliteHop) end, S.bossWeaponMode); return true end end end end
			if S.autoElite and not Quest.visible() and SEA == 3 and os.clock() - lastEH > 15 then
				lastEH = os.clock(); local np, r = Vector3.new(-5419, 314, -2823), Util.root(); if r and (r.Position - np).Magnitude > 40 then Nav.goTo(np, S.tweenSpeed) end; Net.comm("EliteHunter")
			elseif S.eliteHop and os.clock() - lastEH > S.hopDelay then lastEH = os.clock(); Net.comm("EliteHunter"); Nav.serverHop(true) end
		end
		return false
	end},

	{name = "الأحداث والبحر", fn = function()
		if S.autoPirateRaid and SEA == 3 then
			local cp, r = Vector3.new(-5540, 314, -2980), Util.root()
			if r and (r.Position - cp).Magnitude > 900 then Nav.goTo(cp, S.tweenSpeed); return true end
			local m = Combat.nearestEnemy(cp, 1200)
			if m then local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end; Combat.attackMob(m, nil, function() return not S.autoPirateRaid end); return true end
		end
		if (S.autoCakePrince or S.doughKingHop) and SEA == 3 then
			local b = Combat.findMob("Dough King") or Combat.findMob("Cake Prince")
			if b then Combat.attackMob(b, nil, nil, S.bossWeaponMode); return true
			elseif S.doughKingHop and os.clock() - lastDH > S.hopDelay then lastDH = os.clock(); Nav.serverHop(true); return true
			elseif S.autoCakePrince then
				local m = Combat.findMob("Cookie Crafter") or Combat.findMob("Cake Guard") or Combat.findMob("Baking Staff") or Combat.findMob("Head Baker")
				if m then local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end; Combat.attackMob(m); return true
				else Nav.goTo(Vector3.new(-2077, 70, -12165), S.tweenSpeed); return true end
			end
		end
		if S.autoBones and SEA == 3 then
			local m = Combat.findMob("Reborn Skeleton") or Combat.findMob("Living Zombie") or Combat.findMob("Demonic Soul") or Combat.findMob("Posessed Mummy")
			if m then local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end; Combat.attackMob(m); return true
			else Nav.goTo(Vector3.new(-9505, 172, 6158), S.tweenSpeed); return true end
		end
		if S.mirage then
			local mp = Svc.WS:FindFirstChild("Map")
			local mi = mp and mp:FindFirstChild("MysticIsland")
			if mi then
				local gear = Nav.findByName({"gear", "blue gear"}, 3000, mi)
				if gear then Nav.goTo(gear.Position + Vector3.new(0, 4, 0), S.tweenSpeed); Nav.touch(gear, true); Nav.prompt(gear:FindFirstChildWhichIsA("ProximityPrompt", true)); return true end
				local mChest = Nav.findByName({"chest"}, 3000, mi, true)
				if mChest then Nav.goTo(mChest.Position + Vector3.new(0, 3, 0), S.tweenSpeed); Nav.touch(mChest, true); return true end
				local p = mi:IsA("BasePart") and mi or mi:FindFirstChildWhichIsA("BasePart", true)
				local r = Util.root()
				if p and r and (r.Position - p.Position).Magnitude > 140 then Nav.goTo(p.Position + Vector3.new(0, 60, 0), S.tweenSpeed); return true end
			end
		end
		if S.kitsune then
			local mp = Svc.WS:FindFirstChild("Map")
			local ki = mp and mp:FindFirstChild("KitsuneIsland")
			if ki then
				local emb = Nav.findByName({"azure", "ember"}, 3000, ki) or Nav.findByName({"azure", "ember"}, 3000, Svc.WS)
				if emb then Nav.goTo(emb.Position + Vector3.new(0, 3, 0), S.tweenSpeed); Nav.touch(emb, true); return true end
				local shr = Nav.findByName({"shrine"}, 3000, ki)
				if shr then Nav.goTo(shr.Position + Vector3.new(0, 4, 0), S.tweenSpeed); Nav.prompt(shr:FindFirstChildWhichIsA("ProximityPrompt", true)); return true end
			end
		end
		if S.volcano or S.kitsune or S.sukuna or S.yinyang then
			local keys = {}
			if S.volcano then for _, k in ipairs({"volcano", "prehistoric", "dino", "tyrant", "lava", "stone", "golem", "hideous"}) do keys[#keys + 1] = k end end
			if S.kitsune then keys[#keys + 1] = "kitsune" end
			if S.sukuna then keys[#keys + 1] = "sukuna" end
			if S.yinyang then keys[#keys + 1] = "yin"; keys[#keys + 1] = "yang" end
			local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do local h = m:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then local nl = m.Name:lower(); for _, k in ipairs(keys) do if nl:find(k, 1, true) then Combat.attackMob(m); return true end end end end end
		end
		if S.seaAttack or S.autoShark then
			if S.autoShark then
				local sh = Combat.findMob("Terror Shark") or Combat.findMob("Shark") or Combat.findMob("Piranha")
				if sh then Combat.attackMob(sh, nil, function() return not (S.seaAttack or S.autoShark) end, S.bossWeaponMode); return true end
			end
			local sf = Util.seaBeasts(); if sf then for _, m in ipairs(sf:GetChildren()) do local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true); local h = m:FindFirstChildOfClass("Humanoid"); if p and (not h or h.Health > 0) then Nav.goTo(p.Position + Vector3.new(0, 26, 0), 340); Combat.setActive(S.bossWeaponMode, m, p.Position, nil, false, nil, nil); Combat.equipMode(S.bossWeaponMode); Combat.buso(); if not Combat.hitSea(p.Position, 160) then Combat.fireSafeTap(p.Position, true) end; return true end end end
		end
		return false
	end},

	{name = "فارم مخصص", fn = function()
		if S.autoMaterial and S.material ~= "" then
			for _, m in ipairs(DB.Materials[SEA] or {}) do
				if m.name == S.material then
					local mob = Combat.findMob(m.mob)
					if mob then local hrp = mob:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, m.mob, S.bringRadius) end; Combat.attackMob(mob)
					else Nav.stopHover(); Nav.goTo(m.pos, S.tweenSpeed) end
					return true
				end
			end
		end
		if S.autoFarmMob and S.farmMob ~= "" then
			local mob = Combat.findMob(S.farmMob)
			if mob then local hrp = mob:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, S.farmMob, S.bringRadius) end; Combat.attackMob(mob); return true end
			for _, q in ipairs(DB.Quests[SEA] or {}) do if Combat.exactMob(q.mob, S.farmMob) then Nav.goTo(q.mobPos, S.tweenSpeed); return true end end
		end
		if S.autoFarmIsland and S.farmIsland ~= "" then
			local pos, r = Nav.islandPos(S.farmIsland), Util.root()
			if pos then
				local m = Combat.nearestEnemy(pos, 4000)
				if m then local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end; Combat.attackMob(m); return true
				elseif r and (r.Position - pos).Magnitude > 120 then Nav.goTo(pos + Vector3.new(0, 20, 0), S.tweenSpeed); return true end
			end
		end
		if S.autoNearest then
			local m = Combat.nearestEnemy()
			if m then local hrp = m:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, nil, S.bringRadius) end; Combat.attackMob(m); return true end
		end
		if S.autoRengoku and not Util.getTool("Rengoku") then
			if Util.getTool("Hidden Key") then
				Util.equipTool("Hidden Key")
				Nav.goTo(Vector3.new(6571, 299, -6967), S.tweenSpeed)
				local ch = Nav.findByName({"chest", "rengoku"}, 60, Svc.WS); if ch then Nav.touch(ch, true); Nav.prompt(ch:FindFirstChildWhichIsA("ProximityPrompt", true)) end
				return true
			end
			if World.huntBoss("Awakened Ice Admiral", function() return not S.autoRengoku end) then return true end
			local m = Combat.findMob("Arctic Warrior") or Combat.findMob("Snow Lurker")
			if m then Combat.attackMob(m, nil, function() return not S.autoRengoku end); return true
			elseif SEA == 2 then Nav.goTo(Vector3.new(6148, 295, -6741), S.tweenSpeed); return true end
		end
		if S.autoCDK and not Util.getTool("Cursed Dual Katana") then
			if World.huntBoss("Soul Reaper", function() return not S.autoCDK end) then return true end
			if World.huntBoss("rip_indra True Form", function() return not S.autoCDK end) then return true end
			local m = Combat.nearestEnemy(); if m then Combat.attackMob(m, nil, function() return not S.autoCDK end); return true end
		end
		if S.autoTTK and not Util.getTool("True Triple Katana") then
			if os.clock() - lastTTK > 10 then
				lastTTK = os.clock()
				Net.comm("LegendarySwordDealer", "1"); Net.comm("LegendarySwordDealer", "2"); Net.comm("LegendarySwordDealer", "3")
			end
			local m = Combat.nearestEnemy(); if m then Combat.attackMob(m, nil, function() return not S.autoTTK end); return true end
		end
		if S.autoAccessory and S.accessory ~= "" and not Util.getTool(S.accessory) then
			local wb = ACCESSORY_BOSS_MAP[S.accessory]
			if wb and World.huntBoss(wb, function() return not S.autoAccessory end) then return true end
			local m = Combat.nearestEnemy(); if m then Combat.attackMob(m, nil, function() return not S.autoAccessory end); return true end
		end
		if S.autoGun and S.gun ~= "" and not Util.getTool(S.gun) then
			local wb = GUN_BOSS_MAP[S.gun]
			if wb == "Core" and SEA == 2 then
				local core = Combat.findMob("Core"); if core then Combat.attackMob(core, 10, function() return not S.autoGun end, S.bossWeaponMode); return true end
			elseif wb and World.huntBoss(wb, function() return not S.autoGun end) then return true end
			if S.gun == "Kabucha" and SEA == 2 then Net.comm("BlackbeardReward", "Slingshot", "2") end
			local m = Combat.nearestEnemy(); if m then Combat.attackMob(m, nil, function() return not S.autoGun end); return true end
		end
		if S.autoTrialV4 then local m = Combat.nearestEnemy(nil, 1800); if m then Combat.attackMob(m, nil, function() return not S.autoTrialV4 end); return true end end
		if S.autoSeaLairs then
			local lb = Combat.findMob("Abyss Walker") or Combat.findMob("Ashen Tyrant") or Combat.findMob("Terror of the Skies") or Combat.findMob("Frost Warden")
			if lb then Combat.attackMob(lb, nil, function() return not S.autoSeaLairs end, S.bossWeaponMode); return true end
			local lt = Nav.findByName({"fruit shard", "relic", "lair key", "key"}, 2500, Svc.WS)
			if lt then Nav.goTo(lt.Position + Vector3.new(0, 4, 0), S.tweenSpeed); Nav.touch(lt, true); Nav.prompt(lt:FindFirstChildWhichIsA("ProximityPrompt", true)); return true end
			local lm = Nav.findModelByName({"sea lair", "lair", "sea dungeon"}, 12000, Svc.WS:FindFirstChild("Map") or Svc.WS)
			if lm then local p, r = lm:FindFirstChildWhichIsA("BasePart", true), Util.root(); if p and r and (r.Position - p.Position).Magnitude > 140 then Nav.goTo(p.Position + Vector3.new(0, 20, 0), S.tweenSpeed); return true end; local m = Combat.nearestEnemy(p and p.Position, 1200); if m then Combat.attackMob(m, nil, function() return not S.autoSeaLairs end); return true end end
		end
		if S.autoPullLever then local lv = Nav.findByName({"lever"}, 3500, Svc.WS); if lv then Nav.goTo(lv.Position + Vector3.new(0, 3, 0), S.tweenSpeed); Nav.clicks(lv.Parent or lv); Nav.prompt(lv:FindFirstChildWhichIsA("ProximityPrompt", true)); return true end end
		if S.autoRaceV2 and SEA == 2 then
			local f1, f2, f3 = Util.getTool("Flower 1"), Util.getTool("Flower 2"), Util.getTool("Flower 3")
			if f1 and f2 and f3 then
				local ap = Nav.npcPos("Alchemist (Race V2)")
				if ap then Nav.goTo(ap, S.tweenSpeed) end
				Net.comm("Alchemist", "3")
				return true
			end
			if not f1 and not f2 and not f3 then Net.comm("Alchemist", "1"); Net.comm("Alchemist", "2") end
			for _, fn in ipairs({"Flower1", "Flower2"}) do local fl = Svc.WS:FindFirstChild(fn); if fl then local p = World.findVisiblePart(fl); if p then Nav.goTo(p.Position + Vector3.new(0, 3, 0), S.tweenSpeed); Nav.touch(p, true); return true end end end
			local sw = Combat.findMob("Swan Pirate"); if sw and not f3 then local hrp = sw:FindFirstChild("HumanoidRootPart"); if hrp then Combat.bring(hrp.Position, "Swan Pirate", S.bringRadius) end; Combat.attackMob(sw); return true end
		end
		return false
	end},

	{name = "الماستري", fn = function()
		if not (S.smartMastery or S.autoMasteryFruit or S.autoMasterySword or S.autoMasteryGun) then RT.masteryFinishing = false; return false end
		local function active() return S.smartMastery or S.autoMasteryFruit or S.autoMasterySword or S.autoMasteryGun end
		local r = Util.root(); if not r then Nav.stopHover(); Combat.clearActive(); return false end
		local mob, qA, mFilt = nil, nil, nil
		if S.smartMastery and S.masterySource == "وحش المهمة (Auto Quest)" then
			local q = Quest.forLevel(Util.lvl())
			if q then if Quest.ensure(q, active) then RT.masteryFinishing = false; Combat.clearActive(); return true end; qA, mFilt = Util.vec(q.mobPos or q.npcPos), q.mob; mob = Quest.lockedWaveMob(q.mob, qA) end
		elseif S.smartMastery and S.masterySource == "الوحش المحدد" and S.farmMob ~= "" then
			mFilt = S.farmMob; mob = Combat.findMob(S.farmMob)
		else
			mob = (RT.currentMob and RT.currentMob.Parent and RT.currentMob:FindFirstChildOfClass("Humanoid") and RT.currentMob:FindFirstChildOfClass("Humanoid").Health > 0) and RT.currentMob or Combat.nearestEnemy(RT.lastKilledPos or r.Position)
			RT.currentMob = mob
		end
		if not mob then
			RT.masteryFinishing = false; Combat.clearActive()
			if qA then
				local wa = Quest.nextSpawnPoint(mFilt, qA)
				if wa then
					local wh = wa + Vector3.new(0, math.max(12, S.farmHeight), 0)
					if (r.Position - wh).Magnitude > 22 then RT.isHover = false; Nav.goTo(wh, S.tweenSpeed, function() return not active() or #Quest.aliveMobs(mFilt, wa, 4500) > 0 end) end
					if active() then RT.hoverPos, RT.lookTarget, RT.isHover = wh, wa, true; Combat.equipMode("بوكسات"); Combat.buso() end
				end
				return true
			end
			return false
		end
		local mh, mhrp = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
		if not mh or not mhrp or mh.Health <= 0 then RT.masteryFinishing = false; return true end
		RT.lastMobPos = mhrp.Position
		if S.bringMobs then Combat.bring(mhrp.Position, mFilt, S.bringRadius) end
		local fin = S.smartMastery and S.masteryFinisher or ((S.autoMasteryFruit and "الفاكهة (سكلات)") or (S.autoMasterySword and "السيف (ضرب + سكلات)") or "السلاح الناري")
		local pct = mh.MaxHealth > 0 and (mh.Health / mh.MaxHealth * 100) or 100
		if pct > S.masteryHealthPct then
			RT.masteryFinishing = false; RT.activeFloorPct = S.masteryHealthPct
			Combat.attackMob(mob, nil, function() return not active() end, "بوكسات", false)
		else
			RT.masteryFinishing = true; RT.activeFloorPct = nil
			if fin:find("الفاكهة", 1, true) then Combat.attackMob(mob, nil, function() return not active() end, "فاكهة", true)
			elseif fin:find("السيف", 1, true) then Combat.attackMob(mob, nil, function() return not active() end, "سيوف", fin:find("سكلات", 1, true) ~= nil)
			else Combat.attackMob(mob, nil, function() return not active() end, "جن", true) end
		end
		return true
	end},

	{name = "التلفيل الذكي", fn = function()
		if not S.autoLevel then return false end
		local r = Util.root(); if not r then Nav.stopHover(); Combat.clearActive(); return false end
		local q = Quest.forLevel(Util.lvl()); if not q then return false end
		if Quest.ensure(q, function() return S.autoLevel end) then Combat.clearActive(); return true end
		local qA = Util.vec(q.mobPos or q.npcPos)
		local mob = Quest.lockedWaveMob(q.mob, qA)
		if mob then
			local hrp, h = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 then
				RT.lastMobPos = hrp.Position
				if S.bringMobs then Combat.bring(hrp.Position, q.mob, S.bringRadius) end
				Combat.attackMob(mob, nil, function() return not S.autoLevel end, S.farmWeaponMode, false)
				return true
			end
		end
		Combat.clearActive()
		local wa = Quest.nextSpawnPoint(q.mob, qA)
		if wa then
			local wh = wa + Combat.offset(S.farmWeaponMode, false)
			if (r.Position - wh).Magnitude > 22 then RT.isHover = false; Nav.goTo(wh, S.tweenSpeed, function() return not S.autoLevel or #Quest.aliveMobs(q.mob, wa, 4500) > 0 end) end
			if S.autoLevel then RT.hoverPos, RT.lookTarget, RT.isHover = wh, wa, true; Combat.equipMode(S.farmWeaponMode); Combat.buso() end
		end
		return true
	end},

	{name = "PvP", fn = function()
		if S.attackPlayer and S.tpPlayer ~= "" then
			local p = Svc.Players:FindFirstChild(S.tpPlayer)
			local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 then
				Nav.goTo(hrp.Position + Vector3.new(0, 7, 0), 340)
				Combat.setActive(S.farmWeaponMode, p.Character, hrp.Position, nil, false, nil, nil)
				Combat.equipMode(S.farmWeaponMode); Combat.buso(); Combat.aim(hrp.Position); Combat.fireSafeTap(hrp.Position, true)
				return true
			end
		end
		return false
	end},

	{name = "جمع الموارد", fn = function()
		if S.autoChest or S.autoChestTP then
			local p = World.nearestChest(6500)
			if p then
				if S.autoChestTP then Nav.smartTP(p.Position + Vector3.new(0, 2, 0))
				else Nav.goTo(p.Position + Vector3.new(0, 2, 0), S.tweenSpeed, function() return not S.autoChest end) end
				Nav.touch(p, not S.autoChestTP); Nav.prompt(p:FindFirstChildWhichIsA("ProximityPrompt", true))
				RT.visitedChests[p] = os.clock() + 12; return true
			end
		end
		if S.autoBerry or S.berryHop then
			local b = Nav.findByName({"berry"}, 6000, Svc.WS:FindFirstChild("Map") or Svc.WS)
			if b then Nav.goTo(b.Position + Vector3.new(0, 3, 0), S.tweenSpeed); Nav.touch(b, true); Nav.prompt(b:FindFirstChildWhichIsA("ProximityPrompt", true)); return true
			elseif S.berryHop and os.clock() - lastBH > S.hopDelay then lastBH = os.clock(); Nav.serverHop(true); return true end
		end
		if S.dinoBones or S.dragonEggs or S.autoCollectRelics or S.autoChefIngredients then
			local keys = {}
			if S.dinoBones then keys[#keys + 1] = "dino bone"; keys[#keys + 1] = "stony" end
			if S.dragonEggs then keys[#keys + 1] = "dragon egg"; keys[#keys + 1] = "ember" end
			if S.autoCollectRelics then keys[#keys + 1] = "relic"; keys[#keys + 1] = "fruit shard" end
			if S.autoChefIngredients then keys[#keys + 1] = "mystery meat"; keys[#keys + 1] = "chili"; keys[#keys + 1] = "coconut"; keys[#keys + 1] = "honey" end
			local p = Nav.findByName(keys, 7000, Svc.WS)
			if p then Nav.goTo(p.Position + Vector3.new(0, 4, 0), S.tweenSpeed); Nav.touch(p, true); Nav.prompt(p:FindFirstChildWhichIsA("ProximityPrompt", true)); return true end
		end
		return false
	end},
}

task.spawn(function()
	while not RT.stopped do
		task.wait(0.025)
		if Util.alive() then
			local ran = false
			for _, e in ipairs(TASKS) do
				local ok, did = pcall(e.fn)
				if not ok then warn("BFLegend [" .. e.name .. "]:", did)
				elseif did then RT.currentTask = e.name; ran = true; break end
			end
			if not ran then RT.currentTask = "خامل"; Combat.clearActive(); if RT.isHover then Nav.stopHover() end end
		else
			RT.currentTask = "بانتظار الشخصية"; Combat.clearActive(); Nav.stopHover()
		end
	end
end)

-- Single fast-attack loop (never calls EquipTool!)
task.spawn(function()
	while not RT.stopped do
		task.wait(math.max(0.015, S.fastDelay or 0.02))
		pcall(Combat.stepAttack)
	end
end)

-- Support services loop
task.spawn(function()
	local tick, lastKen, lastHop = 0, 0, os.clock()
	while not RT.stopped do
		task.wait(0.45); tick = tick + 1
		if Util.alive() then
			if S.autoStoreFruit then
				pcall(function()
					for _, box in ipairs({Util.bag(), Util.char()}) do
						if box then for _, t in ipairs(box:GetChildren()) do if t:IsA("Tool") and Combat.isPhysicalFruitItem(t) then World.storeFruit(t) end end end
					end
				end)
			end
			if S.autoStats then pcall(function() Net.comm("AddPoint", S.statName, S.statAmount) end) end
			if tick % 3 == 0 then
				pcall(function()
					if S.autoKen and os.clock() - lastKen > 4 then
						Net.resolve(); lastKen = os.clock()
						if Net.commE and Net.commE:IsA("RemoteEvent") then pcall(function() Net.commE:FireServer("Ken", true) end)
						else Combat.pressKey(Enum.KeyCode.E) end
					end
					if S.autoRaceV3 then Net.comm("ActivateAbility") end
					if S.autoRaceV4 then
						local c = Util.char()
						local rt = c and c:FindFirstChild("RaceTransformed")
						if rt and rt:IsA("BoolValue") and not rt.Value then
							local yb = Combat.findSkillBtn("Y")
							if yb then Combat.tapBtn(yb) end
							Combat.pressKey(Enum.KeyCode.Y)
						end
					end
					if S.acceptBoneQuest and not Quest.visible() then Net.comm("StartQuest", "HauntedQuest1", 1) end
					if S.autoRandomBone then Net.comm("Bones", "Buy", 1, 1) end
					if S.autoSummonCakePrince then Net.comm("CakePrinceSpawner") end
					if S.autoRandomFruit then Net.comm("Cousin", "Buy") end
					if S.autoWinterGacha then local n = Nav.findNPC("Winter") or Nav.findNPC("Zioles"); if n then Nav.prompt(n:FindFirstChildWhichIsA("ProximityPrompt", true)) end; Net.comm("Cousin", "Buy") end
					if S.raidGetFruit and S.autoRaid then Net.comm("Raid", "GetFruit") end
					if S.autoStartLaw then Net.comm("BlackbeardReward", "Microchip", "2") end
					if S.bossAcceptQuest and not Quest.visible() and S.autoBoss and S.boss ~= "" and DB.BossQuests[S.boss] then
						local bq = DB.BossQuests[S.boss]
						Net.comm("StartQuest", bq[1], bq[2])
					end
					if S.autoIndra then Net.comm("Rip_indra", "Spawn") end
					if S.autoSummonTyrant then Net.comm("Tyrant of the Skies", "Spawn") end
					if S.autoBuyChip then Net.comm("RaidsNpc", "Select", S.raidChip) end
					if S.autoStartRaid then Net.comm("RaidsNpc", "Start") end
					if S.autoAwaken then Net.comm("Awakener", "Awaken") end
					if S.autoBuyRod then Net.comm("Fishing", "BuyRod", S.fishRod) end
					if S.autoCompleteFishQuest then Net.comm("Fishing", "CompleteQuest") end
				end)
			end
			if tick % 8 == 0 then pcall(function() if S.autoHop and os.clock() - lastHop > S.hopDelay then lastHop = os.clock(); Nav.serverHop(false) end end) end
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
					if S.walkSpeed ~= 16 and not boat then h.WalkSpeed = S.walkSpeed end
					if S.jumpPower ~= 50 then h.UseJumpPower = true; h.JumpPower = S.jumpPower end
				end
				if S.pressF and not boat and RT.currentTask == "خامل" then Nav.boardNearestBoat(); boat = Util.boat() end
				if boat then
					if h and h.SeatPart and h.SeatPart:IsA("VehicleSeat") then h.SeatPart.MaxSpeed = S.shipSpeed end
					if S.shipNoclip then for _, p in ipairs(boat:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
					if S.autoPressW and not (Svc.UIS and Svc.UIS:GetFocusedTextBox()) then
						if not RT.holdingW and Svc.VIM then RT.holdingW = true; Svc.VIM:SendKeyEvent(true, Enum.KeyCode.W, false, game) end
					elseif RT.holdingW and Svc.VIM then RT.holdingW = false; Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game) end
					if S.autoSail and RT.currentTask == "خامل" then
						local z = tonumber(S.seaZone:match("%d+")) or 1
						local br = (h and h.SeatPart) or boat:FindFirstChild("HumanoidRootPart") or boat:FindFirstChildWhichIsA("BasePart", true)
						if br then
							local step = math.min(75, S.shipSpeed * 0.25)
							if SEA == 3 then
								if br.Position.X > (-19500 - z * 4000) then boat:PivotTo(boat:GetPivot() + Vector3.new(-step, 0, 0)) end
							else
								if br.Position.Z > (-16000 - z * 3500) then boat:PivotTo(boat:GetPivot() + Vector3.new(0, 0, -step)) end
							end
						end
					end
				else
					if RT.holdingW and Svc.VIM then RT.holdingW = false; Svc.VIM:SendKeyEvent(false, Enum.KeyCode.W, false, game) end
					if S.autoBuyBoat then Net.comm("BuyBoat", "Miracle") end
				end
				if S.autoFishing and RT.currentTask == "خامل" then Util.equipTool(S.fishRod); Net.comm("Fishing", "Cast", S.fishBait) end
				if S.autoCatch then Net.comm("Fishing", "Catch") end
				if S.autoSellFish then Net.comm("Fishing", "Sell") end
			end)
		end
	end
end)

if Svc.UIS then
	Util.connect(Svc.UIS.JumpRequest, function()
		if S.infJump then local h = Util.hum(); if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end end
	end)
end

if lp.Character then
	for _, ch in ipairs(lp.Character:GetChildren()) do if ch:IsA("Tool") then Combat.bindTool(ch) end end
	Util.connect(lp.Character.ChildAdded, function(ch) if ch:IsA("Tool") then Combat.bindTool(ch) end end)
end

task.spawn(function()
	while not RT.stopped do
		task.wait(0.1)
		if S.walkOnWater and not S.fly and not World.anyHoverActive() and Util.alive() then
			local r = Util.root()
			if r then
				if not RT.waterPart or not RT.waterPart.Parent then
					local wp = Instance.new("Part"); wp.Name = "BFLWaterWalk"; wp.Size = Vector3.new(24, 1, 24); wp.Anchored = true; wp.Transparency = 1; wp.CanCollide = true; wp.Parent = Svc.WS; RT.waterPart = wp
				end
				RT.waterPart.CFrame = (r.Position.Y <= 5) and CFrame.new(r.Position.X, -0.5, r.Position.Z) or CFrame.new(0, -500, 0)
			end
		elseif RT.waterPart then pcall(function() RT.waterPart:Destroy() end); RT.waterPart = nil end
	end
end)

Util.connect(Svc.Run.RenderStepped, function()
	if S.fly and Util.alive() then
		local r = Util.root(); if not r then return end
		if not RT.flyBV or RT.flyBV.Parent ~= r then
			Nav.stopFly()
			pcall(function()
				local bv = Instance.new("BodyVelocity"); bv.Name = "BFLFly"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero; bv.Parent = r; RT.flyBV = bv
				local bg = Instance.new("BodyGyro"); bg.Name = "BFLFlyG"; bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5); bg.P = 1e4; bg.Parent = r; RT.flyBG = bg
			end)
		end
		if RT.flyBV and RT.flyBG then
			local cam, h = Svc.WS.CurrentCamera, Util.hum()
			local dir = h and (h.MoveDirection * S.flySpeed) or Vector3.zero
			if cam and h and h.MoveDirection.Magnitude > 0.1 then dir = dir + Vector3.new(0, cam.CFrame.LookVector.Y * h.MoveDirection.Magnitude * S.flySpeed, 0) end
			if Svc.UIS and not Svc.UIS:GetFocusedTextBox() then
				if Svc.UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, S.flySpeed, 0) end
				if Svc.UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, S.flySpeed, 0) end
			end
			RT.flyBV.Velocity = dir; if cam then RT.flyBG.CFrame = cam.CFrame end
		end
	elseif RT.flyBV or RT.flyBG then Nav.stopFly() end
end)

-- ===================== 15) Lightweight Cached ESP =====================
do
	local tracked, lc, lg, lx, cc, gc, xc = {}, 0, 0, 0, {}, {}, {}
	local function drop(k) local it = tracked[k]; if it then pcall(function() if it.bb then it.bb:Destroy() end; if it.hl then it.hl:Destroy() end end); tracked[k] = nil end end
	local function hlCount() local n = 0; for _, it in pairs(tracked) do if it.hl and it.hl.Parent then n = n + 1 end end; return n end
	local function ensure(part, text, col, noHL)
		local it = tracked[part]
		if not it then
			local bb = Instance.new("BillboardGui"); bb.Name = "BFL_ESP"; bb.Size = UDim2.fromOffset(180, 28); bb.StudsOffset = Vector3.new(0, 3.5, 0); bb.AlwaysOnTop = true; bb.Adornee = part; bb.Parent = part
			local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, 0, 1, 0); l.BackgroundTransparency = 1; l.Text = text; l.Font = Enum.Font.GothamBlack; l.TextSize = 12; l.TextColor3 = col; l.TextStrokeTransparency = 0.2; l.Parent = bb
			local hl = nil
			if not noHL and hlCount() < 25 then pcall(function() hl = Instance.new("Highlight"); hl.Name = "BFL_ESPHL"; hl.Adornee = (part.Parent and part.Parent:IsA("Model") and part.Parent ~= Svc.WS and part.Parent.Name ~= "Map") and part.Parent or part; hl.FillColor = col; hl.OutlineColor = col; hl.FillTransparency = 0.65; hl.Parent = part end) end
			it = {bb = bb, l = l, hl = hl}; tracked[part] = it
		end
		it.l.Text = text
	end
	local function anyEspEnabled()
		return S.espPlayers or S.espEnemies or S.espBoss or S.espFruits or S.espChest or S.espGifts or S.espNpcs or S.espIsland or S.espSea or S.espBerries or S.espFlowers or S.espMirage or S.espGear or S.espDealer or S.espSeaLairs
	end
	local function tickESP()
		local r = Util.root(); if not r then return end
		local rp, md, used = r.Position, S.espRange, {}
		local function mark(inst, pos, txt, col, noHL) local d = (pos - rp).Magnitude; if d <= md then used[inst] = true; ensure(inst, txt .. " [" .. math.floor(d) .. "]", col, noHL) end end
		if S.espFruits then for _, v in ipairs(Svc.WS:GetChildren()) do if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit", 1, true) then local h = v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart", true); if h then mark(h, h.Position, "🍇 " .. v.Name, Color3.fromRGB(255, 95, 220), false) end end end end
		if S.espPlayers then for _, p in ipairs(Svc.Players:GetPlayers()) do if p ~= lp and p.Character then local hrp, ph = p.Character:FindFirstChild("HumanoidRootPart"), p.Character:FindFirstChildOfClass("Humanoid"); if hrp and ph and ph.Health > 0 then mark(hrp, hrp.Position, p.Name, Color3.fromRGB(56, 189, 248), false) end end end end
		if S.espEnemies or S.espBoss then local ef = Util.enemies(); if ef then for _, m in ipairs(ef:GetChildren()) do local hrp, mh = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid"); if hrp and mh and mh.Health > 0 then local ib = Combat.isBoss(m); if (ib and S.espBoss) or (not ib and S.espEnemies) then mark(hrp, hrp.Position, m.Name, ib and Color3.fromRGB(255, 85, 85) or Color3.fromRGB(255, 195, 65), not ib) end end end end end
		if S.espGifts then
			World.startGiftScan(false)
			if os.clock() - lg > 1.5 then
				lg, gc = os.clock(), {}
				local fg, fc = World.scanFastGiftSources()
				local seenE = {}
				for _, it in ipairs(fg) do if it.part and not seenE[it.part] then seenE[it.part] = true; gc[#gc + 1] = {p = it.part, t = "🎁 هدية"} end end
				for _, it in ipairs(RT.giftCandidates) do if it.part and not seenE[it.part] then seenE[it.part] = true; gc[#gc + 1] = {p = it.part, t = "🎁 هدية"} end end
				for _, it in ipairs(fc) do if it.part and not seenE[it.part] then seenE[it.part] = true; gc[#gc + 1] = {p = it.part, t = "🍬 كاندي"} end end
			end
			for _, it in ipairs(gc) do if it.p and it.p.Parent then mark(it.p, it.p.Position, it.t, Color3.fromRGB(59, 130, 246), false) end end
		end
		if S.espChest then
			if os.clock() - lc > 4 then lc, cc = os.clock(), {}; local cm = Svc.WS:FindFirstChild("ChestModels"); if cm then for _, d in ipairs(cm:GetDescendants()) do if d:IsA("BasePart") and d.Transparency < 1 then cc[#cc + 1] = d end end end end
			for _, d in ipairs(cc) do if d.Parent and d.Transparency < 1 then mark(d, d.Position, "صندوق", Color3.fromRGB(255, 215, 80), true) end end
		end
		if S.espFlowers then for _, fn in ipairs({"Flower1", "Flower2"}) do local fl = Svc.WS:FindFirstChild(fn); local p = fl and World.findVisiblePart(fl); if p then mark(p, p.Position, "🌸 " .. fn, Color3.fromRGB(255, 120, 180), false) end end end
		if S.espBerries or S.espMirage or S.espGear or S.espSeaLairs then
			if os.clock() - lx > 4 then
				lx, xc = os.clock(), {}
				local mp = Svc.WS:FindFirstChild("Map")
				if mp then
					if S.espMirage then local mi = mp:FindFirstChild("MysticIsland"); local mpP = mi and (mi:IsA("BasePart") and mi or mi:FindFirstChildWhichIsA("BasePart", true)); if mpP then xc[#xc + 1] = {p = mpP, t = "🏝️ Mirage Island", c = Color3.fromRGB(168, 85, 247), nh = false} end end
					if S.espGear then local mi = mp:FindFirstChild("MysticIsland"); if mi then for _, d in ipairs(mi:GetDescendants()) do if d:IsA("BasePart") and d.Name:lower():find("gear", 1, true) and d.Transparency < 1 then xc[#xc + 1] = {p = d, t = "⚙️ Blue Gear", c = Color3.fromRGB(56, 189, 248), nh = false} end end end end
					if S.espBerries or S.espSeaLairs then
						local checked = 0
						for _, d in ipairs(mp:GetDescendants()) do
							checked = checked + 1; if checked > 25000 then break end
							if d:IsA("BasePart") or d:IsA("Model") then
								local nl = d.Name:lower()
								if S.espBerries and nl:find("berry", 1, true) then local p = World.findVisiblePart(d); if p then xc[#xc + 1] = {p = p, t = "🍓 Berry", c = Color3.fromRGB(244, 63, 94), nh = true} end
								elseif S.espSeaLairs and (nl:find("sea lair", 1, true) or nl:find("seadungeon", 1, true)) then local p = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true); if p then xc[#xc + 1] = {p = p, t = "🏛️ " .. d.Name, c = Color3.fromRGB(45, 212, 191), nh = false} end end
							end
						end
					end
				end
			end
			for _, it in ipairs(xc) do if it.p and it.p.Parent then mark(it.p, it.p.Position, it.t, it.c, it.nh) end end
		end
		if S.espNpcs or S.espDealer then
			local nf = Svc.WS:FindFirstChild("NPCs")
			if nf then
				for _, m in ipairs(nf:GetChildren()) do
					local p = m:FindFirstChild("HumanoidRootPart")
					if p then
						local nl = m.Name:lower()
						local isD = nl:find("dealer", 1, true) or nl:find("gacha", 1, true) or nl:find("cousin", 1, true) or nl:find("legendary", 1, true)
						if (isD and S.espDealer) or S.espNpcs then mark(p, p.Position, m.Name, isD and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(100, 240, 150), not isD) end
					end
				end
			end
		end
		if S.espIsland then local mp = Svc.WS:FindFirstChild("Map"); if mp then for _, ch in ipairs(mp:GetChildren()) do local p = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true); if p then mark(p, p.Position, ch.Name, Color3.fromRGB(120, 210, 255), true) end end end end
		if S.espSea then local sf = Util.seaBeasts(); if sf then for _, m in ipairs(sf:GetChildren()) do local p = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true); if p then mark(p, p.Position, m.Name, Color3.fromRGB(80, 180, 255), false) end end end end
		local rm = {}; for k in pairs(tracked) do if not used[k] then rm[#rm + 1] = k end end
		for _, k in ipairs(rm) do drop(k) end
	end
	task.spawn(function()
		while not RT.stopped do
			task.wait(0.7)
			local any = anyEspEnabled()
			if any and Util.alive() then pcall(tickESP)
			elseif not any and next(tracked) ~= nil then local ks = {}; for k in pairs(tracked) do ks[#ks + 1] = k end; for _, k in ipairs(ks) do drop(k) end end
		end
	end)
end

-- ===================== 16) Live Status & Config Persistence =====================
do
	local d = Util.loadConfig()
	if d then for k, v in pairs(d) do if S[k] ~= nil and type(S[k]) == type(v) then S[k] = v end end end
	local validMat, firstMat = false, ""
	for i, m in ipairs(DB.Materials[SEA] or {}) do
		if i == 1 then firstMat = m.name end
		if m.name == S.material then validMat = true end
	end
	if not validMat then S.material = firstMat end
	S.giftIslandPatrol = (S.patrolAllIslands ~= false)
	S.clickDistance = math.clamp(tonumber(S.clickDistance) or 4, 2, 12)
	S.farmHeight = math.clamp(tonumber(S.farmHeight) or 5, 2, 24)

	UI.refreshAll(); UI.fit(); applyWhite(S.whiteScreen)
	Util.applyAntiAfk(S.antiAfk); Util.applyRemoveVFX(S.removeVFX)
	if S.codexAimHook and ENV.canHookAim then Combat.installCodexAimHook() end
	if ENV.setfpscap and S.fpsCap then pcall(ENV.setfpscap, S.fpsCap) end
	if S.autoGiftBoxes or S.autoChristmas or S.espGifts then World.startGiftScan(true) end
	local h = Util.hum()
	if h then if not Util.boat() then h.WalkSpeed = S.walkSpeed end; h.UseJumpPower = true; h.JumpPower = S.jumpPower end
end

task.spawn(function()
	local lastW, lastWorld, flags = 0, 0, {mir = false, kit = false, xmas = false}
	while not RT.stopped do
		task.wait(0.6)
		pcall(function()
			local lv, exp, beli, frag = Util.lvl(), "?", 0, 0
			pcall(function() exp = tostring(lp.Data.Exp.Value); beli = lp.Data.Money.Value; frag = lp.Data.Fragments and lp.Data.Fragments.Value or 0 end)
			UIx.status.Text = string.format("Lv.%d/3000  |  $%s  |  f%s  |  EXP %s", lv, tostring(beli), tostring(frag), exp)
			UIx.world.Text = string.format("البحر %d  |  لاعبون: %d  |  %s%s", SEA, #Svc.Players:GetPlayers(), RT.currentTask, (S.autoGiftBoxes and RT.giftStatusText ~= "") and (" • " .. RT.giftStatusText) or "")
			if RT.whiteLbl then RT.whiteLbl.Text = string.format("AFK • Lv.%d | $%s | %s", lv, tostring(beli), RT.currentTask) end
			local f = World.nearestFruit()
			if os.clock() - lastWorld > 4 then
				lastWorld = os.clock(); local mp = Svc.WS:FindFirstChild("Map")
				flags.mir = mp and mp:FindFirstChild("MysticIsland") ~= nil or false
				flags.kit = mp and mp:FindFirstChild("KitsuneIsland") ~= nil or false
				flags.xmas = mp and (mp:FindFirstChild("North Pole") ~= nil or mp:FindFirstChild("Christmas Island") ~= nil) or false
			end
			UIx.events.Text = string.format("فاكهة: %s  |  Mirage: %s  |  Kitsune: %s  |  Xmas: %s", f and f.Name or "لا", flags.mir and "نعم" or "لا", flags.kit and "نعم" or "لا", flags.xmas and "نعم" or "لا")
			local qv, qt = Quest.detect()
			if qv and qt ~= "" then UIx.questLbl.Text = "المهمة النشطة: " .. qt
			else local q = Quest.forLevel(lv); UIx.questLbl.Text = q and ("المهمة التالية: " .. q.mob .. " (Lv." .. q.min .. ")") or "—" end
		end)
		if os.clock() - lastW > 4 then
			lastW = os.clock()
			pcall(function()
				local l, seen = {"auto"}, {auto = true}
				for _, box in ipairs({Util.char(), Util.bag()}) do
					if box then for _, t in ipairs(box:GetChildren()) do if t:IsA("Tool") and not Combat.isPhysicalFruitItem(t) and not seen[t.Name] then seen[t.Name] = true; l[#l + 1] = t.Name end end end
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
			pcall(function() local enc = Svc.HTTP:JSONEncode(S); if enc ~= last then last = enc; Util.saveConfig() end end)
		end
	end
end)

Util.toast("BF Legend Ultra 14.0", string.format("Shield Blue Ready (%s • %d/15 قدرة)", ENV.executorKind, ENV.capCount))

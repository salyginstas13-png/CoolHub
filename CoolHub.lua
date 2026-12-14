local Config = {
	CustomTitle = "",
	FallbackTitle = "Executor",
	TextColor = Color3.fromRGB(240, 240, 245),
	DefaultHue = 0,
	DefaultSat = 0,
	DefaultVal = 0.06,
	WmAlpha = 0.18,
	MenuAlpha = 0.14,
	Categories = { "Main", "Combat", "Radio", "Visuals", "Player", "Settings" },
	ConfigFolder = "CleanWatermarkHUD_Configs",
	Songs = {}
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

pcall(function() RunService:UnbindFromRenderStep("CleanWatermarkAspectRatio") end)

local function getExecName()
	if Config.CustomTitle ~= "" then return Config.CustomTitle end
	for _, fn in ipairs({ identifyexecutor, getexecutorname }) do
		if type(fn) == "function" then
			local ok, n = pcall(fn)
			if ok and type(n) == "string" and n ~= "" then
				local s = n:match("^%s*(.-)%s*$")
				return s:lower():find("arceus", 1, true) and "Arceus" or s
			end
		end
	end
	return Config.FallbackTitle
end

local function getHudParent()
	if type(gethui) == "function" then
		local ok, ui = pcall(gethui)
		if ok and typeof(ui) == "Instance" then return ui end
	end
	local ok = pcall(function() local _ = CoreGui.Name end)
	return ok and CoreGui or LP:WaitForChild("PlayerGui")
end

local hudParent = getHudParent()
for _, p in ipairs({ hudParent, workspace }) do
	local o1 = p:FindFirstChild("CleanWatermarkHUD")
	if o1 then o1:Destroy() end
	local o2 = p:FindFirstChild("CleanWatermarkRadioSound")
	if o2 then o2:Destroy() end
end

local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

local function make(cls, props, par)
	local i = Instance.new(cls)
	for k, v in pairs(props) do i[k] = v end
	if par then i.Parent = par end
	return i
end

-- SHARED STATES & FULL ANTI-CHEAT BYPASS
local pState = { ws = 16, jp = 50, fs = 50, fly = false, inf = false, noclip = false, antifling = false }
local aimState = {
	enabled = false,
	smoothness = 1,
	showCircle = false,
	circleColor = Color3.fromRGB(255, 255, 255),
	fillCircle = false,
	fillOpacity = 20,
	radius = 100
}
local kaState = {
	enabled = false,
	radius = 150
}
local bfState = {
	autoFarm = false,
	farmTarget = "Nearest",
	fastAttack = false,
	collectingFruits = false
}

local function installAntiCheatBypass()
	pcall(function()
		local function neuterAcScript(obj)
			if obj:IsA("LocalScript") then
				local nl = obj.Name:lower()
				if nl:find("anticheat", 1, true) or nl:find("antiexploit", 1, true) or nl:find("teleportcheck", 1, true) or nl:find("security", 1, true) then
					obj.Disabled = true
				end
			end
		end
		for _, container in ipairs({ LP:FindFirstChild("PlayerScripts"), LP.Character, game:GetService("ReplicatedFirst") }) do
			if container then
				for _, d in ipairs(container:GetDescendants()) do
					neuterAcScript(d)
				end
			end
		end
	end)

	pcall(function()
		if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
			local blockedSubstrings = {
				"teleportdetect", "checker_1", "checker", "onemoretime", "ban",
				"exploit", "validationerror", "breach", "speedhack", "flyhack", "anticheat"
			}
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				if not checkcaller() then
					local method = getnamecallmethod()
					if method == "Kick" and self == LP then
						return nil
					end
					if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
						local rName = self.Name:lower()
						for _, bad in ipairs(blockedSubstrings) do
							if rName:find(bad, 1, true) then
								return nil
							end
						end
						local args = { ... }
						local firstArg = args[1]
						if type(firstArg) == "string" then
							local aLow = firstArg:lower()
							for _, bad in ipairs(blockedSubstrings) do
								if aLow:find(bad, 1, true) then
									return nil
								end
							end
						end
					end
				end
				return oldNamecall(self, ...)
			end)
		end
	end)

	pcall(function()
		if type(hookmetamethod) == "function" then
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", function(self, key)
				if not checkcaller() and typeof(self) == "Instance" and self:IsA("Humanoid") then
					local ch = LP.Character
					if ch and self:IsDescendantOf(ch) then
						if key == "WalkSpeed" and pState.ws ~= 16 then
							return 16
						elseif key == "JumpPower" and pState.jp ~= 50 then
							return 50
						elseif key == "PlatformStand" and (bfState.autoFarm or kaState.enabled or pState.fly) then
							return false
						end
					end
				end
				return oldIndex(self, key)
			end)
		end
	end)
end

installAntiCheatBypass()

-- LANGUAGE SYSTEM (DEFAULT: ENGLISH)
local curLang = "English"
local langUpdaters = {}

local LangTable = {
	English = {
		Main = "Main", Combat = "Combat", Radio = "Radio", Visuals = "Visuals", Player = "Player", Settings = "Settings",
		MyFps = "My Fps", MyPing = "My Ping", ServerOnline = "Server Online",
		PingOpt = "Ping Optimization", AutoFarm = "Auto Farm", Target = "Target",
		ClaimFruits = "Claim All Fruits", SearchingFruits = "Searching...", ClaimedFruits = "Claimed: ", NoFruits = "No Fruits",
		Loading = "Loading...",
		Aimbot = "Aimbot", ShowCircle = "Show Aimbot Circle", CircleColor = "Aimbot Circle Color",
		FillCircle = "Fill Circle", FillOpacity = "Circle Fill Opacity", CircleRadius = "Aimbot Circle Radius",
		KillAura = "Kill Aura", KillAuraRadius = "Kill Aura Radius",
		FastAttack = "Fast Attack",
		FpsBoost = "Fps Boost", NoShadows = "No Shadows", AspectRatio = "Aspect Ratio", RatioStretch = "Ratio Stretch",
		Stop = "Stop", Continue = "Continue", Volume = "Volume", AutoPlayAgain = "Auto Play Again", RadioIsland = "Radio Island",
		Stopped = "Stopped", Playing = "Playing", Paused = "Paused", BlockedId = "Blocked / Private ID", AudioId = "Audio ID...",
		WalkSpeed = "WalkSpeed", JumpPower = "Jump Power", FlySpeed = "FlySpeed",
		Fly = "Fly", InfinityJump = "Infinity Jump", Noclip = "Noclip",
		Language = "Language", ColorPalette = "Color Palette", Configs = "Configs", ConfigName = "Config name...",
		Save = "Save", Load = "Load", Delete = "Delete", Refresh = "Refresh", AutoLoad = "Auto Load Config",
		EnterName = "Enter config name", Saved = "Saved: ", Loaded = "Loaded: ", Auto = "Auto: ",
		Empty = "Empty: ", Deleted = "Deleted: ", Refreshed = "Refreshed", AutoLoadOff = "Auto Load: Off"
	},
	["Русский"] = {
		Main = "Main", Combat = "Combat", Radio = "Radio", Visuals = "Visuals", Player = "Player", Settings = "Settings",
		MyFps = "My Fps", MyPing = "Мой пинг", ServerOnline = "Онлайн сервера",
		PingOpt = "Оптимизация пинга", AutoFarm = "Авто Фарм", Target = "Цель",
		ClaimFruits = "Claim All Fruits", SearchingFruits = "Поиск фруктов...", ClaimedFruits = "Собрано: ", NoFruits = "Фруктов нет",
		Loading = "Загрузка...",
		Aimbot = "Aimbot", ShowCircle = "Показать круг Aimbot", CircleColor = "Цвет круга Aimbot",
		FillCircle = "Заливать Круг", FillOpacity = "Сила Заливки Круга", CircleRadius = "Радиус круга Aimbot",
		KillAura = "Kill Aura", KillAuraRadius = "Kill Aura Radius",
		FastAttack = "Fast Attack",
		FpsBoost = "Fps Boost", NoShadows = "Без теней", AspectRatio = "Соотношение сторон", RatioStretch = "Растяжение экрана",
		Stop = "Стоп", Continue = "Продолжить", Volume = "Громкость", AutoPlayAgain = "Повтор трека", RadioIsland = "Остров радио",
		Stopped = "Остановлено", Playing = "Играет", Paused = "Пауза", BlockedId = "Заблокирован / Приватный ID", AudioId = "Аудио ID...",
		WalkSpeed = "Скорость ходьбы", JumpPower = "Сила прыжка", FlySpeed = "Скорость полёта",
		Fly = "Полёт", InfinityJump = "Бесконечный прыжок", Noclip = "Ноуклип",
		Language = "Язык", ColorPalette = "Палитра цветов", Configs = "Конфиги", ConfigName = "Название конфига...",
		Save = "Сохранить", Load = "Загрузить", Delete = "Удалить", Refresh = "Обновить", AutoLoad = "Автозагрузка конфига",
		EnterName = "Введите имя конфига", Saved = "Сохранено: ", Loaded = "Загружено: ", Auto = "Авто: ",
		Empty = "Пусто: ", Deleted = "Удалено: ", Refreshed = "Обновлено", AutoLoadOff = "Автозагрузка: Выкл"
	},
	["中文"] = {
		Main = "主页", Combat = "战斗", Radio = "电台", Visuals = "视觉", Player = "玩家", Settings = "设置",
		MyFps = "当前帧率", MyPing = "当前延迟", ServerOnline = "服务器在线",
		PingOpt = "延迟优化", AutoFarm = "自动刷怪", Target = "目标",
		ClaimFruits = "Claim All Fruits", SearchingFruits = "搜索果实中...", ClaimedFruits = "已收集: ", NoFruits = "没有果实",
		Loading = "加载中...",
		Aimbot = "自瞄", ShowCircle = "显示自瞄圈", CircleColor = "自瞄圈颜色",
		FillCircle = "填充圆圈", FillOpacity = "圆圈填充强度", CircleRadius = "自瞄圈半径",
		KillAura = "杀戮光环", KillAuraRadius = "杀戮光环半径",
		FastAttack = "快速攻击",
		FpsBoost = "帧率优化", NoShadows = "关闭阴影", AspectRatio = "画面比例", RatioStretch = "画面拉伸",
		Stop = "停止", Continue = "继续", Volume = "音量", AutoPlayAgain = "单曲循环", RadioIsland = "灵动岛电台",
		Stopped = "已停止", Playing = "播放中", Paused = "已暂停", BlockedId = "受限或私有 ID", AudioId = "音频 ID...",
		WalkSpeed = "移动速度", JumpPower = "跳跃高度", FlySpeed = "飞行速度",
		Fly = "飞行", InfinityJump = "无限跳跃", Noclip = "穿墙",
		Language = "语言", ColorPalette = "调色板", Configs = "配置", ConfigName = "配置名称...",
		Save = "保存", Load = "加载", Delete = "删除", Refresh = "刷新", AutoLoad = "自动加载配置",
		EnterName = "请输入配置名称", Saved = "已保存: ", Loaded = "已加载: ", Auto = "自动: ",
		Empty = "空配置: ", Deleted = "已删除: ", Refreshed = "已刷新", AutoLoadOff = "自动加载: 关闭"
	}
}

local function L(key)
	local pack = LangTable[curLang] or LangTable.English
	return pack[key] or LangTable.English[key] or key
end

local function applyLanguage(lang)
	if not LangTable[lang] then return end
	curLang = lang
	for _, fn in ipairs(langUpdaters) do
		pcall(fn)
	end
end

local function strokeCol(h, s, v)
	return Color3.fromHSV(h, s * math.min(1, v * 4), math.clamp(v + 0.18, 0.22, 1))
end

local initBg = Color3.fromHSV(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)
local initSt = strokeCol(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)

local ScreenGui = make("ScreenGui", {
	Name = "CleanWatermarkHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, hudParent)

-- 1. WATERMARK
local WmFrame = make("Frame", {
	Name = "Watermark",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = initBg,
	BackgroundTransparency = Config.WmAlpha,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 20
}, ScreenGui)

make("UICorner", { CornerRadius = UDim.new(1, 0) }, WmFrame)
local WmStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, WmFrame)
make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, WmFrame)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, WmFrame)

local function wmTxt(ord, txt, bold)
	return make("TextLabel", {
		LayoutOrder = ord,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = txt,
		TextColor3 = Config.TextColor,
		Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
		TextSize = 13,
		ZIndex = 21
	}, WmFrame)
end

wmTxt(1, getExecName(), true)
local TimeLbl = wmTxt(2, "00:00", false)
local FpsLbl = wmTxt(3, "60 fps", false)
local PingLbl = wmTxt(4, "0 ms", false)

-- RADIO DYNAMIC ISLAND
local IslandFrame = make("TextButton", {
	Name = "RadioIsland",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(36, 14),
	BackgroundColor3 = initBg,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Text = "",
	AutoButtonColor = false,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 22
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, IslandFrame)
local IslandStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.30 }, IslandFrame)

local islCoverWrap = make("Frame", {
	Position = UDim2.fromOffset(5, 5),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(28, 28, 36),
	BorderSizePixel = 0,
	ZIndex = 23
}, IslandFrame)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverWrap)
make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "♪", TextColor3 = Color3.fromRGB(165, 165, 185), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 23 }, islCoverWrap)

local islCoverImg = make("ImageLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = "",
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 24
}, islCoverWrap)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverImg)

local islTitleLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 4),
	Size = UDim2.new(1, -67, 0, 14),
	BackgroundTransparency = 1,
	Text = "No Track",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 23
}, IslandFrame)

local islTimeLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 18),
	Size = UDim2.new(1, -67, 0, 11),
	BackgroundTransparency = 1,
	Text = "0:00 / 0:00",
	TextColor3 = Color3.fromRGB(175, 175, 195),
	Font = Enum.Font.GothamMedium,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23
}, IslandFrame)

local eqWrap = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(18, 16),
	BackgroundTransparency = 1,
	ZIndex = 23
}, IslandFrame)

local eqBars = {}
for i = 1, 4 do
	local bar = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, (i - 1) * 5, 0.5, 0),
		Size = UDim2.fromOffset(2.5, 4),
		BackgroundColor3 = Color3.fromRGB(235, 235, 245),
		BorderSizePixel = 0,
		ZIndex = 24
	}, eqWrap)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	eqBars[i] = bar
end

-- 2. CLICKGUI MENU
local MenuContainer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, ScreenGui)
local pW, pH, pGap = 142, 285, 8
local totalW = (#Config.Categories * pW) + ((#Config.Categories - 1) * pGap)

local MenuWrapper = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 10),
	Size = UDim2.fromOffset(totalW, pH),
	BackgroundTransparency = 1,
	ZIndex = 10
}, MenuContainer)

local MenuScale = make("UIScale", { Scale = 1 }, MenuWrapper)
local function updateScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if vp.X <= 0 or vp.Y <= 0 then
		MenuScale.Scale = 1
	else
		MenuScale.Scale = math.clamp(math.min(1, (vp.X - 36) / totalW, (vp.Y - 96) / pH), 0.35, 1)
	end
end
updateScale()

local panels, strokes, dividers, tabs = {}, {}, {}, {}

for i, cat in ipairs(Config.Categories) do
	local p = make("Frame", {
		Name = cat .. "Panel",
		Size = UDim2.fromOffset(pW, pH),
		Position = UDim2.fromOffset((i - 1) * (pW + pGap), 0),
		BackgroundColor3 = initBg,
		BackgroundTransparency = Config.MenuAlpha,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
		ZIndex = 11
	}, MenuWrapper)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, p)
	local st = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, p)

	local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 12 }, p)
	local hdrLbl = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = L(cat), TextColor3 = Config.TextColor, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 13 }, hdr)
	table.insert(langUpdaters, function() hdrLbl.Text = L(cat) end)
	local div = make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = initSt, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 13 }, hdr)

	local cnt = make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -32),
		Position = UDim2.fromOffset(0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(95, 95, 115),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12
	}, p)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8) }, cnt)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, cnt)

	panels[i], strokes[i], dividers[i], tabs[cat] = p, st, div, cnt
end

-- 3. UI BUILDERS & CONFIG REGISTRY
local ctrls = {}
local hueKeys = {}
for i = 0, 6 do hueKeys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
local rainbowSeq = ColorSequence.new(hueKeys)

local function addLabel(par, ord, titleKey)
	local r = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, ZIndex = 13 }, par)
	local lbl = make("TextLabel", { Size = UDim2.new(1, -22, 1, 0), BackgroundTransparency = 1, Text = L(titleKey), TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, r)
	table.insert(langUpdaters, function() lbl.Text = L(titleKey) end)
	return r
end

local function addSep(par, ord)
	make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(65, 65, 80), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 13 }, par)
end

local function addSlider(par, ord, id, titleKey, minV, maxV, defV, step, fmt, cb)
	local cur = defV
	local box = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 13 }, par)
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, ZIndex = 13 }, box)
	local tLbl = make("TextLabel", { Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, Text = L(titleKey), TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, top)
	table.insert(langUpdaters, function() tLbl.Text = L(titleKey) end)
	local vLbl = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 36, 1, 0), BackgroundTransparency = 1, Text = fmt and fmt(defV) or tostring(defV), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13 }, top)

	local trk = make("Frame", { Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0, Active = true, ZIndex = 14 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, trk)
	local a0 = math.clamp((defV - minV) / (maxV - minV), 0, 1)
	local fill = make("Frame", { Size = UDim2.fromScale(a0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 15 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(a0, 0.5), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 16 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setV(v, fire)
		local c = math.clamp(v, minV, maxV)
		if step and step > 0 then c = math.floor(math.clamp(math.floor((c - minV) / step + 0.5) * step + minV, minV, maxV) * 100 + 0.5) / 100 end
		cur = c
		local sa = math.clamp((c - minV) / (maxV - minV), 0, 1)
		fill.Size, knob.Position, vLbl.Text = UDim2.fromScale(sa, 1), UDim2.fromScale(sa, 0.5), fmt and fmt(c) or tostring(c)
		if fire then cb(c) end
	end

	local sl, sInp
	local function fromX(x)
		if trk.AbsoluteSize.X > 0 then setV(minV + (maxV - minV) * math.clamp((x - trk.AbsolutePosition.X) / trk.AbsoluteSize.X, 0, 1), true) end
	end
	trk.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sl, sInp, par.ScrollingEnabled = true, inp, false
			fromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp) if sl and inp == sInp then fromX(inp.Position.X) end end)
	bind(UIS.InputEnded, function(inp) if inp == sInp then sl, sInp, par.ScrollingEnabled = false, nil, true end end)
	if id then ctrls[id] = { get = function() return cur end, set = function(v) if type(v) == "number" then setV(v, true) end end } end
end

local function addToggle(par, ord, id, titleKey, def, cb)
	local st = def or false
	local btn = make("TextButton", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 23), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.72 or 0.88, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
	local lbl = make("TextLabel", { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(7, 0), BackgroundTransparency = 1, Text = L(titleKey), TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 15 }, btn)
	table.insert(langUpdaters, function() lbl.Text = L(titleKey) end)
	local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(22, 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.35 or 0.80, BorderSizePixel = 0, ZIndex = 15 }, btn)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175), BorderSizePixel = 0, ZIndex = 16 }, pill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setS(v, fire)
		st = v and true or false
		btn.BackgroundTransparency = st and 0.72 or 0.88
		lbl.TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200)
		pill.BackgroundTransparency = st and 0.35 or 0.80
		knob.Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		knob.BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175)
		if fire then cb(st) end
	end

	btn.Activated:Connect(function() setS(not st, true) end)
	if id then ctrls[id] = { get = function() return st end, set = function(v) setS(v, true) end } end
end

local function addDropdown(par, ord, id, titleKey, defVal, getItemsFn, cb)
	local selected = defVal or "Nearest"
	local open = false

	local hdrBtn = make("TextButton", {
		LayoutOrder = ord,
		Size = UDim2.new(1, 0, 0, 23),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 14
	}, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, hdrBtn)

	local hdrLbl = make("TextLabel", {
		Size = UDim2.new(1, -22, 1, 0),
		Position = UDim2.fromOffset(7, 0),
		BackgroundTransparency = 1,
		Text = L(titleKey) .. ": " .. selected,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15
	}, hdrBtn)
	table.insert(langUpdaters, function() hdrLbl.Text = L(titleKey) .. ": " .. selected end)

	local arrowLbl = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1,
		Text = "▼",
		TextColor3 = Color3.fromRGB(185, 185, 200),
		Font = Enum.Font.GothamBold,
		TextSize = 8,
		ZIndex = 15
	}, hdrBtn)

	local dropList = make("ScrollingFrame", {
		LayoutOrder = ord + 1,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(110, 110, 125),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 14
	}, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, dropList)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, dropList)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, dropList)

	local function selectVal(val, fire)
		selected = tostring(val)
		hdrLbl.Text = L(titleKey) .. ": " .. selected
		if fire then cb(selected) end
	end

	local function rebuildItems()
		for _, ch in ipairs(dropList:GetChildren()) do
			if ch:IsA("TextButton") then ch:Destroy() end
		end
		local items = getItemsFn()
		local rows = math.min(#items, 4)
		if rows <= 0 then
			dropList.Visible = false
			dropList.Size = UDim2.new(1, 0, 0, 0)
			return
		end
		dropList.Size = UDim2.new(1, 0, 0, 8 + (rows * 17) + ((rows - 1) * 2))
		dropList.Visible = open

		for idx, item in ipairs(items) do
			local isAct = (item == selected)
			local rb = make("TextButton", {
				LayoutOrder = idx,
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = isAct and 0.68 or 0.90,
				BorderSizePixel = 0,
				Text = item,
				TextColor3 = isAct and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190),
				Font = isAct and Enum.Font.GothamBold or Enum.Font.GothamMedium,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 15
			}, dropList)
			make("UICorner", { CornerRadius = UDim.new(0, 4) }, rb)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, rb)
			rb.Activated:Connect(function()
				selectVal(item, true)
				open = false
				arrowLbl.Text = "▼"
				dropList.Visible = false
			end)
		end
	end

	hdrBtn.Activated:Connect(function()
		open = not open
		arrowLbl.Text = open and "▲" or "▼"
		if open then
			rebuildItems()
		else
			dropList.Visible = false
		end
	end)

	if id then
		ctrls[id] = {
			get = function() return selected end,
			set = function(v)
				if type(v) == "string" and v ~= "" then
					selectVal(v, true)
				end
			end
		}
	end
end

local function addPicker(par, ord, id, titleKey, bH, dH, dS, dV, onCol)
	local cH, cS, cV = dH, dS, dV
	local hdr = addLabel(par, ord, titleKey)
	local prev = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromHSV(cH, cS, cV), BorderSizePixel = 0, ZIndex = 14 }, hdr)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, prev)
	make("UIStroke", { Color = Color3.fromRGB(130, 130, 150), Thickness = 1 }, prev)

	local box = make("Frame", { LayoutOrder = ord + 1, Size = UDim2.new(1, 0, 0, bH), BackgroundColor3 = Color3.fromHSV(cH, 1, 1), BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	local sL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, box)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, sL)
	local vL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 16 }, box)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, vL)

	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cS, 1 - cV), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 17 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	make("UIStroke", { Color = Color3.fromRGB(15, 15, 20), Thickness = 1.5 }, dot)

	local bar = make("Frame", { LayoutOrder = ord + 2, Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bar)
	make("UIGradient", { Color = rainbowSeq }, bar)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cH, 0.5), Size = UDim2.new(0, 4, 1, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, bar)

	local function sync()
		local col = Color3.fromHSV(cH, cS, cV)
		box.BackgroundColor3 = Color3.fromHSV(cH, 1, 1)
		dot.Position = UDim2.fromScale(cS, 1 - cV)
		knob.Position = UDim2.fromScale(cH, 0.5)
		prev.BackgroundColor3 = col
		onCol(col, cH, cS, cV)
	end

	if id then
		ctrls[id] = {
			get = function() return { h = cH, s = cS, v = cV } end,
			set = function(t)
				if type(t) == "table" and type(t.h) == "number" and type(t.s) == "number" and type(t.v) == "number" then
					cH, cS, cV = math.clamp(t.h, 0, 1), math.clamp(t.s, 0, 1), math.clamp(t.v, 0, 1)
					sync()
				end
			end
		}
	end

	local dB, dH2, pI
	box.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dB, pI, par.ScrollingEnabled = true, inp, false
			cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
			cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
			sync()
		end
	end)
	bar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dH2, pI, par.ScrollingEnabled = true, inp, false
			cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			sync()
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if inp == pI then
			if dB and box.AbsoluteSize.X > 0 then
				cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
				cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
				sync()
			elseif dH2 and bar.AbsoluteSize.X > 0 then
				cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
				sync()
			end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == pI then dB, dH2, pI, par.ScrollingEnabled = false, false, nil, true end
	end)
end

-- SHARED FLY, AIMBOT, KILL AURA & AUTO FARM HELPERS
local fGyro, fVel

local noShadowsOn = false
local fpsBoostOn = false
local pingOptOn = false
local aspectOn = false
local aspectScale = 0.75

local origCastShadow = setmetatable({}, { __mode = "k" })
local origGlobalShadows = Lighting.GlobalShadows
local origFpsLight = {
	EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	Technology = Lighting.Technology
}
local disabledPostFx = setmetatable({}, { __mode = "k" })
local disabledParticles = setmetatable({}, { __mode = "k" })
local origWater = nil
local origQualityLevel = nil

local function getRoot(char)
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

-- AIMBOT CIRCLE OVERLAY (ZIndex 1, below MenuContainer ZIndex 10+)
local AimCircleFrame = make("Frame", {
	Name = "AimbotCircle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(aimState.radius * 2, aimState.radius * 2),
	BackgroundColor3 = aimState.circleColor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 1
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, AimCircleFrame)
local AimCircleStroke = make("UIStroke", {
	Color = aimState.circleColor,
	Thickness = 1.6,
	Transparency = 0.15
}, AimCircleFrame)

local function updateAimCircle()
	AimCircleFrame.Visible = aimState.showCircle
	AimCircleFrame.Size = UDim2.fromOffset(aimState.radius * 2, aimState.radius * 2)
	AimCircleFrame.BackgroundColor3 = aimState.circleColor
	AimCircleStroke.Color = aimState.circleColor
	if aimState.fillCircle then
		AimCircleFrame.BackgroundTransparency = 1 - (math.clamp(aimState.fillOpacity, 0, 100) / 100)
	else
		AimCircleFrame.BackgroundTransparency = 1
	end
end
updateAimCircle()

local function isSameTeam(plrA, plrB)
	if not plrA or not plrB then return false end
	if plrA == plrB then return true end
	local sA = plrA:FindFirstChild("Status")
	local sB = plrB:FindFirstChild("Status")
	local tA = sA and sA:FindFirstChild("Team")
	local tB = sB and sB:FindFirstChild("Team")
	if tA and tB and tA:IsA("StringValue") and tB:IsA("StringValue") and #tA.Value > 0 and #tB.Value > 0 then
		return tA.Value == tB.Value
	end
	if plrA.Team ~= nil and plrB.Team ~= nil then
		return plrA.Team == plrB.Team
	end
	if not plrA.Neutral and not plrB.Neutral and plrA.TeamColor == plrB.TeamColor then
		return true
	end
	return false
end

local aimRayParams = RaycastParams.new()
aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
aimRayParams.IgnoreWater = true

local function isAimTargetVisible(origin, targetPart, localChar, targetChar, cam)
	local filter = {}
	if localChar then table.insert(filter, localChar) end
	if cam then table.insert(filter, cam) end
	for _, ignName in ipairs({ "Ray_Ignore", "RayIgnore", "Ignore", "Debris", "Bullets", "Effects" }) do
		local f = workspace:FindFirstChild(ignName)
		if f then table.insert(filter, f) end
	end
	aimRayParams.FilterDescendantsInstances = filter
	local curOrigin = origin
	for _ = 1, 4 do
		local dir = targetPart.Position - curOrigin
		if dir.Magnitude < 0.05 then return true end
		local res = workspace:Raycast(curOrigin, dir, aimRayParams)
		if not res then return true end
		local hit = res.Instance
		if not hit then return true end
		if targetChar and hit:IsDescendantOf(targetChar) then return true end
		if (hit.Transparency >= 0.9 and not hit.CanCollide) or hit.Name == "Clip" or hit.Name == "Glass" then
			table.insert(filter, hit)
			aimRayParams.FilterDescendantsInstances = filter
			curOrigin = res.Position + (dir.Unit * 0.05)
		else
			return false
		end
	end
	return false
end

-- Level & Strict Attackable Enemy Filter
local function getLocalPlayerLevel()
	local data = LP:FindFirstChild("Data")
	if data then
		local lvl = data:FindFirstChild("Level")
		if lvl and (lvl:IsA("IntValue") or lvl:IsA("NumberValue")) then
			return lvl.Value
		end
	end
	local ls = LP:FindFirstChild("leaderstats")
	if ls then
		local lvl = ls:FindFirstChild("Level")
		if lvl and (lvl:IsA("IntValue") or lvl:IsA("NumberValue")) then
			return lvl.Value
		end
	end
	local attr = LP:GetAttribute("Level")
	if type(attr) == "number" then return attr end
	return 1
end

local function extractLevelFromString(txt)
	if type(txt) ~= "string" then return nil end
	local lvlNum = txt:match("[Уу][Рр]%.?%s*(%d+)")
		or txt:match("[Ll][Vv]%.?%s*(%d+)")
		or txt:match("[Ll]evel%s*(%d+)")
	return lvlNum and tonumber(lvlNum) or nil
end

local function getNpcLevel(model)
	if not model then return nil end
	local attr = model:GetAttribute("Level")
	if type(attr) == "number" and attr > 0 then return attr end

	local lvlObj = model:FindFirstChild("Level")
	if lvlObj and (lvlObj:IsA("IntValue") or lvlObj:IsA("NumberValue")) and lvlObj.Value > 0 then
		return lvlObj.Value
	end

	local fromName = extractLevelFromString(model.Name)
	if fromName and fromName > 0 then return fromName end

	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		local fromDisp = extractLevelFromString(hum.DisplayName)
		if fromDisp and fromDisp > 0 then return fromDisp end
	end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("TextLabel") and #desc.Text > 0 then
			local fromLbl = extractLevelFromString(desc.Text)
			if fromLbl and fromLbl > 0 then return fromLbl end
		end
	end

	return nil
end

local nonHostileKeywords = {
	"dealer", "quest", "shop", "trainer", "master", "gacha", "smith",
	"dummy", "target", "butler", "manager", "guard", "nerd", "editor", "giver"
}

local function isAttackableEnemyNpc(model)
	if not model or not model.Parent or not model:IsA("Model") or model == LP.Character then return false end
	if Players:GetPlayerFromCharacter(model) then return false end

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if enemiesFolder and not model:IsDescendantOf(enemiesFolder) then return false end

	local friendlyFolder = workspace:FindFirstChild("NPCs")
	if friendlyFolder and model:IsDescendantOf(friendlyFolder) then return false end

	if model:FindFirstChildOfClass("ForceField") then return false end
	if model:GetAttribute("Invincible") == true or model:GetAttribute("SafeZone") == true or model:GetAttribute("NoDamage") == true or model:GetAttribute("CanAttack") == false then
		return false
	end

	local nl = model.Name:lower()
	for _, kw in ipairs(nonHostileKeywords) do
		if nl:find(kw, 1, true) then
			return false
		end
	end

	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = getRoot(model)
	if not hum or not hrp or not hrp.Parent then return false end
	if hum.Health <= 0 or hum.MaxHealth <= 0 or hum.MaxHealth >= 1e9 then return false end
	if hum:GetState() == Enum.HumanoidStateType.Dead then return false end
	if hrp.Anchored or hrp.Transparency >= 0.95 then return false end
	if hrp.Position.Y < -500 or hrp.Position.Y > 25000 then return false end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("ClickDetector") or desc:IsA("ProximityPrompt") or desc:IsA("Dialog") then
			return false
		end
	end

	if getNpcLevel(model) == nil then
		return false
	end

	return true
end

local function getClosestAimTarget()
	local cam = workspace.CurrentCamera
	local myChar = LP.Character
	local myRoot = getRoot(myChar)
	if not cam or not myRoot then return nil end

	local camOrigin = cam.CFrame.Position
	local vpCenter = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	local closestPos, closestDist = nil, math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and not isSameTeam(plr, LP) then
			local ch = plr.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local hrp = getRoot(ch)
			local head = ch and ch:FindFirstChild("Head")
			local targetPart = head or hrp
			if ch and hum and hum.Health > 0 and hrp and targetPart then
				local hpAttr = ch:GetAttribute("Health") or ch:GetAttribute("HP") or plr:GetAttribute("Health") or plr:GetAttribute("HP")
				if type(hpAttr) == "number" and hpAttr <= 0 then continue end

				local sp, onScreen = cam:WorldToViewportPoint(targetPart.Position)
				if onScreen and sp.Z > 0.1 then
					local screenDist = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
					if screenDist <= aimState.radius then
						local worldDist = (hrp.Position - myRoot.Position).Magnitude
						if worldDist < closestDist and worldDist < 450 then
							if isAimTargetVisible(camOrigin, targetPart, myChar, ch, cam) then
								closestDist = worldDist
								closestPos = targetPart.Position
							end
						end
					end
				end
			end
		end
	end

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if enemiesFolder then
		for _, m in ipairs(enemiesFolder:GetChildren()) do
			if isAttackableEnemyNpc(m) then
				local hrp = getRoot(m)
				local head = m:FindFirstChild("Head")
				local targetPart = head or hrp
				if hrp and targetPart then
					local sp, onScreen = cam:WorldToViewportPoint(targetPart.Position)
					if onScreen and sp.Z > 0.1 then
						local screenDist = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
						if screenDist <= aimState.radius then
							local worldDist = (hrp.Position - myRoot.Position).Magnitude
							if worldDist < closestDist and worldDist < 450 then
								if isAimTargetVisible(camOrigin, targetPart, myChar, m, cam) then
									closestDist = worldDist
									closestPos = targetPart.Position
								end
							end
						end
					end
				end
			end
		end
	end

	return closestPos
end

-- Anti-Cheat Bypass Teleport, Auto Farm (Y + 7.5) & Kill Aura
local farmBodyVel = nil
local lastBusoCheck = 0
local lastEntranceWarp = 0
local farmBlacklist = setmetatable({}, { __mode = "k" })
local watchedMob = nil
local watchedMobHp = 0
local watchedMobTime = 0

local EntrancePortals = {
	Vector3.new(-4607.82, 872.54, -1667.55),
	Vector3.new(-7894.61, 5547.14, -380.29),
	Vector3.new(61163.85, 11.67, 1819.78),
	Vector3.new(3864.68, 6.73, -1926.21),
	Vector3.new(-12471.16, 374.94, -7551.67),
	Vector3.new(-5075.50, 314.51, -3150.02),
	Vector3.new(5749.78, 611.97, -276.24),
	Vector3.new(-288.46, 306.13, 597.99),
	Vector3.new(2284.91, 15.15, 905.48)
}

local function tryEntrancePortalBypass(currentPos, destPos)
	if (destPos - currentPos).Magnitude < 1800 then return false end
	if os.clock() - lastEntranceWarp < 1.2 then return false end

	local bestPortal = nil
	local bestDist = (destPos - currentPos).Magnitude - 800
	for _, pPos in ipairs(EntrancePortals) do
		local d = (destPos - pPos).Magnitude
		if d < bestDist then
			bestDist = d
			bestPortal = pPos
		end
	end

	if bestPortal then
		lastEntranceWarp = os.clock()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local comm = remotes and remotes:FindFirstChild("CommF_")
		if comm and comm:IsA("RemoteFunction") then
			task.spawn(function()
				pcall(function() comm:InvokeServer("requestEntrance", bestPortal) end)
			end)
			return true
		end
	end
	return false
end

local function cleanupFarmPhysics()
	watchedMob = nil
	if farmBodyVel then
		farmBodyVel:Destroy()
		farmBodyVel = nil
	end
	local c = LP.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = getRoot(c)
	if r then
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
	end
	if h and not pState.fly then
		h.PlatformStand = false
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
	end
	if c and not pState.noclip then
		for _, pt in ipairs(c:GetDescendants()) do
			if pt:IsA("BasePart") and (pt.Name == "Torso" or pt.Name == "UpperTorso" or pt.Name == "LowerTorso" or pt.Name == "HumanoidRootPart" or pt.Name == "Head") then
				pt.CanCollide = true
			end
		end
	end
end

local function ensureBusoHaki()
	local c = LP.Character
	if not c or c:FindFirstChild("HasBuso") then return end
	if os.clock() - lastBusoCheck < 2.5 then return end
	lastBusoCheck = os.clock()
	task.spawn(function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local comm = remotes and remotes:FindFirstChild("CommF_")
		if comm and comm:IsA("RemoteFunction") then
			pcall(function() comm:InvokeServer("Buso") end)
		end
	end)
end

local function getActiveFruitKeyword()
	local ch = LP.Character
	local bp = LP:FindFirstChildOfClass("Backpack")
	local containers = {}
	if ch then table.insert(containers, ch) end
	if bp then table.insert(containers, bp) end

	for _, cont in ipairs(containers) do
		for _, t in ipairs(cont:GetChildren()) do
			if t:IsA("Tool") and (t.ToolTip == "Blox Fruit" or t.Name:lower():find("fruit", 1, true)) then
				local raw = t.Name:gsub("%s*[Ff]ruit%s*$", ""):gsub("%-[Ff]ruit$", "")
				local kw = raw:match("^%s*(.-)%s*$"):lower()
				if kw and #kw > 0 then
					return kw
				end
			end
		end
	end

	local dataFolder = LP:FindFirstChild("Data")
	local dfVal = dataFolder and dataFolder:FindFirstChild("DevilFruit")
	if dfVal and dfVal:IsA("StringValue") and #dfVal.Value > 0 then
		local kw = dfVal.Value:gsub("%-[Ff]ruit$", ""):lower()
		if #kw > 0 then return kw end
	end

	return nil
end

local function equipBestWeapon()
	local ch = LP.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not ch or not hum then return nil end

	local equipped = ch:FindFirstChildOfClass("Tool")
	if equipped and (equipped.ToolTip == "Blox Fruit" or equipped.ToolTip == "Sword" or equipped.ToolTip == "Melee" or equipped.ToolTip == "Gun") then
		return equipped
	end

	local bp = LP:FindFirstChildOfClass("Backpack")
	local allTools = {}
	for _, t in ipairs(ch:GetChildren()) do
		if t:IsA("Tool") then table.insert(allTools, t) end
	end
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then table.insert(allTools, t) end
		end
	end

	local fruitKw = getActiveFruitKeyword()
	if fruitKw then
		for _, t in ipairs(allTools) do
			local nl = t.Name:lower()
			if nl:find(fruitKw, 1, true) and (t.ToolTip == "Sword" or nl:find("blade", 1, true) or nl:find("sword", 1, true) or nl:find("katana", 1, true)) then
				if t.Parent ~= ch then hum:EquipTool(t) end
				return t
			end
		end
		for _, t in ipairs(allTools) do
			if t.ToolTip == "Blox Fruit" then
				if t.Parent ~= ch then hum:EquipTool(t) end
				return t
			end
		end
	end

	for _, pref in ipairs({ "Sword", "Melee", "Blox Fruit" }) do
		for _, t in ipairs(allTools) do
			if t.ToolTip == pref then
				hum:EquipTool(t)
				return t
			end
		end
	end

	for _, t in ipairs(allTools) do
		if not t.Name:lower():find("fruit", 1, true) then
			hum:EquipTool(t)
			return t
		end
	end
	return equipped
end

local cachedRegAttack, cachedRegHit
local function getNetRemotes()
	if cachedRegAttack and cachedRegAttack.Parent and cachedRegHit and cachedRegHit.Parent then
		return cachedRegAttack, cachedRegHit
	end
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	local net = mods and mods:FindFirstChild("Net")
	if net then
		cachedRegAttack = net:FindFirstChild("RE/RegisterAttack")
		cachedRegHit = net:FindFirstChild("RE/RegisterHit")
	end
	return cachedRegAttack, cachedRegHit
end

local function performFastAttackCycle(priorityChar)
	local ch = LP.Character
	local myRoot = getRoot(ch)
	if not ch or not myRoot then return end

	local shouldEquip = bfState.autoFarm or (kaState.enabled and priorityChar ~= nil)
	local tool = shouldEquip and equipBestWeapon() or ch:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local hits = {}
	local primaryPart = nil

	if priorityChar and priorityChar.Parent then
		local pHum = priorityChar:FindFirstChildOfClass("Humanoid")
		local pHrp = getRoot(priorityChar)
		local pPart = priorityChar:FindFirstChild("Head") or pHrp
		if pHum and pHum.Health > 0 and pHrp and pPart and (pHrp.Position - myRoot.Position).Magnitude <= 65 then
			primaryPart = pPart
			table.insert(hits, { priorityChar, pPart })
		end
	end

	if enemiesFolder then
		for _, m in ipairs(enemiesFolder:GetChildren()) do
			if isAttackableEnemyNpc(m) then
				local hrp = getRoot(m)
				local part = m:FindFirstChild("Head") or hrp
				if hrp and part and (hrp.Position - myRoot.Position).Magnitude <= 65 then
					if not primaryPart then primaryPart = part end
					table.insert(hits, { m, part })
				end
			end
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and not isSameTeam(plr, LP) and plr.Character and plr.Character ~= priorityChar then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local hrp = getRoot(plr.Character)
			local part = plr.Character:FindFirstChild("Head") or hrp
			if hum and hum.Health > 0 and hrp and part and (hrp.Position - myRoot.Position).Magnitude <= 65 then
				if not primaryPart then primaryPart = part end
				table.insert(hits, { plr.Character, part })
			end
		end
	end

	if primaryPart and #hits > 0 then
		local regAtk, regHit = getNetRemotes()
		if regAtk and regHit then
			pcall(function()
				regAtk:FireServer(0)
				regHit:FireServer(primaryPart, hits)
			end)
		end
	end
end

local function getKillAuraTargetPlayer()
	local myChar = LP.Character
	local myRoot = getRoot(myChar)
	if not myRoot then return nil end

	local bestPlr, bestDist = nil, kaState.radius
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and not isSameTeam(plr, LP) then
			local ch = plr.Character
			if ch and ch.Parent and not ch:FindFirstChildOfClass("ForceField") then
				local hum = ch:FindFirstChildOfClass("Humanoid")
				local hrp = getRoot(ch)
				if hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead and hrp then
					local hpAttr = ch:GetAttribute("Health") or ch:GetAttribute("HP") or plr:GetAttribute("Health") or plr:GetAttribute("HP")
					if type(hpAttr) == "number" and hpAttr <= 0 then continue end
					local d = (hrp.Position - myRoot.Position).Magnitude
					if d <= bestDist then
						bestDist = d
						bestPlr = plr
					end
				end
			end
		end
	end
	return bestPlr
end

local function getAutoFarmTarget()
	local myRoot = getRoot(LP.Character)
	if not myRoot then return nil end

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if not enemiesFolder then return nil end

	local now = os.clock()
	local candidates = enemiesFolder:GetChildren()

	if bfState.farmTarget == "Auto" then
		local myLvl = getLocalPlayerLevel()
		local bestMob, bestLvlDiff, bestDist = nil, math.huge, math.huge

		for _, m in ipairs(candidates) do
			if isAttackableEnemyNpc(m) and (not farmBlacklist[m] or now >= farmBlacklist[m]) then
				local hrp = getRoot(m)
				if hrp then
					local npcLvl = getNpcLevel(m)
					local lvlDiff = npcLvl and math.abs(npcLvl - myLvl) or 999999
					local dist = (hrp.Position - myRoot.Position).Magnitude
					if lvlDiff < bestLvlDiff or (lvlDiff == bestLvlDiff and dist < bestDist) then
						bestLvlDiff = lvlDiff
						bestDist = dist
						bestMob = m
					end
				end
			end
		end
		if bestMob then return bestMob end
	end

	local closestMob, closestDist = nil, math.huge
	for _, m in ipairs(candidates) do
		if isAttackableEnemyNpc(m) and (not farmBlacklist[m] or now >= farmBlacklist[m]) then
			local hrp = getRoot(m)
			if hrp then
				local d = (hrp.Position - myRoot.Position).Magnitude
				if d < closestDist then
					closestDist = d
					closestMob = m
				end
			end
		end
	end

	return closestMob
end

local activeKaPlayer = nil
local function updateCombatAndAutoFarm(dt)
	local c = LP.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = getRoot(c)
	if not c or not h or h.Health <= 0 or not r then
		activeKaPlayer = nil
		if farmBodyVel or watchedMob then cleanupFarmPhysics() end
		return
	end

	-- Priority 1: Kill Aura
	if kaState.enabled and not bfState.collectingFruits then
		local targetPlr = getKillAuraTargetPlayer()
		activeKaPlayer = targetPlr
		if targetPlr and targetPlr.Character then
			local tRoot = getRoot(targetPlr.Character)
			if tRoot then
				ensureBusoHaki()
				equipBestWeapon()

				for _, pt in ipairs(c:GetDescendants()) do
					if pt:IsA("BasePart") then pt.CanCollide = false end
				end
				if not pState.fly then
					h.PlatformStand = false
				end
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero

				if not farmBodyVel or farmBodyVel.Parent ~= r then
					if farmBodyVel then farmBodyVel:Destroy() end
					farmBodyVel = make("BodyVelocity", {
						MaxForce = Vector3.new(9e9, 9e9, 9e9),
						Velocity = Vector3.zero
					}, r)
				end

				local delta = tRoot.Position - r.Position
				local dist = delta.Magnitude
				if dist > 18 then
					local stepDist = math.min(dist, 315 * math.clamp(dt, 0.005, 0.05))
					local nextPos = r.Position + (delta.Unit * stepDist)
					r.CFrame = CFrame.new(nextPos, tRoot.Position)
				else
					local angle = os.clock() * 15
					local orbitOffset = Vector3.new(math.cos(angle) * 7.5, 7.5 + math.sin(angle * 2) * 1.5, math.sin(angle) * 7.5)
					local evasivePos = tRoot.Position + orbitOffset
					r.CFrame = CFrame.lookAt(evasivePos, tRoot.Position)
				end
				return
			end
		end
	else
		activeKaPlayer = nil
	end

	-- Priority 2: Auto Farm (Always Y + 7.5 above hostile NPC looking down)
	if bfState.autoFarm and not bfState.collectingFruits then
		ensureBusoHaki()
		equipBestWeapon()

		local mob = getAutoFarmTarget()
		if not mob then
			if farmBodyVel then
				farmBodyVel:Destroy()
				farmBodyVel = nil
			end
			watchedMob = nil
			if not pState.fly then
				h.PlatformStand = false
			end
			return
		end

		local mRoot = getRoot(mob)
		local mHum = mob:FindFirstChildOfClass("Humanoid")
		if not mRoot or not mHum then return end

		local now = os.clock()
		if watchedMob ~= mob then
			watchedMob = mob
			watchedMobHp = mHum.Health
			watchedMobTime = now
		else
			if mHum.Health < watchedMobHp then
				watchedMobHp = mHum.Health
				watchedMobTime = now
			elseif (now - watchedMobTime) > 2.2 and (mRoot.Position - r.Position).Magnitude < 22 then
				farmBlacklist[mob] = now + 30
				watchedMob = nil
				return
			end
		end

		for _, pt in ipairs(c:GetDescendants()) do
			if pt:IsA("BasePart") then pt.CanCollide = false end
		end

		if not pState.fly then
			h.PlatformStand = false
		end
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero

		if not farmBodyVel or farmBodyVel.Parent ~= r then
			if farmBodyVel then farmBodyVel:Destroy() end
			farmBodyVel = make("BodyVelocity", {
				MaxForce = Vector3.new(9e9, 9e9, 9e9),
				Velocity = Vector3.zero
			}, r)
		end

		local abovePos = mRoot.Position + Vector3.new(0, 7.5, 0)
		local delta = abovePos - r.Position
		local dist = delta.Magnitude

		local flatUp = Vector3.new(mRoot.CFrame.LookVector.X, 0, mRoot.CFrame.LookVector.Z)
		if flatUp.Magnitude < 0.01 then
			flatUp = Vector3.new(0, 0, -1)
		else
			flatUp = flatUp.Unit
		end

		if dist <= 260 then
			r.CFrame = CFrame.lookAt(abovePos, mRoot.Position, flatUp)
		else
			tryEntrancePortalBypass(r.Position, abovePos)
			local stepDist = math.min(dist, 260)
			local nextPos = r.Position + (delta.Unit * stepDist)
			r.CFrame = CFrame.new(nextPos, abovePos)
		end
		return
	end

	if farmBodyVel or watchedMob then
		cleanupFarmPhysics()
	end
end

local function collectAllFruits(btn)
	if bfState.collectingFruits then return end
	local myRoot = getRoot(LP.Character)
	if not myRoot then return end

	bfState.collectingFruits = true
	if btn then btn.Text = L("SearchingFruits") end

	task.spawn(function()
		local savedCF = myRoot.CFrame
		local collectedCount = 0

		local function isSpawnedFruitObject(obj)
			if not obj or not obj.Parent then return nil end
			local ch = LP.Character
			if ch and obj:IsDescendantOf(ch) then return nil end
			local bp = LP:FindFirstChildOfClass("Backpack")
			if bp and obj:IsDescendantOf(bp) then return nil end
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Character and obj:IsDescendantOf(p.Character) then return nil end
			end

			local nl = obj.Name:lower()
			if obj:IsA("Tool") and (nl:find("fruit", 1, true) or obj:FindFirstChild("Handle")) then
				local h = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
				if h and h.Parent then return h end
			elseif obj:IsA("Model") and nl:find("fruit", 1, true) then
				local h = obj:FindFirstChild("Handle") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
				if h and h.Parent then return h end
			end
			return nil
		end

		local function scanAllFruits()
			local found = {}
			local seen = {}
			for _, obj in ipairs(workspace:GetDescendants()) do
				if (obj:IsA("Tool") or obj:IsA("Model")) and not seen[obj] then
					local part = isSpawnedFruitObject(obj)
					if part then
						seen[obj] = true
						table.insert(found, { rootObj = obj, part = part })
					end
				end
			end
			return found
		end

		local fruitTargets = scanAllFruits()
		local totalFruits = #fruitTargets

		for idx, entry in ipairs(fruitTargets) do
			if btn and btn.Parent then
				btn.Text = string.format("%d / %d", idx, totalFruits)
			end

			local startTick = os.clock()
			local pickedThis = false
			while entry.part and entry.part.Parent and entry.rootObj and entry.rootObj.Parent and (os.clock() - startTick) < 3.5 do
				local curChar = LP.Character
				local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
				local curRoot = getRoot(curChar)
				if not curRoot or not curHum or curHum.Health <= 0 then break end

				if entry.rootObj:IsDescendantOf(curChar) or (LP:FindFirstChildOfClass("Backpack") and entry.rootObj:IsDescendantOf(LP:FindFirstChildOfClass("Backpack"))) then
					pickedThis = true
					break
				end

				for _, pt in ipairs(curChar:GetDescendants()) do
					if pt:IsA("BasePart") then pt.CanCollide = false end
				end

				local targetPos = entry.part.Position
				local delta = targetPos - curRoot.Position
				local dist = delta.Magnitude

				curRoot.AssemblyLinearVelocity = Vector3.zero
				curRoot.AssemblyAngularVelocity = Vector3.zero

				if dist > 260 then
					tryEntrancePortalBypass(curRoot.Position, targetPos)
					curRoot.CFrame = CFrame.new(curRoot.Position + delta.Unit * 260, targetPos)
				else
					curRoot.CFrame = CFrame.new(targetPos + Vector3.new(0, 1.2, 0))
					if type(firetouchinterest) == "function" then
						pcall(function()
							firetouchinterest(curRoot, entry.part, 0)
							firetouchinterest(curRoot, entry.part, 1)
						end)
					end
				end

				RunService.Heartbeat:Wait()
			end

			local afterChar = LP.Character
			local afterHum = afterChar and afterChar:FindFirstChildOfClass("Humanoid")
			if afterChar and entry.rootObj and (entry.rootObj:IsDescendantOf(afterChar) or (LP:FindFirstChildOfClass("Backpack") and entry.rootObj:IsDescendantOf(LP:FindFirstChildOfClass("Backpack")))) then
				pickedThis = true
			end
			if pickedThis then
				collectedCount += 1
				if afterHum then
					pcall(function() afterHum:UnequipTools() end)
				end
			end
			task.wait(0.15)
		end

		local returnStart = os.clock()
		while (os.clock() - returnStart) < 2.5 do
			local endRoot = getRoot(LP.Character)
			if not endRoot then break end
			local delta = savedCF.Position - endRoot.Position
			if delta.Magnitude <= 260 then
				endRoot.AssemblyLinearVelocity = Vector3.zero
				endRoot.CFrame = savedCF
				break
			else
				tryEntrancePortalBypass(endRoot.Position, savedCF.Position)
				endRoot.AssemblyLinearVelocity = Vector3.zero
				endRoot.CFrame = CFrame.new(endRoot.Position + delta.Unit * 260)
				RunService.Heartbeat:Wait()
			end
		end

		if btn and btn.Parent then
			btn.Text = collectedCount > 0 and (L("ClaimedFruits") .. tostring(collectedCount)) or L("NoFruits")
			task.wait(1.6)
			if btn and btn.Parent then btn.Text = L("ClaimFruits") end
		end
		bfState.collectingFruits = false
	end)
end

task.spawn(function()
	while ScreenGui and ScreenGui.Parent do
		if bfState.fastAttack or bfState.autoFarm or (kaState.enabled and activeKaPlayer ~= nil) then
			pcall(performFastAttackCycle, activeKaPlayer and activeKaPlayer.Character or nil)
			task.wait(0.06)
		else
			task.wait(0.15)
		end
	end
end)

local function stopFly()
	if fGyro then fGyro:Destroy() fGyro = nil end
	if fVel then fVel:Destroy() fVel = nil end
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
end

local function startFly()
	stopFly()
	local c = LP.Character
	local r = getRoot(c)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h then return end
	h.PlatformStand = true
	fGyro = make("BodyGyro", { P = 9e4, maxTorque = Vector3.new(9e9, 9e9, 9e9), cframe = r.CFrame }, r)
	fVel = make("BodyVelocity", { velocity = Vector3.zero, maxForce = Vector3.new(9e9, 9e9, 9e9) }, r)
end

local function applyNoShadowsPart(obj)
	if obj:IsA("BasePart") then
		if origCastShadow[obj] == nil then
			origCastShadow[obj] = obj.CastShadow
		end
		obj.CastShadow = false
	end
end

local function setNoShadows(on)
	noShadowsOn = on
	if on then
		origGlobalShadows = Lighting.GlobalShadows
		Lighting.GlobalShadows = false
		task.spawn(function()
			local desc = workspace:GetDescendants()
			for i = 1, #desc do
				if not noShadowsOn then break end
				applyNoShadowsPart(desc[i])
				if i % 300 == 0 then task.wait() end
			end
		end)
	else
		if not fpsBoostOn then
			Lighting.GlobalShadows = origGlobalShadows
		end
		for pt, was in pairs(origCastShadow) do
			if pt and pt.Parent and pt:IsA("BasePart") then
				pt.CastShadow = was
			end
		end
		table.clear(origCastShadow)
	end
end

local function optimizeDescendantNoTextures(obj)
	if obj:IsA("BasePart") then
		if origCastShadow[obj] == nil then origCastShadow[obj] = obj.CastShadow end
		obj.CastShadow = false
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
		if disabledParticles[obj] == nil then disabledParticles[obj] = obj.Enabled end
		obj.Enabled = false
	end
end

local function setFpsBoost(on)
	fpsBoostOn = on
	if on then
		origFpsLight.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
		origFpsLight.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
		origFpsLight.Technology = Lighting.Technology
		Lighting.GlobalShadows = false
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)

		for _, v in ipairs(Lighting:GetChildren()) do
			if (v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Clouds")) then
				local ok, en = pcall(function() return v.Enabled end)
				if ok and en then
					disabledPostFx[v] = true
					pcall(function() v.Enabled = false end)
				end
			end
		end

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			origWater = {
				WaveSize = terrain.WaterWaveSize,
				WaveSpeed = terrain.WaterWaveSpeed,
				Reflectance = terrain.WaterReflectance,
				Transparency = terrain.WaterTransparency
			}
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
			terrain.WaterTransparency = 0
		end

		pcall(function()
			local r = settings().Rendering
			if origQualityLevel == nil then origQualityLevel = r.QualityLevel end
			r.QualityLevel = 1
			r.EnableFRM = false
			r.AutoFRMLevel = 0
		end)

		task.spawn(function()
			local desc = workspace:GetDescendants()
			for i = 1, #desc do
				if not fpsBoostOn then break end
				optimizeDescendantNoTextures(desc[i])
				if i % 300 == 0 then task.wait() end
			end
		end)
	else
		Lighting.EnvironmentDiffuseScale = origFpsLight.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale = origFpsLight.EnvironmentSpecularScale
		pcall(function() Lighting.Technology = origFpsLight.Technology end)
		if not noShadowsOn then
			Lighting.GlobalShadows = origGlobalShadows
		end
		for v in pairs(disabledPostFx) do
			if v and v.Parent then pcall(function() v.Enabled = true end) end
		end
		table.clear(disabledPostFx)
		for obj, wasEn in pairs(disabledParticles) do
			if obj and obj.Parent then pcall(function() obj.Enabled = wasEn end) end
		end
		table.clear(disabledParticles)
		if not noShadowsOn then
			for pt, was in pairs(origCastShadow) do
				if pt and pt.Parent and pt:IsA("BasePart") then pt.CastShadow = was end
			end
			table.clear(origCastShadow)
		end
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and origWater then
			terrain.WaterWaveSize = origWater.WaveSize
			terrain.WaterWaveSpeed = origWater.WaveSpeed
			terrain.WaterReflectance = origWater.Reflectance
			terrain.WaterTransparency = origWater.Transparency
			origWater = nil
		end
		pcall(function()
			local r = settings().Rendering
			if origQualityLevel ~= nil then
				r.QualityLevel = origQualityLevel
				origQualityLevel = nil
			end
			r.EnableFRM = true
		end)
	end
end

local function setPingOptimization(on)
	pingOptOn = on
	pcall(function()
		local net = settings():FindFirstChild("Network")
		if net then net.IncomingReplicationLag = 0 end
	end)
	pcall(function()
		if type(setoutgoingkbpslimit) == "function" then
			setoutgoingkbpslimit(on and 0 or 1000)
		end
	end)
	if on then
		pcall(function()
			local r = getRoot(LP.Character)
			if r then LP.ReplicationFocus = r end
		end)
	else
		pcall(function() LP.ReplicationFocus = nil end)
	end
end

local function setAspectRatio(on)
	aspectOn = on
	pcall(function() RunService:UnbindFromRenderStep("CleanWatermarkAspectRatio") end)
	if on then
		RunService:BindToRenderStep("CleanWatermarkAspectRatio", Enum.RenderPriority.Camera.Value + 5, function()
			if not aspectOn then return end
			local cam = workspace.CurrentCamera
			if cam then
				cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, aspectScale, 0, 0, 0, 1)
			end
		end)
	end
end

bind(workspace.DescendantAdded, function(d)
	if noShadowsOn then applyNoShadowsPart(d) end
	if fpsBoostOn then optimizeDescendantNoTextures(d) end
end)

-- 4. MAIN TAB
local mainFpsLbl, mainPingLbl, mainSrvLbl
do
	local mTab = tabs["Main"]

	local function statCard(ord, titleKey, initVal)
		local c = make("Frame", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 33),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.90,
			BorderSizePixel = 0,
			ZIndex = 13
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, c)
		local tl = make("TextLabel", {
			Position = UDim2.fromOffset(8, 3),
			Size = UDim2.new(1, -16, 0, 12),
			BackgroundTransparency = 1,
			Text = L(titleKey),
			TextColor3 = Color3.fromRGB(165, 165, 180),
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
		table.insert(langUpdaters, function() tl.Text = L(titleKey) end)
		return make("TextLabel", {
			Position = UDim2.fromOffset(8, 15),
			Size = UDim2.new(1, -16, 0, 15),
			BackgroundTransparency = 1,
			Text = initVal,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
	end

	mainFpsLbl = statCard(1, "MyFps", "60")
	mainPingLbl = statCard(2, "MyPing", "0")
	mainSrvLbl = statCard(3, "ServerOnline", #Players:GetPlayers() .. "/" .. Players.MaxPlayers)

	addSep(mTab, 4)

	addToggle(mTab, 5, "PingOptimization", "PingOpt", false, function(on)
		setPingOptimization(on)
	end)

	addSep(mTab, 6)

	local function makeActionBtn(ord, titleKey, fn)
		local b = make("TextButton", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = L(titleKey),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		table.insert(langUpdaters, function() b.Text = L(titleKey) end)
		b.Activated:Connect(function() fn(b) end)
	end

	addToggle(mTab, 7, "AutoFarm", "AutoFarm", false, function(on)
		bfState.autoFarm = on
		if not on and not activeKaPlayer then
			cleanupFarmPhysics()
		end
	end)

	addDropdown(mTab, 8, "FarmTarget", "Target", "Nearest", function()
		return { "Nearest", "Auto" }
	end, function(val)
		bfState.farmTarget = val
	end)

	makeActionBtn(10, "ClaimFruits", function(b)
		collectAllFruits(b)
	end)
end

-- 5. COMBAT TAB (AIMBOT + KILL AURA + KILL AURA RADIUS + FAST ATTACK)
do
	local cTab = tabs["Combat"]

	addToggle(cTab, 1, "Aimbot", "Aimbot", false, function(on)
		aimState.enabled = on
	end)

	addToggle(cTab, 2, "ShowAimbotCircle", "ShowCircle", false, function(on)
		aimState.showCircle = on
		updateAimCircle()
	end)

	addPicker(cTab, 3, "AimbotCircleColor", "CircleColor", 58, 0, 0, 1, function(col)
		aimState.circleColor = col
		updateAimCircle()
	end)

	addToggle(cTab, 6, "FillAimbotCircle", "FillCircle", false, function(on)
		aimState.fillCircle = on
		updateAimCircle()
	end)

	addSlider(cTab, 7, "AimbotCircleFillOpacity", "FillOpacity", 0, 100, 20, 1, function(v)
		return tostring(v) .. "%"
	end, function(v)
		aimState.fillOpacity = v
		updateAimCircle()
	end)

	addSlider(cTab, 8, "AimbotCircleRadius", "CircleRadius", 20, 400, 100, 1, nil, function(v)
		aimState.radius = v
		updateAimCircle()
	end)

	addSep(cTab, 9)

	addToggle(cTab, 10, "KillAura", "KillAura", false, function(on)
		kaState.enabled = on
		if not on and not bfState.autoFarm then
			cleanupFarmPhysics()
		end
	end)

	addSlider(cTab, 11, "KillAuraRadius", "KillAuraRadius", 20, 500, 150, 5, nil, function(v)
		kaState.radius = v
	end)

	addSep(cTab, 12)
	addToggle(cTab, 13, "FastAttack", "FastAttack", false, function(on)
		bfState.fastAttack = on
	end)
end

-- 6. VISUALS TAB (FPS BOOST, NO SHADOWS, ASPECT RATIO)
do
	local vTab = tabs["Visuals"]

	addToggle(vTab, 1, "FpsBoost", "FpsBoost", false, function(on)
		setFpsBoost(on)
	end)

	addToggle(vTab, 2, "NoShadows", "NoShadows", false, function(on)
		setNoShadows(on)
	end)

	addSep(vTab, 3)

	addToggle(vTab, 4, "AspectRatio", "AspectRatio", false, function(on)
		setAspectRatio(on)
	end)

	addSlider(vTab, 5, "AspectRatioScale", "RatioStretch", 0.50, 1.00, 0.75, 0.01, function(v)
		return string.format("%.2f", v)
	end, function(v)
		aspectScale = v
	end)
end

-- 7. RADIO TAB & RADIO ISLAND
local radioSound = make("Sound", {
	Name = "CleanWatermarkRadioSound",
	Volume = 0.7,
	Looped = false
}, workspace)

local curSongIdx = 1
local autoPlayAgain = false
local radioIslandOn = false
local islandShown = false
local hasStartedSong = false
local shouldPlay = false
local isPaused = false
local isLoading = false
local loadFailed = false
local loadToken = 0
local seeking = false

local seekFill, seekKnob, timePosLbl, statusLbl

local function fmtTime(s)
	s = math.max(0, math.floor(s or 0))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function replayTrackNow()
	if radioSound.SoundId == "" or isLoading or loadFailed then return end
	hasStartedSong = true
	shouldPlay = true
	isPaused = false
	radioSound.TimePosition = 0
	radioSound:Play()
end

local function setIslandVisible(show)
	if show == islandShown then return end
	islandShown = show
	if show then
		IslandFrame.Visible = true
		TweenService:Create(IslandFrame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(182, 34),
			Position = UDim2.new(0.5, 0, 0, 10)
		}):Play()
	else
		local tw = TweenService:Create(IslandFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(36, 14),
			Position = UDim2.new(0.5, 0, 0, 6)
		})
		tw:Play()
		tw.Completed:Connect(function()
			if not islandShown and IslandFrame then
				IslandFrame.Visible = false
			end
		end)
	end
end

IslandFrame.Activated:Connect(function()
	if not hasStartedSong or radioSound.SoundId == "" then return end
	if radioSound.IsPlaying then
		shouldPlay = false
		isPaused = true
		radioSound:Pause()
	else
		shouldPlay = true
		isPaused = false
		local len = radioSound.TimeLength
		if len > 0 and radioSound.TimePosition >= len - 0.1 then
			radioSound.TimePosition = 0
		end
		radioSound:Resume()
		if not radioSound.IsPlaying then
			radioSound:Play()
		end
	end
end)

do
	local rTab = tabs["Radio"]
	local firstSong = Config.Songs[1]

	local card = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 96),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.90,
		BorderSizePixel = 0,
		ZIndex = 13
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)

	local coverWrap = make("Frame", {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(28, 28, 36),
		BorderSizePixel = 0,
		ZIndex = 14
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverWrap)
	make("UIStroke", { Color = Color3.fromRGB(80, 80, 95), Thickness = 1, Transparency = 0.4 }, coverWrap)

	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "♪",
		TextColor3 = Color3.fromRGB(160, 160, 180),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		ZIndex = 14
	}, coverWrap)

	local coverImg = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = firstSong and ("rbxthumb://type=Asset&id=" .. firstSong.id .. "&w=150&h=150") or "",
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 15
	}, coverWrap)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverImg)

	local songTitleLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 7),
		Size = UDim2.new(1, -58, 0, 14),
		BackgroundTransparency = 1,
		Text = firstSong and firstSong.name or "No Track",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 14
	}, card)

	statusLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 22),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = L("Stopped"),
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	timePosLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 34),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = "0:00 / 0:00",
		TextColor3 = Color3.fromRGB(195, 195, 210),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	local seekHit = make("Frame", {
		Position = UDim2.fromOffset(6, 51),
		Size = UDim2.new(1, -12, 0, 14),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 14
	}, card)

	local seekTrk = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = 14
	}, seekHit)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekTrk)

	seekFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 15
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekFill)

	seekKnob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 16
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekKnob)

	local seekInp
	local function seekFromX(x)
		if seekTrk.AbsoluteSize.X <= 0 then return end
		local a = math.clamp((x - seekTrk.AbsolutePosition.X) / seekTrk.AbsoluteSize.X, 0, 1)
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
		if radioSound.TimeLength > 0 then
			radioSound.TimePosition = a * radioSound.TimeLength
		end
	end

	seekHit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			seeking, seekInp, rTab.ScrollingEnabled = true, inp, false
			seekFromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if seeking and inp == seekInp then seekFromX(inp.Position.X) end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == seekInp then seeking, seekInp, rTab.ScrollingEnabled = false, nil, true end
	end)

	local btnRow = make("Frame", {
		Position = UDim2.fromOffset(6, 69),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundTransparency = 1,
		ZIndex = 14
	}, card)

	local function makeCtrlBtn(pos, labelKey, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = L(labelKey),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 15
		}, btnRow)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		table.insert(langUpdaters, function() b.Text = L(labelKey) end)
		b.Activated:Connect(fn)
	end

	local idBox = make("TextBox", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 21),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = firstSong and firstSong.id or "",
		PlaceholderText = L("AudioId"),
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, idBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, idBox)
	table.insert(langUpdaters, function() idBox.PlaceholderText = L("AudioId") end)

	local songBtns = {}
	local function playAssetId(rawId, displayName, autoStart)
		local cleanId = tostring(rawId):match("%d+")
		if not cleanId then return end

		loadToken += 1
		local tok = loadToken
		shouldPlay = false
		isPaused = false
		loadFailed = false
		isLoading = true

		local title = displayName or ("ID: " .. cleanId)
		local thumb = "rbxthumb://type=Asset&id=" .. cleanId .. "&w=150&h=150"
		songTitleLbl.Text = title
		islTitleLbl.Text = title
		coverImg.Image = thumb
		islCoverImg.Image = thumb
		idBox.Text = cleanId
		seekFill.Size = UDim2.fromScale(0, 1)
		seekKnob.Position = UDim2.fromScale(0, 0.5)

		radioSound:Stop()
		radioSound.SoundId = "rbxassetid://" .. cleanId
		radioSound.TimePosition = 0

		if not displayName then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(tonumber(cleanId))
				end)
				if loadToken == tok and ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
					songTitleLbl.Text = info.Name
					islTitleLbl.Text = info.Name
				end
			end)
		end

		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ radioSound })
			end)
			if loadToken ~= tok then return end
			isLoading = false
			if radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
				loadFailed = true
			elseif autoStart then
				hasStartedSong = true
				shouldPlay = true
				radioSound:Play()
			end
		end)
	end

	local function selectSong(idx, autoStart)
		local song = Config.Songs[idx]
		if not song then return end
		curSongIdx = idx
		for i, entry in ipairs(songBtns) do
			local act = (i == idx)
			entry.btn.BackgroundTransparency = act and 0.65 or 0.88
			entry.lbl.TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190)
			entry.dot.BackgroundTransparency = act and 0 or 0.75
		end
		playAssetId(song.id, song.name, autoStart)
	end

	idBox.FocusLost:Connect(function()
		local cleanId = idBox.Text:match("%d+")
		if cleanId then
			local matchedName = nil
			for _, s in ipairs(Config.Songs) do
				if s.id == cleanId then matchedName = s.name break end
			end
			playAssetId(cleanId, matchedName, true)
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0, 0), "Stop", function()
		shouldPlay = false
		if radioSound.IsPlaying then
			radioSound:Pause()
			isPaused = true
		else
			radioSound:Stop()
			isPaused = false
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0.52, 0), "Continue", function()
		if radioSound.SoundId == "" then
			local cleanId = idBox.Text:match("%d+")
			if cleanId then
				playAssetId(cleanId, nil, true)
			elseif Config.Songs[curSongIdx] then
				selectSong(curSongIdx, true)
			end
		elseif radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
			playAssetId(idBox.Text, songTitleLbl.Text, true)
		else
			hasStartedSong = true
			shouldPlay = true
			isPaused = false
			local len = radioSound.TimeLength
			if len > 0 and radioSound.TimePosition >= len - 0.1 then
				radioSound.TimePosition = 0
			end
			radioSound:Resume()
			if not radioSound.IsPlaying then
				radioSound:Play()
			end
		end
	end)

	addSlider(rTab, 2, "RadioVolume", "Volume", 0, 100, 70, 1, function(v)
		return tostring(v) .. "%"
	end, function(v)
		radioSound.Volume = v / 100
	end)

	addToggle(rTab, 3, "AutoPlayAgain", "AutoPlayAgain", false, function(on)
		autoPlayAgain = on
	end)

	addToggle(rTab, 4, "RadioIsland", "RadioIsland", false, function(on)
		radioIslandOn = on
		setIslandVisible(on and hasStartedSong)
	end)

	bind(radioSound.Ended, function()
		if autoPlayAgain and shouldPlay then
			task.defer(replayTrackNow)
		else
			shouldPlay = false
			isPaused = false
		end
	end)

	addSep(rTab, 5)
end

-- 8. PLAYER TAB
local function restoreCol(c)
	if not c then return end
	for _, pt in ipairs(c:GetDescendants()) do
		if pt:IsA("BasePart") and (pt.Name == "Torso" or pt.Name == "UpperTorso" or pt.Name == "LowerTorso" or pt.Name == "HumanoidRootPart" or pt.Name == "Head") then
			pt.CanCollide = true
		end
	end
end

do
	local pTab = tabs["Player"]
	addSlider(pTab, 1, "WalkSpeed", "WalkSpeed", 16, 50, 16, 1, nil, function(v)
		pState.ws = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = v end
	end)
	addSlider(pTab, 2, "JumpPower", "JumpPower", 50, 100, 50, 1, nil, function(v)
		pState.jp = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.UseJumpPower = true
			h.JumpPower = v
		end
	end)
	addSlider(pTab, 3, "FlySpeed", "FlySpeed", 50, 200, 50, 1, nil, function(v)
		pState.fs = v
	end)
	addSep(pTab, 4)
	addToggle(pTab, 5, "Fly", "Fly", false, function(on)
		pState.fly = on
		if on then
			startFly()
		else
			stopFly()
		end
	end)
	addToggle(pTab, 6, "InfinityJump", "InfinityJump", false, function(on)
		pState.inf = on
	end)
	addToggle(pTab, 7, "Noclip", "Noclip", false, function(on)
		pState.noclip = on
		if not on then restoreCol(LP.Character) end
	end)
end

bind(UIS.JumpRequest, function()
	if pState.inf and not pState.fly then
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

bind(RunService.Stepped, function()
	if (pState.noclip or bfState.autoFarm or bfState.collectingFruits or (kaState.enabled and activeKaPlayer ~= nil)) and LP.Character then
		for _, pt in ipairs(LP.Character:GetDescendants()) do
			if pt:IsA("BasePart") then pt.CanCollide = false end
		end
	end
end)

bind(LP.CharacterAdded, function(c)
	local h = c:WaitForChild("Humanoid", 5)
	if h then
		h.WalkSpeed = pState.ws
		h.UseJumpPower = true
		h.JumpPower = pState.jp
	end
	if pState.fly and not bfState.autoFarm and not activeKaPlayer then
		task.wait(0.1)
		startFly()
	end
	if pingOptOn then
		local r = getRoot(c)
		if r then pcall(function() LP.ReplicationFocus = r end) end
	end
end)

-- 9. SETTINGS (LANGUAGE SELECTOR, COLOR PALETTE & DYNAMIC CONFIGS)
local memCfg = {}
local hasW = type(writefile) == "function"
local hasR = type(readfile) == "function"
local hasIf = type(isfile) == "function"
local hasDel = type(delfile) == "function"
local hasLs = type(listfiles) == "function"

local function ensureDir()
	if type(makefolder) == "function" and type(isfolder) == "function" then
		pcall(function()
			if not isfolder(Config.ConfigFolder) then makefolder(Config.ConfigFolder) end
		end)
	end
end
ensureDir()

local function cleanName(s)
	return type(s) == "string" and (s:gsub('[\\/:*?"<>|%.]', ""):match("^%s*(.-)%s*$") or "") or ""
end

local function saveJson(fn, tbl)
	local ok, enc = pcall(function() return HttpService:JSONEncode(tbl) end)
	if not ok then return false end
	memCfg[fn] = enc
	if hasW then
		ensureDir()
		pcall(function() writefile(Config.ConfigFolder .. "/" .. fn .. ".json", enc) end)
	end
	return true
end

local function loadJson(fn)
	local raw = memCfg[fn]
	if not raw and hasR and hasIf then
		local p = Config.ConfigFolder .. "/" .. fn .. ".json"
		local ok, ex = pcall(isfile, p)
		if ok and ex then
			local rOk, txt = pcall(readfile, p)
			if rOk then raw, memCfg[fn] = txt, txt end
		end
	end
	if not raw then return nil end
	local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	return (ok and type(dec) == "table") and dec or nil
end

local function getCfgList()
	local out, seen = {}, {}
	local function add(n)
		local s = cleanName(n)
		if s ~= "" and not seen[s] then
			seen[s] = true
			table.insert(out, s)
		end
	end
	if hasLs then
		ensureDir()
		local ok, fs = pcall(listfiles, Config.ConfigFolder)
		if ok and type(fs) == "table" then
			for _, f in ipairs(fs) do
				local b = tostring(f):match("([^/\\]+)%.json$")
				if b and b:sub(1, 4) == "cfg_" then add(b:sub(5)) end
			end
		end
	end
	for k in pairs(memCfg) do
		if k:sub(1, 4) == "cfg_" then add(k:sub(5)) end
	end
	table.sort(out)
	return out
end

do
	local sTab = tabs["Settings"]

	addDropdown(sTab, 1, "Language", "Language", "English", function()
		return { "English", "Русский", "中文" }
	end, function(val)
		applyLanguage(val)
	end)

	addSep(sTab, 3)

	addPicker(sTab, 4, "MenuColor", "ColorPalette", 64, Config.DefaultHue, Config.DefaultSat, Config.DefaultVal, function(bg, h, s, v)
		local st = strokeCol(h, s, v)
		WmFrame.BackgroundColor3 = bg
		WmStroke.Color = st
		IslandFrame.BackgroundColor3 = bg
		IslandStroke.Color = st
		for _, p in ipairs(panels) do p.BackgroundColor3 = bg end
		for _, sk in ipairs(strokes) do sk.Color = st end
		for _, d in ipairs(dividers) do d.BackgroundColor3 = st end
	end)

	addSep(sTab, 7)
	addLabel(sTab, 8, "Configs")

	local meta = loadJson("_meta") or { auto = false, sel = "" }
	local selCfg = cleanName(meta.sel)
	local autoOn, loadedOnce = meta.auto == true, nil

	local nameBox = make("TextBox", {
		LayoutOrder = 9,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = selCfg,
		PlaceholderText = L("ConfigName"),
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, nameBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, nameBox)
	table.insert(langUpdaters, function() nameBox.PlaceholderText = L("ConfigName") end)

	local listFrm = make("ScrollingFrame", {
		LayoutOrder = 10,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(110, 110, 125),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, listFrm)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, listFrm)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, listFrm)

	local cfgSt = make("TextLabel", {
		LayoutOrder = 14,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 13
	}, sTab)

	local function saveMeta()
		saveJson("_meta", { auto = autoOn, sel = selCfg })
	end

	local refList
	local function loadCfg(nm, isA)
		local t = cleanName(nm)
		if t == "" then return end
		local d = loadJson("cfg_" .. t)
		if not d then
			if not isA then cfgSt.Text = L("Empty") .. t end
			return
		end
		for k, v in pairs(d) do
			if ctrls[k] then ctrls[k].set(v) end
		end
		selCfg, nameBox.Text, loadedOnce = t, t, t
		cfgSt.Text = (isA and L("Auto") or L("Loaded")) .. t
		saveMeta()
		refList()
	end

	local function tryAuto()
		if autoOn and selCfg ~= "" and loadedOnce ~= selCfg then
			loadCfg(selCfg, true)
		end
	end

	refList = function()
		for _, ch in ipairs(listFrm:GetChildren()) do
			if ch:IsA("TextButton") then ch:Destroy() end
		end
		local list = getCfgList()
		local count = #list
		if count == 0 then
			listFrm.Visible = false
			listFrm.Size = UDim2.new(1, 0, 0, 0)
			return
		end

		local visibleRows = math.min(count, 4)
		local exactHeight = 8 + (visibleRows * 17) + ((visibleRows - 1) * 2)
		listFrm.Size = UDim2.new(1, 0, 0, exactHeight)
		listFrm.Visible = true

		for idx, nm in ipairs(list) do
			local act = nm == selCfg
			local rb = make("TextButton", {
				LayoutOrder = idx,
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = act and 0.68 or 0.90,
				BorderSizePixel = 0,
				Text = nm,
				TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190),
				Font = act and Enum.Font.GothamBold or Enum.Font.GothamMedium,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15
			}, listFrm)
			make("UICorner", { CornerRadius = UDim.new(0, 4) }, rb)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, rb)
			rb.Activated:Connect(function()
				selCfg, nameBox.Text, cfgSt.Text = nm, nm, nm
				saveMeta()
				refList()
				tryAuto()
			end)
		end
	end

	nameBox.FocusLost:Connect(function()
		local t = cleanName(nameBox.Text)
		selCfg = t
		nameBox.Text = t
		saveMeta()
		refList()
	end)

	local function actBtn(par, pos, labelKey, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.84,
			BorderSizePixel = 0,
			Text = L(labelKey),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, par)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		table.insert(langUpdaters, function() b.Text = L(labelKey) end)
		b.Activated:Connect(fn)
	end

	local r1 = make("Frame", { LayoutOrder = 11, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r1, UDim2.fromScale(0, 0), "Save", function()
		local t = cleanName(nameBox.Text)
		if t == "" then
			cfgSt.Text = L("EnterName")
			return
		end
		selCfg, nameBox.Text = t, t
		local snap = {}
		for k, c in pairs(ctrls) do snap[k] = c.get() end
		if saveJson("cfg_" .. t, snap) then
			cfgSt.Text = L("Saved") .. t
			saveMeta()
			refList()
		end
	end)
	actBtn(r1, UDim2.fromScale(0.52, 0), "Load", function()
		local t = cleanName(nameBox.Text)
		if t ~= "" then loadCfg(t, false) end
	end)

	local r2 = make("Frame", { LayoutOrder = 12, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r2, UDim2.fromScale(0, 0), "Delete", function()
		local t = cleanName(nameBox.Text)
		if t == "" then return end
		memCfg["cfg_" .. t] = nil
		if hasDel and hasIf then
			pcall(function()
				local p = Config.ConfigFolder .. "/cfg_" .. t .. ".json"
				if isfile(p) then delfile(p) end
			end)
		end
		if loadedOnce == t then loadedOnce = nil end
		local nextCfg = getCfgList()[1] or ""
		selCfg, nameBox.Text, cfgSt.Text = nextCfg, nextCfg, L("Deleted") .. t
		saveMeta()
		refList()
	end)
	actBtn(r2, UDim2.fromScale(0.52, 0), "Refresh", function()
		refList()
		cfgSt.Text = L("Refreshed")
	end)

	addToggle(sTab, 13, nil, "AutoLoad", autoOn, function(on)
		autoOn = on
		saveMeta()
		if on then tryAuto() else cfgSt.Text = L("AutoLoadOff") end
	end)

	refList()
	if autoOn and selCfg ~= "" then task.defer(tryAuto) end
end

-- 10. TOGGLE MENU ON WATERMARK TAP
WmFrame.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		updateScale()
		MenuContainer.Visible = not MenuContainer.Visible
	end
end)

-- 11. RUNTIME LOOP (HEARTBEAT FOR FARM/KILL AURA PHYSICS + RENDERSTEPPED FOR CAMERA/HUD)
bind(RunService.Heartbeat, function(dt)
	if not ScreenGui or not ScreenGui.Parent then return end
	updateCombatAndAutoFarm(dt)
end)

local frames, el = 0, 0
bind(RunService.RenderStepped, function(dt)
	if not ScreenGui or not ScreenGui.Parent then
		stopFly()
		cleanupFarmPhysics()
		setAspectRatio(false)
		setNoShadows(false)
		setFpsBoost(false)
		setPingOptimization(false)
		if radioSound then radioSound:Destroy() end
		for _, c in ipairs(conns) do
			if c.Connected then c:Disconnect() end
		end
		return
	end

	local cam = workspace.CurrentCamera
	if aimState.enabled and cam and not activeKaPlayer then
		local targetPos = getClosestAimTarget()
		if targetPos then
			cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, targetPos), aimState.smoothness)
		end
	end

	if noShadowsOn and Lighting.GlobalShadows then
		Lighting.GlobalShadows = false
	end

	if pingOptOn then
		pcall(function()
			local net = settings():FindFirstChild("Network")
			if net and net.IncomingReplicationLag ~= 0 then
				net.IncomingReplicationLag = 0
			end
		end)
	end

	local len = radioSound.TimeLength
	local pos = radioSound.TimePosition
	local playing = radioSound.IsPlaying

	if shouldPlay and not playing and not isLoading and not loadFailed and radioSound.SoundId ~= "" then
		if autoPlayAgain then
			replayTrackNow()
			playing = radioSound.IsPlaying
			pos = radioSound.TimePosition
		else
			shouldPlay = false
			isPaused = false
		end
	end

	local timeStr = fmtTime(pos) .. " / " .. fmtTime(len)
	if not seeking then
		local a = (len > 0) and math.clamp(pos / len, 0, 1) or 0
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
	end
	timePosLbl.Text = timeStr
	islTimeLbl.Text = timeStr

	if isLoading then
		statusLbl.Text = L("Loading")
	elseif loadFailed and not playing then
		statusLbl.Text = L("BlockedId")
	else
		statusLbl.Text = playing and L("Playing") or (isPaused and L("Paused") or L("Stopped"))
	end

	setIslandVisible(radioIslandOn and hasStartedSong)
	if islandShown then
		if playing then
			local t = os.clock() * 9
			for i, bar in ipairs(eqBars) do
				local h = 4 + math.abs(math.sin(t + i * 1.45)) * 10
				bar.Size = UDim2.fromOffset(2.5, h)
			end
		else
			for _, bar in ipairs(eqBars) do
				bar.Size = UDim2.fromOffset(2.5, 3)
			end
		end
	end

	local c = LP.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = getRoot(c)
	if h then
		if pState.ws ~= 16 and h.WalkSpeed ~= pState.ws then h.WalkSpeed = pState.ws end
		if pState.jp ~= 50 then
			h.UseJumpPower = true
			if h.JumpPower ~= pState.jp then h.JumpPower = pState.jp end
		end
	end

	if pState.fly and not bfState.autoFarm and not bfState.collectingFruits and not activeKaPlayer and h and r then
		if not fGyro or not fGyro.Parent or not fVel or not fVel.Parent then startFly() end
		if cam and fGyro and fVel then
			fGyro.cframe = cam.CFrame
			local fl = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			local fr = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			fl = fl.Magnitude > 0.001 and fl.Unit or Vector3.zero
			fr = fr.Magnitude > 0.001 and fr.Unit or Vector3.zero

			local fwd = h.MoveDirection:Dot(fl)
			local right = h.MoveDirection:Dot(fr)
			local up = 0
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.W) then fwd += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.S) then fwd -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.D) then right += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.A) then right -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then up += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then up -= 1 end
			end
			local dir = (cam.CFrame.LookVector * fwd) + (cam.CFrame.RightVector * right) + Vector3.new(0, up, 0)
			fVel.velocity = (dir.Magnitude > 1 and dir.Unit or dir) * pState.fs
		end
	end

	frames += 1
	el += dt
	if el >= 0.5 then
		local fps = math.floor(frames / el + 0.5)
		local ok, pV = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local ping = (ok and pV) or math.floor(LP:GetNetworkPing() * 1000)
		local srvStr = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		frames, el = 0, 0
		TimeLbl.Text = os.date("%H:%M")
		FpsLbl.Text = fps .. " fps"
		PingLbl.Text = ping .. " ms"
		mainFpsLbl.Text = tostring(fps)
		mainPingLbl.Text = tostring(ping)
		mainSrvLbl.Text = srvStr
		if pingOptOn and r then
			pcall(function() LP.ReplicationFocus = r end)
			pcall(collectgarbage, "step", 150)
		end
	end
end)

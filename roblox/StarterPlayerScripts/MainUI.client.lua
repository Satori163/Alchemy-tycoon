-- LocalScript "MainUI" -> StarterPlayer > StarterPlayerScripts
-- Весь интерфейс. Сам ничего не считает: показывает то, что прислал сервер,
-- и просит сервер о действиях.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action")
local snapshotRemote = remotes:WaitForChild("Snapshot")
local notifyRemote = remotes:WaitForChild("Notify")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rng = Random.new()

-- ===== Цвета и шрифт =====
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local PANEL = Color3.fromRGB(43, 27, 87)
local LINE = Color3.fromRGB(74, 52, 144)
local TEXT = Color3.fromRGB(244, 239, 255)
local MUTE = Color3.fromRGB(167, 155, 208)
local GOLD = Color3.fromRGB(255, 200, 61)
local GREEN = Color3.fromRGB(88, 227, 164)
local PINK = Color3.fromRGB(255, 111, 208)
local GREY = Color3.fromRGB(58, 46, 99)
local DARK = Color3.fromRGB(20, 20, 30)

-- ===== Помощники =====
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
local function format(n: number): string
	n = math.floor(n)
	if n < 10000 then
		return tostring(n)
	end
	local i = 1
	while n >= 1000 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	if n < 10 then
		return string.format("%.2f%s", n, SUFFIX[i])
	elseif n < 100 then
		return string.format("%.1f%s", n, SUFFIX[i])
	end
	return string.format("%d%s", math.floor(n), SUFFIX[i])
end

local function formatDecimal(n: number): string
	if n >= 10 then
		return format(n)
	end
	return string.format("%.1f", n)
end

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function corner(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function stroke(parent: Instance, color: Color3, thickness: number)
	make("UIStroke", { Color = color, Thickness = thickness }, parent)
end

local function bounce(object: Instance, from: number)
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		return
	end
	scale.Scale = from
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function act(name: string, arg: any?)
	actionRemote:FireServer(name, arg)
end

-- ===== Главное окно =====
local gui = make("ScreenGui", {
	Name = "MainGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local background = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(21, 13, 43),
	BorderSizePixel = 0,
}, gui)
make("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(58, 33, 120), Color3.fromRGB(21, 13, 43)),
	Rotation = 90,
}, background)

-- Левая часть: монеты и котёл
local left = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.42, 1) }, gui)

local coinLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.03),
	Size = UDim2.fromScale(0.9, 0.09),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = GOLD,
	Text = "0",
}, left)

local incomeLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.12),
	Size = UDim2.fromScale(0.9, 0.05),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = GREEN,
	Text = "",
}, left)

local eraLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.17),
	Size = UDim2.fromScale(0.9, 0.04),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = MUTE,
	Text = "",
}, left)

local cauldron = make("TextButton", {
	Name = "Cauldron",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.8, 0.5),
	BackgroundColor3 = Color3.fromRGB(40, 34, 72),
	Text = "",
	AutoButtonColor = false,
}, left)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, cauldron)
make("UISizeConstraint", { MaxSize = Vector2.new(300, 300) }, cauldron)
corner(cauldron, 1000)
stroke(cauldron, Color3.fromRGB(127, 112, 204), 5)
make("UIScale", {}, cauldron)

local liquid = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.3),
	Size = UDim2.fromScale(0.7, 0.18),
	BackgroundColor3 = Color3.fromRGB(229, 72, 77),
	BorderSizePixel = 0,
}, cauldron)
corner(liquid, 1000)

make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.7),
	Size = UDim2.fromScale(0.8, 0.14),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = MUTE,
	Text = "Нажимай!",
}, cauldron)

local subLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.8),
	Size = UDim2.fromScale(0.9, 0.06),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = MUTE,
	Text = "",
}, left)

-- Правая часть: список
local list = make("ScrollingFrame", {
	Position = UDim2.fromScale(0.43, 0.03),
	Size = UDim2.fromScale(0.56, 0.94),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 20) }, list)

-- На узком вертикальном экране котёл сверху, список снизу
local function applyLayout()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	if size.Y > size.X then
		left.Size = UDim2.fromScale(1, 0.42)
		cauldron.Size = UDim2.fromScale(0.34, 0.42)
		cauldron.Position = UDim2.fromScale(0.5, 0.62)
		list.Position = UDim2.fromScale(0.02, 0.44)
		list.Size = UDim2.fromScale(0.96, 0.55)
		subLabel.Position = UDim2.fromScale(0.5, 0.88)
	else
		left.Size = UDim2.fromScale(0.42, 1)
		cauldron.Size = UDim2.fromScale(0.8, 0.5)
		cauldron.Position = UDim2.fromScale(0.5, 0.52)
		list.Position = UDim2.fromScale(0.43, 0.03)
		list.Size = UDim2.fromScale(0.56, 0.94)
		subLabel.Position = UDim2.fromScale(0.5, 0.8)
	end
end
applyLayout()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
end

-- ===== Конструкторы карточек =====
local function makeLabel(parent: Instance, order: number, size: number, color: Color3): any
	return make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		LayoutOrder = order,
	}, parent)
end

local function makeHeader(text: string, order: number)
	local label = makeLabel(list, order, 18, TEXT)
	label.Text = text
	return label
end

local function makeCard(order: number)
	local card = make("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PANEL,
		BorderSizePixel = 0,
		LayoutOrder = order,
	}, list)
	corner(card, 14)
	stroke(card, LINE, 2)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, card)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	local title = makeLabel(card, 1, 16, TEXT)
	local desc = makeLabel(card, 2, 13, MUTE)
	return card, title, desc
end

local function makeButton(parent: Instance, order: number, scaleX: number?): any
	local button = make("TextButton", {
		Size = if scaleX then UDim2.new(scaleX, 0, 0, 40) else UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = GREEN,
		FontFace = FONT,
		TextScaled = true,
		TextColor3 = DARK,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
	}, parent)
	corner(button, 10)
	make("UITextSizeConstraint", { MaxTextSize = 15 }, button)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, button)
	make("UIScale", {}, button)
	button:SetAttribute("On", false)
	return button
end

local function setButton(button: any, text: string, enabled: boolean, color: Color3?)
	button.Text = text
	button:SetAttribute("On", enabled)
	button.BackgroundColor3 = if enabled then (color or GREEN) else GREY
	button.TextColor3 = if enabled then DARK else MUTE
end

local function onPress(button: any, fn: () -> ())
	button.MouseButton1Click:Connect(function()
		if button:GetAttribute("On") then
			bounce(button, 0.95)
			fn()
		end
	end)
end

-- ===== Окна =====
local function showModal(title: string, body: string, buttons: { { text: string, color: Color3?, fn: (() -> ())? } }): any
	local overlay = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 50,
	}, gui)

	local box = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.85, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PANEL,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, overlay)
	corner(box, 20)
	stroke(box, GOLD, 3)
	make("UISizeConstraint", { MaxSize = Vector2.new(380, 10000) }, box)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 16),
		PaddingBottom = UDim.new(0, 16),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	}, box)
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, box)
	make("UIScale", {}, box)

	local titleLabel = makeLabel(box, 1, 22, GOLD)
	titleLabel.Text = title
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.ZIndex = 52
	local bodyLabel = makeLabel(box, 2, 15, TEXT)
	bodyLabel.Text = body
	bodyLabel.TextXAlignment = Enum.TextXAlignment.Center
	bodyLabel.ZIndex = 52

	for index, def in buttons do
		local button = makeButton(box, 10 + index)
		button.ZIndex = 52
		setButton(button, def.text, true, def.color)
		button.MouseButton1Click:Connect(function()
			if def.fn then
				def.fn()
			end
			overlay:Destroy()
		end)
	end

	bounce(box, 0.8)
	return overlay
end

local function showToast(text: string)
	for _, child in gui:GetChildren() do
		if child.Name == "Toast" then
			child:Destroy()
		end
	end
	local toast = make("TextLabel", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -60),
		Size = UDim2.new(0.8, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = GREEN,
		FontFace = FONT,
		TextSize = 16,
		TextColor3 = DARK,
		TextWrapped = true,
		Text = text,
		ZIndex = 80,
	}, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 10000) }, toast)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, toast)
	corner(toast, 14)
	TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 20) }):Play()
	task.delay(3, function()
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

local function floatText(parent: any, text: string, atCenterOf: any?)
	local base = atCenterOf or parent
	local center = base.AbsolutePosition + base.AbsoluteSize / 2
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(center.X + rng:NextInteger(-50, 50), center.Y - 30),
		Size = UDim2.fromOffset(140, 40),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = 26,
		TextColor3 = GOLD,
		Text = text,
		ZIndex = 40,
	}, gui)
	local outline = make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0) }, label)
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, { Position = label.Position - UDim2.fromOffset(0, 80), TextTransparency = 1 }):Play()
	local fade = TweenService:Create(outline, info, { Transparency = 1 })
	fade.Completed:Connect(function()
		label:Destroy()
	end)
	fade:Play()
end

-- ===== Список: удалённая покупка =====
local remoteButton = makeButton(list, 1)
remoteButton.Visible = false
onPress(remoteButton, function()
	act("RemoteBuy")
end)

-- ===== Список: главный котёл =====
makeHeader("Твой котёл", 10)

local tapCard, tapTitle, tapDesc = makeCard(11)
local tapButton = makeButton(tapCard, 3)
onPress(tapButton, function()
	act("BuyTap")
end)

local autoCard, autoTitle, autoDesc = makeCard(12)
local autoButton = makeButton(autoCard, 3)
onPress(autoButton, function()
	act("BuyAuto")
end)

local spdCard, spdTitle, spdDesc = makeCard(13)
local spdButton = makeButton(spdCard, 3)
onPress(spdButton, function()
	act("BuySpeed")
end)

-- ===== Список: котлы с таймером =====
makeHeader("Котлы с таймером", 20)

local cards = {}
for i, c in Config.CAULDRONS do
	local card, title, desc = makeCard(20 + i)
	local color = Color3.fromHex(c.color)

	local barBack = make("Frame", {
		Size = UDim2.new(1, 0, 0, 10),
		BackgroundColor3 = Color3.fromRGB(18, 10, 40),
		BorderSizePixel = 0,
		LayoutOrder = 3,
	}, card)
	corner(barBack, 5)
	local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, barBack)
	corner(barFill, 5)

	local row = make("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 4 }, card)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local brewButton = makeButton(row, 1, 0.31)
	local hireButton = makeButton(row, 2, 0.31)
	local levelButton = makeButton(row, 3, 0.31)

	local buyButton = makeButton(card, 5)

	onPress(brewButton, function()
		act("Brew", i)
	end)
	onPress(hireButton, function()
		act("Hire", i)
	end)
	onPress(levelButton, function()
		act("LevelUp", i)
	end)
	onPress(buyButton, function()
		act("BuyCauldron", i)
	end)

	cards[i] = {
		card = card, title = title, desc = desc, barBack = barBack, barFill = barFill, row = row,
		brew = brewButton, hire = hireButton, level = levelButton, buy = buyButton, color = color,
	}
end

-- ===== Список: сбросы =====
makeHeader("Сбросы", 40)

local rebCard, rebTitle, rebDesc = makeCard(41)
local rebButton = makeButton(rebCard, 3)
local evoCard, evoTitle, evoDesc = makeCard(42)
local evoButton = makeButton(evoCard, 3)
local ascCard, ascTitle, ascDesc = makeCard(43)
local ascButton = makeButton(ascCard, 3)

-- ===== Список: склад =====
makeHeader("Доход без тебя", 50)
local storeCard, storeTitle, storeDesc = makeCard(51)
local storeButton = makeButton(storeCard, 3)
onPress(storeButton, function()
	act("BuyStore")
end)

-- ===== Список: отладка (только в Roblox Studio) =====
if RunService:IsStudio() then
	makeHeader("Для тестов (видно только в Studio)", 60)
	local _, dbgTitle, dbgDesc = makeCard(61)
	dbgTitle.Text = "Тестовые кнопки"
	dbgDesc.Text = "На настоящем сервере они не работают."
	local dbgCard = dbgTitle.Parent
	local coinsButton = makeButton(dbgCard, 3)
	setButton(coinsButton, "Дать доход за 10 минут", true, GREEN)
	onPress(coinsButton, function()
		act("DebugCoins")
	end)
	local invButton = makeButton(dbgCard, 4)
	setButton(invButton, "+50 инвесторов", true, GREEN)
	onPress(invButton, function()
		act("DebugInv")
	end)
end

-- ===== Состояние от сервера =====
local S: any = nil
local prevCs: any = nil

local function confirmReset(title: string, body: string, action: string)
	showModal(title, body, {
		{ text = "Да, сбросить", color = PINK, fn = function()
			act(action)
		end },
		{ text = "Отмена", color = nil, fn = nil },
	})
end

onPress(rebButton, function()
	local gain = Config.rebirthGain(S.run)
	local newMult = Config.permMult(S.inv + gain, S.evo, S.asc)
	confirmReset("Перерождение", string.format("Сбросятся монеты, котлы и улучшения.\nТы получишь инвесторов: %d.\nПостоянный доход станет ×%.2f.", gain, newMult), "Rebirth")
end)
onPress(evoButton, function()
	confirmReset("Эволюция", string.format("Сбросится всё, включая инвесторов.\nВзамен доход ×%d навсегда и откроются два новых, более дорогих котла.", Config.EVO_MULT), "Evolve")
end)
onPress(ascButton, function()
	confirmReset("Вознесение", string.format("Сбросится вообще всё, включая эволюции и инвесторов.\nВзамен постоянный множитель ×%s к доходу, и он копится.", tostring(Config.ASC_MULT)), "Ascend")
end)

local function render()
	if not S then
		return
	end

	coinLabel.Text = format(S.coins)
	incomeLabel.Text = formatDecimal(S.income) .. " в секунду, доход ×" .. (if S.mult >= 100 then format(S.mult) else string.format("%.2f", S.mult))
	eraLabel.Text = Config.ERA[S.evo + 1] .. (if S.asc > 0 then (", вознесений: " .. S.asc) else "")
	subLabel.Text = string.format("Красное зелье, %s за нажатие", format(S.tap * S.mult)) .. (if S.auto then string.format(", автоклик %s/сек", tostring(Config.SPD[S.spd])) else "")
	liquid.BackgroundColor3 = Color3.fromHSV((0.98 + S.evo * 0.12) % 1, 0.7, 0.95)

	-- Удалённая покупка
	local unlocked = S.rebirths >= 1 or S.evo >= 1 or S.asc >= 1
	remoteButton.Visible = unlocked
	setButton(remoteButton, "Удалённая покупка: купить всё доступное", true, GOLD)

	-- Сила нажатия
	tapTitle.Text = string.format("Сила нажатия: уровень %d из %d", S.tap, Config.MAX_TAP)
	if S.tap >= Config.MAX_TAP then
		tapDesc.Text = string.format("Максимум: %d за нажатие, твоё и автоклика.", S.tap)
		setButton(tapButton, "Максимум", false)
	else
		local cost = Config.TAP_COST[S.tap]
		tapDesc.Text = string.format("%d за нажатие, станет %d. Автоклик нажимает так же сильно.", S.tap, S.tap + 1)
		setButton(tapButton, format(cost) .. " монет", S.coins >= cost)
	end

	-- Автоклик
	autoTitle.Text = "Автоклик"
	autoDesc.Text = "Котёл нажимает сам с твоей силой нажатия."
	if S.auto then
		setButton(autoButton, "Куплено", false)
	else
		setButton(autoButton, format(Config.AUTO_COST) .. " монет", S.coins >= Config.AUTO_COST)
	end

	-- Скорость автоклика
	spdCard.Visible = S.auto
	spdTitle.Text = "Скорость автоклика"
	if S.spd >= #Config.SPD then
		spdDesc.Text = string.format("Максимум: %s раза в секунду.", tostring(Config.SPD[S.spd]))
		setButton(spdButton, "Максимум", false)
	else
		local cost = Config.SPD_COST[S.spd]
		spdDesc.Text = string.format("Сейчас %s в секунду, станет %s.", tostring(Config.SPD[S.spd]), tostring(Config.SPD[S.spd + 1]))
		setButton(spdButton, format(cost) .. " монет", S.coins >= cost)
	end

	-- Котлы с таймером
	for i, c in Config.CAULDRONS do
		local k = cards[i]
		local cs = S.cs[i]
		local m = S.mult
		k.card.Visible = c.era <= S.evo + 1
		k.title.Text = c.name

		if not cs.own then
			k.barBack.Visible = false
			k.row.Visible = false
			k.buy.Visible = true
			if c.era > S.evo then
				k.desc.Text = string.format("Откроется в эпоху: %s. Нужна эволюция.\nДаст %s монет за варку, %d зелий за %d сек.", Config.ERA[c.era + 1], format(Config.reward(i, 1) * m), Config.batch(i, 1), c.time)
				setButton(k.buy, "Закрыто", false)
			else
				k.desc.Text = string.format("%d зелий сразу за %d сек.\n%s по %s монет, всего %s за варку.", Config.batch(i, 1), c.time, c.potion, format(c.v * m), format(Config.reward(i, 1) * m))
				setButton(k.buy, "Купить за " .. format(c.cost), S.coins >= c.cost)
			end
		else
			k.barBack.Visible = true
			k.row.Visible = true
			k.buy.Visible = false
			local running = cs.be > 0
			k.desc.Text = string.format("%d зелий за %d сек, уровень %d.\n%s: +%s монет за варку.", Config.batch(i, cs.lvl), c.time, cs.lvl, c.potion, format(Config.reward(i, cs.lvl) * m))
			if cs.worker then
				setButton(k.brew, "Работает сам", false)
				setButton(k.hire, "Зельевар нанят", false)
			else
				setButton(k.brew, if running then "Варится…" else "Варить", not running, GOLD)
				setButton(k.hire, "Нанять " .. format(c.hire), S.coins >= c.hire)
			end
			if cs.lvl >= Config.MAX_LVL then
				setButton(k.level, "Максимум", false)
			else
				local cost = Config.lvlCost(i, cs.lvl)
				setButton(k.level, string.format("Ур. %d: %s", cs.lvl + 1, format(cost)), S.coins >= cost)
			end

			-- Вспышка при окончании варки
			if prevCs and prevCs[i] and prevCs[i].be > 0 and cs.bs ~= prevCs[i].bs then
				floatText(k.card, "+" .. format(Config.reward(i, cs.lvl) * m), k.card)
			end
		end
	end

	-- Перерождение
	local gain = Config.rebirthGain(S.run)
	rebTitle.Text = "Перерождение"
	rebDesc.Text = string.format(
		"Сбрасывает монеты, котлы и улучшения. Взамен ты получаешь инвесторов: каждый даёт +%d%% к доходу навсегда.\nСейчас их %d, доход ×%.2f.\nЗаработано за этот забег: %s. %s",
		Config.INV_BONUS * 100, S.inv, Config.permMult(S.inv, S.evo, S.asc), format(S.run),
		if S.run < Config.REB_MIN then ("Нужно хотя бы " .. format(Config.REB_MIN) .. ".") else string.format("Сейчас даст +%d. Вдвое больше будет, когда заработаешь ×4 (около %s): подожди, если не застрял.", gain, format(S.run * 4))
	)
	if S.run < Config.REB_MIN then
		setButton(rebButton, "Пока рано", false)
	else
		setButton(rebButton, string.format("Переродиться: +%d инвесторов", gain), true, PINK)
	end

	-- Эволюция
	evoTitle.Text = "Эволюция"
	if S.evo >= 3 then
		evoDesc.Text = "Все три эволюции пройдены. Остаётся вознесение."
		setButton(evoButton, "Пройдено", false)
	else
		local need = Config.EVO_REQ[S.evo + 1]
		evoDesc.Text = string.format(
			"Нужно %d инвесторов (у тебя %d). Сбрасывает всё, включая инвесторов, но даёт ×%d к доходу навсегда и открывает 2 новых, более дорогих котла.\nСейчас: %s, эволюций %d из 3.",
			need, S.inv, Config.EVO_MULT, Config.ERA[S.evo + 1], S.evo
		)
		if S.inv >= need then
			setButton(evoButton, "Эволюция: " .. Config.ERA[S.evo + 2], true, PINK)
		else
			setButton(evoButton, string.format("Нужно %d инвесторов", need), false)
		end
	end

	-- Вознесение
	ascTitle.Text = "Вознесение"
	ascDesc.Text = string.format(
		"Последний сброс. Нужны все три эволюции и %d инвесторов (у тебя %d, эволюций %d из 3). Сбрасывает вообще всё, но даёт ×%s навсегда. Вознесений: %d.",
		Config.ASC_REQ, S.inv, S.evo, tostring(Config.ASC_MULT), S.asc
	)
	if S.evo >= 3 and S.inv >= Config.ASC_REQ then
		setButton(ascButton, "Вознестись", true, PINK)
	else
		setButton(ascButton, "Пока недоступно", false)
	end

	-- Склад
	storeTitle.Text = "Склад: доход без тебя до " .. Config.STORE_NAME[S.store]
	if S.store >= #Config.STORE_CAP then
		storeDesc.Text = "Максимум. Автоклик и зельевары работают, пока тебя нет."
		setButton(storeButton, "Максимум", false)
	else
		local cost = Config.STORE_COST[S.store]
		storeDesc.Text = string.format("Станет %s. Доход без тебя копится только на склад.", Config.STORE_NAME[S.store + 1])
		setButton(storeButton, format(cost) .. " монет", S.coins >= cost)
	end

	prevCs = S.cs
end

snapshotRemote.OnClientEvent:Connect(function(snapshot)
	S = snapshot
	render()
end)

-- ===== Нажатие на котёл =====
cauldron.MouseButton1Click:Connect(function()
	act("Click")
	bounce(cauldron, 0.92)
	local value = if S then S.tap * S.mult else 1
	floatText(gui, "+" .. format(value), cauldron)
end)

-- ===== События: мешок денег, звонок, космический ветер =====
local banner = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.005),
	Size = UDim2.new(0.8, 0, 0, 30),
	BackgroundColor3 = Color3.fromRGB(120, 60, 220),
	FontFace = FONT,
	TextSize = 15,
	TextColor3 = TEXT,
	Text = "",
	Visible = false,
	ZIndex = 30,
}, gui)
corner(banner, 10)

local bagButton = make("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(70, 70),
	BackgroundColor3 = GOLD,
	FontFace = FONT,
	TextSize = 36,
	TextColor3 = Color3.fromRGB(122, 84, 0),
	Text = "$",
	Visible = false,
	AutoButtonColor = false,
	ZIndex = 30,
}, gui)
corner(bagButton, 1000)
stroke(bagButton, Color3.fromRGB(255, 243, 176), 4)
make("UIScale", {}, bagButton)
local bagUntil = 0
TweenService:Create(bagButton, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 12 }):Play()

bagButton.MouseButton1Click:Connect(function()
	act("CollectBag")
	bagButton.Visible = false
	bagUntil = 0
end)

local phoneButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -14),
	Size = UDim2.fromOffset(120, 56),
	BackgroundColor3 = GREEN,
	FontFace = FONT,
	TextSize = 18,
	TextColor3 = DARK,
	Text = "Звонок!",
	Visible = false,
	AutoButtonColor = false,
	ZIndex = 30,
}, gui)
corner(phoneButton, 16)
make("UIScale", {}, phoneButton)
local phoneUntil = 0
TweenService:Create(phoneButton, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()

phoneButton.MouseButton1Click:Connect(function()
	act("OpenOrder")
	phoneButton.Visible = false
	phoneUntil = 0
end)

RunService.RenderStepped:Connect(function()
	local t = workspace:GetServerTimeNow()

	if S then
		-- Космический ветер
		if t < S.weatherUntil then
			banner.Visible = true
			banner.Text = string.format("Космический ветер: доход ×%s, ещё %d сек", tostring(Config.WEATHER_MULT), math.ceil(S.weatherUntil - t))
		else
			banner.Visible = false
		end

		-- Полоски варки
		for i, k in cards do
			local cs = S.cs[i]
			if cs.own and cs.be > cs.bs and cs.bs > 0 then
				k.barFill.Size = UDim2.fromScale(math.clamp((t - cs.bs) / (cs.be - cs.bs), 0, 1), 1)
			else
				k.barFill.Size = UDim2.fromScale(0, 1)
			end
		end
	end

	if bagButton.Visible and t > bagUntil then
		bagButton.Visible = false
	end
	if phoneButton.Visible and t > phoneUntil then
		phoneButton.Visible = false
	end
end)

-- ===== Заказ инопланетянина =====
local orderModal: any = nil
local function closeOrderModal()
	if orderModal then
		orderModal:Destroy()
		orderModal = nil
	end
end

local function showOrder(data)
	closeOrderModal()
	local raiseText = "Поднять цену на 25% (без риска)"
	if data.raises > 0 then
		raiseText = string.format("Поднять цену на 25%% (риск %d%%)", math.floor(data.risk * 100 + 0.5))
	end
	orderModal = showModal(
		"Заказ от инопланетянина",
		string.format("«Срочно нужно %d зелий! Плачу %s монет.»\nМожно поднять цену, но если давить слишком сильно, он развернётся и улетит.", data.N, format(data.offer)),
		{
			{ text = "Принять " .. format(data.offer) .. " монет", color = GOLD, fn = function()
				act("OrderAccept")
			end },
			{ text = raiseText, color = GREEN, fn = function()
				act("OrderRaise")
			end },
			{ text = "Отказать", color = PINK, fn = function()
				act("OrderDecline")
			end },
		}
	)
end

-- ===== Сообщения от сервера =====
notifyRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "toast" then
		showToast(tostring(data))
	elseif kind == "bag" then
		bagUntil = data.untilT
		bagButton.Position = UDim2.fromScale(0.1 + rng:NextNumber() * 0.8, 0.2 + rng:NextNumber() * 0.5)
		bagButton.Visible = true
		bounce(bagButton, 0.3)
	elseif kind == "bagDone" then
		showToast("Мешок денег: +" .. format(data.amount))
	elseif kind == "phone" then
		phoneUntil = data.untilT
		phoneButton.Visible = true
		bounce(phoneButton, 0.3)
	elseif kind == "phoneEnd" then
		phoneButton.Visible = false
	elseif kind == "order" then
		showOrder(data)
	elseif kind == "orderEnd" then
		closeOrderModal()
		if data.result == "accepted" then
			showToast("Сделка! +" .. format(data.amount) .. " монет")
		elseif data.result == "left" then
			showToast("Инопланетянин обиделся и улетел")
		end
	elseif kind == "offline" then
		local text = string.format("Тебя не было %d мин. Котлы и автоклик заработали %s монет.", math.floor(data.away / 60), format(data.gain))
		if data.away > data.cap then
			text ..= string.format("\nСклад вмещает только %s, остальное пропало. Его можно расширить.", data.capName)
		end
		showModal("Пока тебя не было", text, { { text = "Забрать", color = GOLD, fn = nil } })
	end
end)

-- Всё готово, просим у сервера первое состояние.
-- Сервер может ещё грузить сохранение, поэтому спрашиваем, пока не ответит.
task.spawn(function()
	while not S do
		act("Ready")
		task.wait(1)
	end
end)

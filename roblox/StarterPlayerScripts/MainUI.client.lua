-- LocalScript "MainUI" -> StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local clickEvent = remotes:WaitForChild("Click")
local buyTapEvent = remotes:WaitForChild("BuyTap")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local GREEN = Color3.fromRGB(88, 227, 164)
local GREY = Color3.fromRGB(70, 60, 110)
local rng = Random.new()

-- Короткая запись больших чисел: 12500 -> 12.5K
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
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

local function make(className: string, props: { [string]: any }, parent: Instance?)
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

-- ===== Интерфейс =====
local gui = make("ScreenGui", {
	Name = "MainGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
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

local coinLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.04),
	Size = UDim2.fromScale(0.8, 0.08),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(255, 200, 61),
	Text = "0",
}, gui)

local cauldron = make("TextButton", {
	Name = "Cauldron",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(40, 34, 72),
	Text = "",
	AutoButtonColor = false,
}, gui)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, cauldron)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, cauldron)
make("UIStroke", { Color = Color3.fromRGB(127, 112, 204), Thickness = 5 }, cauldron)
local cauldronScale = make("UIScale", {}, cauldron)

local liquid = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.3),
	Size = UDim2.fromScale(0.7, 0.18),
	BackgroundColor3 = Color3.fromRGB(229, 72, 77),
	BorderSizePixel = 0,
}, cauldron)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, liquid)

make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.7),
	Size = UDim2.fromScale(0.8, 0.14),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(167, 155, 208),
	Text = "Нажимай!",
}, cauldron)

local upgrade = make("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.96),
	Size = UDim2.fromScale(0.9, 0.14),
	BackgroundColor3 = GREEN,
	FontFace = FONT,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(5, 45, 29),
	Text = "",
	AutoButtonColor = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, upgrade)
make("UITextSizeConstraint", { MaxTextSize = 28 }, upgrade)
local upgradeScale = make("UIScale", {}, upgrade)

-- ===== Эффекты =====
local function bounce(scaleObject: UIScale, from: number)
	scaleObject.Scale = from
	TweenService:Create(
		scaleObject,
		TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

local function floatText(text: string)
	local center = cauldron.AbsolutePosition + cauldron.AbsoluteSize / 2
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(center.X + rng:NextInteger(-60, 60), center.Y - 40),
		Size = UDim2.fromOffset(120, 40),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = 30,
		TextColor3 = Color3.fromRGB(255, 200, 61),
		Text = text,
		ZIndex = 5,
	}, gui)
	local stroke = make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0) }, label)

	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, {
		Position = label.Position - UDim2.fromOffset(0, 90),
		TextTransparency = 1,
	}):Play()
	local fade = TweenService:Create(stroke, info, { Transparency = 1 })
	fade.Completed:Connect(function()
		label:Destroy()
	end)
	fade:Play()
end

-- ===== Обновление цифр =====
local function refresh()
	local coins = player:GetAttribute("Coins") or 0
	local tap = player:GetAttribute("Tap") or 1

	coinLabel.Text = format(coins)

	if tap >= Config.MAX_TAP then
		upgrade.Text = string.format("Сила нажатия: максимум (%d)", tap)
		upgrade.BackgroundColor3 = GREY
	else
		local cost = Config.TAP_COST[tap]
		upgrade.Text = string.format("Сила нажатия %d → %d\nЦена: %s", tap, tap + 1, format(cost))
		upgrade.BackgroundColor3 = if coins >= cost then GREEN else GREY
	end
end

player:GetAttributeChangedSignal("Coins"):Connect(refresh)
player:GetAttributeChangedSignal("Tap"):Connect(refresh)
refresh()

-- ===== Действия игрока =====
cauldron.MouseButton1Click:Connect(function()
	clickEvent:FireServer()
	bounce(cauldronScale, 0.92)
	floatText("+" .. format(player:GetAttribute("Tap") or 1))
end)

upgrade.MouseButton1Click:Connect(function()
	buyTapEvent:FireServer()
	bounce(upgradeScale, 0.95)
end)

-- Script "GameService" -> ServerScriptService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

-- Каналы связи между клиентом и сервером
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local clickEvent = Instance.new("RemoteEvent")
clickEvent.Name = "Click"
clickEvent.Parent = remotes

local buyTapEvent = Instance.new("RemoteEvent")
buyTapEvent.Name = "BuyTap"
buyTapEvent.Parent = remotes

-- Данные для защиты от спама
local buckets = {} -- [Player] = { tokens, last }
local lastBuy = {} -- [Player] = время последней покупки

local function setupPlayer(player: Player)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Tap", 1)
	buckets[player] = {
		tokens = Config.MAX_CLICKS_PER_SECOND,
		last = os.clock(),
	}
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do
	setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
	lastBuy[player] = nil
end)

-- Нажатие на котёл
clickEvent.OnServerEvent:Connect(function(player)
	local bucket = buckets[player]
	if not bucket then
		return
	end

	-- Ограничение скорости: «ведро с токенами»
	local now = os.clock()
	local max = Config.MAX_CLICKS_PER_SECOND
	bucket.tokens = math.min(max, bucket.tokens + (now - bucket.last) * max)
	bucket.last = now
	if bucket.tokens < 1 then
		return -- слишком быстро, нажатие игнорируем
	end
	bucket.tokens -= 1

	local tap = player:GetAttribute("Tap")
	local coins = player:GetAttribute("Coins")
	if typeof(tap) ~= "number" or typeof(coins) ~= "number" then
		return
	end
	player:SetAttribute("Coins", coins + tap)
end)

-- Покупка силы нажатия
buyTapEvent.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if lastBuy[player] and now - lastBuy[player] < 0.15 then
		return
	end
	lastBuy[player] = now

	local tap = player:GetAttribute("Tap")
	local coins = player:GetAttribute("Coins")
	if typeof(tap) ~= "number" or typeof(coins) ~= "number" then
		return
	end
	if tap >= Config.MAX_TAP then
		return
	end

	local cost = Config.TAP_COST[tap]
	if coins < cost then
		return
	end

	player:SetAttribute("Coins", coins - cost)
	player:SetAttribute("Tap", tap + 1)
end)

-- ModuleScript "PlayerData" -> ServerScriptService
-- Загрузка и сохранение прогресса игрока (DataStore).

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local store = DataStoreService:GetDataStore("AlchemyTycoonV1")

local PlayerData = {}

function PlayerData.newCauldrons()
	local list = {}
	for i = 1, #Config.CAULDRONS do
		list[i] = { own = false, lvl = 1, worker = false }
	end
	return list
end

function PlayerData.defaultState()
	return {
		coins = 0,
		run = 0, -- заработано за текущий забег
		tap = 1,
		auto = false,
		spd = 1,
		cs = PlayerData.newCauldrons(),
		inv = 0,
		rebirths = 0,
		evo = 0,
		asc = 0,
		store = 1,
		lastSeen = 0,
	}
end

local function num(value: any, default: number, lo: number, hi: number): number
	if typeof(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(value, lo, hi)
end

-- Проверяет данные из DataStore и подставляет значения по умолчанию
function PlayerData.sanitize(saved: any)
	local state = PlayerData.defaultState()
	if typeof(saved) ~= "table" then
		return state
	end

	local big = 1e300
	state.coins = num(saved.coins, 0, 0, big)
	state.run = num(saved.run, 0, 0, big)
	state.tap = math.floor(num(saved.tap, 1, 1, Config.MAX_TAP_SAVE))
	state.auto = saved.auto == true
	state.spd = math.floor(num(saved.spd, 1, 1, #Config.SPD))
	state.inv = math.floor(num(saved.inv, 0, 0, big))
	state.rebirths = math.floor(num(saved.rebirths, 0, 0, big))
	state.evo = math.floor(num(saved.evo, 0, 0, 3))
	state.asc = math.floor(num(saved.asc, 0, 0, 1000))
	state.store = math.floor(num(saved.store, 1, 1, #Config.STORE_CAP))
	state.lastSeen = num(saved.lastSeen, 0, 0, big)

	if typeof(saved.cs) == "table" then
		for i = 1, #Config.CAULDRONS do
			local c = saved.cs[i]
			if typeof(c) == "table" then
				state.cs[i].own = c.own == true
				state.cs[i].lvl = math.floor(num(c.lvl, 1, 1, Config.MAX_LVL))
				state.cs[i].worker = c.worker == true and c.own == true
			end
		end
	end
	return state
end

-- Возвращает (состояние, можно ли сохранять). nil, если загрузить не вышло.
function PlayerData.load(player: Player)
	local key = "player_" .. player.UserId
	local ok, data
	for attempt = 1, 3 do
		ok, data = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			break
		end
		warn("[PlayerData] не удалось загрузить данные:", data)
		task.wait(attempt)
	end

	if not ok then
		if RunService:IsStudio() then
			warn("[PlayerData] В Studio DataStore недоступен. Включи Game Settings > Security > Enable Studio Access to API Services. Пока играем без сохранения.")
			return PlayerData.defaultState(), false
		end
		return nil, false
	end
	return PlayerData.sanitize(data), true
end

function PlayerData.save(userId: number, state): boolean
	local copy = table.clone(state)
	copy.lastSeen = os.time()
	copy.cs = {}
	for i, c in state.cs do
		copy.cs[i] = { own = c.own, lvl = c.lvl, worker = c.worker }
	end

	local key = "player_" .. userId
	local ok, err = pcall(function()
		store:UpdateAsync(key, function()
			return copy
		end)
	end)
	if not ok then
		warn("[PlayerData] не удалось сохранить:", err)
	end
	return ok
end

return PlayerData

-- Script "GameService" -> ServerScriptService
-- Вся игровая логика. Клиенту доверять нельзя: он только просит о действиях,
-- а сервер сам проверяет цены, условия и считает деньги.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

-- ===== Каналы связи =====
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function newRemote(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local actionRemote = newRemote("Action") -- клиент -> сервер: "хочу сделать"
local snapshotRemote = newRemote("Snapshot") -- сервер -> клиент: полное состояние
local notifyRemote = newRemote("Notify") -- сервер -> клиент: события и сообщения

-- ===== Общие переменные =====
local rng = Random.new()
local sessions = {} -- [Player] = сессия игрока
local weatherUntil = 0 -- космический ветер, общий для всего сервера
local nextWeather = workspace:GetServerTimeNow() + 150
local weatherWasOn = false

local function now(): number
	return workspace:GetServerTimeNow()
end

local function notify(player: Player, kind: string, data: any?)
	notifyRemote:FireClient(player, kind, data)
end

-- ===== Расчёты =====
local function multiplier(state): number
	local m = Config.permMult(state.inv, state.evo, state.asc)
	if now() < weatherUntil then
		m *= Config.WEATHER_MULT
	end
	return m
end

-- Доход в секунду без множителей
local function incomeBase(state): number
	local total = 0
	if state.auto then
		total += Config.SPD[state.spd] * state.tap
	end
	for i, c in state.cs do
		if c.own and c.worker then
			total += Config.reward(i, c.lvl) / Config.CAULDRONS[i].time
		end
	end
	return total
end

local function addCoins(s, amount: number)
	s.state.coins += amount
	s.state.run += amount
	s.dirty = true
end

local function validIndex(i: any): boolean
	return typeof(i) == "number" and i % 1 == 0 and i >= 1 and i <= #Config.CAULDRONS
end

-- ===== Варка =====
local function startBrew(s, i: number)
	local cs = s.state.cs[i]
	if not cs.own or s.brew[i] then
		return
	end
	local t = now()
	s.brew[i] = { start = t, finish = t + Config.CAULDRONS[i].time }
	s.dirty = true
end

local function finishBrews(s)
	local t = now()
	for i = 1, #Config.CAULDRONS do
		local b = s.brew[i]
		if b and t >= b.finish then
			s.brew[i] = nil
			local cs = s.state.cs[i]
			addCoins(s, Config.reward(i, cs.lvl) * multiplier(s.state))
			if cs.worker then
				startBrew(s, i)
			end
		end
	end
end

-- ===== Покупки (каждая возвращает true, если куплено) =====
local function buyTap(s): boolean
	local st = s.state
	if st.tap >= Config.MAX_TAP then
		return false
	end
	local cost = Config.TAP_COST[st.tap]
	if st.coins < cost then
		return false
	end
	st.coins -= cost
	st.tap += 1
	return true
end

local function buyAuto(s): boolean
	local st = s.state
	if st.auto or st.coins < Config.AUTO_COST then
		return false
	end
	st.coins -= Config.AUTO_COST
	st.auto = true
	return true
end

local function buySpeed(s): boolean
	local st = s.state
	if not st.auto or st.spd >= #Config.SPD then
		return false
	end
	local cost = Config.SPD_COST[st.spd]
	if st.coins < cost then
		return false
	end
	st.coins -= cost
	st.spd += 1
	return true
end

local function buyStore(s): boolean
	local st = s.state
	if st.store >= #Config.STORE_CAP then
		return false
	end
	local cost = Config.STORE_COST[st.store]
	if st.coins < cost then
		return false
	end
	st.coins -= cost
	st.store += 1
	return true
end

local function buyCauldron(s, i: number): boolean
	local st = s.state
	local c = Config.CAULDRONS[i]
	local cs = st.cs[i]
	if cs.own or c.era > st.evo or st.coins < c.cost then
		return false
	end
	st.coins -= c.cost
	cs.own = true
	return true
end

local function hireWorker(s, i: number): boolean
	local st = s.state
	local c = Config.CAULDRONS[i]
	local cs = st.cs[i]
	if not cs.own or cs.worker or st.coins < c.hire then
		return false
	end
	st.coins -= c.hire
	cs.worker = true
	startBrew(s, i)
	return true
end

local function levelUp(s, i: number): boolean
	local st = s.state
	local cs = st.cs[i]
	if not cs.own or cs.lvl >= Config.MAX_LVL then
		return false
	end
	local cost = Config.lvlCost(i, cs.lvl)
	if st.coins < cost then
		return false
	end
	st.coins -= cost
	cs.lvl += 1
	return true
end

-- Удалённая покупка: покупает всё доступное, начиная с самого дешёвого
local function remoteBuy(s): number
	local st = s.state
	local bought = 0
	for _ = 1, 300 do
		local options = {}
		local function add(cost: number, fn: () -> boolean)
			table.insert(options, { cost = cost, fn = fn })
		end

		if st.tap < Config.MAX_TAP then
			add(Config.TAP_COST[st.tap], function()
				return buyTap(s)
			end)
		end
		if not st.auto then
			add(Config.AUTO_COST, function()
				return buyAuto(s)
			end)
		elseif st.spd < #Config.SPD then
			add(Config.SPD_COST[st.spd], function()
				return buySpeed(s)
			end)
		end
		if st.store < #Config.STORE_CAP then
			add(Config.STORE_COST[st.store], function()
				return buyStore(s)
			end)
		end
		for i, c in Config.CAULDRONS do
			local cs = st.cs[i]
			if c.era <= st.evo then
				if not cs.own then
					add(c.cost, function()
						return buyCauldron(s, i)
					end)
				else
					if not cs.worker then
						add(c.hire, function()
							return hireWorker(s, i)
						end)
					end
					if cs.lvl < Config.MAX_LVL then
						add(Config.lvlCost(i, cs.lvl), function()
							return levelUp(s, i)
						end)
					end
				end
			end
		end

		table.sort(options, function(a, b)
			return a.cost < b.cost
		end)

		local didBuy = false
		for _, option in options do
			if option.cost <= st.coins then
				didBuy = option.fn()
				break
			end
		end
		if not didBuy then
			break
		end
		bought += 1
	end
	return bought
end

-- ===== Сбросы =====
local function resetRun(s)
	local st = s.state
	st.coins = 0
	st.run = 0
	st.tap = 1
	st.auto = false
	st.spd = 1
	st.cs = PlayerData.newCauldrons()
	s.brew = {}
	s.autoAcc = 0
end

local function rebirth(s): boolean
	local st = s.state
	if st.run < Config.REB_MIN then
		return false
	end
	local gain = Config.rebirthGain(st.run)
	st.inv += gain
	st.rebirths += 1
	resetRun(s)
	notify(s.player, "toast", string.format("Перерождение! Получено инвесторов: %d", gain))
	return true
end

local function evolve(s): boolean
	local st = s.state
	if st.evo >= 3 or st.inv < Config.EVO_REQ[st.evo + 1] then
		return false
	end
	st.evo += 1
	st.inv = 0
	resetRun(s)
	notify(s.player, "toast", "Эволюция! " .. Config.ERA[st.evo + 1])
	return true
end

local function ascend(s): boolean
	local st = s.state
	if st.evo < 3 or st.inv < Config.ASC_REQ then
		return false
	end
	st.asc += 1
	st.evo = 0
	st.inv = 0
	st.rebirths = 0
	resetRun(s)
	notify(s.player, "toast", "Вознесение!")
	return true
end

-- ===== Снимок состояния для клиента =====
local function snapshot(s)
	local st = s.state
	local cs = {}
	for i, c in st.cs do
		local b = s.brew[i]
		cs[i] = {
			own = c.own,
			lvl = c.lvl,
			worker = c.worker,
			bs = if b then b.start else 0,
			be = if b then b.finish else 0,
		}
	end
	local m = multiplier(st)
	return {
		coins = st.coins,
		run = st.run,
		tap = st.tap,
		auto = st.auto,
		spd = st.spd,
		cs = cs,
		inv = st.inv,
		rebirths = st.rebirths,
		evo = st.evo,
		asc = st.asc,
		store = st.store,
		income = incomeBase(st) * m,
		mult = m,
		weatherUntil = weatherUntil,
	}
end

-- ===== События: мешок денег и заказ инопланетянина =====
local function tickEvents(s, t: number)
	-- Мешок с деньгами
	if s.bagUntil then
		if t > s.bagUntil then
			s.bagUntil = nil
			s.nextBag = t + rng:NextNumber(30, 70)
		end
	elseif t >= s.nextBag then
		s.bagUntil = t + 12
		notify(s.player, "bag", { untilT = s.bagUntil })
	end

	-- Телефон
	if s.phoneUntil then
		if t > s.phoneUntil then
			s.phoneUntil = nil
			s.nextPhone = t + rng:NextNumber(60, 120)
			notify(s.player, "phoneEnd")
		end
	elseif not s.order and t >= s.nextPhone then
		s.phoneUntil = t + 25
		notify(s.player, "phone", { untilT = s.phoneUntil })
	end
end

local function sendOrder(s)
	local o = s.order
	notify(s.player, "order", { N = o.N, offer = o.offer, raises = o.raises, risk = 0.15 * o.raises })
end

local function finishOrder(s, result: string, amount: number?)
	s.order = nil
	s.nextPhone = now() + rng:NextNumber(70, 130)
	notify(s.player, "orderEnd", { result = result, amount = amount })
end

-- ===== Обработка действий игрока =====
local handlers = {}

handlers.BuyTap = function(s)
	return buyTap(s)
end
handlers.BuyAuto = function(s)
	return buyAuto(s)
end
handlers.BuySpeed = function(s)
	return buySpeed(s)
end
handlers.BuyStore = function(s)
	return buyStore(s)
end
handlers.BuyCauldron = function(s, i)
	return validIndex(i) and buyCauldron(s, i)
end
handlers.Hire = function(s, i)
	return validIndex(i) and hireWorker(s, i)
end
handlers.LevelUp = function(s, i)
	return validIndex(i) and levelUp(s, i)
end
handlers.Brew = function(s, i)
	if validIndex(i) and not s.state.cs[i].worker then
		startBrew(s, i)
		return true
	end
	return false
end
handlers.RemoteBuy = function(s)
	local st = s.state
	if st.rebirths < 1 and st.evo < 1 and st.asc < 1 then
		return false -- сила открывается после первого перерождения
	end
	local n = remoteBuy(s)
	notify(s.player, "toast", if n > 0 then ("Куплено улучшений: " .. n) else "Пока не хватает монет")
	return n > 0
end
handlers.Rebirth = function(s)
	return rebirth(s)
end
handlers.Evolve = function(s)
	return evolve(s)
end
handlers.Ascend = function(s)
	return ascend(s)
end

handlers.CollectBag = function(s)
	local t = now()
	if not s.bagUntil or t > s.bagUntil then
		return false
	end
	local st = s.state
	local gain = math.max(incomeBase(st) * multiplier(st) * 45, 50 * Config.permMult(st.inv, st.evo, st.asc))
	s.bagUntil = nil
	s.nextBag = t + rng:NextNumber(40, 90)
	addCoins(s, gain)
	notify(s.player, "bagDone", { amount = gain })
	return true
end

handlers.OpenOrder = function(s)
	local t = now()
	if s.order or not s.phoneUntil or t > s.phoneUntil then
		return false
	end
	local st = s.state
	local base = math.max(incomeBase(st) * multiplier(st) * 70, 60 * Config.permMult(st.inv, st.evo, st.asc))
	s.phoneUntil = nil
	s.order = {
		N = rng:NextInteger(20, 80),
		offer = math.floor(base * rng:NextNumber(0.5, 1) + 0.5),
		raises = 0,
	}
	sendOrder(s)
	return true
end

handlers.OrderAccept = function(s)
	if not s.order then
		return false
	end
	local amount = s.order.offer
	addCoins(s, amount)
	finishOrder(s, "accepted", amount)
	return true
end

handlers.OrderRaise = function(s)
	local o = s.order
	if not o then
		return false
	end
	local risk = 0.15 * o.raises -- первое поднятие безопасное
	if rng:NextNumber() < risk then
		finishOrder(s, "left")
	else
		o.raises += 1
		o.offer = math.floor(o.offer * 1.25 + 0.5)
		sendOrder(s)
	end
	return true
end

handlers.OrderDecline = function(s)
	if not s.order then
		return false
	end
	finishOrder(s, "declined")
	return true
end

-- Только в Roblox Studio, для проверки. На настоящих серверах не работает.
handlers.DebugCoins = function(s)
	if not RunService:IsStudio() then
		return false
	end
	local st = s.state
	addCoins(s, math.max(incomeBase(st) * multiplier(st) * 600, 1000 * Config.permMult(st.inv, st.evo, st.asc)))
	return true
end
handlers.DebugInv = function(s)
	if not RunService:IsStudio() then
		return false
	end
	s.state.inv += 50
	return true
end

local function takeToken(s, key: string, perSecond: number): boolean
	local tokens, last = key .. "Tokens", key .. "Last"
	local t = os.clock()
	s[tokens] = math.min(perSecond, s[tokens] + (t - s[last]) * perSecond)
	s[last] = t
	if s[tokens] < 1 then
		return false
	end
	s[tokens] -= 1
	return true
end

actionRemote.OnServerEvent:Connect(function(player: Player, name: any, arg: any)
	local s = sessions[player]
	if not s or typeof(name) ~= "string" then
		return
	end

	if name == "Ready" then
		s.ready = true
		s.dirty = true
		snapshotRemote:FireClient(player, snapshot(s))
		if s.pendingOffline then
			notify(player, "offline", s.pendingOffline)
			s.pendingOffline = nil
		end
		return
	end

	if name == "Click" then
		if not takeToken(s, "click", Config.CLICKS_PER_SECOND) then
			return -- слишком быстро, нажатие игнорируем
		end
		local st = s.state
		addCoins(s, st.tap * multiplier(st))
		return
	end

	if not takeToken(s, "act", Config.ACTIONS_PER_SECOND) then
		return
	end
	local handler = handlers[name]
	if handler and handler(s, arg) then
		s.dirty = true
	end
end)

-- ===== Игроки =====
local function onPlayerAdded(player: Player)
	local state, canSave = PlayerData.load(player)
	if not state then
		player:Kick("Не удалось загрузить сохранение. Зайди в игру ещё раз.")
		return
	end
	if not player.Parent then
		return -- игрок уже вышел
	end

	local t = now()
	local s = {
		player = player,
		state = state,
		canSave = canSave,
		ready = false,
		dirty = true,
		brew = {},
		autoAcc = 0,
		clickTokens = Config.CLICKS_PER_SECOND,
		clickLast = os.clock(),
		actTokens = Config.ACTIONS_PER_SECOND,
		actLast = os.clock(),
		nextBag = t + 20,
		nextPhone = t + 45,
	}
	sessions[player] = s

	-- Доход, пока игрока не было
	local away = os.time() - state.lastSeen
	if state.lastSeen > 0 and away > 60 then
		local perSecond = incomeBase(state) * Config.permMult(state.inv, state.evo, state.asc)
		local cap = Config.STORE_CAP[state.store]
		local gain = perSecond * math.min(away, cap)
		if gain > 0 then
			addCoins(s, gain)
			s.pendingOffline = { gain = gain, away = away, cap = cap, capName = Config.STORE_NAME[state.store] }
		end
	end

	for i, c in state.cs do
		if c.own and c.worker then
			startBrew(s, i)
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	sessions[player] = nil
	if s and s.canSave then
		PlayerData.save(player.UserId, s.state)
	end
end)

-- Автосохранение раз в минуту
task.spawn(function()
	while true do
		task.wait(60)
		for _, s in sessions do
			if s.canSave then
				task.spawn(PlayerData.save, s.player.UserId, s.state)
			end
		end
	end
end)

game:BindToClose(function()
	for _, s in sessions do
		if s.canSave then
			task.spawn(PlayerData.save, s.player.UserId, s.state)
		end
	end
	task.wait(3)
end)

-- ===== Главный цикл: 10 раз в секунду =====
local accumulator = 0
RunService.Heartbeat:Connect(function(dt: number)
	accumulator += dt
	if accumulator < 0.1 then
		return
	end
	local step = accumulator
	accumulator = 0
	local t = now()

	-- Космический ветер (когда он начинается или кончается, доход меняется)
	if t >= nextWeather and t > weatherUntil then
		weatherUntil = t + 30
		nextWeather = t + rng:NextNumber(180, 300)
	end
	local weatherNow = t < weatherUntil
	local weatherChanged = weatherNow ~= weatherWasOn
	weatherWasOn = weatherNow

	for _, s in sessions do
		local st = s.state

		-- Автоклик
		if st.auto then
			s.autoAcc += step * Config.SPD[st.spd]
			local n = math.floor(s.autoAcc)
			if n > 0 then
				s.autoAcc -= n
				addCoins(s, n * st.tap * multiplier(st))
			end
		end

		finishBrews(s)
		tickEvents(s, t)

		if weatherChanged then
			s.dirty = true
		end
		if s.ready and s.dirty then
			s.dirty = false
			snapshotRemote:FireClient(s.player, snapshot(s))
		end
	end
end)

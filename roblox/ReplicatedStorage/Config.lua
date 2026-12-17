-- ModuleScript "Config" -> ReplicatedStorage
-- Все цифры игры в одном месте. Его читают и сервер, и клиент.

local Config = {}

-- Округляет цены до красивых чисел
local function nice(x: number): number
	local step
	if x < 100 then
		step = 5
	elseif x < 1000 then
		step = 10
	elseif x < 10000 then
		step = 50
	else
		step = 500
	end
	return math.max(step, math.floor(x / step + 0.5) * step)
end

-- ===== Главный котёл =====
-- Сила нажатия растёт без предела. Цена перехода с уровня lvl на lvl+1.
Config.MAX_TAP_SAVE = 1000000 -- только защита от битых данных, до него не дойти
function Config.tapCost(lvl: number): number
	return nice(20 * lvl * 1.25 ^ (lvl - 1))
end

Config.AUTO_COST = 300
Config.SPD = { 1, 1.25, 1.5, 2 } -- нажатий в секунду у автоклика
Config.SPD_COST = {}
for i = 2, #Config.SPD do
	Config.SPD_COST[i - 1] = nice((Config.SPD[i] - Config.SPD[i - 1]) * 8 * 100 * 1.3 ^ (i - 2))
end

-- ===== Склад для дохода без игрока =====
Config.STORE_CAP = { 600, 1800, 3600, 7200, 14400 } -- секунды
Config.STORE_NAME = { "10 минут", "30 минут", "1 час", "2 часа", "4 часа" }
Config.STORE_COST = { 300, 4000, 50000, 600000 }

-- ===== Котлы с таймером =====
-- era: в какую эпоху (число эволюций) котёл открывается
Config.MAX_LVL = 10
Config.CAULDRONS = {
	{ name = "Зелёный котёл", potion = "Зелёное зелье", v = 3, color = "3DDC84", era = 0, batch = 40, time = 5, cost = 2500, hire = 3500 },
	{ name = "Синий котёл", potion = "Синее зелье", v = 8, color = "3E8BFF", era = 0, batch = 60, time = 8, cost = 12000, hire = 16000 },
	{ name = "Фиолетовый котёл", potion = "Фиолетовое зелье", v = 22, color = "B266FF", era = 0, batch = 80, time = 12, cost = 60000, hire = 80000 },
	{ name = "Золотой котёл", potion = "Золотое зелье", v = 70, color = "FFC83D", era = 0, batch = 100, time = 20, cost = 300000, hire = 400000 },
	{ name = "Радужный котёл", potion = "Радужное зелье", v = 250, color = "FF4FD8", era = 0, batch = 150, time = 30, cost = 1500000, hire = 2000000 },
	{ name = "Лунный котёл", potion = "Лунное зелье", v = 800, color = "9FD3FF", era = 1, batch = 200, time = 40, cost = 6e6, hire = 8e6 },
	{ name = "Серебряный котёл", potion = "Серебряное зелье", v = 2600, color = "D8E2EE", era = 1, batch = 250, time = 50, cost = 20e6, hire = 26e6 },
	{ name = "Звёздный котёл", potion = "Звёздное зелье", v = 8500, color = "FFF59E", era = 2, batch = 300, time = 60, cost = 60e6, hire = 80e6 },
	{ name = "Кометный котёл", potion = "Кометное зелье", v = 28000, color = "FF9E6B", era = 2, batch = 350, time = 75, cost = 200e6, hire = 260e6 },
	{ name = "Котёл тёмной материи", potion = "Зелье тёмной материи", v = 90000, color = "C58BFF", era = 3, batch = 400, time = 90, cost = 600e6, hire = 800e6 },
	{ name = "Котёл сингулярности", potion = "Зелье сингулярности", v = 300000, color = "FFFFFF", era = 3, batch = 500, time = 120, cost = 2e9, hire = 2.6e9 },
}

function Config.batch(i: number, lvl: number): number
	return math.floor(Config.CAULDRONS[i].batch * (1 + 0.25 * (lvl - 1)) + 0.5)
end

function Config.lvlCost(i: number, lvl: number): number
	return math.floor(Config.CAULDRONS[i].cost * 0.5 * 1.6 ^ (lvl - 1) + 0.5)
end

-- Во сколько раз котлы с таймером платят больше базовой цены зелья
Config.CAULDRON_BOOST = 2

function Config.reward(i: number, lvl: number): number
	return Config.batch(i, lvl) * Config.CAULDRONS[i].v * Config.CAULDRON_BOOST
end

-- Заказ инопланетянина: риск, что он улетит при попытке поднять цену
Config.ALIEN_RISK_FIRST = 0.25 -- уже самое первое поднятие
Config.ALIEN_RISK_STEP = 0.15 -- и каждое следующее опаснее на столько
function Config.alienRisk(raises: number): number
	return math.min(Config.ALIEN_RISK_FIRST + Config.ALIEN_RISK_STEP * raises, 0.95)
end

-- ===== Сбросы =====
Config.ERA = { "Земная эра", "Лунная эра", "Звёздная эра", "Космическая эра" }
Config.REB_MIN = 50000 -- сколько надо заработать за забег для перерождения
Config.EVO_REQ = { 40, 150, 500 } -- инвесторов для 1-й, 2-й, 3-й эволюции
Config.ASC_REQ = 800
Config.INV_BONUS = 0.1 -- +10% дохода за инвестора
Config.EVO_MULT = 3
Config.ASC_MULT = 7.77
Config.WEATHER_MULT = 4.5

function Config.rebirthGain(run: number): number
	return math.floor(math.sqrt(run / 5000))
end

function Config.permMult(inv: number, evo: number, asc: number): number
	return (1 + Config.INV_BONUS * inv) * Config.EVO_MULT ^ evo * Config.ASC_MULT ^ asc
end

-- ===== Защита от спама =====
Config.CLICKS_PER_SECOND = 12
Config.ACTIONS_PER_SECOND = 15

return Config

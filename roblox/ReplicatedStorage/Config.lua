-- ModuleScript "Config" -> ReplicatedStorage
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

Config.MAX_TAP = 12 -- максимальный уровень силы нажатия

-- Цена перехода с уровня i на уровень i+1: 20, 50, 95, 160, 240, ...
Config.TAP_COST = {}
for i = 1, Config.MAX_TAP - 1 do
	Config.TAP_COST[i] = nice(4 * i * 5 * 1.25 ^ (i - 1))
end

-- Защита: сервер принимает не больше стольких нажатий в секунду от одного игрока
Config.MAX_CLICKS_PER_SECOND = 12

return Config

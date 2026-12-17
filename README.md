# Алхимия Тайкун

Кликер-тайкун про зелья для Roblox. Полная игра: главный котёл, автоклик, котлы с таймером и работники, три сброса (перерождение, эволюция, вознесение), события, офлайн-доход, сохранения.

## roblox/
| Файл | Где в Roblox Studio | Тип |
|---|---|---|
| ReplicatedStorage/Config.lua | ReplicatedStorage, имя `Config` | ModuleScript |
| ServerScriptService/PlayerData.lua | ServerScriptService, имя `PlayerData` | ModuleScript |
| ServerScriptService/GameService.server.lua | ServerScriptService, имя `GameService` | Script |
| StarterPlayerScripts/MainUI.client.lua | StarterPlayer > StarterPlayerScripts, имя `MainUI` | LocalScript |

Всё считает сервер, клиент только просит о действиях. Для сохранений в Studio включи Game Settings > Security > Enable Studio Access to API Services.

Код проверен анализатором Luau и эмулятором сервера, но не запускался в Roblox Studio.

## web-prototype/
Браузерный прототип для проверки цифр и баланса.

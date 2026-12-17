# Алхимия Тайкун

Кликер-тайкун про зелья для Roblox.

## roblox/ — этап 1: монеты и главный котёл
| Файл | Где лежит в Roblox Studio | Тип |
|---|---|---|
| ReplicatedStorage/Config.lua | ReplicatedStorage, имя `Config` | ModuleScript |
| ServerScriptService/GameService.server.lua | ServerScriptService, имя `GameService` | Script |
| StarterPlayerScripts/MainUI.client.lua | StarterPlayer > StarterPlayerScripts, имя `MainUI` | LocalScript |

Монеты и уровень считает сервер, клиент только просит о действии. Нажатия ограничены 12 в секунду.

## web-prototype/
Браузерный прототип с полной схемой игры (автоклик, котлы с таймером, работники, три сброса, события). Открывается файлом `index.html`. Нужен как образец цифр и баланса.
